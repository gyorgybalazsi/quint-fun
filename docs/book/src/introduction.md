# quint-fun

quint-fun is a collection of fun and serious examples from Leslie Lamport's
[TLA+ Video Course](https://lamport.azurewebsites.net/video/videos.html), and some beyond it,
specified in [Quint](https://quint-lang.org). Quint is a specification language with the same
foundations as TLA+ and a syntax closer to a programming language.

Each example describes a system as **state** and **actions** that change it. A model checker then
explores what can happen, and either confirms a property in every state it can reach, or prints the
steps that lead to a state where the property fails.

## The examples

| Example | What it is about | From the course |
|---|---|---|
| [Die Hard](examples/die-hard.md) | Measure 4 gallons with a 3 and a 5 gallon jug | yes |
| [River crossing](examples/river-crossing.md) | Ferry a wolf, a goat and a cabbage across a river | no |
| [A wedding](examples/wedding.md) | Get everyone to agree on being married, or on calling it off | yes |
| [Transaction commit](examples/transaction-commit.md) | Get several databases to all commit, or all abort | yes |
| [Two-phase commit](examples/two-phase-commit.md) | Do the same when they can only exchange messages | yes |

The first two are puzzles. The last three tell one story, each a step closer to a real protocol, so
read them in order.

## Where to start

- **To run something**, start with [Getting started](guide/getting-started.md).
- **To see why a checker can solve puzzles**, read
  [How a checker solves a puzzle](guide/solving.md).
- **To add an example of your own**, follow [Adding a spec](guide/adding-a-spec.md).
