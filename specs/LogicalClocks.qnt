// Logical clocks, from Leslie Lamport's "Time, Clocks, and the Ordering of
// Events in a Distributed System" (1978):
// https://lamport.azurewebsites.net/pubs/time-clocks.pdf
//
// Processes do things and send each other messages. There is no common clock, so
// one event "happened before" another only if it could have caused it. Each
// process keeps a counter, its logical clock, and gives every event a timestamp,
// so that an event always has a later timestamp than those that happened before
// it. The paper calls this the Clock Condition.
module LogicalClocksSpec {
  // The processes, each with its rank in the arbitrary total order that breaks
  // ties between equal timestamps
  const RANK: str -> int

  // The number of events after which a process stops. The algorithm has no such
  // limit. It is there to give the checker a finite number of events.
  const MAX_EVENTS: int

  val PROC = RANK.keys()

  // An event is named by its process and its position there: ("P", 2) is the
  // second event of process P.
  type Event = (str, int)

  // A message is named by the event that sends it
  type Message = { sent: Event, to: str }

  val EVENTS: Set[Event] = tuples(PROC, 1.to(MAX_EVENTS))

  // ANCHOR: vars
  // The logical clock of each process: C_i in the paper
  var clock: str -> int

  // How many events of each process have occurred
  var count: str -> int

  // All messages ever sent. They are never removed, so a message can arrive late,
  // out of order, more than once, or never.
  var msgs: Set[Message]

  // What only the observer knows: the timestamp of each event, C(a) in the paper
  // (0 if it has not occurred yet), and the relation "a happened before b", as a
  // set of pairs (a, b)
  var time: Event -> int
  var before: Set[(Event, Event)]
  // ANCHOR_END: vars

  def occurred(e: Event): bool = e._2 <= count.get(e._1)

  def happenedBefore(a: Event, b: Event): bool = before.contains((a, b))

  // The next event of process p
  def nextEvent(p: str): Event = (p, count.get(p) + 1)

  pure def max(a: int, b: int): int = if (a > b) a else b

  action init = all {
    clock' = PROC.mapBy(_ => 0),
    count' = PROC.mapBy(_ => 0),
    msgs' = Set(),
    time' = EVENTS.mapBy(_ => 0),
    before' = Set(),
  }

  // ANCHOR: occur
  // The next event of process p occurs, and the clock of p shows t during it.
  // `causes` are the events that directly precede it, other than the previous
  // event of p itself.
  action occur(p: str, t: int, causes: Set[Event]): bool = {
    val e = nextEvent(p)
    val direct = causes.union(EVENTS.filter(a => a._1 == p and a._2 == count.get(p)))
    // "Happened before" is transitive, so whatever happened before a direct
    // cause happened before e too.
    val past = EVENTS.filter(a => direct.exists(d => a == d or happenedBefore(a, d)))
    all {
      count.get(p) < MAX_EVENTS,
      clock' = clock.set(p, t),
      count' = count.set(p, count.get(p) + 1),
      time' = time.set(e, t),
      before' = before.union(past.map(a => (a, e))),
    }
  }
  // ANCHOR_END: occur

  // ANCHOR: actions
  // IR1: a process increments its clock between any two successive events
  action internal(p: str): bool = all {
    occur(p, clock.get(p) + 1, Set()),
    msgs' = msgs,
  }

  // IR2(a): sending is an event too, and the message carries its timestamp
  action send(p: str, q: str): bool = all {
    p != q,
    occur(p, clock.get(p) + 1, Set()),
    msgs' = msgs.union(Set({ sent: nextEvent(p), to: q })),
  }

  // IR2(b): the receiver sets its clock later than the timestamp of the message
  action receive(m: Message): bool = all {
    occur(m.to, max(clock.get(m.to), time.get(m.sent)) + 1, Set(m.sent)),
    msgs' = msgs,
  }
  // ANCHOR_END: actions

  // Every process has stopped. Without this action Apalache would report the end
  // of every run as a deadlock.
  action finished = all {
    PROC.forall(p => count.get(p) == MAX_EVENTS),
    clock' = clock,
    count' = count,
    msgs' = msgs,
    time' = time,
    before' = before,
  }

  action step = {
    nondet p = PROC.oneOf()
    nondet q = PROC.oneOf()
    any {
      internal(p),
      send(p, q),
      // Not next to p and q: while no message has been sent, there is no m to
      // pick, and that would disable the other actions too.
      {
        nondet m = msgs.oneOf()
        receive(m)
      },
      finished,
    }
  }

  // The invariant is found as in "How to Write Inductive Invariants":
  // https://quint.sh/posts/how_to_write_inductive_invariants
  // Start from the types and the property, and add what the counterexamples show
  // to be missing.

  // ANCHOR: types
  // Type invariant: which values the variables can hold. The clocks and the
  // timestamps can be any natural number.
  val typeOK = and {
    clock.in(PROC.setOfMaps(Nat)),
    count.in(PROC.setOfMaps(0.to(MAX_EVENTS))),
    msgs.in(tuples(EVENTS, PROC).map(((e, q)) => { sent: e, to: q }).powerset()),
    time.in(EVENTS.setOfMaps(Nat)),
    before.in(tuples(EVENTS, EVENTS).powerset()),
  }
  // ANCHOR_END: types

  // ANCHOR: clockCondition
  // The Clock Condition: if a happened before b, then C(a) < C(b)
  val clockCondition = before.forall(((a, b)) => time.get(a) < time.get(b))
  // ANCHOR_END: clockCondition

  // ANCHOR: clockInv
  // Nobody knows about an event that has not occurred
  val onlyPastEvents = and {
    msgs.forall(m => occurred(m.sent)),
    before.forall(((a, b)) => occurred(a) and occurred(b)),
  }

  // The clock of a process is not behind any of its own events
  val clockIsLatest = EVENTS.forall(e => occurred(e) implies time.get(e) <= clock.get(e._1))

  // The inductive invariant behind the Clock Condition
  val clockInv = and {
    typeOK,
    onlyPastEvents,
    clockIsLatest,
    clockCondition,
  }
  // ANCHOR_END: clockInv

  // ANCHOR: totalOrder
  // The total order of events, "a => b" in the paper: by timestamp, and by the
  // rank of the process if the timestamps are equal
  def precedes(a: Event, b: Event): bool = or {
    time.get(a) < time.get(b),
    time.get(a) == time.get(b) and RANK.get(a._1) < RANK.get(b._1),
  }

  // Of two different events that have occurred, exactly one precedes the other
  val totallyOrdered = tuples(EVENTS, EVENTS).forall(((a, b)) =>
    (a != b and occurred(a) and occurred(b)) implies (precedes(a, b) != precedes(b, a)))
  // ANCHOR_END: totalOrder

  // ANCHOR: partialOrder
  // "Happened before" is a partial order in which no event happens before itself
  val partialOrder = and {
    EVENTS.forall(a => not(happenedBefore(a, a))),
    before.forall(((a, b)) => before.forall(((c, d)) => b == c implies happenedBefore(a, d))),
  }
  // ANCHOR_END: partialOrder

  // ANCHOR: indInv
  // The events of one process happen one after the other
  val processOrder = tuples(EVENTS, EVENTS).forall(((a, b)) =>
    (a._1 == b._1 and a._2 < b._2 and occurred(b)) implies happenedBefore(a, b))

  // The inductive invariant behind everything that the paper claims about clocks
  val indInv = and {
    clockInv,
    processOrder,
    partialOrder,
  }
  // ANCHOR_END: indInv

  // The first guesses. They are invariants, but not inductive ones.
  val firstGuess = and { typeOK, clockCondition }
  val secondGuess = and { typeOK, onlyPastEvents, clockCondition }

  // "Invariants" we want to violate, to find a run that shows something

  // Without messages, the clock of a process just counts its events
  val noClockJumps = PROC.forall(p => clock.get(p) == count.get(p))

  // The converse of the Clock Condition: an earlier timestamp means "happened
  // before". The paper explains why we cannot expect it.
  val converseHolds = tuples(EVENTS, EVENTS).forall(((a, b)) =>
    (occurred(a) and occurred(b) and time.get(a) < time.get(b)) implies happenedBefore(a, b))
}

// Three processes, as in the figures of the paper, with two events each
module LogicalClocks {
  import LogicalClocksSpec(RANK = Map("P" -> 1, "Q" -> 2, "R" -> 3), MAX_EVENTS = 2) as Spec

  // What just happened, as a list of words, so that a run shows its steps. As in
  // TeachingConcurrency.qnt, it is not part of the spec, because the inductive
  // invariant says nothing about descriptions.
  var lastAction: List[str]

  action init = all {
    Spec::init,
    lastAction' = ["start"],
  }

  // The same steps as Spec::step, each with its description
  action step = {
    nondet p = Spec::PROC.oneOf()
    nondet q = Spec::PROC.oneOf()
    any {
      all { Spec::internal(p), lastAction' = [p, "does something"] },
      all { Spec::send(p, q), lastAction' = [p, "sends to", q] },
      {
        nondet m = Spec::msgs.oneOf()
        all { Spec::receive(m), lastAction' = [m.to, "receives from", m.sent._1] }
      },
      all { Spec::finished, lastAction' = ["every process has stopped"] },
    }
  }

  val typeOK = Spec::typeOK
  val onlyPastEvents = Spec::onlyPastEvents
  val clockIsLatest = Spec::clockIsLatest
  val clockCondition = Spec::clockCondition
  val processOrder = Spec::processOrder
  val partialOrder = Spec::partialOrder
  val totallyOrdered = Spec::totallyOrdered

  val noClockJumps = Spec::noClockJumps
  val converseHolds = Spec::converseHolds
}

// The same without the descriptions, for the inductive check
module LogicalClocksInductive {
  import LogicalClocksSpec(RANK = Map("P" -> 1, "Q" -> 2, "R" -> 3), MAX_EVENTS = 2).*
}
