use common.nu *

# Check that the inductive invariant of one spec, or of all that have one, is
# inductive: it holds at the start, every step from ANY state that satisfies it
# leads to a state that satisfies it too, and it implies the wanted invariants.
# Uses Apalache, which does not need to explore the reachable states for this.
def main [
    spec?: string
    --candidate: string # check this invariant of the module instead
] {
    if $candidate != null and ($spec | is-empty) { fail "--candidate needs a spec name" }
    for s in (select-inductive $spec) {
        let candidate = $candidate | default $s.induction.candidate
        let implied = $s.induction.implies | str join ", "
        print $"Checking whether ($candidate) of ($s.name) is inductive ..."
        let itf = mktemp --tmpdir --suffix .itf.json
        rm $itf
        let result = (run-quint verify $s.file --main ($s.induction.module? | default $s.name)
            ...(server-args) --out-itf $itf
            --inductive-invariant $candidate --invariants ...$s.induction.implies)
        if $result.exit_code == 0 {
            print $"(ansi green)✓(ansi reset) ($s.name): ($candidate) is inductive and implies ($implied)"
            continue
        }
        if not ($itf | path exists) {
            print $result.stdout
            fail $result.stderr
        }
        let states = open --raw $itf | from json | get states
        rm $itf
        # Quint announces each of its three checks before it runs it.
        let failed = $result.stdout | parse --regex '> \[(?<n>\d)/\d\]' | get n | last
        print (match $failed {
            "1" => $"($candidate) does not hold in this initial state:"
            "2" => $"($candidate) holds in state 0, but not after this step:"
            _ => $"($candidate) holds in this state, but ($implied) does not:"
        })
        print ($states | trace-table)
        fail $"($s.name): ($candidate) is not an inductive invariant that implies ($implied)"
    }
}
