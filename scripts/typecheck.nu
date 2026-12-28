use common.nu *

# Typecheck one spec, or all of them.
def main [spec?: string] {
    for s in (select-specs $spec) {
        let result = run-quint typecheck $s.file
        if $result.exit_code != 0 { fail $"($result.stdout)($result.stderr)" }
        print $"(ansi green)✓(ansi reset) ($s.name) typechecks"
    }
}
