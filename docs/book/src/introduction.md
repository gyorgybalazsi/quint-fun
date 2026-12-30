# quint-fun

quint-fun is a collection of fun and serious examples from Leslie Lamport's
[TLA+ Video Course](https://lamport.azurewebsites.net/video/videos.html), and from other sources, such
as his papers and classic puzzles, specified in [Quint](https://quint-lang.org). Quint is a specification language with the same
foundations as TLA+ and a syntax closer to a programming language.

Each example describes a system as **state** and **actions** that change it. A model checker then
explores what can happen, and either confirms a property in every state it can reach, or prints the
steps that lead to a state where the property fails.

## The examples

| Example | What it is about | Source |
|---|---|---|
| [Die Hard](examples/die-hard.md) | Measure 4 gallons with a 3 and a 5 gallon jug | [Lecture 4](https://lamport.azurewebsites.net/video/video4.html) |
| [River crossing](examples/river-crossing.md) | Ferry a wolf, a goat and a cabbage across a river | a classic puzzle, not from the course |
| [A wedding](examples/wedding.md) | Get everyone to agree on being married, or on calling it off | [Lecture 5](https://lamport.azurewebsites.net/video/video5.html) |
| [Transaction commit](examples/transaction-commit.md) | Get several databases to all commit, or all abort | [Lecture 5](https://lamport.azurewebsites.net/video/video5.html) |
| [Two-phase commit](examples/two-phase-commit.md) | Do the same when they can only exchange messages | [Lecture 6](https://lamport.azurewebsites.net/video/video6.html) |
| [An inductive invariant](examples/teaching-concurrency.md) | Answer the question that Lamport asks in a paper | [Teaching Concurrency](https://lamport.azurewebsites.net/pubs/teaching-concurrency.pdf), not from the course |
| [Logical clocks](examples/logical-clocks.md) | Order the events of a distributed system without a common clock | [Time, Clocks, and the Ordering of Events](https://lamport.azurewebsites.net/pubs/time-clocks.pdf), not from the course |

The first two are puzzles. The next three tell one story, each a step closer to a real protocol, so
read them in order. The last two are about why an
invariant holds, so start with the simpler one, An inductive invariant.

## Where to start

- **To run something**, start with [Getting started](guide/getting-started.md).
- **To see why models of distributed systems have global state**, read
  [Why the models have global state](guide/global-state.md).
- **To see why a checker can solve puzzles**, read
  [How a checker solves a puzzle](guide/solving.md).
- **To add an example of your own**, follow [Adding a spec](guide/adding-a-spec.md).
