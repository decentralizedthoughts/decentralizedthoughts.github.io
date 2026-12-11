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

**TL;DR:** Fischer, Lynch, and Paterson showed that consensus can fail to terminate in asynchrony when one party may crash permanently. Santoro and Widmayer showed the same in synchrony with a mobile crash. In each round, at most one party can crash partway through its sends, and the party that crashes can change from round to round.

Our proof uses a model in which all parties keep running. The network can delay the outgoing messages of one sender at a time. We prove a lower bound for this *mobile delay adversary* using a one round pivot argument. Two short reductions then give the two crash results.

In a consensus protocol, each party begins with an input (with at least two possible values, such as 0 or 1) and must eventually output a decision value that satisfies the following properties:

* **Agreement**: all decision values from eventually non-faulty parties are the same.
* **Validity**: if all inputs are the same, then this is the output value.

The third property is **Termination**. Two influential lower bounds, both recognized by [Dijkstra prizes](https://www.podc.org/dijkstra/) (awarded in [2001](https://www.podc.org/influential/2001-influential-paper/) and [2024](https://www.podc.org/2024-edsger-w-dijkstra-prize-in-distributed-computing/)), establish fundamental limits on termination:

**Theorem [[FLP83](https://decentralizedthoughts.github.io/2019-12-15-asynchrony-uncommitted-lower-bound/)]**: any protocol solving consensus in an asynchronous model that is resilient to one crash failure must have an infinite execution in which consensus never terminates.

**Theorem [[SW89](https://dl.acm.org/doi/10.5555/73228.73254)]**: any protocol solving consensus in a synchronous model that is resilient to one mobile crash failure must have an infinite execution in which consensus never terminates.

We prove both results using a common weaker adversary, the *mobile delay adversary*, which can delay one sender’s outgoing messages at a time. We first prove that any consensus protocol resilient to this adversary has a nonterminating execution. Two short reductions then give the results for a single mobile crash in synchrony and a single crash in asynchrony.


## Mobile delay adversary

All parties run in lockstep. In each round, they first send messages and then receive them. For simplicity, assume each party sends one message to each other party in each round. Messages arrive in the round they are sent unless the adversary delays them. Each recipient receives messages from a given sender in send order.

At the start of a round, the adversary may **heal** a party and **corrupt** a party. At most one party is corrupt at a time. A corrupt party $p$ keeps following the protocol, but the adversary delays the messages $p$ sends to other parties.

In $p$’s last corrupt round, the adversary chooses a prefix of the recipients in $p$’s send order for that round. The prefix may be empty. At the end of the round, each recipient in the prefix receives every message $p$ sent to it during the corruption, including that round’s message.

When the adversary heals $p$ at the start of the next round, all remaining messages from $p$ arrive by the end of that round. The adversary may corrupt another party in that same round.

## Definitions

A *configuration* records the states of all parties and the undelivered messages at the start of a round.

- **$E(C)$.** Heal any corrupt party at $C$, then run in lockstep with no further corruptions. Let $val(C)$ be the decision value in $E(C)$.
- **$E(C-p)$.** Heal any corrupt party at $C$, then corrupt $p$ and never heal it. Let $val(C-p)$ be the common decision of the parties other than $p$ in $E(C-p)$.

If some party never decides in $E(C)$, or some party other than $p$ never decides in $E(C-p)$, we already have a nonterminating execution.

**Pivot.** A configuration $C$ is a $p$-pivot relative to $S$ if $C$ occurs in $E(S-p)$ and

$$val(C) \neq val(S-p).$$

**Claim.** If $C$ is a pivot, then no party has decided in $C$, even under non-uniform agreement.

*Proof.* Suppose a party has already decided $v$ in $C$. Since $C$ is a $p$-pivot relative to $S$, its two continuations give different decision values, $val(C)$ and $val(S-p)$. Choose one in which a party decides a value different from $v$. After that decision, heal any corrupt party and make no further corruptions. Both deciders are now eventually non-faulty, yet they decided differently. This contradicts agreement.

## Mobile delay adversary lower bound

***Lemma 1***: *Any consensus protocol that is resilient to at least 1 mobile delay failure has a $p$-pivot initial configuration.*

*Proof*: For $0 \leq i \le n$ let $C_i$ be the initial configuration where parties 1 to $i$ have input 1 (empty set for $i=0$) and the rest have input 0.  By validity, $val(C_0)=0$ and $val(C_n)=1$. The (trivial) [one-dimensional Sperner's Lemma](https://en.wikipedia.org/wiki/Sperner%27s_lemma#One-dimensional_case) then implies that there exists $1 \le i \le n$ and two adjacent configurations such that $val(C_{i-1}) =0$ and $val(C_{i})=1$.

The initial configurations $C_{i-1}$ and $C_i$ differ only in party $i$'s input. If $i$ crashes before sending, every other party has the same view in both executions. Hence

$$val(C_{i-1}-i)=val(C_i-i)$$

If this value is 1 then $C_{i-1}$ is an $i$-pivot configuration and similarly if this value is 0 then $C_i$ is an $i$-pivot configuration. This completes the proof.

***Lemma 2.*** *Let $C$ be a $p$-pivot relative to $S$ at the start of round $t$. The mobile delay adversary can extend $C$ by one round to a configuration $C^{\prime}$ such that either*

1. *$C^{\prime}$ is a $p$-pivot relative to the same $S$, or*
2. *$C^{\prime}$ is a $q$-pivot relative to $C^{\prime}$ for some $q\ne p$.*

*Proof.* Let $b=val(S-p)$. Consider two configurations at the start of round $t+1$. To obtain $A$, deliver all pending messages at the end of round $t$, including those sent in round $t$. To obtain $D$, delay for one more round all messages $p$ has sent to other parties since $S$, and deliver all other pending messages. The first round of $E(C)$ ends at $A$, so $val(A)=val(C)\neq b$.

**Case 1. Keep $p$.** If $val(D)\neq b$, take $D$. We have delayed $p$'s messages for one more round, so $D$ is a $p$-pivot relative to the same $S$.

**Case 2. Switch to a new pivot.** Otherwise $val(D)=b$, so $val(D)\neq val(A)$. List the other parties as $q_1,\ldots,q_{n-1}$ in the recipient order for round $t$. To obtain $D_j$, start with the deliveries in $D$ and also deliver all messages $p$ has sent since $S$ to recipients $q_1,\ldots,q_j$. Then $D_0=D$ and $D_{n-1}=A$.

For some $j$, $val(D_{j-1})\neq val(D_j)$. Let $q=q_j$. Only $q$ receives different messages in round $t$. It sends the same messages in both executions because it sends before it receives. The only messages pending in one configuration and already delivered in the other are addressed to $q$. If $q$ crashes before its first send in round $t+1$, every other party has the same view in both executions. Hence

$$val(D_{j-1}-q)=val(D_j-q).$$

Choose $C^{\prime}\in\lbrace D_{j-1},D_j\rbrace$ such that $val(C^{\prime})\neq val(C^{\prime}-q)$. In $C^{\prime}$, any messages $p$ sent from $S$ through round $t$ to recipients outside the chosen prefix are still pending. For round $t+1$, take $q$ as the pivot and set $S=C^{\prime}$. Note that all pending messages from $p$ arrive at the end of that round.

Iterate Lemma 2 from the initial pivot given by Lemma 1. Every round starts at a pivot, so by the claim no party ever decides.

If Case 1 kept the same pivot $p$ forever, the execution from $S$ would follow $E(S-p)$. Some party $q\ne p$ would decide in a finite round $r$. Then $q$ would already have decided at the start of round $r+1$, contradicting the claim since that configuration is a pivot. Thus every corruption lasts finitely many rounds, and every message is eventually delivered.

## Reductions from mobile delay to asynchrony and mobile crash

**Claim 1**: If there is a protocol that is resilient to one crash in asynchrony, then there is a protocol resilient to one mobile delay in lock step.

*Proof of claim 1*: The asynchronous network can reproduce every finite message delay. If delivery from $p$ never resumes, crash $p$ at $S$, before its first send of that round. Messages sent before $S$ still arrive. The other parties see exactly the same messages as when the network delays every message $p$ sends from $S$ onward.

**Claim 2**: If there is a protocol that is resilient to one mobile crash in synchrony, then there is a protocol resilient to one mobile delay in lock step.

*Proof of claim 2*: Tag each message with its sending round. Each recipient ignores messages that arrive after their sending round. In each round, all messages from senders other than $p$ arrive on time. The messages from $p$ that arrive on time form a prefix of its sends, possibly empty. If all arrive on time, the round is failure-free. Otherwise, the protocol sees exactly what it would see if $p$ crashed just before its first omitted send.

The theorems at the top of this post follow from Claims 1 and 2 and the existence of infinite execution in the mobile delay lock-step model.

## Related work and acknowledgments

Our proof initially followed the [Layered Analysis of Consensus, 2002](http://courses.csail.mit.edu/6.897/fall04/papers/Moses/layering.pdf) by [Moses and Rajsbaum](https://epubs.siam.org/doi/10.1137/S0097539799364006), with simplifications for maintaining just two configurations. Following feedback from [Gafni and Losa](https://dl.acm.org/doi/abs/10.1007/978-3-031-44274-2_6), we adopt the insights of [Time is not a Healer, but it Sure Makes Hindsight 20:20, 2023](https://arxiv.org/abs/2305.02295) which is based on the work of [Volzer, 2004](https://citeseerx.ist.psu.edu/document?repid=rep1&type=pdf&doi=043ac773bfcc3adb84dcdad6e726f2096a742f5b) and maintains just one configuration. 

Ling Ren gives a round by round proof using bivalency in [Section 4.2 of his book](https://github.com/renling/ConsensusAlgorithms/blob/main/ConsensusAlgorithms.pdf).

Gafni and Losa prove an even stronger result, showing that synchronous single mobile crash and asynchronous single crash are equivalent in the sense that they can simulate each other (and showing two additional equivalent models).


## Notes

* The mobile delay adversary is used as a base for reductions to both the mobile crash and the asynchronous case. This highlights how little asynchrony is needed and the deep connection between asynchrony and mobile faults. 
* Compared to the FLP proof via [bi-valency](https://decentralizedthoughts.github.io/2019-12-15-asynchrony-uncommitted-lower-bound/), this proof is more constructive in showing a fair execution. The FLP notion of [bi-valency](https://citeseerx.ist.psu.edu/document?repid=rep1&type=pdf&doi=043ac773bfcc3adb84dcdad6e726f2096a742f5b) may not be the most natural definition for proving these results.
* Compared to the *Almost Same but Failure Free different* notion of our post on [early stopping](https://decentralizedthoughts.github.io/2024-01-28-early-stopping-lower-bounds/), here we maintain just one configuration instead of two. However, the proofs are very similar. It currently seems that early stopping needs to maintain two configurations because it needs to reason about a configuration that is one round in the future.
* The constructive round by round nature of this proof approach shows that all the adversary needs to do is guess the pivot and its action (which can be done with probability $1/2n$ each round). This implies that any protocol—even a randomized one, or one that uses cryptographic techniques—that runs for at most $c$ rounds must have an error probability of at least $(2n)^{-c} (1/2)$.

* *Multiple messages per recipient.* Lemma 2 still holds. In Case 2, list $p$'s messages to other parties from $S$ through round $t$ in send order. In $D_j$, deliver the first $j$ at the end of round $t$ and the rest at the end of round $t+1$. For some $j$, $val(D_{j-1})\neq val(D_j)$. Only the recipient of the $j$th message sees a difference, so take that party as $q$.

* This post is part of our collection of lower bounds. See the [Lower Bounds chapter](https://decentralizedthoughts.github.io/2026-06-28-chapter-lower-bounds/) for more results and proof techniques.

## Acknowledgments

We would like to thank Tim Roughgarden for insightful comments and for finding and fixing a major error in a previous version of the proof of Lemma 2.

Please leave comments on [Twitter](https://x.com/ittaia/status/1772026991111217657).
