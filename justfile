# List the recipes
default:
    @just --list

# Typecheck one spec, or all of them
typecheck spec="":
    @nu scripts/typecheck.nu {{spec}}

# Check invariants and temporal properties in every reachable state with TLC, e.g. `just check DieHard`
check spec="":
    @nu scripts/check.nu {{spec}}

# Find a shortest solution with Apalache, e.g. `just solve DieHard --max-steps 10`
solve *args:
    @nu scripts/solve.nu {{args}}

# Choose what to do, and with which spec, from menus
pick:
    @nu scripts/pick.nu

# Look for a solution by random simulation, e.g. `just simulate DieHard --seed 0x1`
simulate *args:
    @nu scripts/simulate.nu {{args}}

# Typecheck, check and solve every spec
all: typecheck check solve
