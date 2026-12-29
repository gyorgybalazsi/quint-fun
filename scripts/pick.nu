use common.nu *

# Each action runs the script of the same name.
const ACTIONS = [
    [name, description];
    [solve, "find a shortest solution"]
    [simulate, "look for a solution by random simulation"]
    [check, "check the properties in every reachable state"]
    [induct, "check that an invariant is inductive"]
    [typecheck, "check the syntax and the types"]
]

# Choose an action and a spec from menus, then run the action on the spec.
# Esc leaves either menu without running anything.
def main [] {
    let action = $ACTIONS
        | input list "What do you want to do?" --display {|a| $"($a.name | fill --width 9)  ($a.description)" }
    if $action == null { return }
    # Only specs with a goal can be solved, and only some have an inductive invariant.
    let specs = match $action.name {
        solve | simulate => (select-puzzles)
        induct => (select-inductive)
        _ => (select-specs)
    }
    let spec = $specs | get name | uniq | input list $"Which spec do you want to ($action.name)?"
    if $spec == null { return }
    try {
        ^nu ($env.FILE_PWD | path join $"($action.name).nu") $spec
    } catch {
        exit $env.LAST_EXIT_CODE
    }
}
