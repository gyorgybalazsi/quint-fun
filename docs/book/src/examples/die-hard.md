# Die Hard

In the film *Die Hard 3*, the heroes must put exactly 4 gallons of water on a scale to stop a bomb.
They have a 3 gallon jug, a 5 gallon jug and a fountain. Lamport uses the puzzle in the video course
to introduce writing and checking a spec.

Spec: [`specs/DieHard.qnt`](https://github.com/gyorgybalazsi/quint-fun/blob/main/specs/DieHard.qnt)

Video: [Lecture 4, Die Hard](https://lamport.azurewebsites.net/video/video4.html)

Run it: `just solve DieHard` and `just check DieHard`, or run `just pick` and choose the action and
`DieHard` from the menus.

## The model

The state is how much water each jug holds: `small` and `big`. The jugs have no markings, so there
are only six things to do:

```scala
{{#include ../../../../specs/DieHard.qnt:step}}
```

Pouring is the only one that needs thought. Either everything fits, or the other jug fills up and
the rest stays behind:

```scala
{{#include ../../../../specs/DieHard.qnt:bigToSmall}}
```

## The actions

At the start both jugs are empty. Every action is possible at any time, although some of them change
nothing, such as emptying a jug that is already empty.

- **Fill the small jug** (`fillSmall`). The small jug now holds 3 gallons, whatever was in it before.
  The big jug stays as it was.
- **Fill the big jug** (`fillBig`). The big jug now holds 5 gallons. The small jug stays as it was.
- **Empty the small jug** (`emptySmall`). The small jug now holds nothing. The big jug stays as it
  was.
- **Empty the big jug** (`emptyBig`). The big jug now holds nothing. The small jug stays as it was.
- **Pour the small jug into the big one** (`smallToBig`). If all the water fits, the big jug holds
  all of it and the small jug is empty. If not, the big jug is full with 5 gallons, and the rest stays
  in the small jug.
- **Pour the big jug into the small one** (`bigToSmall`). If all the water fits, the small jug holds
  all of it and the big jug is empty. If not, the small jug is full with 3 gallons, and the rest stays
  in the big jug.

Only filling and emptying can change the total amount of water. Pouring just moves it.

## The solution

```text
$ just solve DieHard
Solving DieHard for notSolved ...
✓ DieHard solved in 6 steps
╭───┬─────────────────────┬─────┬───────╮
│ # │       action        │ big │ small │
├───┼─────────────────────┼─────┼───────┤
│ 0 │ start               │ 0   │ 0     │
│ 1 │ fill big            │ 5   │ 0     │
│ 2 │ pour big into small │ 2   │ 3     │
│ 3 │ empty small         │ 2   │ 0     │
│ 4 │ pour big into small │ 0   │ 2     │
│ 5 │ fill big            │ 5   │ 2     │
│ 6 │ pour big into small │ 4   │ 3     │
╰───┴─────────────────────┴─────┴───────╯
```

`just check DieHard` confirms `typeOK`, that no jug ever holds less than nothing or more than it can.
