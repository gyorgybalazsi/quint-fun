use common.nu *

# Choose a spec from a menu, then find a shortest solution of it.
# Only specs with a goal are offered, because the others cannot be solved.
def main [] {
    let names = select-puzzles | get name | uniq
    let name = $names | input list "Which spec do you want to solve?"
    # Esc leaves the menu without a choice.
    if $name == null { return }
    try { ^nu ($env.FILE_PWD | path join solve.nu) $name } catch { exit $env.LAST_EXIT_CODE }
}
