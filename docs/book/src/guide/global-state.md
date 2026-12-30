# Why the models have global state

The specs in this book keep the state of the whole system in a few variables. In
[two-phase commit](../examples/two-phase-commit.md), `rmState` holds the state of every resource
manager (RM), and `msgs` every message ever sent. This may look odd, because a distributed system
has no such global state: each participant knows only its own state and the messages it has received.

There is no contradiction. A spec describes the system from the point of view of an **omniscient
observer**, who sees all the participants and the network at once. The variables are what the observer
sees, not a memory that the participants share. Leslie Lamport goes even further in
[Specifying Systems](https://lamport.azurewebsites.net/tla/book.html) (section 2.3): "We can think of
a state as representing a potential state of the entire universe."

## Why we need the observer

The properties we care about are about several participants at once. "No RM has aborted while another
has committed" compares the states of all the RMs. No single RM can check that, but the observer can,
and so can a model checker.

## What the participants may know

The observer sees everything, but a participant must not. Quint does not enforce this: an action can
read any variable. So when a spec describes a protocol, check that each action uses only what the
participant who takes it could know:

| Spec | Action | What it looks at | Could a participant know it? |
|---|---|---|---|
| Two-phase commit | `rmRcvCommitMsg(rm)` | A message sent to that RM | Yes |
| Two-phase commit | `tmCommit` | The transaction manager's own state and list | Yes |
| Logical clocks | `receive(m)` | The receiver's own clock and the timestamp on the message | Yes |
| Transaction commit | `decideCommit(rm)` | The states of all the RMs | No |

The last row is not a mistake. [Transaction commit](../examples/transaction-commit.md) says what
should be achieved, not how. Lamport raises the same question in
[Lecture 5](https://lamport.azurewebsites.net/video/video5.html): "What programming language allows a
single step to examine the states of a whole set of processes?" His answer is "We don't care", because
the spec says what transaction commit should do, not how it is implemented. Two-phase commit is the
how, so there the restriction matters.

## In the Quint documentation

The Quint team makes the same distinction. Their post on
[Quint Connect](https://quint.sh/posts/quint_connect), which tests an implementation of two-phase
commit against its spec, says: "In the implementation itself, we have no global state combining the
state of all nodes. For a test, we need that global state". Their framework for distributed protocols,
[Choreo](https://quint.sh/docs/choreo), gives each participant's actions a local view by default, to avoid
"accidentally reading from global state".
