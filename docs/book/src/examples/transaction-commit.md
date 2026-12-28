# Transaction commit

A transaction is spread over several **resource managers** (RMs), such as the databases that each
hold a part of it. Either all of them commit, or all of them abort. This is the
[wedding](wedding.md) with databases instead of people.

Spec: [`specs/TCommit.qnt`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/TCommit.qnt), after Lamport's
[`TCommit.tla`](https://github.com/tlaplus/Examples/blob/master/specifications/transaction_commit/TCommit.tla)

Video: [Lecture 5, Transaction Commit](https://lamport.azurewebsites.net/video/video5.html)

Run it: `just solve TCommit` and `just check TCommit`, or run `just pick` and choose the action and
`TCommit` from the menus.

## The model

`rmState` holds the state of each RM: working, prepared, committed or aborted. The two decisions are
the heart of the spec:

```scala
{{#include ../../../../specs/TCommit.qnt:decide}}
```

`canCommit` says that every RM is prepared or committed, and `notCommitted` that none has committed.
As in the wedding, an RM sees the state of all the others directly. That makes this a description of
the goal, not of a protocol.

## A run in which everyone commits

```text
$ just solve TCommit
Looking for a shortest run of TCommit: everyone has committed ...
✓ TCommit can reach this ending in 6 steps: everyone has committed
╭───┬─────────────┬─────────────┬─────────────┬─────────────╮
│ # │   action    │ rmState[r1] │ rmState[r2] │ rmState[r3] │
├───┼─────────────┼─────────────┼─────────────┼─────────────┤
│ 0 │ start       │ Working     │ Working     │ Working     │
│ 1 │ r3 prepares │ Working     │ Working     │ Prepared    │
│ 2 │ r1 prepares │ Prepared    │ Working     │ Prepared    │
│ 3 │ r2 prepares │ Prepared    │ Prepared    │ Prepared    │
│ 4 │ r1 commits  │ Committed   │ Prepared    │ Prepared    │
│ 5 │ r3 commits  │ Committed   │ Prepared    │ Committed   │
│ 6 │ r2 commits  │ Committed   │ Committed   │ Committed   │
╰───┴─────────────┴─────────────┴─────────────┴─────────────╯
```

## The TCommit module

The file has two modules. `TCommitSpec` is Lamport's spec. `TCommit` runs it with three RMs and adds
the descriptions that you see in the `action` column:

```scala
{{#include ../../../../specs/TCommit.qnt:wrapper}}
```

They are kept apart because [two-phase commit](two-phase-commit.md#it-implements-transaction-commit)
is checked to implement `TCommitSpec` step by step. If `lastAction` were part of that spec, two-phase
commit would have to describe its steps in the same words.
