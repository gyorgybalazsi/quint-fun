# quint-fun

Fun and serious examples from Leslie Lamport's TLA+ videos, and some beyond
them, specified in [Quint](https://quint-lang.org).

Not every example is from the video series: `RiverCrossing` is a classic puzzle,
and two are from Lamport's papers: `TeachingConcurrency` from
[Teaching Concurrency](https://lamport.azurewebsites.net/pubs/teaching-concurrency.pdf), and
`LogicalClocks` from [Time, Clocks, and the Ordering of Events in a Distributed
System](https://lamport.azurewebsites.net/pubs/time-clocks.pdf).

**Documentation:** [the quint-fun book](https://gyorgybalazsi.github.io/quint-fun/)
explains each example and how the checker solves puzzles.

| Spec | What it is | Shortest solution |
| --- | --- | --- |
| [DieHard](specs/DieHard.qnt) | Measure 4 gallons with a 3 and a 5 gallon jug | 6 steps |
| [RiverCrossing](specs/RiverCrossing.qnt) | Ferry the wolf, the goat and the cabbage across | 7 crossings |
| [Wedding](specs/Wedding.qnt) | Get everyone to agree on being married, or on calling it off (Lamport's introduction to transaction commit) | 4 steps to marry, 2 to call it off |
| [TCommit](specs/TCommit.qnt) | Transaction commit: resource managers all commit or all abort (Lamport's TCommit) | 6 steps to commit, 3 to abort |
| [TwoPhase](specs/TwoPhase.qnt) | Two-phase commit: a transaction manager gets the resource managers to agree by exchanging messages (Lamport's TwoPhase, which implements TCommit) | 10 steps to commit, 3 to abort |
| [TeachingConcurrency](specs/TeachingConcurrency.qnt) | N processes that each set one variable and read another: the inductive invariant that Lamport asks for in "Teaching Concurrency" | 6 steps to stop |
| [LogicalClocks](specs/LogicalClocks.qnt) | Lamport's logical clocks, which order the events of a distributed system, and the inductive invariant behind them | 2 steps until a message makes a clock jump, 3 until an earlier timestamp does not mean "happened before" |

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
    just induct           # check that the inductive invariants are inductive
    just simulate DieHard # look for a solution by random simulation
    just all              # typecheck, check, induct and solve everything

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

`Wedding`, `TCommit`, `TwoPhase`, `TeachingConcurrency` and `LogicalClocks` are
not puzzles. For them, `solve` finds a shortest run to each possible ending, such as everyone
commits, or everyone aborts.
`ModernWedding`, the wedding with seven participants, is only checked, because
the search takes too long.

## Documentation

The source of [the book](https://gyorgybalazsi.github.io/quint-fun/) is in
[`docs/book/src/`](docs/book/src/SUMMARY.md). To add an example, follow
[Adding a spec](https://gyorgybalazsi.github.io/quint-fun/guide/adding-a-spec.html).

    just docs serve       # preview the book at http://localhost:3000 (needs mdBook 0.4)
    just check-links      # check the links in the Markdown files
