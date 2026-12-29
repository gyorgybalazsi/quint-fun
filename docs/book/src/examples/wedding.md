# A wedding

A wedding should end with everyone married, or with everyone free to go. It must never end with one
person who believes they are married and another who has backed out. In the video course, Lamport uses
the wedding, an analogy due to Jim Gray, to introduce
[transaction commit](transaction-commit.md).

Spec: [`specs/Wedding.qnt`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/Wedding.qnt)

Video: [Lecture 5, Transaction Commit](https://lamport.azurewebsites.net/video/video5.html)

Run it: `just solve Wedding` and `just check Wedding`, or run `just pick` and choose the action and
`Wedding` from the menus.

## The model

The spec says **what** a wedding achieves, not **how**. The minister is part of the how, so there is
no minister. Each participant is in one of four states:

```text
       Unsure
      /      \
Prepared ---> Aborted
    |
Committed
```

```scala
{{#include ../../../../specs/Wedding.qnt:actions}}
```

## The actions

At the start everyone is unsure. Each action is taken by one participant and changes the state of that
participant only.

- **Get prepared** (`prepare`). A participant who is unsure becomes prepared. It does not matter what
  the others are doing.
- **Commit** (`commit`). A participant who is prepared becomes committed, but only if every participant
  is prepared or already committed. One person who is unsure or has backed out is enough to prevent it.
- **Back out** (`abort`). A participant who is unsure or prepared becomes aborted, but only while
  nobody has committed. So being prepared is not yet a promise.
- **The wedding is over** (`over`). Once everyone has committed, or everyone has backed out, nothing
  changes any more. This step is there only so that the checker does not take the end of the wedding
  for a deadlock.

Nobody ever leaves the committed or the aborted state. The first participant to commit or to back out
therefore settles the outcome. After the first commitment nobody can back out, and after the first
refusal nobody can commit.

`commit` and `abort` look at the state of all the others at once, which no real participant could do.
The [two-phase commit](two-phase-commit.md) spec removes that shortcut.

## What is checked

Nobody has backed out while somebody else is committed:

```scala
{{#include ../../../../specs/Wedding.qnt:consistent}}
```

`just check Wedding` verifies this in every reachable state for two participants, and
`just check ModernWedding` for the seven of Lamport's "really modern wedding". Both are also in the
menus of `just pick`.

## Both endings are possible

One run of `just solve Wedding` searches for both endings, one after the other: first everyone is
married, then the wedding is called off. It prints a table for each.

```text
$ just solve Wedding
Looking for a shortest run of Wedding: everyone is married ...
✓ Wedding can reach this ending in 4 steps: everyone is married
╭───┬───────────────────┬──────────────┬───────────────╮
│ # │      action       │ belief[Anne] │ belief[Henry] │
├───┼───────────────────┼──────────────┼───────────────┤
│ 0 │ start             │ Unsure       │ Unsure        │
│ 1 │ Henry is prepared │ Unsure       │ Prepared      │
│ 2 │ Anne is prepared  │ Prepared     │ Prepared      │
│ 3 │ Anne commits      │ Committed    │ Prepared      │
│ 4 │ Henry commits     │ Committed    │ Committed     │
╰───┴───────────────────┴──────────────┴───────────────╯
Looking for a shortest run of Wedding: the wedding is called off ...
✓ Wedding can reach this ending in 2 steps: the wedding is called off
╭───┬─────────────────┬──────────────┬───────────────╮
│ # │     action      │ belief[Anne] │ belief[Henry] │
├───┼─────────────────┼──────────────┼───────────────┤
│ 0 │ start           │ Unsure       │ Unsure        │
│ 1 │ Anne backs out  │ Aborted      │ Unsure        │
│ 2 │ Henry backs out │ Aborted      │ Aborted       │
╰───┴─────────────────┴──────────────┴───────────────╯
```

`ModernWedding` is only checked. Solving it takes Apalache too long.
