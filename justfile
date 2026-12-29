# List the recipes
default:
    @just --list

# Typecheck one spec, or all of them
typecheck spec="":
    @nu scripts/typecheck.nu {{spec}}

# Check invariants and temporal properties in every reachable state with TLC, e.g. `just check DieHard`
check spec="":
    @nu scripts/check.nu {{spec}}

# Check that an invariant is inductive with Apalache, e.g. `just induct TeachingConcurrency --candidate firstGuess`
induct *args:
    @nu scripts/induct.nu {{args}}

# Find a shortest solution with Apalache, e.g. `just solve DieHard --max-steps 10`
solve *args:
    @nu scripts/solve.nu {{args}}

# Choose what to do, and with which spec, from menus
pick:
    @nu scripts/pick.nu

# Look for a solution by random simulation, e.g. `just simulate DieHard --seed 0x1`
simulate *args:
    @nu scripts/simulate.nu {{args}}

# Typecheck, check, induct and solve every spec
all: typecheck check induct solve

# Build the documentation book into docs/book/book, or `just docs serve` to preview it at http://localhost:3000 (needs `mdbook` 0.4)
docs mode="build":
    mdbook {{mode}} docs/book

# Check that every relative Markdown link, and every link to this repository's main branch, names a tracked file
check-links:
    @nu scripts/check-doc-links.nu
