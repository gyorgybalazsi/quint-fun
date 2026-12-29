# Two-phase commit

[Transaction commit](transaction-commit.md) says what should be achieved. Two-phase commit says how.
The resource managers (RMs) cannot see each other, so a **transaction manager** (TM) coordinates them
with messages:

1. Every RM that is ready to commit tells the TM that it is prepared.
2. Once all of them are prepared, the TM tells them to commit. Until then it can give up at any time,
   and tell them to abort.

Spec: [`specs/TwoPhase.qnt`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/TwoPhase.qnt), after Lamport's
[`TwoPhase.tla`](https://github.com/tlaplus/Examples/blob/master/specifications/transaction_commit/TwoPhase.tla)

Video: [Lecture 6, Two-Phase Commit](https://lamport.azurewebsites.net/video/video6.html)

Run it: `just solve TwoPhase` and `just check TwoPhase`, or run `just pick` and choose the action and
`TwoPhase` from the menus.

## The model

Next to the states of the RMs, there are three variables: the state of the TM (`tmState`), the RMs
that it knows to be prepared (`tmPrepared`), and the messages (`msgs`).

The spec describes what may happen, not what must. The TM can stop for good and leave the prepared
RMs waiting, which is the well-known weakness of the protocol.

## The actions

At the start every RM is working, the TM is undecided (`TMInit`), its list of prepared RMs is empty,
and no message has been sent. What an action does not mention below stays as it was.

The TM has three actions, all of them possible only while it is undecided:

- **Learn that an RM is prepared** (`tmRcvPrepared`). If that RM has sent its "prepared" message, the
  TM adds the RM to its list.
- **Decide to commit** (`tmCommit`). If every RM is on its list, the TM becomes committed and sends the
  "commit" message, which is meant for all the RMs.
- **Decide to abort** (`tmAbort`). The TM becomes aborted and sends the "abort" message to all the RMs.
  It needs no reason, and can do this even when every RM is on its list.

An RM has four actions, and each changes the state of that RM only:

- **Prepare** (`rmPrepare`). An RM that is working becomes prepared, and sends its "prepared" message
  to the TM.
- **Choose to abort** (`rmChooseToAbort`). An RM that is working becomes aborted. It sends no message,
  so the TM never hears about it. The TM cannot commit without this RM, and can only abort.
- **Obey the "commit" message** (`rmRcvCommitMsg`). If the TM has sent "commit", the RM becomes
  committed.
- **Obey the "abort" message** (`rmRcvAbortMsg`). If the TM has sent "abort", the RM becomes aborted,
  whether it was working or prepared.

An RM that has prepared can no longer abort by itself. It has made a promise, and must wait for the
TM's decision. The TM decides only once, so "commit" and "abort" are never both sent.

The last two actions do not check the state of the RM, and they do not need to. "Commit" is sent only
after every RM has prepared, so it never reaches one that is working or has aborted. An RM that obeys
the same message again stays as it is.

## The messages are a message soup

There is no network in this spec, no queue and no delivery. There is one set with every message ever
sent:

```scala
{{#include ../../../../specs/TwoPhase.qnt:msgs}}
```

Receiving a message means that an action is enabled because the message is in the set. The message
stays there:

```scala
{{#include ../../../../specs/TwoPhase.qnt:rmRcvCommitMsg}}
```

The Quint team calls this pattern **message soup**, in
[Message Soup: the Secret Sauce for Consensus Specifications](https://quint.sh/posts/soup) (2025).
They describe it as "one set that contains all message that were ever sent", with actions guarded by
predicates over that set. Lamport's `TwoPhase.tla` represents messages in the same way, and its
comments say why:

> We therefore represent message passing with a variable *msgs* whose value is the set of all messages
> that have been sent. Messages are never removed from *msgs*. An action that, in an implementation,
> would be enabled by the receipt of a certain message is here enabled by the existence of that
> message in *msgs*.

One set covers much of what a network can do:

| On a network | In the soup |
|---|---|
| A message arrives late, or out of order | The action that reads it happens later |
| A message arrives twice | The action happens again |
| A message is lost | The action never happens |

The last row works because the spec only says what may happen. Nothing in it promises that a message
is ever received.

### One difference: the TM still keeps a list

The Quint post goes one step further than this spec. It advises against **bookkeeping**, which is
receiving messages one by one and storing them until there are enough. The action should look at the
soup itself and happen when enough messages are in it.

For the RMs, two-phase commit already works that way. The TM still keeps a list, as in Lamport's
original. It receives the "prepared" messages one at a time and collects the senders in `tmPrepared`:

```scala
{{#include ../../../../specs/TwoPhase.qnt:tmRcvPrepared}}
```

It commits when the list is complete:

```scala
{{#include ../../../../specs/TwoPhase.qnt:tmCommit}}
```

In the full message soup style, `tmRcvPrepared` would go away, and `tmCommit` would ask the soup:

```scala
RM.forall(rm => msgs.contains(PreparedMsg(rm))),   // instead of tmPrepared == RM
```

We tried this change with three RMs. The smaller spec still implements transaction commit:

| | With the list (this spec) | Asking the soup |
|---|---|---|
| Shortest run in which everyone commits | 10 steps | 7 steps |
| Reachable states | 762 | 287 |

The spec keeps the list to stay close to Lamport's original. The three extra steps are the TM learning
about each RM, which is what a real TM would do. With more participants, or with a protocol that
waits for many quorums, leaving them out matters much more: the post reports a scenario that went
from over 500 steps to about 37.

## It implements transaction commit

```scala
{{#include ../../../../specs/TwoPhase.qnt:implements}}
```

`TC` is the [transaction commit](transaction-commit.md) spec, sharing the variable `rmState` with this
one. The property says that every step here is either a step that transaction commit allows, or one
that leaves the states of the RMs alone, such as sending a message. So whatever holds for the states
of the RMs in transaction commit holds here too, including that no RM aborts while another commits.
`just check TwoPhase` verifies it.

Lamport explains what it means for one spec to implement another in Lecture 8, Implementation:
[part 1](https://lamport.azurewebsites.net/video/video8a.html) and [part 2](https://lamport.azurewebsites.net/video/video8b.html).

## Both endings are possible

One run of `just solve TwoPhase` searches for both endings, one after the other: first everyone has
committed, then everyone has aborted. It prints a table for each.

```text
$ just solve TwoPhase
Looking for a shortest run of TwoPhase: everyone has committed ...
✓ TwoPhase can reach this ending in 10 steps: everyone has committed
╭────┬────────────┬───────────────┬─────────────────┬────────────┬─────────────╮
│  # │   action   │    rmState    │      msgs       │ tmPrepared │   tmState   │
├────┼────────────┼───────────────┼─────────────────┼────────────┼─────────────┤
│  0 │ start      │ r1: Working   │ {}              │ {}         │ TMInit      │
│    │            │ r2: Working   │                 │            │             │
│    │            │ r3: Working   │                 │            │             │
│  1 │ r1         │ r1: Prepared  │ PreparedMsg(r1) │ {}         │ TMInit      │
│    │ prepares   │ r2: Working   │                 │            │             │
│    │            │ r3: Working   │                 │            │             │
│  2 │ r2         │ r1: Prepared  │ PreparedMsg(r1) │ {}         │ TMInit      │
│    │ prepares   │ r2: Prepared  │ PreparedMsg(r2) │            │             │
│    │            │ r3: Working   │                 │            │             │
│  3 │ r3         │ r1: Prepared  │ PreparedMsg(r1) │ {}         │ TMInit      │
│    │ prepares   │ r2: Prepared  │ PreparedMsg(r2) │            │             │
│    │            │ r3: Prepared  │ PreparedMsg(r3) │            │             │
│  4 │ TM learns  │ r1: Prepared  │ PreparedMsg(r1) │ r2         │ TMInit      │
│    │ that r2 is │ r2: Prepared  │ PreparedMsg(r2) │            │             │
│    │ prepared   │ r3: Prepared  │ PreparedMsg(r3) │            │             │
│  5 │ TM learns  │ r1: Prepared  │ PreparedMsg(r1) │ r1         │ TMInit      │
│    │ that r1 is │ r2: Prepared  │ PreparedMsg(r2) │ r2         │             │
│    │ prepared   │ r3: Prepared  │ PreparedMsg(r3) │            │             │
│  6 │ TM learns  │ r1: Prepared  │ PreparedMsg(r1) │ r1         │ TMInit      │
│    │ that r3 is │ r2: Prepared  │ PreparedMsg(r2) │ r2         │             │
│    │ prepared   │ r3: Prepared  │ PreparedMsg(r3) │ r3         │             │
│  7 │ TM decides │ r1: Prepared  │ CommitMsg       │ r1         │ TMCommitted │
│    │ to commit  │ r2: Prepared  │ PreparedMsg(r1) │ r2         │             │
│    │            │ r3: Prepared  │ PreparedMsg(r2) │ r3         │             │
│    │            │               │ PreparedMsg(r3) │            │             │
│  8 │ r2 is told │ r1: Prepared  │ CommitMsg       │ r1         │ TMCommitted │
│    │ to commit  │ r2: Committed │ PreparedMsg(r1) │ r2         │             │
│    │            │ r3: Prepared  │ PreparedMsg(r2) │ r3         │             │
│    │            │               │ PreparedMsg(r3) │            │             │
│  9 │ r1 is told │ r1: Committed │ CommitMsg       │ r1         │ TMCommitted │
│    │ to commit  │ r2: Committed │ PreparedMsg(r1) │ r2         │             │
│    │            │ r3: Prepared  │ PreparedMsg(r2) │ r3         │             │
│    │            │               │ PreparedMsg(r3) │            │             │
│ 10 │ r3 is told │ r1: Committed │ CommitMsg       │ r1         │ TMCommitted │
│    │ to commit  │ r2: Committed │ PreparedMsg(r1) │ r2         │             │
│    │            │ r3: Committed │ PreparedMsg(r2) │ r3         │             │
│    │            │               │ PreparedMsg(r3) │            │             │
╰────┴────────────┴───────────────┴─────────────────┴────────────┴─────────────╯
Looking for a shortest run of TwoPhase: everyone has aborted ...
✓ TwoPhase can reach this ending in 3 steps: everyone has aborted
╭───┬─────────────────────┬─────────────┬──────┬────────────┬─────────╮
│ # │       action        │   rmState   │ msgs │ tmPrepared │ tmState │
├───┼─────────────────────┼─────────────┼──────┼────────────┼─────────┤
│ 0 │ start               │ r1: Working │ {}   │ {}         │ TMInit  │
│   │                     │ r2: Working │      │            │         │
│   │                     │ r3: Working │      │            │         │
│ 1 │ r1 chooses to abort │ r1: Aborted │ {}   │ {}         │ TMInit  │
│   │                     │ r2: Working │      │            │         │
│   │                     │ r3: Working │      │            │         │
│ 2 │ r2 chooses to abort │ r1: Aborted │ {}   │ {}         │ TMInit  │
│   │                     │ r2: Aborted │      │            │         │
│   │                     │ r3: Working │      │            │         │
│ 3 │ r3 chooses to abort │ r1: Aborted │ {}   │ {}         │ TMInit  │
│   │                     │ r2: Aborted │      │            │         │
│   │                     │ r3: Aborted │      │            │         │
╰───┴─────────────────────┴─────────────┴──────┴────────────┴─────────╯
```
