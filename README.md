# quint-fun

Fun and serious examples from Leslie Lamport's TLA+ videos, and some beyond
them, specified in [Quint](https://quint-lang.org).

| Spec | What it is | Shortest solution |
| --- | --- | --- |
| [DieHard](specs/DieHard.qnt) | Measure 4 gallons with a 3 and a 5 gallon jug | 6 steps |
| [RiverCrossing](specs/RiverCrossing.qnt) | Ferry the wolf, the goat and the cabbage across | 7 crossings |
| [Wedding](specs/Wedding.qnt) | Get everyone to agree on being married, or on calling it off (Lamport's introduction to transaction commit) | 4 steps to marry, 2 to call it off |
| [TCommit](specs/TCommit.qnt) | Transaction commit: resource managers all commit or all abort (Lamport's TCommit) | 6 steps to commit, 3 to abort |
| [TwoPhase](specs/TwoPhase.qnt) | Two-phase commit: a transaction manager gets the resource managers to agree by exchanging messages (Lamport's TwoPhase, which implements TCommit) | 10 steps to commit, 3 to abort |

## Setup

You need [Just](https://just.systems), [Nushell](https://www.nushell.sh),
Java 21 or later, and Quint:

    bun add -g @informalsystems/quint   # or: npm install -g @informalsystems/quint

The recipes run Quint with [Bun](https://bun.sh) if it is installed, and with
Node otherwise. Quint downloads the model checkers the first time they
are used.

## Usage

    just                  # list the recipes
    just pick             # choose what to do, and with which spec, from menus
    just solve            # find a shortest solution of every puzzle
    just solve DieHard    # ... or of one
    just check            # check the properties in every reachable state
    just simulate DieHard # look for a solution by random simulation
    just all              # typecheck, check and solve everything

`solve` uses Apalache and stops at 20 steps unless you pass `--max-steps`.
`check` uses TLC and needs a finite state space.

`solve` and `simulate` print what is done in each step, and the state it leads to:

    $ just solve DieHard
    Solving DieHard for notSolved ...
    ✓ DieHard solved in 6 steps
    ╭───┬─────────────────────┬─────┬───────╮
    │ # │       action        │ big │ small │
    ├───┼─────────────────────┼─────┼───────┤
    │ 0 │ start               │ 0   │ 0     │
    │ 1 │ fill big            │ 5   │ 0     │
    │ 2 │ pour big into small │ 2   │ 3     │
    │ 3 │ empty small         │ 2   │ 0     │
    │ 4 │ pour big into small │ 0   │ 2     │
    │ 5 │ fill big            │ 5   │ 2     │
    │ 6 │ pour big into small │ 4   │ 3     │
    ╰───┴─────────────────────┴─────┴───────╯

`Wedding`, `TCommit` and `TwoPhase` are not puzzles. For them, `solve` finds a
shortest run to each possible ending: everyone commits, or everyone aborts.
`ModernWedding`, the wedding with seven participants, is only checked, because
the search takes too long.

## Adding a spec

1. Write `specs/Name.qnt` containing `module Name` with `init` and `step`.
2. Add `Name` to [specs/specs.nuon](specs/specs.nuon) with its invariants, and any
   `temporal` properties, such as that it implements another spec. If the file
   holds several modules, add one entry per module and set `file`.
3. For a puzzle, also add `goals`: invariants such as `notSolved` that say the
   puzzle is not solved yet, so that the model checker's counterexample is a
   solution. If the spec is not a puzzle, describe in `endings` what such a run
   ends with, as for `Wedding`.
4. To show what is done in each step, add a `var lastAction` that every action
   sets, either to a string or to a list of words. If another spec implements this
   one, keep `lastAction` in a module of its own, as in [TCommit](specs/TCommit.qnt).
