use common.nu *

# Check the invariants and the temporal properties of one spec, or of all of them,
# in every reachable state.
# Uses TLC, which explores the whole state space instead of a bounded depth.
def main [spec?: string] {
    for s in (select-specs $spec) {
        let properties = $s.invariants ++ $s.temporal
        if ($properties | is-empty) {
            print $"- ($s.name) has no properties to check"
            continue
        }
        let names = $properties | str join ", "
        let invariant_args = if ($s.invariants | is-empty) { [--no-invariant] } else { [--invariants ...$s.invariants] }
        let temporal_args = if ($s.temporal | is-empty) { [] } else { [--temporal ($s.temporal | str join ",")] }
        let result = (run-quint verify $s.file --main $s.name --backend tlc ...(server-args)
            ...$temporal_args ...$invariant_args)
        if $result.exit_code != 0 {
            print $result.stdout
            fail $"($s.name): checking ($names) failed\n($result.stderr)"
        }
        let states = $result.stdout
            | parse --regex '(?<n>[\d,]+) distinct states? found, 0 states left'
            | get n
            | last
        print $"(ansi green)✓(ansi reset) ($s.name): ($names) holds in all ($states) reachable states"
    }
}
