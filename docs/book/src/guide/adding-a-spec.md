# Adding a spec

1. Write `specs/Name.qnt` containing `module Name` with `init` and `step`.
2. Add `Name` to [`specs/specs.nuon`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/specs.nuon)
   with its `invariants`, and any `temporal` properties, such as that it implements another spec. If
   the file holds several modules, add one entry per module and set `file`.
3. For a puzzle, also add `goals`: invariants such as `notSolved` that say the puzzle is not solved
   yet, so that the checker's counterexample is a solution. If the spec is not a puzzle, describe in
   `endings` what such a run ends with, as for `Wedding`.
4. If the spec has an inductive invariant, name it in `induction`, as for `TeachingConcurrency`.
5. To show what is done in each step, add a `var lastAction` that every action sets, either to a
   string or to a list of words. If another spec implements this one, keep `lastAction` in a module
   of its own, as in [Transaction commit](../examples/transaction-commit.md#the-tcommit-module).
6. Add a chapter to this book, under `docs/book/src/examples/`, and list it in `SUMMARY.md`. To
   quote the spec, put `// ANCHOR: name` and `// ANCHOR_END: name` around the part and include it, so
   that the book cannot drift from the spec.

`just docs serve` previews the book at <http://localhost:3000>, and `just check-links` checks its
links. Building it needs [mdBook](https://rust-lang.github.io/mdBook/) 0.4.
