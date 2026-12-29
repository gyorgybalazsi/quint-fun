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

## The actions

At the start every RM is working. Each action is taken by one RM and changes the state of that RM only.

- **Prepare** (`prepare`). An RM that is working becomes prepared, whatever the others are doing. It
  has finished its part and is ready to commit.
- **Commit** (`decideCommit`). An RM that is prepared becomes committed, but only if every RM is
  prepared or already committed.
- **Abort** (`decideAbort`). An RM that is working or prepared becomes aborted, but only while no RM
  has committed.
- **The transaction is over** (`finished`). Once all the RMs have committed, or all have aborted,
  nothing changes any more. This step is there only so that the checker does not take the end of the
  transaction for a deadlock.

Committed and aborted are final. Once one RM has committed, all the others are prepared or committed,
and committing is all that is left for them. Once one RM has aborted, no other RM can commit.

## Both endings are possible

One run of `just solve TCommit` searches for both endings, one after the other: first everyone has
committed, then everyone has aborted. It prints a table for each.

```text
$ just solve TCommit
Looking for a shortest run of TCommit: everyone has committed ...
✓ TCommit can reach this ending in 6 steps: everyone has committed
╭───┬─────────────┬─────────────┬─────────────┬─────────────╮
│ # │   action    │ rmState[r1] │ rmState[r2] │ rmState[r3] │
├───┼─────────────┼─────────────┼─────────────┼─────────────┤
│ 0 │ start       │ Working     │ Working     │ Working     │
│ 1 │ r2 prepares │ Working     │ Prepared    │ Working     │
│ 2 │ r3 prepares │ Working     │ Prepared    │ Prepared    │
│ 3 │ r1 prepares │ Prepared    │ Prepared    │ Prepared    │
│ 4 │ r1 commits  │ Committed   │ Prepared    │ Prepared    │
│ 5 │ r3 commits  │ Committed   │ Prepared    │ Committed   │
│ 6 │ r2 commits  │ Committed   │ Committed   │ Committed   │
╰───┴─────────────┴─────────────┴─────────────┴─────────────╯
Looking for a shortest run of TCommit: everyone has aborted ...
✓ TCommit can reach this ending in 3 steps: everyone has aborted
╭───┬───────────┬─────────────┬─────────────┬─────────────╮
│ # │  action   │ rmState[r1] │ rmState[r2] │ rmState[r3] │
├───┼───────────┼─────────────┼─────────────┼─────────────┤
│ 0 │ start     │ Working     │ Working     │ Working     │
│ 1 │ r3 aborts │ Working     │ Working     │ Aborted     │
│ 2 │ r1 aborts │ Aborted     │ Working     │ Aborted     │
│ 3 │ r2 aborts │ Aborted     │ Aborted     │ Aborted     │
╰───┴───────────┴─────────────┴─────────────┴─────────────╯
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
