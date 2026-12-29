# Getting started

You need [Just](https://just.systems), [Nushell](https://www.nushell.sh), Java 21 or later, and
Quint:

```sh
bun add -g @informalsystems/quint   # or: npm install -g @informalsystems/quint
```

The recipes run Quint with [Bun](https://bun.sh) if it is installed, and with Node otherwise. Quint
downloads the model checkers the first time they are used.

Then, in a clone of [the repository](https://github.com/gyorgybalazsi/quint-fun):

```sh
just pick
```

It asks what you want to do and with which spec, and runs it.

## The recipes

| Recipe | What it does | Tool behind it |
|---|---|---|
| `just pick` | Choose an action and a spec from menus | |
| `just solve [spec]` | Find a shortest solution, or a shortest run to each ending | Apalache |
| `just check [spec]` | Check the properties in every reachable state | TLC |
| `just induct [spec]` | Check that an invariant is [inductive](../examples/teaching-concurrency.md) | Apalache |
| `just simulate [spec]` | Look for a solution by random simulation | Quint's simulator |
| `just typecheck [spec]` | Check the syntax and the types | Quint |
| `just all` | Typecheck, check, induct and solve everything | |

Without a spec, a recipe works on all the specs that it applies to. `solve` gives up after 20 steps unless you pass
`--max-steps`. `check` needs a spec with a finite number of states.

A solution is printed as a table with one row per state. The `action` column says what was done to
get there. When a table is too wide for the terminal, the entries of a set or a map are stacked in
their cell.
