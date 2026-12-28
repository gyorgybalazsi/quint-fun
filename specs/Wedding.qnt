// The wedding example from Leslie Lamport's TLA+ Video Course,
// Lecture 5, "Transaction Commit" (the analogy is Jim Gray's).
//
// A wedding should end with everyone committed or with everyone aborted.
// It must be impossible for the participants to disagree about the outcome.
//
// The spec says WHAT a wedding accomplishes, not HOW. The minister is part of
// the how, so there is no minister here.
//
// Lamport's TCommit spec is the same state machine with other names:
//   participant <-> resource manager (RM),  Unsure <-> "working"
module WeddingSpec {
  // Everyone getting married: two people, or any number in a "really modern wedding"
  const PARTICIPANTS: Set[str]

  //            Unsure
  //           /      \
  //     Prepared ---> Aborted
  //         |
  //     Committed
  type Belief = Unsure | Prepared | Committed | Aborted

  // What each participant believes about the wedding (TCommit: rmState)
  var belief: str -> Belief

  // What just happened, as a list of words, so that a run shows its steps
  var lastAction: List[str]

  // Nobody has backed out, and nobody is still unsure
  val canCommit = PARTICIPANTS.forall(p => belief.get(p).in(Set(Prepared, Committed)))

  // Nobody believes they are married yet
  val notCommitted = PARTICIPANTS.forall(p => belief.get(p) != Committed)

  action init = all {
    belief' = PARTICIPANTS.mapBy(_ => Unsure),
    lastAction' = ["start"],
  }

  // ANCHOR: actions
  // "I'm prepared."
  action prepare(p: str): bool = all {
    belief.get(p) == Unsure,
    belief' = belief.set(p, Prepared),
    lastAction' = [p, "is prepared"],
  }

  // "You're now in a committed relationship."
  action commit(p: str): bool = all {
    belief.get(p) == Prepared,
    canCommit,
    belief' = belief.set(p, Committed),
    lastAction' = [p, "commits"],
  }

  // "No way!", or a valid objection after everyone said they were prepared
  action abort(p: str): bool = all {
    belief.get(p).in(Set(Unsure, Prepared)),
    notCommitted,
    belief' = belief.set(p, Aborted),
    lastAction' = [p, "backs out"],
  }
  // ANCHOR_END: actions

  val allCommitted = PARTICIPANTS.forall(p => belief.get(p) == Committed)
  val allAborted = PARTICIPANTS.forall(p => belief.get(p) == Aborted)

  // The wedding is over and nothing changes any more. Without this step Apalache
  // would report the end of every wedding as a deadlock.
  action over = all {
    allCommitted or allAborted,
    belief' = belief,
    lastAction' = ["the wedding is over"],
  }

  action step = {
    nondet p = PARTICIPANTS.oneOf()
    any {
      prepare(p),
      commit(p),
      abort(p),
      over,
    }
  }

  // Type invariant (TCommit: TCTypeOK)
  val typeOK = and {
    belief.keys() == PARTICIPANTS,
    PARTICIPANTS.forall(p => belief.get(p).in(Set(Unsure, Prepared, Committed, Aborted))),
  }

  // ANCHOR: consistent
  // Safety invariant: no two participants disagree about the outcome (TCommit: TCConsistent)
  val consistent = PARTICIPANTS.forall(p => PARTICIPANTS.forall(q =>
    not(belief.get(p) == Aborted and belief.get(q) == Committed)
  ))
  // ANCHOR_END: consistent

  // "Invariants" we want to violate, to find a wedding with each ending
  val notMarried = not(allCommitted)
  val notCalledOff = not(allAborted)
}

// The old-fashioned wedding: one groom, one bride
module Wedding {
  import WeddingSpec(PARTICIPANTS = Set("Henry", "Anne")).*
}

// Lamport's "really modern wedding"
module ModernWedding {
  import WeddingSpec(PARTICIPANTS = Set(
    "Henry", "Catherine A", "Anne B", "Jane", "Anne C", "Catherine H", "Catherine P"
  )).*
}
