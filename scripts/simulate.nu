use common.nu *

# Look for a solution of one puzzle, or of all of them, by random simulation.
# Shows the action behind each step, but the solution is rarely a shortest one.
def main [
    spec?: string
    --goal: string # look for a violation of this invariant instead
    --max-steps: int = 50 # length of each random run
    --max-samples: int = 10000 # number of random runs
    --seed: string # replay an earlier run
    --backend: string = "rust" # rust or typescript
] {
    for p in (select-puzzles $spec $goal) {
        print $"Simulating ($p.name) for ($p.goal) ..."
        let seed_args = if $seed == null { [] } else { [--seed $seed] }
        let states = (find-counterexample run $p.file --main $p.name --mbt
            --invariant $p.goal --backend $backend
            --max-steps ($max_steps | into string)
            --max-samples ($max_samples | into string)
            ...$seed_args)
        if $states == null {
            fail $"($p.name): no solution for ($p.goal) in ($max_samples) random runs"
        }
        print $"(ansi green)✓(ansi reset) ($p.name) solved in (($states | length) - 1) steps"
        print ($states | trace-table)
    }
}
