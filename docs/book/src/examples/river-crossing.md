# River crossing

A farmer must ferry a wolf, a goat and a cabbage across a river. The boat carries the farmer and at
most one of them. Left without the farmer, the wolf eats the goat, and the goat eats the cabbage.

This one is not from the video course.

Spec: [`specs/RiverCrossing.qnt`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/RiverCrossing.qnt)

Run it: `just solve RiverCrossing` and `just check RiverCrossing`, or run `just pick` and choose the action and
`RiverCrossing` from the menus.

## The model

The state is one map, `banks`, from each bank to the set of those who are on it. A bank is safe if
the farmer is there, or if nobody on it eats anybody else:

```scala
{{#include ../../../../specs/RiverCrossing.qnt:isSafe}}
```

A crossing takes the farmer and one passenger. Picking the farmer as the passenger means crossing
alone. The move is allowed only if it leaves a safe bank behind:

```scala
{{#include ../../../../specs/RiverCrossing.qnt:crossRiver}}
```

## The actions

At the start everyone is on the left bank. There is one action, crossing the river (`crossRiver`),
and it works in both directions. It can happen in two ways:

- **The farmer takes a passenger.** The passenger must be on the same bank as the farmer. Both of them
  leave that bank and are now on the other one.
- **The farmer crosses alone.** Only the farmer changes banks.

Either way, the crossing can happen only if nobody gets eaten on the bank that the farmer leaves: the
wolf and the goat must not stay there together, nor the goat and the cabbage. The bank where the
farmer arrives needs no such condition, because the farmer is there to watch. Everyone who is not in
the boat stays where they are.

## The solution

```text
$ just solve RiverCrossing
Solving RiverCrossing for notSolved ...
✓ RiverCrossing solved in 7 steps
╭───┬───────────────────────────────────┬──────────────────────────────────────╮
│ # │              action               │                banks                 │
├───┼───────────────────────────────────┼──────────────────────────────────────┤
│ 0 │ start                             │ left: {cabbage, farmer, goat, wolf}  │
│   │                                   │ right: {}                            │
│ 1 │ farmer takes goat to the right    │ left: {cabbage, wolf}                │
│   │                                   │ right: {farmer, goat}                │
│ 2 │ farmer crosses alone to the left  │ left: {cabbage, farmer, wolf}        │
│   │                                   │ right: {goat}                        │
│ 3 │ farmer takes cabbage to the right │ left: {wolf}                         │
│   │                                   │ right: {cabbage, farmer, goat}       │
│ 4 │ farmer takes goat to the left     │ left: {farmer, goat, wolf}           │
│   │                                   │ right: {cabbage}                     │
│ 5 │ farmer takes wolf to the right    │ left: {goat}                         │
│   │                                   │ right: {cabbage, farmer, wolf}       │
│ 6 │ farmer crosses alone to the left  │ left: {farmer, goat}                 │
│   │                                   │ right: {cabbage, wolf}               │
│ 7 │ farmer takes goat to the right    │ left: {}                             │
│   │                                   │ right: {cabbage, farmer, goat, wolf} │
╰───┴───────────────────────────────────┴──────────────────────────────────────╯
```

The wolf and the cabbage play the same part, since each must be kept away from the goat only. They
can swap places in the solution, so you may see the other one.

`just check RiverCrossing` confirms `alwaysSafe`, that nobody is ever eaten. That follows from the
condition in `crossRiver`, and the check shows that the condition is enough.
