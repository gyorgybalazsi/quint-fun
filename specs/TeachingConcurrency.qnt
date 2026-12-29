// The example from Leslie Lamport's "Teaching Concurrency":
// https://lamport.azurewebsites.net/pubs/teaching-concurrency.pdf
//
// N processes, numbered from 0 to N-1, share the arrays x and y. Every x[i] is
// 0 at the start. Process i executes
//
//   x[i] := 1;
//   y[i] := x[(i-1) mod N]
//
// and stops. Once every process has stopped, y[i] is 1 for at least one i.
// Lamport asks which inductive invariant makes that true.
module TeachingConcurrencySpec {
  // The number of processes
  const N: int

  val PROC = 0.to(N - 1)

  // The statement that a process executes next
  type PC = SetX | SetY | Done

  var x: int -> int
  var y: int -> int
  var pc: int -> PC

  // The process whose x is read by process i. It is (i-1) mod N, written so that
  // the remainder is never taken of a negative number.
  def left(i) = (i + N - 1) % N

  action init = all {
    x' = PROC.mapBy(_ => 0),
    // The paper does not say what y holds at the start. It does not matter: the
    // invariant below holds at the start for any y.
    y' = PROC.mapBy(_ => 0),
    pc' = PROC.mapBy(_ => SetX),
  }

  // ANCHOR: actions
  // x[i] := 1
  action setX(i: int): bool = all {
    pc.get(i) == SetX,
    x' = x.set(i, 1),
    y' = y,
    pc' = pc.set(i, SetY),
  }

  // y[i] := x[(i-1) mod N]
  action setY(i: int): bool = all {
    pc.get(i) == SetY,
    x' = x,
    y' = y.set(i, x.get(left(i))),
    pc' = pc.set(i, Done),
  }
  // ANCHOR_END: actions

  val allDone = PROC.forall(i => pc.get(i) == Done)

  // Every process has stopped and nothing changes any more. Without this action
  // Apalache would report the end of every run as a deadlock.
  action finished = all {
    allDone,
    x' = x,
    y' = y,
    pc' = pc,
  }

  action step = {
    nondet i = PROC.oneOf()
    any {
      setX(i),
      setY(i),
      finished,
    }
  }

  // The invariant is found as in "How to Write Inductive Invariants":
  // https://quint.sh/posts/how_to_write_inductive_invariants
  // Start from the types and the property, and add what the counterexamples show
  // to be missing.

  // ANCHOR: guess
  // Type invariant: which values the variables can hold
  val typeOK = and {
    x.in(PROC.setOfMaps(Set(0, 1))),
    y.in(PROC.setOfMaps(Set(0, 1))),
    pc.in(PROC.setOfMaps(Set(SetX, SetY, Done))),
  }

  // The property: once every process has stopped, some y[i] is 1
  val someoneReadsOne = allDone implies PROC.exists(i => y.get(i) == 1)

  // The first guess. It is an invariant, but not an inductive one.
  val firstGuess = and {
    typeOK,
    someoneReadsOne,
  }
  // ANCHOR_END: guess

  // ANCHOR: invariant
  // A process that has executed its first statement has set its x to 1
  val xIsSet = PROC.forall(i => pc.get(i) != SetX implies x.get(i) == 1)

  // The answer to Lamport's question
  val indInv = and {
    typeOK,
    xIsSet,
    someoneReadsOne,
  }
  // ANCHOR_END: invariant
}

// Three processes
module TeachingConcurrency {
  import TeachingConcurrencySpec(N = 3) as Spec

  pure val NAMES = ["0", "1", "2"]

  // What just happened, as a list of words, so that a run shows its steps. It is
  // not part of TeachingConcurrencySpec, because the inductive check starts from
  // every state that satisfies the invariant, and the invariant says nothing
  // about descriptions.
  var lastAction: List[str]

  action init = all {
    Spec::init,
    lastAction' = ["start"],
  }

  // The same steps as Spec::step, each with its description
  action step = {
    nondet i = Spec::PROC.oneOf()
    any {
      all { Spec::setX(i), lastAction' = ["process", NAMES[i], "sets x"] },
      all { Spec::setY(i), lastAction' = ["process", NAMES[i], "sets y"] },
      all { Spec::finished, lastAction' = ["every process has stopped"] },
    }
  }

  val typeOK = Spec::typeOK
  val xIsSet = Spec::xIsSet
  val someoneReadsOne = Spec::someoneReadsOne

  // "Invariant" we want to violate, to find a run in which every process stops
  val notAllDone = not(Spec::allDone)
}

// Three processes without the descriptions, for the inductive check
module TeachingConcurrency3 {
  import TeachingConcurrencySpec(N = 3).*
}
