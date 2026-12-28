module RiverCrossing {
  type Item = str
  type Bank = str

  pure val ALL_ITEMS: Set[Item] = Set("farmer", "wolf", "goat", "cabbage")

  // Track the set of items currently on the "left" and "right" banks
  var banks: Bank -> Set[Item]

  // What we just did, so that a solution shows its moves. Quint cannot join
  // strings, so this is a list of words.
  var lastAction: List[str]

  // ANCHOR: isSafe
  // Helper: check if a riverbank has an unguarded predator/prey pair
  pure def isSafe(bankItems: Set[Item]): bool = {
    if (bankItems.contains("farmer")) {
      true
    } else {
      not(bankItems.contains("wolf") and bankItems.contains("goat")) and
      not(bankItems.contains("goat") and bankItems.contains("cabbage"))
    }
  }
  // ANCHOR_END: isSafe

  // Safety invariant: both banks must always remain safe
  val alwaysSafe = isSafe(banks.get("left")) and isSafe(banks.get("right"))

  // "Unsolved" invariant: violated when everyone reaches the right bank
  val notSolved = banks.get("right") != ALL_ITEMS

  action init = all {
    banks' = Map("left" -> ALL_ITEMS, "right" -> Set()),
    lastAction' = ["start"],
  }

  // ANCHOR: crossRiver
  // Helper action to move the farmer (and optionally one passenger) src -> dst
  action crossRiver(src: Bank, dst: Bank): bool = {
    val currentBank = banks.get(src)
    // Farmer must be on the departure bank, and the move must leave the bank safe
    all {
      currentBank.contains("farmer"),
      nondet passenger = currentBank.oneOf() // Note: if passenger == "farmer", farmer crosses alone
      val travelers = Set("farmer", passenger)
      val nextFrom = currentBank.exclude(travelers)
      val nextTo = banks.get(dst).union(travelers)
      all {
        isSafe(nextFrom),
        banks' = banks.set(src, nextFrom).set(dst, nextTo),
        lastAction' =
          if (passenger == "farmer") ["farmer crosses alone to the", dst]
          else ["farmer takes", passenger, "to the", dst],
      }
    }
  }
  // ANCHOR_END: crossRiver

  action step = any {
    crossRiver("left", "right"),
    crossRiver("right", "left"),
  }
}
