use common.nu *

# Find a shortest solution of one puzzle, or of all of them.
# Apalache checks the "not solved" invariant step by step, so the first
# counterexample it finds is a solution with the fewest steps.
def main [
    spec?: string
    --goal: string # look for a violation of this invariant instead
    --max-steps: int = 20 # give up on solutions longer than this
] {
    for p in (select-puzzles $spec $goal) {
        print $"Solving ($p.name) for ($p.goal) ..."
        let states = (find-counterexample verify $p.file --main $p.name ...(server-args)
            --invariant $p.goal --max-steps ($max_steps | into string))
        if $states == null {
            fail $"($p.name) has no solution for ($p.goal) within ($max_steps) steps"
        }
        print $"(ansi green)✓(ansi reset) ($p.name) solved in (($states | length) - 1) steps"
        print ($states | trace-table)
    }
}
