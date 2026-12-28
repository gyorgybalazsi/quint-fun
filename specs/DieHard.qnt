module DieHard {
  var small: int
  var big: int
  // What we just did, so that a solution shows its moves
  var lastAction: str

  // Type invariant
  val typeOK = all {
    small >= 0 and small <= 3,
    big >= 0 and big <= 5,
  }

  // ANCHOR: goal
  // "Invariant" we want to violate to find the solution
  val notSolved = big != 4
  // ANCHOR_END: goal

  action init = all {
    small' = 0,
    big' = 0,
    lastAction' = "start",
  }

  action fillSmall = all {
    small' = 3,
    big' = big,
    lastAction' = "fill small",
  }

  action fillBig = all {
    big' = 5,
    small' = small,
    lastAction' = "fill big",
  }

  action emptySmall = all {
    small' = 0,
    big' = big,
    lastAction' = "empty small",
  }

  action emptyBig = all {
    big' = 0,
    small' = small,
    lastAction' = "empty big",
  }

  action smallToBig = {
    val poured = small + big
    all {
      lastAction' = "pour small into big",
      if (poured <= 5) all {
        small' = 0,
        big' = poured,
      } else all {
        small' = poured - 5,
        big' = 5,
      },
    }
  }

  // ANCHOR: bigToSmall
  action bigToSmall = {
    val poured = small + big
    all {
      lastAction' = "pour big into small",
      if (poured <= 3) all {
        big' = 0,
        small' = poured,
      } else all {
        big' = poured - 3,
        small' = 3,
      },
    }
  }
  // ANCHOR_END: bigToSmall

  // ANCHOR: step
  action step = any {
    fillSmall,
    fillBig,
    emptySmall,
    emptyBig,
    smallToBig,
    bigToSmall,
  }
  // ANCHOR_END: step
}
