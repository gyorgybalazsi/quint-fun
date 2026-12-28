# quint-fun

Fun and serious examples from Leslie Lamport's TLA+ videos, and some beyond
them, specified in [Quint](https://quint-lang.org).

| Spec | What it is | Shortest solution |
| --- | --- | --- |
| [DieHard](specs/DieHard.qnt) | Measure 4 gallons with a 3 and a 5 gallon jug | 6 steps |
| [RiverCrossing](specs/RiverCrossing.qnt) | Ferry the wolf, the goat and the cabbage across | 7 crossings |

## Setup

You need [Just](https://just.systems), [Nushell](https://www.nushell.sh),
Java 21 or later, and Quint:

    npm install -g @informalsystems/quint

Quint downloads the model checkers the first time they are used.

## Usage

    just                  # list the recipes
    just solve            # find a shortest solution of every puzzle
    just solve DieHard    # ... or of one
    just check            # check the invariants in every reachable state
    just simulate DieHard # look for a solution by random simulation
    just all              # typecheck, check and solve everything

`solve` uses Apalache and stops at 20 steps unless you pass `--max-steps`.
`check` uses TLC and needs a finite state space.

## Adding a spec

1. Write `specs/Name.qnt` containing `module Name` with `init` and `step`.
2. Add `Name` to [specs/specs.nuon](specs/specs.nuon) with its invariants. For a
   puzzle, also add a `goal`: an invariant such as `notSolved` that says the
   puzzle is not solved yet, so that the model checker's counterexample is the
   solution.
