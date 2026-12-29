# Helpers shared by the scripts that run Quint.

const ROOT = path self ..

# The specs to work on: the named one, or all of them.
export def select-specs [name?: string]: nothing -> table {
    let specs = open ($ROOT | path join specs specs.nuon)
        | transpose name config
        | each {|s| {
            name: $s.name
            file: ($ROOT | path join specs ($s.config.file? | default $"($s.name).qnt"))
            invariants: ($s.config.invariants? | default [])
            temporal: ($s.config.temporal? | default [])
            goals: ($s.config.goals? | default [])
            endings: ($s.config.endings? | default {})
            induction: $s.config.induction?
        } }
    if ($name | is-empty) { return $specs }
    let found = $specs | where name == $name
    if ($found | is-empty) {
        fail $"Unknown spec '($name)'. Known specs: ($specs.name | str join ', ')"
    }
    $found
}

# The solutions to look for, one row per spec and goal. Naming a goal, which can
# be any invariant of the module, replaces the goals listed in specs.nuon.
# `ending` says what a run that violates the goal ends with, or is null for a puzzle.
export def select-puzzles [name?: string, goal?: string]: nothing -> table {
    if $goal != null and ($name | is-empty) { fail "--goal needs a spec name" }
    let puzzles = select-specs $name
        | update goals {|s| if $goal == null { $s.goals } else { [$goal] } }
        | flatten goals
        | rename --column { goals: goal }
        | insert ending {|p| $p.endings | get --optional $p.goal }
        | reject endings induction
    if ($puzzles | is-empty) { fail "No goal to solve for: see specs/specs.nuon" }
    $puzzles
}

# The specs that have an inductive invariant to check.
export def select-inductive [name?: string]: nothing -> table {
    let specs = select-specs $name | where induction != null
    if ($specs | is-empty) { fail "No inductive invariant to check: see specs/specs.nuon" }
    $specs
}

# Print the run that was found for a row of select-puzzles.
export def print-solution [puzzle: record, states: list] {
    let steps = ($states | length) - 1
    let outcome = if $puzzle.ending == null {
        $"solved in ($steps) steps"
    } else {
        $"can reach this ending in ($steps) steps: ($puzzle.ending)"
    }
    print $"(ansi green)✓(ansi reset) ($puzzle.name) ($outcome)"
    print ($states | trace-table)
}

export def fail [message: string] {
    print --stderr $"(ansi red)($message)(ansi reset)"
    exit 1
}

# Run Quint from the repo root and capture its output. Quint asks for Node in its
# first line, so run it with Bun explicitly if that is installed.
export def --wrapped run-quint [...args: string]: nothing -> record {
    let quint = which quint | get path | get 0?
    if $quint == null { fail "Quint is not installed: see the README" }
    cd $ROOT
    if (which bun | is-not-empty) {
        ^bun --bun $quint ...$args | complete
    } else {
        ^quint ...$args | complete
    }
}

# `quint verify` starts an Apalache server. Giving each run its own port lets
# several of them run at the same time.
export def server-args []: nothing -> list<string> {
    [--server-endpoint $"localhost:(port)"]
}

# Run Quint so that it writes a counterexample trace, and return its states,
# or null if there is no counterexample. Any other failure ends the script.
export def --wrapped find-counterexample [...args: string] {
    let itf = mktemp --tmpdir --suffix .itf.json
    rm $itf
    let result = run-quint ...$args --out-itf $itf
    # `quint run` also writes a trace when nothing was violated.
    let states = if $result.exit_code != 0 and ($itf | path exists) {
        open --raw $itf | from json | get states
    }
    rm --force $itf
    if $result.exit_code != 0 and $states == null {
        print $result.stdout
        fail $result.stderr
    }
    $states
}

# Turn the states of an ITF trace into a table with one row per state. If it is
# too wide for the terminal, stack the entries of maps and sets in their cells,
# and break long actions between words.
# https://apalache-mc.org/docs/adr/015adr-trace.html
export def trace-table []: list -> table {
    let states = $in
    let table = $states | trace-rows
    let columns = (term size).columns
    # Without a terminal the size is 0, and Nushell prints 80 columns.
    let available = if $columns == 0 { 80 } else { $columns }
    if ($table | printed-width) <= $available { return $table }
    let stacked = $states | trace-rows --stacked
    let excess = ($stacked | printed-width) - $available
    if $excess <= 0 or "action" not-in ($stacked | columns) { return $stacked }
    let widest = $stacked | get action | each { str length --grapheme-clusters } | math max
    $stacked | update action {|row| $row.action | wrap-words ([($widest - $excess) 10] | math max) }
}

# Break a text between words into lines of at most the given width.
def wrap-words [width: int]: string -> string {
    split row " " | reduce {|word, text|
        let line = $"($text | lines | last) ($word)"
        if ($line | str length --grapheme-clusters) <= $width { $"($text) ($word)" } else { $"($text)\n($word)" }
    }
}

# How many columns a table takes when printed without wrapping its cells
def printed-width []: table -> int {
    let table = $in
    let widths = $table | columns | each {|name|
        $table | get $name | append $name | each { into string | lines | append "" | str length --grapheme-clusters } | flatten | math max
    }
    let index = $table | length | $in - 1 | into string | str length
    # Each column has a space on both sides and a border on its left.
    ($widths | append $index | each {|w| $w + 3 } | math sum) + 1
}

def trace-rows [--stacked]: list -> table {
    $in | each { describe-action } | each {|state|
        $state
        | reject --optional "#meta" "mbt::nondetPicks"
        | transpose name value
        | each {|raw|
            # A variable of an instantiated module is named Main::Module::var.
            let var = if $raw.name == "mbt::actionTaken" { $raw } else {
                $raw | update name { split row "::" | last }
            }
            if $var.name == "mbt::actionTaken" {
                [{ name: action, value: $var.value }]
            } else if $stacked and ("#map" in (columns-of $var.value)) {
                let entries = $var.value | get "#map" | each {|kv| $"(show $kv.0): (show $kv.1)" }
                [{ name: $var.name, value: ($entries | str join "\n") }]
            } else if $stacked and ("#set" in (columns-of $var.value)) {
                let elements = $var.value | get "#set" | each {|v| show $v } | sort
                [{ name: $var.name, value: (if ($elements | is-empty) { "{}" } else { $elements | str join "\n" }) }]
            } else if ("#map" in (columns-of $var.value)) {
                # One column per key reads better than a whole map in a cell.
                $var.value | get "#map" | each {|kv|
                    { name: $"($var.name)[(show $kv.0)]", value: (show $kv.1) }
                }
            } else {
                [{ name: $var.name, value: (show $var.value) }]
            }
        }
        | flatten
        | reduce --fold {} {|cell, row| $row | insert $cell.name $cell.value }
        | move --first ...(if "mbt::actionTaken" in $state { [action] } else { [] })
    }
}

# A spec can describe its latest step in a variable `lastAction`, as a string or
# a list of words. Show that instead of the action name that `quint run --mbt`
# reports; `quint verify` reports none.
def describe-action []: record -> record {
    let state = $in
    let column = $state | columns | where {|c| ($c | split row "::" | last) == "lastAction" } | get 0?
    if $column == null { return $state }
    let action = [($state | get $column)] | flatten | str join " "
    $state | reject $column | upsert "mbt::actionTaken" $action
}

def columns-of [value: any]: nothing -> list<string> {
    if ($value | describe) starts-with "record" { $value | columns } else { [] }
}

# Render one ITF value as text.
def show [value: any]: nothing -> string {
    let type = $value | describe
    if ($type starts-with "list") or ($type starts-with "table") {
        return $"[($value | each {|v| show $v } | str join ', ')]"
    }
    if not ($type starts-with "record") { return ($value | into string) }
    # A variant of a sum type, such as Prepared or Some(3)
    if ($value | columns | sort) == [tag value] {
        let payload = show $value.value
        # Apalache and the simulator encode "no payload" differently.
        return (if $payload in ["{tag: UNIT}" "UNIT" "()"] { $value.tag } else { $"($value.tag)\(($payload))" })
    }
    match ($value | columns | first) {
        "#bigint" => ($value | get "#bigint")
        "#set" => $"{($value | get '#set' | each {|v| show $v } | sort | str join ', ')}"
        "#tup" => $"\(($value | get '#tup' | each {|v| show $v } | str join ', '))"
        "#map" => $"{($value | get '#map' | each {|kv| $'(show $kv.0): (show $kv.1)' } | str join ', ')}"
        _ => $"{($value | transpose k v | each {|f| $'($f.k): (show $f.v)' } | str join ', ')}"
    }
}
