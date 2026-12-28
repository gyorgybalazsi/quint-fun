# How a checker solves a puzzle

A model checker is built to answer one question: does this property hold in every state the system
can reach? If it does not, the checker prints a **counterexample**, the steps that lead to a state
where the property fails.

To solve a puzzle, claim that it cannot be solved. In [Die Hard](../examples/die-hard.md) the claim
is that the big jug never holds 4 gallons:

```scala
{{#include ../../../../specs/DieHard.qnt:goal}}
```

The claim is false, and the counterexample is the solution. Apalache tries runs of 1 step, then of
2 steps, and so on, so the first counterexample it finds is also a shortest one. There may be
several of that length, and it can print a different one each time.

## Goals and endings

In this repository such a claim is called a **goal**. The wedding and the commit specs have goals
too, but they are not puzzles. Their goals show that each outcome is possible: a run in which
everyone commits, and one in which everyone aborts.

This is worth checking. A spec in which nothing can ever happen satisfies every safety property, so
"no two participants disagree" says little until you know that they can also agree.

## Solve and check answer different questions

| | `just solve` | `just check` |
|---|---|---|
| The property is | expected to fail | expected to hold |
| A counterexample is | the answer | a bug in the design or the spec |
| Example | `notSolved` | `typeOK`, `consistent` |

## Showing the actions

Apalache reports the states of a run, but not which action led to each. The specs therefore record
it themselves, in a variable `lastAction` that every action sets. It changes nothing about what can
happen, but two states that differ only in their last action now count as two. That is why
`just check` reports 39 reachable states for Die Hard, where the jugs alone have 16.
