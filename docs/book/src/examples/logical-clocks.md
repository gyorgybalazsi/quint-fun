# Logical clocks

In a distributed system it is sometimes impossible to say which of two events occurred first. In
[Time, Clocks, and the Ordering of Events in a Distributed
System](https://lamport.azurewebsites.net/pubs/time-clocks.pdf) (1978), Leslie Lamport says what
"happened before" can mean without a common clock, and gives a simple algorithm that numbers the
events consistently with it. This chapter specifies the algorithm and finds the inductive invariant
that explains why it works.

Spec: [`specs/LogicalClocks.qnt`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/LogicalClocks.qnt)

Method: [How to Write Inductive Invariants](https://quint.sh/posts/how_to_write_inductive_invariants),
by Josef Widder and Gabriela Moreira

Run it: `just induct LogicalClocks`, `just check LogicalClocks` and `just solve LogicalClocks`, or
run `just pick` and choose the action and `LogicalClocks` from the menus.

If inductive invariants are new to you, read [An inductive invariant](teaching-concurrency.md) first.

## Happened before

An event `a` **happened before** an event `b` in three cases:

1. Both are events of the same process, and `a` comes first.
2. `a` is the sending of a message, and `b` is the receipt of that message.
3. `a` happened before some event that happened before `b`.

Two different events are **concurrent** if neither happened before the other. In other words, `a`
happened before `b` if `a` could have caused `b`.

A **logical clock** is a counter that each process keeps. The value it shows during an event is the
timestamp of the event, C(a). It says nothing about the time of day. What it must satisfy is the
**Clock Condition**: if `a` happened before `b`, then C(a) < C(b).

## The model

There are three processes, P, Q and R, as in the figures of the paper. An event is named by its
process and its position there, so `(P, 2)` is the second event of P.

```scala
{{#include ../../../../specs/LogicalClocks.qnt:vars}}
```

The messages are a [message soup](two-phase-commit.md#the-messages-are-a-message-soup), as in
two-phase commit. A message is named by the event that sends it, and the timestamp that it carries is
the timestamp of that event.

The last two variables are what the [omniscient observer](../guide/global-state.md) sees. A process
does not know them, and only the timestamp on a message that it receives matters to it.

The algorithm runs forever. The spec stops each process after two events, because `just check` needs
a finite number of states.

## The actions

At the start every clock is 0, no event has occurred and no message has been sent. A process has
three kinds of events:

- **Do something** (`internal`). The process moves its clock forward by 1.
- **Send a message** (`send`). The process moves its clock forward by 1 and sends a message to one of
  the other processes, with the new value of its clock as the timestamp.
- **Receive a message** (`receive`). The process compares its clock with the timestamp of the
  message, takes the larger one, and sets its clock to 1 more than that. The message stays in the
  soup, so it can arrive again.

```scala
{{#include ../../../../specs/LogicalClocks.qnt:actions}}
```

IR1 and IR2 are the implementation rules of the paper. The paper only asks the receiver to set its
clock later than the timestamp and not to turn it back. The spec picks the smallest value that does.

Whatever the event is, it is recorded in the same way (`occur`). It gets its timestamp, and the
observer adds to `before` everything that happened before it: the previous event of the same process,
the sending of the message if it is a receipt, and whatever happened before those two.

```scala
{{#include ../../../../specs/LogicalClocks.qnt:occur}}
```

There is one more action. Once every process has had all its events, **nothing changes any more**
(`finished`), so that the checker does not take the end of the run for a deadlock.

## The first guess

As the Quint post suggests, start from the types and the property we want:

```scala
{{#include ../../../../specs/LogicalClocks.qnt:types}}

{{#include ../../../../specs/LogicalClocks.qnt:clockCondition}}
```

`Nat` is every natural number. TLC could not list all the states that fit these types, but Apalache
does not need to, so the result does not depend on how far the clocks have advanced.

The guess is true in every reachable state, but it is not inductive:

```text
$ just induct LogicalClocks --candidate firstGuess
Checking whether firstGuess of LogicalClocks is inductive ...
firstGuess holds in state 0, but not after this step:
╭───┬──────────────────┬───────┬───────┬──────┬───────────╮
│ # │      before      │ clock │ count │ msgs │   time    │
├───┼──────────────────┼───────┼───────┼──────┼───────────┤
│ 0 │ ((R, 1), (P, 1)) │ P: 0  │ P: 0  │ {}   │ (P, 1): 3 │
│   │                  │ Q: 0  │ Q: 2  │      │ (P, 2): 4 │
│   │                  │ R: 0  │ R: 1  │      │ (Q, 1): 5 │
│   │                  │       │       │      │ (Q, 2): 6 │
│   │                  │       │       │      │ (R, 1): 1 │
│   │                  │       │       │      │ (R, 2): 2 │
│ 1 │ ((R, 1), (P, 1)) │ P: 1  │ P: 1  │ {}   │ (P, 1): 1 │
│   │                  │ Q: 0  │ Q: 2  │      │ (P, 2): 4 │
│   │                  │ R: 0  │ R: 1  │      │ (Q, 1): 5 │
│   │                  │       │       │      │ (Q, 2): 6 │
│   │                  │       │       │      │ (R, 1): 1 │
│   │                  │       │       │      │ (R, 2): 2 │
╰───┴──────────────────┴───────┴───────┴──────┴───────────╯
```

In state 0, P has had no events (its `count` is 0), and yet `before` already says that `(R, 1)`
happened before `(P, 1)`. When `(P, 1)` does occur, it gets a new timestamp, and the old claim about it
breaks. So we add that nobody knows about an event that has not occurred. This is `onlyPastEvents`
below.

## The second guess

```text
$ just induct LogicalClocks --candidate secondGuess
Checking whether secondGuess of LogicalClocks is inductive ...
secondGuess holds in state 0, but not after this step:
╭───┬──────────────────┬───────┬───────┬──────┬───────────╮
│ # │      before      │ clock │ count │ msgs │   time    │
├───┼──────────────────┼───────┼───────┼──────┼───────────┤
│ 0 │ {}               │ P: 0  │ P: 1  │ {}   │ (P, 1): 1 │
│   │                  │ Q: 0  │ Q: 0  │      │ (P, 2): 2 │
│   │                  │ R: 0  │ R: 0  │      │ (Q, 1): 0 │
│   │                  │       │       │      │ (Q, 2): 2 │
│   │                  │       │       │      │ (R, 1): 0 │
│   │                  │       │       │      │ (R, 2): 3 │
│ 1 │ ((P, 1), (P, 2)) │ P: 1  │ P: 2  │ {}   │ (P, 1): 1 │
│   │                  │ Q: 0  │ Q: 0  │      │ (P, 2): 1 │
│   │                  │ R: 0  │ R: 0  │      │ (Q, 1): 0 │
│   │                  │       │       │      │ (Q, 2): 2 │
│   │                  │       │       │      │ (R, 1): 0 │
│   │                  │       │       │      │ (R, 2): 3 │
╰───┴──────────────────┴───────┴───────┴──────┴───────────╯
```

In state 0, P has had an event with timestamp 1, but its clock shows 0. A clock never runs behind the
events of its own process. We know that, and now we say it, as `clockIsLatest`.

## The invariant behind the Clock Condition

```scala
{{#include ../../../../specs/LogicalClocks.qnt:clockInv}}
```

This one is inductive. Here is why the Clock Condition survives each step, in which a process `p` has
a new event `e`:

- **The old pairs** in `before` are about events that have already occurred (`onlyPastEvents`). Their
  timestamps do not change, so nothing changes for them.
- **The previous event of p** has a timestamp that is not later than the clock of `p`
  (`clockIsLatest`), and `e` gets a later one.
- **The sending of the message**, if `e` is a receipt, has the timestamp that the message carries.
  The receiver sets its clock later than that.
- **Whatever happened before those two** has an even earlier timestamp, by the Clock Condition itself.

And `clockIsLatest` survives because `e` gets exactly what the clock of `p` shows, and a clock never
goes back.

The two middle cases are the conditions C1 and C2 of the paper, and the last one is why they are
enough.

## The invariant behind the total order

Timestamps can be equal, so they do not order all the events yet. The paper breaks ties with an
arbitrary order of the processes, here P, Q, R:

```scala
{{#include ../../../../specs/LogicalClocks.qnt:totalOrder}}
```

It also says that "happened before" is a partial order in which no event happens before itself:

```scala
{{#include ../../../../specs/LogicalClocks.qnt:partialOrder}}
```

`clockInv` is inductive, but it is too weak to imply these. The checker finds a state that satisfies
it and is still impossible:

```text
$ just induct LogicalClocks --candidate clockInv
Checking whether clockInv of LogicalClocks is inductive ...
clockInv holds in this state, but clockCondition, partialOrder, totallyOrdered does not:
╭───┬──────────────────┬───────┬───────┬──────┬───────────╮
│ # │      before      │ clock │ count │ msgs │   time    │
├───┼──────────────────┼───────┼───────┼──────┼───────────┤
│ 0 │ ((Q, 2), (R, 1)) │ P: 4  │ P: 2  │ {}   │ (P, 1): 2 │
│   │ ((R, 1), (P, 2)) │ Q: 3  │ Q: 2  │      │ (P, 2): 4 │
│   │                  │ R: 2  │ R: 1  │      │ (Q, 1): 3 │
│   │                  │       │       │      │ (Q, 2): 1 │
│   │                  │       │       │      │ (R, 1): 2 │
│   │                  │       │       │      │ (R, 2): 0 │
╰───┴──────────────────┴───────┴───────┴──────┴───────────╯
```

The message means that they do not all hold. Here it is `partialOrder` that fails, and two things are
wrong:

- `(Q, 2)` happened before `(R, 1)`, which happened before `(P, 2)`, but `before` does not have the pair
  of `(Q, 2)` and `(P, 2)`.
- Q has had two events, but `before` does not say that one happened before the other. The timestamp
  of the second one is even earlier. Nothing excludes that the two are equal either, and
  then the rank of the process does not break the tie.

The first is `partialOrder` itself, which turns out to need no further help. The second is new, and we
call it `processOrder`:

```scala
{{#include ../../../../specs/LogicalClocks.qnt:indInv}}
```

```text
$ just induct LogicalClocks
Checking whether indInv of LogicalClocks is inductive ...
✓ LogicalClocks: indInv is inductive and implies clockCondition, partialOrder, totallyOrdered
```

- **processOrder** holds because a new event comes right after the previous event of its process, and
  `before` gets that one with everything that happened before it.
- **partialOrder** holds because whatever happened before an event in the past of `e` is in the past of
  `e` too. No event happens before itself, because by the Clock Condition its timestamp would have to
  be earlier than itself.
- **totallyOrdered** then follows. Two events of the same process are in `before` in one direction, so
  their timestamps differ. Two events of different processes differ in rank even if their timestamps
  are equal.

## What this covers

The checker looks at three processes with two events each. The same check also passed for two
processes with three events, four with two, and three with three. The argument above does not depend
on either number. It is an argument, though, not a proof that a machine has checked.

As a test of the invariant, we also broke the algorithm in three ways: a receiver that ignores the
timestamp, a receiver that sets its clock equal to the later of the two instead of past it, and a sender
that does not move its clock. `indInv` stops being inductive in each case.

## An earlier timestamp does not mean "happened before"

The Clock Condition works in one direction only. `just solve LogicalClocks` finds two runs. In the
first, the receipt of a message makes a clock jump. The second shows that the converse of the Clock
Condition fails:

```text
$ just solve LogicalClocks
Looking for a shortest run of LogicalClocks: a message has made a clock jump ...
✓ LogicalClocks can reach this ending in 2 steps: a message has made a clock jump
╭───┬────────────┬────────────────┬───────┬───────┬────────────────┬───────────╮
│ # │   action   │     before     │ clock │ count │      msgs      │   time    │
├───┼────────────┼────────────────┼───────┼───────┼────────────────┼───────────┤
│ 0 │ start      │ {}             │ P: 0  │ P: 0  │ {}             │ (P, 1): 0 │
│   │            │                │ Q: 0  │ Q: 0  │                │ (P, 2): 0 │
│   │            │                │ R: 0  │ R: 0  │                │ (Q, 1): 0 │
│   │            │                │       │       │                │ (Q, 2): 0 │
│   │            │                │       │       │                │ (R, 1): 0 │
│   │            │                │       │       │                │ (R, 2): 0 │
│ 1 │ Q sends to │ {}             │ P: 0  │ P: 0  │ {sent: (Q, 1), │ (P, 1): 0 │
│   │ R          │                │ Q: 1  │ Q: 1  │  to: R}        │ (P, 2): 0 │
│   │            │                │ R: 0  │ R: 0  │                │ (Q, 1): 1 │
│   │            │                │       │       │                │ (Q, 2): 0 │
│   │            │                │       │       │                │ (R, 1): 0 │
│   │            │                │       │       │                │ (R, 2): 0 │
│ 2 │ R receives │ ((Q, 1), (R,   │ P: 0  │ P: 0  │ {sent: (Q, 1), │ (P, 1): 0 │
│   │ from Q     │ 1))            │ Q: 1  │ Q: 1  │  to: R}        │ (P, 2): 0 │
│   │            │                │ R: 2  │ R: 1  │                │ (Q, 1): 1 │
│   │            │                │       │       │                │ (Q, 2): 0 │
│   │            │                │       │       │                │ (R, 1): 2 │
│   │            │                │       │       │                │ (R, 2): 0 │
╰───┴────────────┴────────────────┴───────┴───────┴────────────────┴───────────╯
Looking for a shortest run of LogicalClocks: an event has an earlier timestamp than one that it did not happen before ...
✓ LogicalClocks can reach this ending in 3 steps: an event has an earlier timestamp than one that it did not happen before
╭───┬──────────────────┬──────────────────┬───────┬───────┬──────┬───────────╮
│ # │      action      │      before      │ clock │ count │ msgs │   time    │
├───┼──────────────────┼──────────────────┼───────┼───────┼──────┼───────────┤
│ 0 │ start            │ {}               │ P: 0  │ P: 0  │ {}   │ (P, 1): 0 │
│   │                  │                  │ Q: 0  │ Q: 0  │      │ (P, 2): 0 │
│   │                  │                  │ R: 0  │ R: 0  │      │ (Q, 1): 0 │
│   │                  │                  │       │       │      │ (Q, 2): 0 │
│   │                  │                  │       │       │      │ (R, 1): 0 │
│   │                  │                  │       │       │      │ (R, 2): 0 │
│ 1 │ Q does something │ {}               │ P: 0  │ P: 0  │ {}   │ (P, 1): 0 │
│   │                  │                  │ Q: 1  │ Q: 1  │      │ (P, 2): 0 │
│   │                  │                  │ R: 0  │ R: 0  │      │ (Q, 1): 1 │
│   │                  │                  │       │       │      │ (Q, 2): 0 │
│   │                  │                  │       │       │      │ (R, 1): 0 │
│   │                  │                  │       │       │      │ (R, 2): 0 │
│ 2 │ P does something │ {}               │ P: 1  │ P: 1  │ {}   │ (P, 1): 1 │
│   │                  │                  │ Q: 1  │ Q: 1  │      │ (P, 2): 0 │
│   │                  │                  │ R: 0  │ R: 0  │      │ (Q, 1): 1 │
│   │                  │                  │       │       │      │ (Q, 2): 0 │
│   │                  │                  │       │       │      │ (R, 1): 0 │
│   │                  │                  │       │       │      │ (R, 2): 0 │
│ 3 │ Q does something │ ((Q, 1), (Q, 2)) │ P: 1  │ P: 1  │ {}   │ (P, 1): 1 │
│   │                  │                  │ Q: 2  │ Q: 2  │      │ (P, 2): 0 │
│   │                  │                  │ R: 0  │ R: 0  │      │ (Q, 1): 1 │
│   │                  │                  │       │       │      │ (Q, 2): 2 │
│   │                  │                  │       │       │      │ (R, 1): 0 │
│   │                  │                  │       │       │      │ (R, 2): 0 │
╰───┴──────────────────┴──────────────────┴───────┴───────┴──────┴───────────╯
```

In the second run P and Q never communicate, so their events are concurrent. Still, `(P, 1)` has
timestamp 1 and `(Q, 2)` has timestamp 2. The paper explains why this cannot be avoided: `(P, 1)` is
concurrent with both events of Q, and it cannot have the same timestamp as both, because theirs must
differ.

So from C(a) < C(b) you may conclude only that `b` did not happen before `a`.
