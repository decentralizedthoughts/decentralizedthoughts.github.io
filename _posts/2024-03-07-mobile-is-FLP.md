---
title: Consensus with One Mobile Crash in Synchrony or One Crash in Asynchrony Has
  Infinite Executions
date: 2024-03-07 12:05:00 -05:00
tags:
- lowerbound
author: Ittai Abraham and Gilad Stern
chapters:
  - /2026-06-28-chapter-lower-bounds/
background:
  - /2019-12-15-asynchrony-uncommitted-lower-bound/
  - /2024-01-28-early-stopping-lower-bounds/
continue_reading:
  - /2024-12-10-bind-and-rand/
  - /2026-11-08-beyond-leaderless-consensus/
---

**TL;DR:** We prove one lower bound in a model where the network can delay one sender's outgoing messages per round. A one-round pivot argument gives a fair execution in which consensus fails to terminate. An asynchronous protocol can run on that delivery schedule directly. For a synchronous protocol, discard packets that arrive after their sending round. The protocol then sees a at most one sender omit packets in each round, as allowed by the mobile-crash model. These two reductions give the FLP83 and SW89 results.

In a consensus protocol, each party begins with an input (with at least two possible values, such as 0 or 1) and must eventually output a decision value that satisfies the following properties:

* **Uniform Agreement**: all decision values are the same.
* **Validity**: if all inputs are the same, then this is the output value.

The third property is **Termination**. Two influential lower bounds, both recognized by [Dijkstra prizes](https://www.podc.org/dijkstra/) (awarded in [2001](https://www.podc.org/influential/2001-influential-paper/) and [2024](https://www.podc.org/2024-edsger-w-dijkstra-prize-in-distributed-computing/)), establish fundamental limits on termination:

**Theorem [[FLP83](https://decentralizedthoughts.github.io/2019-12-15-asynchrony-uncommitted-lower-bound/)]**: any protocol solving consensus in an asynchronous model that is resilient to one crash failure must have an infinite execution.

**Theorem [[SW89](https://dl.acm.org/doi/10.5555/73228.73254)]**: any protocol solving consensus in a synchronous model that is resilient to one mobile crash failure must have an infinite execution.

We prove both results via *reduction* to a common weaker adversary we call the ***mobile delay adversary*** in synchrony with a single failure and then prove that any consensus protocol resilient to it must have infinite executions. This gives a rather simple and unified proof, for both a **single mobile crash in synchrony** and a **single crash in asynchrony**.


## Definitions 

Fix a deterministic protocol for $n\geq 2$ parties. A *configuration* records all parties' states and the undelivered messages at a round boundary. In each round the parties first send, then receive. A reply to a message received in this round can first be sent in the next round. Self-messages are local. Fix an order for simultaneous deliveries at each recipient.

***Definition 1***: For a configuration $C$ let $E(C)$ be the *failure-free extension* that starts with configuration $C$ and runs in lockstep synchrony with no failures. If $C$ is the start of round $k$, deliver everything in flight at the end of round $k$, including the messages just sent in that round. Thereafter every message arrives in the round it is sent.

***Definition 2***: For a configuration $C$, let $val(C)$ be the decision value in the execution $E(C)$.

Note that $val(C)$ is well-defined if $E(C)$ reaches a decision - if it does not terminate then we have found a non-terminating execution.

***Definition 3***: For a configuration $S$ and a party $p$, let $E(S-p)$ be the execution in which $p$ crashes at $S$, before its first send of that round. All other parties run as in $E(S)$. The network delivers messages already in flight at $S$ on the same schedule as in $E(S)$, including messages sent by $p$.

***Definition 4***: Let $val(S-p)$ be the common decision of the parties other than $p$ in $E(S-p)$.

If the other parties do not terminate in $E(S-p)$, this one-crash execution already proves the lower bound.

**Delaying messages from $p$.** Let $S$ be the start of round $k$ and let $C$ be the start of round $t\geq k$ on the same execution. To reach $C$ from $S$, run rounds $k,\ldots,t-1$ in lockstep with the following delivery rule.

* **Sent before round $k$.** Any message still in flight at $S$ arrives at the end of round $k$, whoever sent it.
* **Sent in round $k$ or later.** Hold every message $p$ sends to another party through the end of round $t-1$. Everybody else's messages arrive in their sending round.

For example, if $p$ sent $m$ in round $k-1$ and sends $m'$ in round $k$, a recipient still waiting for $m$ gets it at the end of round $k$, while $m'$ is held. Party $p$ keeps receiving, computing, and sending. Every other party has the same view through $C$ as in $E(S-p)$. When $S=C$, zero rounds have elapsed.

**Definition of a $p$-pivot.** Configuration $C$ is a $p$-pivot relative to $S$ if it is reached by delaying messages from $p$ as above and

$$val(C) \neq val(S-p).$$

The two values have explicit witnesses. Release everything at $C$ to get $val(C)$. Continue to hold every message $p$ sends from $S$ onward and the other parties decide $val(S-p)$. A *fresh* pivot has $S=C$, so its condition is exactly $val(C)\neq val(C-p)$.

## Mobile delay adversary

The mobile delay adversary delays the outgoing messages of one sender $p$ at a time. Each round it can keep holding these messages or let $p$'s outgoing communication *heal*. In the healing round it releases the accumulated messages to a prefix of the recipients. The rest arrive in the next round, even if the adversary starts delaying another sender then. If delivery from $p$ never resumes, termination is required of the other parties.

We use the usual round convention of one packet per sender and recipient, which can carry several messages. Order the recipients by $p$'s sends in the current round, adding recipients with no current packet at the end. Thus the packets from the current round that arrive on time form a prefix of its sends. Within each sender-recipient link, release messages in send order.

## Mobile delay adversary lower bound

Not surprisingly, we start by showing that some initial configuration must be a $p$-pivot configuration.

***Lemma 1***: *Any consensus protocol that is resilient to at least 1 mobile delay failure has a $p$-pivot initial configuration.*

*Proof*: For $0 \leq i \le n$ let $C_i$ be the initial configuration where parties 1 to $i$ have input 1 (empty set for $i=0$) and the rest have input 0.  By validity, $val(C_0)=0$ and $val(C_n)=1$. The (trivial) [one-dimensional Sperner's Lemma](https://en.wikipedia.org/wiki/Sperner%27s_lemma#One-dimensional_case) then implies that there exists $1 \le i \le n$ and two adjacent configurations such that $val(C_{i-1}) =0$ and $val(C_{i})=1$.

Note that the only difference between $E(C_{i-1})$ and $E(C_i)$ is the initial value of party $i$. Consider executions where party $i$ crashes (is delayed forever) at the beginning of the execution. Since there is no way to know the state of party $i$, we have

$$val(C_{i-1}-i)=val(C_i-i)$$

If this value is 1 then $C_{i-1}$ is an $i$-pivot configuration and similarly if this value is 0 then $C_i$ is an $i$-pivot configuration. This completes the proof.

***Lemma 2.*** *Every $p$-pivot has a one-round extension to a pivot.*

*Proof.* Let $C$ be a $p$-pivot relative to $S$, and let $b=val(S-p)$. Consider two successors of $C$. In $D$, hold $p$'s messages for one more round. In $A$, release everything. Since $A$ is the first round of $E(C)$, $val(A)=val(C)\neq b$.

**Case 1. Keep $p$.** If $val(D)\neq b$, take $D$. Messages from $p$ have now been held from $S$ through $D$, so $D$ is a $p$-pivot relative to the same $S$.

**Case 2. Find a fresh pivot.** Otherwise $val(D)=b$, so $val(D)\neq val(A)$. List the other parties as $q_1,\ldots,q_{n-1}$ in this round's recipient order. Let $D_j$ be the successor in which we release everything $p$ has sent since $S$ to the first $j$ recipients and hold the rest for one more round. Messages pending at $S$ follow the same delivery rule in every successor. Thus $D_0=D$ and $D_{n-1}=A$ as configurations at the end of the round.

Some adjacent pair $D_{j-1},D_j$ has different failure-free values. Let $q=q_j$. Only $q$ received anything different, and the only difference in pending messages is mail addressed to $q$. Crash $q$ at this new boundary in both executions, before it can send a reply. All other parties have identical views, even when the outstanding mail is delivered. Hence

$$val(D_{j-1}-q)=val(D_j-q).$$

One of $D_{j-1},D_j$ has a failure-free value different from this common value. Take that successor as a fresh $q$-pivot. Delivery from $p$ heals, so any remaining messages from $p$ arrive in the next round.

Iterate Lemma 2 from the fresh pivot in Lemma 1. Delivery from each pivot heals after finitely many rounds. Indeed, if we kept holding $p$'s outgoing messages, some other party would eventually decide $b$ in $E(S-p)$. At that boundary releasing everything would also give $b$, so Case 1 could not continue. Thus every message in the infinite execution is eventually delivered. At every pivot, either bit can still be decided in a finite continuation. For the continuation that holds $p$'s messages, release them after another party decides $b$. Uniform agreement therefore rules out any decision at the pivot.

### Pictorial view of Lemma 2

In the figure the network starts delaying messages from $p$ at $S=C_k$. After $\ell-1$ rounds of Case 1, holding them for one more round would change the failure-free value from 1 to 0. This is Case 2. The bottom row shows the two deliveries that differ only in whether $q$ hears from $p$.

![Sketch of Lemma 2](/uploads/zoominginmobile.JPG)



## Extending the proof to non-uniform agreement

At a $p$-pivot $C$, any party $q\neq p$ has the same decision history through $C$ in both witnesses. It is correct in both, and their decision values differ. Thus no such $q$ has decided. If two parties had decided on the constructed execution, at least one would differ from the current pivot, a contradiction. All parties are correct in this fair execution, so termination fails even for non-uniform agreement.

Note that this argument above holds for non-uniform agreement:

* **Agreement**: all decision values from eventually non-faulty parties are the same.

## Reductions from mobile delay to asynchrony and mobile crash

The following claims are almost immediate, we provide them for completeness:

**Claim 1**: If there is a protocol that is resilient to one crash in asynchrony, then there is a protocol resilient to one mobile delay in lock step.

*Proof of claim 1*: The asynchronous network can reproduce every finite message delay. If delivery from $p$ never resumes, crash $p$ at $S$, before its first send of that round. Messages sent before $S$ still arrive. The other parties see exactly the same messages as when the network holds everything $p$ sends from $S$ onward.

**Claim 2**: If there is a protocol that is resilient to one mobile crash in synchrony, then there is a protocol resilient to one mobile delay in lock step.

*Proof of claim 2*: Tag each packet with its sending round and have recipients ignore late packets. During a round of Case 1, all of $p$'s sends to other parties are omitted. In the healing round, only a prefix of $p$'s current-round sends arrives on time. This is the pattern a synchronous mobile send fault produces when it occurs between two sends. In the asynchronous execution, $p$ takes every step and the network simply delays the remaining packets.

The theorems at the top of this post follow from Claims 1 and 2 and the existence of infinite execution in the mobile delay lock-step model.

## Related work and acknowledgments

Our proof initially followed the [Layered Analysis of Consensus, 2002](http://courses.csail.mit.edu/6.897/fall04/papers/Moses/layering.pdf) by [Moses and Rajsbaum](https://epubs.siam.org/doi/10.1137/S0097539799364006), with simplifications for maintaining just two configurations. Following feedback from [Gafni and Losa](https://dl.acm.org/doi/abs/10.1007/978-3-031-44274-2_6), we adopt the insights of [Time is not a Healer, but it Sure Makes Hindsight 20:20, 2023](https://arxiv.org/abs/2305.02295) which is based on the work of [Volzer, 2004](https://citeseerx.ist.psu.edu/document?repid=rep1&type=pdf&doi=043ac773bfcc3adb84dcdad6e726f2096a742f5b) and maintains just one configuration. 

Ling Ren also gives a one-round proof using bivalency in [Section 4.2 of his book](https://github.com/renling/ConsensusAlgorithms/blob/main/ConsensusAlgorithms.pdf).

Gafni and Losa prove an even stronger result, showing that synchronous single mobile crash and asynchronous single crash are equivalent in the sense that they can simulate each other (and showing two additional equivalent models).


## Notes

* The mobile delay adversary is used as a base for reductions to both the mobile crash and the asynchronous case. This highlights how little asynchrony is needed and the deep connection between asynchrony and mobile faults. 
* Compared to the FLP proof via [bi-valency](https://decentralizedthoughts.github.io/2019-12-15-asynchrony-uncommitted-lower-bound/), this proof is more constructive in showing a fair execution. The FLP notion of [bi-valency](https://citeseerx.ist.psu.edu/document?repid=rep1&type=pdf&doi=043ac773bfcc3adb84dcdad6e726f2096a742f5b) may not be the most natural definition for proving these results.
* Compared to the *Almost Same but Failure Free different* notion of our post on [early stopping](https://decentralizedthoughts.github.io/2024-01-28-early-stopping-lower-bounds/), here we maintain just one configuration instead of two. However, the proofs are very similar. It currently seems that early stopping needs to maintain two configurations because it needs to reason about a configuration that is one round in the future.
* The constructive round by round nature of this proof approach shows that all the adversary needs to do is guess the pivot and its action (which can be done with probability $1/2n$ each round). This immediately implies that any protocol—even a randomized one, or one that uses cryptographic techniques—that runs for at most $c$ rounds must have an error probability of at least $(2n)^{-c} (1/2)$.

* This post is part of our collection of lower bounds. See the [Lower Bounds chapter](https://decentralizedthoughts.github.io/2026-06-28-chapter-lower-bounds/) for more results and proof techniques.

## Acknowledgments

We would like to thank Tim Roughgarden for insightful comments and for finding and fixing a major error in a previous version of the proof of Lemma 2.

Please leave comments on [Twitter](https://x.com/ittaia/status/1772026991111217657).
