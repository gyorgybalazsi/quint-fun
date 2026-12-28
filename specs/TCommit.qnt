// Transaction commit, after Leslie Lamport's TCommit.tla from Lecture 5 of the
// TLA+ Video Course:
// https://github.com/tlaplus/Examples/blob/master/specifications/transaction_commit/TCommit.tla
//
// A transaction is spread over several resource managers (RMs), such as the
// databases that each hold a part of it. Either all of them commit or all of
// them abort.
//
// The spec says WHAT transaction commit achieves, not HOW: an RM sees the state
// of all the others directly. A protocol such as two-phase commit replaces that
// global view with messages.
//
// Wedding.qnt tells the same story with people instead of RMs.
module TCommitSpec {
  // The participating resource managers
  const RM: Set[str]

  //            Working
  //           /       \
  //     Prepared ---> Aborted
  //         |
  //     Committed
  type RMState = Working | Prepared | Committed | Aborted

  // The state of each resource manager
  var rmState: str -> RMState

  // All RMs are prepared or committed
  val canCommit = RM.forall(rm => rmState.get(rm).in(Set(Prepared, Committed)))

  // No RM has committed
  val notCommitted = RM.forall(rm => rmState.get(rm) != Committed)

  // TCInit
  action init = {
    rmState' = RM.mapBy(_ => Working)
  }

  // Prepare(rm)
  action prepare(rm: str): bool = all {
    rmState.get(rm) == Working,
    rmState' = rmState.set(rm, Prepared),
  }

  // ANCHOR: decide
  // First disjunct of Decide(rm)
  action decideCommit(rm: str): bool = all {
    rmState.get(rm) == Prepared,
    canCommit,
    rmState' = rmState.set(rm, Committed),
  }

  // Second disjunct of Decide(rm)
  action decideAbort(rm: str): bool = all {
    rmState.get(rm).in(Set(Working, Prepared)),
    notCommitted,
    rmState' = rmState.set(rm, Aborted),
  }
  // ANCHOR_END: decide

  val allCommitted = RM.forall(rm => rmState.get(rm) == Committed)
  val allAborted = RM.forall(rm => rmState.get(rm) == Aborted)

  // The transaction is over and nothing changes any more. TCommit.tla has no such
  // action, because [][TCNext]_rmState already allows steps that change nothing.
  // Without it Apalache would report the end of every transaction as a deadlock.
  action finished = all {
    allCommitted or allAborted,
    rmState' = rmState,
  }

  // TCNext
  action step = {
    nondet rm = RM.oneOf()
    any {
      prepare(rm),
      decideCommit(rm),
      decideAbort(rm),
      finished,
    }
  }

  // Type invariant (TCTypeOK)
  val typeOK = and {
    rmState.keys() == RM,
    RM.forall(rm => rmState.get(rm).in(Set(Working, Prepared, Committed, Aborted))),
  }

  // Safety invariant: no two RMs have reached conflicting decisions (TCConsistent)
  val consistent = RM.forall(rm1 => RM.forall(rm2 =>
    not(rmState.get(rm1) == Aborted and rmState.get(rm2) == Committed)
  ))

  // "Invariants" we want to violate, to find a run with each outcome
  val notAllCommitted = not(allCommitted)
  val notAllAborted = not(allAborted)
}

// Three resource managers
// ANCHOR: wrapper
module TCommit {
  import TCommitSpec(RM = Set("r1", "r2", "r3")) as Spec

  // What just happened, as a list of words, so that a run shows its steps. It is
  // not part of TCommitSpec, because TwoPhase.qnt, which implements that spec,
  // would then have to describe its steps in the same words.
  var lastAction: List[str]

  action init = all {
    Spec::init,
    lastAction' = ["start"],
  }

  // The same steps as Spec::step, each with its description
  action step = {
    nondet rm = Spec::RM.oneOf()
    any {
      all { Spec::prepare(rm), lastAction' = [rm, "prepares"] },
      all { Spec::decideCommit(rm), lastAction' = [rm, "commits"] },
      all { Spec::decideAbort(rm), lastAction' = [rm, "aborts"] },
      all { Spec::finished, lastAction' = ["the transaction is over"] },
    }
  }
// ANCHOR_END: wrapper

  val typeOK = Spec::typeOK
  val consistent = Spec::consistent
  val notAllCommitted = Spec::notAllCommitted
  val notAllAborted = Spec::notAllAborted
}
