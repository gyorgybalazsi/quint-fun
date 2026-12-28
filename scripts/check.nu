use common.nu *

# Check the invariants of one spec, or of all of them, in every reachable state.
# Uses TLC, which explores the whole state space instead of a bounded depth.
def main [spec?: string] {
    for s in (select-specs $spec) {
        if ($s.invariants | is-empty) {
            print $"- ($s.name) has no invariants to check"
            continue
        }
        let names = $s.invariants | str join ", "
        let result = run-quint verify $s.file --main $s.name --backend tlc ...(server-args) --invariants ...$s.invariants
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
