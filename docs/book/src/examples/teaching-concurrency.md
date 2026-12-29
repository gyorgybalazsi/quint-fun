# An inductive invariant

In [Teaching Concurrency](https://lamport.azurewebsites.net/pubs/teaching-concurrency.pdf), Leslie
Lamport argues that a system does the correct thing only because it maintains a correct state. His
example has N processes, numbered from 0 to N − 1. Process `i` executes

```text
x[i] := 1;
y[i] := x[(i-1) mod N]
```

and stops. Every `x[i]` is 0 at the start. Once every process has stopped, `y[i]` is 1 for at least
one `i`. Lamport then asks which inductive invariant makes this true, and leaves the question open.
This chapter answers it.

Spec: [`specs/TeachingConcurrency.qnt`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/TeachingConcurrency.qnt)

Method: [How to Write Inductive Invariants](https://quint.sh/posts/how_to_write_inductive_invariants),
by Josef Widder and Gabriela Moreira

Run it: `just induct TeachingConcurrency`, `just check TeachingConcurrency` and
`just solve TeachingConcurrency`, or run `just pick` and choose the action and `TeachingConcurrency`
from the menus.

## The model

`x` and `y` are the two shared arrays, and `pc` says which statement each process executes next:
`SetX`, `SetY`, or none because it is `Done`. Each statement is one action:

```scala
{{#include ../../../../specs/TeachingConcurrency.qnt:actions}}
```

`left(i)` is the process that Lamport writes as `(i-1) mod N`. The paper does not say what `y` holds
at the start. The spec starts it at 0.

## The actions

At the start every process is about to execute its first statement, and all of `x` and `y` is 0.

- **Set x** (`setX`). A process that is at its first statement sets its own `x` to 1 and moves on to
  its second statement.
- **Set y** (`setY`). A process that is at its second statement copies the current `x` of its left
  neighbour, which is 0 or 1, into its own `y`, and is done.
- **Every process has stopped** (`finished`). Once all the processes are done, nothing changes any
  more. This step is there only so that the checker does not take the end of the run for a deadlock.

The processes can take their steps in any order. A process that runs before its left neighbour has
started reads a 0, so not every `y[i]` has to end up as 1.

## What inductive means

An invariant is true in every state that the system can reach. An **inductive** invariant also
explains why. In [Using TLC to Check Inductive
Invariance](https://lamport.azurewebsites.net/tla/inductive-invariant.pdf), Lamport gives three
conditions for using a formula `Inv` to prove that a property `I` is an invariant:

1. `Inv` is true at the start.
2. A step from *any* state in which `Inv` is true leads to a state in which `Inv` is true.
3. `I` is true in every state in which `Inv` is true.

The first two make `Inv` inductive, and the third carries the result over to `I`. `just induct` checks
all three. Here `Inv` is the formula we are looking for, and `I` is Lamport's property,
`someoneReadsOne`.

"Any state" includes states that the system never reaches. The checker knows nothing about the past
of a state, only what the invariant says about it.

## Why look for one

If a checker can test the property directly, why look for a stronger formula first? Because it removes
the limit on how far the checker can look:

| Way of checking | What it looks at | Its limit |
|---|---|---|
| Bounded checking with Apalache | Every run up to a number of steps | Says nothing about longer runs |
| Exploring with TLC, as in `just check` | Every reachable state | No step limit, but the states must be finite and few enough to visit |
| An inductive invariant, as in `just induct` | One step from any state that satisfies the invariant | You have to find the invariant |

One step is enough because the steps chain together. The invariant is true at the start, so it is true
after one step, so it is true after two, and so on, however long the run is.

This example is too small to need that: every run is over after six steps, and there are only 86
reachable states. It matters for systems that run for a long time or forever, or that have too many
states to visit. What remains fixed is the size of the model. The result holds for the number of
processes that was checked, not for every number.

The other benefit is the one Lamport cares about: the invariant tells you why the system works.

## The first guess

The Quint post suggests starting from the types of the variables and the property we want:

```scala
{{#include ../../../../specs/TeachingConcurrency.qnt:guess}}
```

The guess is true in every reachable state, but it is not inductive:

```text
$ just induct TeachingConcurrency --candidate firstGuess
Checking whether firstGuess of TeachingConcurrency is inductive ...
firstGuess holds in state 0, but not after this step:
╭───┬───────┬───────┬───────┬──────┬──────┬──────┬──────┬──────┬──────╮
│ # │ pc[0] │ pc[1] │ pc[2] │ x[0] │ x[1] │ x[2] │ y[0] │ y[1] │ y[2] │
├───┼───────┼───────┼───────┼──────┼──────┼──────┼──────┼──────┼──────┤
│ 0 │ SetY  │ Done  │ Done  │ 0    │ 0    │ 0    │ 0    │ 0    │ 0    │
│ 1 │ Done  │ Done  │ Done  │ 0    │ 0    │ 0    │ 0    │ 0    │ 0    │
╰───┴───────┴───────┴───────┴──────┴──────┴──────┴──────┴──────┴──────╯
TeachingConcurrency: firstGuess is not an inductive invariant that implies someoneReadsOne
```

Process 0 is the last one to finish, and it reads a 0 from process 2. But look at state 0: every
process has executed its first statement, and yet every `x` is 0. That cannot happen. We know it, and
the guess does not say it.

## The answer

So we say it. A process that is past its first statement has set its `x` to 1:

```scala
{{#include ../../../../specs/TeachingConcurrency.qnt:invariant}}
```

Now the checker is satisfied:

```text
$ just induct TeachingConcurrency
Checking whether indInv of TeachingConcurrency is inductive ...
✓ TeachingConcurrency: indInv is inductive and implies someoneReadsOne
```

This is why it holds:

- **At the start** every process is at its first statement, so `xIsSet` asks for nothing. Not all
  processes are done, so neither does `someoneReadsOne`.
- **When a process sets its x** to 1, it makes `xIsSet` true for itself. It is not done yet, so
  `someoneReadsOne` still asks for nothing.
- **When a process sets its y**, no `x` changes, so `xIsSet` stays true. If another process is not
  done, `someoneReadsOne` asks for nothing. If this was the last one, its left neighbour is past its
  first statement, so by `xIsSet` it reads a 1.

"The last process to write `y` reads a 1" is a true story about the past, but a process does not know
that it is the last. What makes it read a 1 is in the current state: the `x` of its left neighbour is
already 1.

## Which processes this covers

Both `just check` and `just induct` need a fixed number of processes, which is three here. The
argument above does not depend on the number, and works for any N.

Lamport's note on [checking inductive invariance](https://lamport.azurewebsites.net/tla/inductive-invariant.pdf)
is about doing the same with TLC, which has to list every state that fits the types before it can
take a step. For larger models he samples those states at random, which can find mistakes but not
rule them out. This example does not need that. Three processes have only 1,728 such states, and
`just induct` uses Apalache, which hands the question to a constraint solver instead of listing the
states.

To try another number, change `N = 3` in the module `TeachingConcurrency3`, at the end of the spec.
That module leaves out the descriptions of the steps that `TeachingConcurrency` adds, because the
invariant would have to say something about them too.

## A run to the end

```text
$ just solve TeachingConcurrency
Looking for a shortest run of TeachingConcurrency: every process has stopped ...
✓ TeachingConcurrency can reach this ending in 6 steps: every process has stopped
╭───┬──────────────────┬───────┬───────┬───────┬──────┬──────┬──────┬──────┬──────┬──────╮
│ # │      action      │ pc[0] │ pc[1] │ pc[2] │ x[0] │ x[1] │ x[2] │ y[0] │ y[1] │ y[2] │
├───┼──────────────────┼───────┼───────┼───────┼──────┼──────┼──────┼──────┼──────┼──────┤
│ 0 │ start            │ SetX  │ SetX  │ SetX  │ 0    │ 0    │ 0    │ 0    │ 0    │ 0    │
│ 1 │ process 2 sets x │ SetX  │ SetX  │ SetY  │ 0    │ 0    │ 1    │ 0    │ 0    │ 0    │
│ 2 │ process 0 sets x │ SetY  │ SetX  │ SetY  │ 1    │ 0    │ 1    │ 0    │ 0    │ 0    │
│ 3 │ process 1 sets x │ SetY  │ SetY  │ SetY  │ 1    │ 1    │ 1    │ 0    │ 0    │ 0    │
│ 4 │ process 1 sets y │ SetY  │ Done  │ SetY  │ 1    │ 1    │ 1    │ 0    │ 1    │ 0    │
│ 5 │ process 0 sets y │ Done  │ Done  │ SetY  │ 1    │ 1    │ 1    │ 1    │ 1    │ 0    │
│ 6 │ process 2 sets y │ Done  │ Done  │ Done  │ 1    │ 1    │ 1    │ 1    │ 1    │ 1    │
╰───┴──────────────────┴───────┴───────┴───────┴──────┴──────┴──────┴──────┴──────┴──────╯
```

Every run takes six steps, two for each process. In this one every process happens to read a 1.
