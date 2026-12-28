// Two-phase commit, after Leslie Lamport's TwoPhase.tla from Lecture 6 of the
// TLA+ Video Course:
// https://github.com/tlaplus/Examples/blob/master/specifications/transaction_commit/TwoPhase.tla
//
// TCommit.qnt says WHAT transaction commit achieves. This spec says HOW: no
// resource manager (RM) can see the others, so a transaction manager (TM)
// coordinates them with messages.
//
//   Phase 1: every RM that is ready to commit tells the TM that it is prepared.
//   Phase 2: once all RMs are prepared, the TM tells them to commit. Until then
//            it can give up at any time, and tell them to abort.
//
// Like the original, the spec leaves out two messages: the TM's request to
// prepare (RMs prepare spontaneously), and an RM's notice that it has aborted
// (the TM aborts spontaneously). It describes only what may happen, not what
// must happen, so the TM may also stop for good and leave prepared RMs waiting.
module TwoPhaseSpec {
  // The participating resource managers
  const RM: Set[str]

  // TC == INSTANCE TCommit. The two specs share the variable TC::rmState, the
  // state of each resource manager.
  import TCommitSpec(RM = RM) as TC from "./TCommit"

  type TMState = TMInit | TMCommitted | TMAborted

  type Message =
    | PreparedMsg(str) // from the named RM to the TM
    | CommitMsg        // from the TM to all RMs
    | AbortMsg         // from the TM to all RMs

  // The state of the transaction manager
  var tmState: TMState

  // The RMs from which the TM has received a PreparedMsg
  var tmPrepared: Set[str]

  // ANCHOR: msgs
  // All messages ever sent. They are never removed, so a message can be received
  // late or more than once. A lost message is one that nobody ever receives.
  var msgs: Set[Message]
  // ANCHOR_END: msgs

  // What just happened, as a list of words, so that a run shows its steps
  var lastAction: List[str]

  // TPInit
  action init = all {
    TC::rmState' = RM.mapBy(_ => TC::Working),
    tmState' = TMInit,
    tmPrepared' = Set(),
    msgs' = Set(),
    lastAction' = ["start"],
  }

  // ANCHOR: tmRcvPrepared
  // The TM learns that an RM is prepared: TMRcvPrepared(rm)
  action tmRcvPrepared(rm: str): bool = all {
    tmState == TMInit,
    msgs.contains(PreparedMsg(rm)),
    tmPrepared' = tmPrepared.union(Set(rm)),
    TC::rmState' = TC::rmState,
    tmState' = tmState,
    msgs' = msgs,
    lastAction' = ["TM learns that", rm, "is prepared"],
  }
  // ANCHOR_END: tmRcvPrepared

  // ANCHOR: tmCommit
  // The TM commits the transaction, once every RM is prepared: TMCommit
  action tmCommit = all {
    tmState == TMInit,
    tmPrepared == RM,
    tmState' = TMCommitted,
    msgs' = msgs.union(Set(CommitMsg)),
    TC::rmState' = TC::rmState,
    tmPrepared' = tmPrepared,
    lastAction' = ["TM decides to commit"],
  }
  // ANCHOR_END: tmCommit

  // The TM spontaneously aborts the transaction: TMAbort
  action tmAbort = all {
    tmState == TMInit,
    tmState' = TMAborted,
    msgs' = msgs.union(Set(AbortMsg)),
    TC::rmState' = TC::rmState,
    tmPrepared' = tmPrepared,
    lastAction' = ["TM decides to abort"],
  }

  // An RM prepares, and tells the TM: RMPrepare(rm)
  action rmPrepare(rm: str): bool = all {
    TC::rmState.get(rm) == TC::Working,
    TC::rmState' = TC::rmState.set(rm, TC::Prepared),
    msgs' = msgs.union(Set(PreparedMsg(rm))),
    tmState' = tmState,
    tmPrepared' = tmPrepared,
    lastAction' = [rm, "prepares"],
  }

  // An RM that is not prepared yet spontaneously aborts: RMChooseToAbort(rm)
  action rmChooseToAbort(rm: str): bool = all {
    TC::rmState.get(rm) == TC::Working,
    TC::rmState' = TC::rmState.set(rm, TC::Aborted),
    tmState' = tmState,
    tmPrepared' = tmPrepared,
    msgs' = msgs,
    lastAction' = [rm, "chooses to abort"],
  }

  // ANCHOR: rmRcvCommitMsg
  // The TM tells an RM to commit: RMRcvCommitMsg(rm)
  action rmRcvCommitMsg(rm: str): bool = all {
    msgs.contains(CommitMsg),
    TC::rmState' = TC::rmState.set(rm, TC::Committed),
    tmState' = tmState,
    tmPrepared' = tmPrepared,
    msgs' = msgs,
    lastAction' = [rm, "is told to commit"],
  }
  // ANCHOR_END: rmRcvCommitMsg

  // The TM tells an RM to abort: RMRcvAbortMsg(rm)
  action rmRcvAbortMsg(rm: str): bool = all {
    msgs.contains(AbortMsg),
    TC::rmState' = TC::rmState.set(rm, TC::Aborted),
    tmState' = tmState,
    tmPrepared' = tmPrepared,
    msgs' = msgs,
    lastAction' = [rm, "is told to abort"],
  }

  // TPNext. It needs no "finished" step like the one in TCommit.qnt, because an
  // RM can always receive the TM's decision once more.
  action step = {
    nondet rm = RM.oneOf()
    any {
      tmCommit,
      tmAbort,
      tmRcvPrepared(rm),
      rmPrepare(rm),
      rmChooseToAbort(rm),
      rmRcvCommitMsg(rm),
      rmRcvAbortMsg(rm),
    }
  }

  // Type invariant (TPTypeOK)
  val typeOK = and {
    TC::typeOK,
    tmState.in(Set(TMInit, TMCommitted, TMAborted)),
    tmPrepared.subseteq(RM),
    msgs.subseteq(RM.map(rm => PreparedMsg(rm)).union(Set(CommitMsg, AbortMsg))),
  }

  // Safety invariant: no two RMs have reached conflicting decisions
  val consistent = TC::consistent

  // ANCHOR: implements
  // Two-phase commit implements transaction commit (THEOREM TPSpec => TC!TCSpec):
  // every step is a step of TCommit, or leaves the states of the RMs alone. The
  // other half of the theorem, that both specs start with all RMs working, is
  // plain from their init actions.
  temporal implementsTCommit = always(TC::step.orKeep(TC::rmState))
  // ANCHOR_END: implements

  // "Invariants" we want to violate, to find a run with each outcome
  val notAllCommitted = TC::notAllCommitted
  val notAllAborted = TC::notAllAborted
}

// Three resource managers
module TwoPhase {
  import TwoPhaseSpec(RM = Set("r1", "r2", "r3")).*
}
