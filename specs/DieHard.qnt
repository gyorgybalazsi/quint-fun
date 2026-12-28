module DieHard {
  var small: int
  var big: int

  // Type invariant
  val typeOK = all {
    small >= 0 and small <= 3,
    big >= 0 and big <= 5,
  }

  // "Invariant" we want to violate to find the solution
  val notSolved = big != 4

  action init = all {
    small' = 0,
    big' = 0,
  }

  action fillSmall = all {
    small' = 3,
    big' = big,
  }

  action fillBig = all {
    big' = 5,
    small' = small,
  }

  action emptySmall = all {
    small' = 0,
    big' = big,
  }

  action emptyBig = all {
    big' = 0,
    small' = small,
  }

  action smallToBig = {
    val poured = small + big
    if (poured <= 5) all {
      small' = 0,
      big' = poured,
    } else all {
      small' = poured - 5,
      big' = 5,
    }
  }

  action bigToSmall = {
    val poured = small + big
    if (poured <= 3) all {
      big' = 0,
      small' = poured,
    } else all {
      big' = poured - 3,
      small' = 3,
    }
  }

  action step = any {
    fillSmall,
    fillBig,
    emptySmall,
    emptyBig,
    smallToBig,
    bigToSmall,
  }
}
