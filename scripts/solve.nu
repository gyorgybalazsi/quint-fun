use common.nu *

# Find a shortest solution of one puzzle, or of all of them.
# Apalache checks the "not solved" invariant step by step, so the first
# counterexample it finds is a solution with the fewest steps.
def main [
    spec?: string
    --max-steps: int = 20 # give up on solutions longer than this
] {
    for p in (select-puzzles $spec) {
        print $"Solving ($p.name) ..."
        let states = (find-counterexample verify $p.file
            --invariant $p.goal --max-steps ($max_steps | into string))
        if $states == null {
            fail $"($p.name) has no solution within ($max_steps) steps"
        }
        print $"(ansi green)✓(ansi reset) ($p.name) solved in (($states | length) - 1) steps"
        print ($states | trace-table)
    }
}
