---
title: "Post-Quantum Bitcoin Without a Soft Fork: Introspection Signatures and the Distance Puzzle"
date: 2026-12-07 18:00:00 -05:00
tags:
- cryptography
- bitcoin
author: gets, Ben Fisch, Benedikt Bünz
---

*This post is based on our paper, [Practical Quantum-Safe Bitcoin Without Soft Forks](https://github.com/EspressoSystems/PQSB/blob/main/Paper/introspection-pqsb.pdf) ([code and Lean 4 proofs](https://github.com/EspressoSystems/PQSB)).*

## Why hash functions, and why now?

Last week (December 2, 2026), the NSA, CISA, and the Office of the National Cyber Director released a joint statement disclosing that frontier AI labs had alerted the U.S. government to AI-assisted mathematical breakthroughs affecting certain cryptographic assumptions—paired with an urgent NSA advisory to accelerate the transition to post-quantum cryptography. The agencies emphasized that active encryption has not been broken overnight. Still, the message for cryptographers and systems builders is hard to miss: the safety margin on algebraic cryptography is compressing from *both* directions—steady progress in quantum hardware on one side, and AI-accelerated cryptanalysis on the other.

When algebraic assumptions look less comfortable—whether elliptic curves, factoring, or even newer structured lattices—cryptography falls back to its most conservative bedrock: **cryptographic hash functions**. Hash functions carry no algebraic group or lattice structure to exploit. Classic hash-based one-time signatures like **Lamport**, **Winternitz**, and **HORS** rely on nothing beyond preimage resistance, and even quantum computers gain at most a quadratic (Grover) query speedup rather than an exponential (Shor) break.

For most internet protocols, migrating to hash-based or post-quantum signatures is a software update. For **Bitcoin**, it is a governance problem. Hundreds of billions of dollars sit behind elliptic-curve signatures (ECDSA and Schnorr on `secp256k1`), and changing Bitcoin's consensus rules via a soft fork takes years of design, debate, and activation.

This raises a natural cryptographic puzzle: **can you construct practical, hash-based, post-quantum signatures on Bitcoin *today*, without changing a single consensus rule?**

At first glance, the answer looks like "yes, trivially"—and at second glance, "no, impossible." Let's see why.

---

## Bitcoin Script and the missing primitive: introspection

If you haven't worked with Bitcoin's transaction layer before, here is the 30-second model. Bitcoin does not use accounts; coins live in discrete **unspent transaction outputs (UTXOs)**. Each output contains a small program written in **Bitcoin Script**—a deliberately minimal, non-Turing-complete stack language with no loops. To spend a coin, the owner broadcasts a transaction supplying a **witness** (initial stack items). Every node executes the script on that witness and accepts the spend iff the script terminates with `true` on top of the stack.

Remarkably, Bitcoin Script *already has* cryptographic hash opcodes: `OP_SHA256`, `OP_RIPEMD160`, `OP_HASH160` ($\operatorname{RIPEMD160} \circ \operatorname{SHA256}$), and `OP_SHA1`, along with equality checks and basic stack manipulation. Checking a Lamport or HORS opening—hashing a revealed preimage and comparing it against a hardcoded commitment—takes two instructions.

So why can't we just write a Lamport verifier in Bitcoin Script and call it a day?

Because Bitcoin Script has **no introspection**: a script never sees the transaction it is authorizing. The transaction bytes $M$—which outputs get paid, how much, and to whom—are *not* pushed onto the stack. Suppose you lock a coin behind a Lamport public key by hardcoding 512 hash commitments and checking that the witness opens 256 of them. The script can verify that you know 256 secret preimages, but it has no way to hash the transaction $M$ and check that the *indices* you opened match $H(M)$. The instant you broadcast those preimages to spend your coin, any miner or eavesdropper can copy your exact witness onto a *different* transaction $M^\ast$ sending the coin to themselves.

There is **only one** place in all of Bitcoin Script where the spending transaction $M$ ever enters execution: the elliptic-curve signature opcode `OP_CHECKSIG`. Under the hood, `OP_CHECKSIG` hashes the transaction $M$ into a 256-bit digest $z = H(M)$ and runs ECDSA verification against a public key and signature popped from the stack.

Wait—if a quantum attacker (or an algebraic breakthrough) completely breaks ECDSA, isn't `OP_CHECKSIG` useless?

Not quite! Even if discrete logarithms are free, `OP_CHECKSIG` still evaluates a **deterministic, transaction-dependent algebraic relation** on $z = H(M)$ and stack data. Earlier work—[Binohash](https://robinlinus.com/binohash.pdf), [QSB](https://github.com/avihu28/Quantum-Safe-Bitcoin-Transactions), and [PQB](https://github.com/fireblocks-labs/pqb/blob/main/whitepaper/PQB.pdf)—showed that this is enough in principle to build hash-based spends without a soft fork, though at heavy computational cost (from ~3,100 GPU-hours in QSB down to ~8 GPU-hours in PQB, and only in nonstandard scripts that default Bitcoin nodes refuse to relay).

To make this both clean to analyze and orders of magnitude faster, it helps to step back from Bitcoin entirely and isolate the underlying cryptographic primitive.

---

## Introspection signatures: signing through a black-box puzzle

Abstract away Bitcoin Script and consider the following stripped-down setting.

Suppose a verifier can check a **base one-time signature scheme** $\Pi = (\mathsf{KeyGen}, \mathsf{Sign}, \mathsf{Verify})$ on arbitrary short strings (which we call *selections*), but has **no direct access to the message $M$**. Instead, the verifier can only query a public **puzzle oracle**

$$
P\bigl((M, \rho), \sigma\bigr) \in \{0, 1\},
$$

modeled as a random oracle that outputs $1$ independently with probability $p$ on each fresh input. Notice that $P$ takes both the message $M$ (with a nonce $\rho$) and a base signature $\sigma$, while $\Pi$ never sees $M$ at all.

How do we turn $(\Pi, P)$ into a one-time signature scheme on $M$?

An **introspection signature** with $k$ *slots* works as follows:

* **KeyGen:** Sample $k$ independent base key pairs $(\mathrm{pk}_1, \mathrm{sk}_1), \dots, (\mathrm{pk}_k, \mathrm{sk}_k)$.
* **Sign($M$):** Sample a fresh random nonce $\rho$. For each slot $i = 1, \dots, k$ in sequence:

    1. Repeatedly pick a random selection $n_i$, sign it locally as $\sigma_i \leftarrow \mathsf{Sign}(\mathrm{sk}_i, n_i)$, and evaluate $P((M,\rho), \sigma_i)$.
    2. As soon as $P((M,\rho), \sigma_i) = 1$, keep $(n_i, \sigma_i)$ and move to slot $i+1$. Discard every failed attempt (never revealing those signatures).
    3. If slot $i$ hits an attempt cap without passing, abort and restart with a fresh nonce $\rho$.

* **Verify($M, \rho, (n_1,\sigma_1), \dots, (n_k,\sigma_k)$):** Accept iff $\mathsf{Verify}(\mathrm{pk}_i, n_i, \sigma_i) = 1$ and $P((M,\rho), \sigma_i) = 1$ for every $i \in [k]$.

### Why the signer wins: sequential vs. simultaneous coin flips

The asymmetry between signer and forger is remarkably simple:

* **The signer flips $k$ biased coins sequentially.** Changing $n_i$ refreshes slot $i$'s puzzle without touching any other slot, so solving all $k$ slots takes **additive** work: roughly $k / p$ puzzle evaluations.
* **The forger must flip all $k$ coins simultaneously.** After seeing one honest signature on $M$, the forger holds only a *single* valid base signature $\sigma_i$ per slot. Short of breaking $\Pi$, the only input it can change to forge on a new message $M^\ast \ne M$ is $(M^\ast, \rho^\ast)$—which re-randomizes all $k$ puzzles at once. Each attempt succeeds with probability only $p^k$, forcing **multiplicative** work: roughly $p^{-k}$ evaluations!

For example, with $k = 4$ slots and $p = 2^{-31}$, the signer does only $\approx 4 \cdot 2^{31} = 2^{33}$ local trials, while a forger faces $p^{-4} = 2^{124}$ work!

In our paper, we prove (and machine-check in Lean 4) that for a single signing round against a forger making $Q$ puzzle queries,

$$
\mathrm{Adv}^{\mathrm{1\text{-}uf}} \;\le\; (Q+1)\,p^k \;+\; \frac{k^2}{p}\,\mathrm{Adv}^{\mathrm{1\text{-}suf}}_{\Pi}(\mathcal{B}^*) \;+\; \frac{k}{p\,2^\nu},
$$

where $\nu$ is the selection length, and retrying on failed rounds adds a $1/\theta$ factor (where $\theta$ is the per-round success probability) plus a standard nonce-collision term $\approx Q/2^\eta$ for an $\eta$-bit nonce.

One crisp cryptographic subtlety jumps right out of that bound: the base scheme $\Pi$ must be **strongly** unforgeable (`1-suf`), not merely existentially unforgeable. If a forger could maul a released signature $\sigma_i$ into even $\mu_i$ distinct valid signatures on the same selection, it could test $\mu = \prod_i \mu_i$ combinations for every message $M^\ast$—or, if $\mu_i$ were unbounded, grind slot $i$ independently just like the signer!

---

## Adapting introspection signatures to Bitcoin Script

Unfortunately, Bitcoin Script won't even give us the idealized puzzle $P((M,\rho), \sigma_i)$ directly: Script cannot hash a witness string $\sigma_i$ together with the transaction $M$. To instantiate the paradigm in Script, we relax the abstraction in three clean ways (proved together in our general Script unforgeability theorem, also formalized in Lean):

1. **Predicates with separate signer and forger probabilities ($\theta_0$ vs. $\alpha$).** Instead of feeding $\sigma_i$ into a random oracle with $M$, `OP_CHECKSIG` gives the script a transaction digest $z_i = H_i(M, \rho)$ and evaluates a predicate $P_i(z_i, n_i, w_i)$ linking $z_i$ to a committed secret selected by $n_i$. Even if the signer cannot vary $z_i$ independently per slot, holding a pool of $N$ committed secrets lets the signer test a single digest against *all $N$ secrets at once* (succeeding with probability $\theta_{0,i}$), whereas a forger holding only the disclosed secret(s) passes with probability $\alpha_i \ll \theta_{0,i}$. This **selection factor** $\theta_{0,i}/\alpha_i$ gives a *second* exponential source of signer advantage: opening $h$ entries from a pool of $N$ gives up to $\binom{N}{h}$ (or even $N!/(N-h)!$ if ordered) advantage in a single slot!
2. **Malleable multi-time base signatures (bounded variants $\mu$).** In Script, the base scheme is a **commit-and-reveal** scheme over a list of hash commitments $C_e = H_{\mathrm{com}}(x_e)$ (or short hash chains)—essentially HORS without a message digest. Once $h$ entries from a shared pool are opened, a forger *can* maul the signature without breaking any hash function—for instance, by permuting the $h$ disclosed openings into $h!$ different slot orders, or by hashing a revealed chain link forward. Rather than forbidding all malleability, we formalize the exact set $\mathsf{Mall}(\mathrm{pk}, \tau)$ of valid "variants" derivable from answered requests $\tau$ and require its size to be bounded by $\mu$. Keeping $\mu$ tiny—ideally $\mu = 1$—prevents malleability from eroding security.
3. **Simulating the signer's search ($\Gamma$-simulatability).** Because the signer *searches* for a nonce/selection that passes the puzzle instead of picking a random selection, the released openings depend slightly on the challenge digests. To reduce security cleanly to the base commit-and-reveal scheme (whose unforgeability holds in the random-oracle model for both plain commitments and hash chains), we show that a simulator knowing *only the public key* can sample a matching `(selection, challenge)` distribution up to a small multiplicative overhead $\Gamma$ (with $\Gamma = 1$ for single-challenge slots, and $\Gamma \approx 5.4$ in our multi-slot construction).

Both prior schemes (QSB, PQB) and both of our new constructions are instances of this single framework.

---

## The distance puzzle: taking elliptic curves out of the search loop

So how do we actually build a predicate $P(z, s, w)$ inside Bitcoin Script—using `OP_CHECKSIG`—that:

1. requires **no elliptic-curve arithmetic** during the signer's brute-force search, and
2. remains **unconditionally sound** even against a quantum adversary who can solve elliptic-curve discrete logarithms instantaneously?

This is our **distance puzzle**.

Fix the secp256k1 group order $q$ and the constant $\kappa = 2^{-1} \bmod q$. Define the public curve point

$$
R = \kappa G, \qquad r = x(R).
$$

(As a famous Bitcoin quirk, $R = \frac{1}{2}G$ has an unusually small $x$-coordinate whose DER encoding is only 21 bytes—12 bytes shorter than a generic 33-byte point!)

During key generation, the signer samples $N$ secret scalars $s_1, \dots, s_N \in \lbrace L+1, \dots, (q-1)/2 - L \rbrace$ (low-$s$ values bounded away from $0$ and $q/2$ by $L$) and commits in the script to the hash of each encoded ECDSA signature $\Sigma_j = (r, s_j)$.

Now suppose a transaction induces **two** sighash digests $(z_0, z_1)$! Define the modular challenge difference

$$
d \;=\; \frac{z_0 - z_1}{\kappa} \bmod q \;=\; 2(z_0 - z_1) \bmod q,
$$

and write $\lvert d \rvert \in \lbrace 0, \dots, (q-1)/2 \rbrace$ for the absolute value of its centered representative in $\lbrace -(q-1)/2, \dots, (q-1)/2 \rbrace$. For a threshold $L \ll q$, the **ideal distance predicate** is a single integer inequality asking whether $\lvert d \rvert$ lands within nonzero distance $L$ of $s$:

$$
0 < \bigl|\,|d| - s\,\bigr| \le L.
$$

### Checking modular distance with four `OP_CHECKSIG` calls

How can Bitcoin Script—which doesn't even have 256-bit arithmetic—verify that $0 < \bigl\lvert \lvert d \rvert - s \bigr\rvert \le L$?

The witness supplies two *fresh, untrusted* ephemeral public keys $A, B$ and one *short* witness signature $T = (r, t)$ with $1 \le t \le L$. Script checks **four** ECDSA signatures across the two transaction digests $(z_0, z_1)$:

| Signature | Public key | Digest |
|---|---|---|
| $\Sigma = (r, s)$ (hash-committed) | $A$ | $z_1$ |
| $\Sigma = (r, s)$ (hash-committed) | $B$ | $z_0$ |
| $T = (r, t)$ (witness, length-capped) | $A$ | $z_0$ |
| $T = (r, t)$ (witness, length-capped) | $B$ | $z_1$ |

Watch what happens to the untrusted public key $A$. Because the only curve points with $x$-coordinate $r$ are $+R$ and $-R$, the two ECDSA verification equations under $A$ assert:

$$
z_1 G + r A = e s R \qquad\text{and}\qquad z_0 G + r A = a t R
$$

for signs $e, a \in \lbrace -1, 1 \rbrace$. **Subtract the first equation from the second—the untrusted public key $A$ cancels out completely!**

$$
(z_0 - z_1) G \;=\; (a t - e s) R.
$$

Recalling $R = \kappa G$ and $d = (z_0 - z_1)/\kappa \bmod q$, this forces

$$
d + e s \equiv a t \pmod q.
$$

Since $1 \le t \le L$ and $s \in \lbrace L+1, \dots, (q-1)/2 - L \rbrace$, there is no wraparound modulo $q$: $\lvert d \rvert = s - eat$, so $0 < \bigl\lvert \lvert d \rvert - s \bigr\rvert = t \le L$! (Why the twin checks under $B$? They are what kills the $x \ne r$ attack below: eliminating $A$ and $B$ produces a $2 \times 2$ linear system in $(z_0, z_1)$ with determinant $r^2 - x^2 \ne 0$, locking each cheating signature $T=(x,t)$ to only $O(1)$ digest pairs out of $q^2$!)

### Why signing is blazing fast

Notice what the signer has to do during search:

1. Hash a candidate transaction to obtain $(z_0, z_1)$ and compute $\lvert d \rvert$ for $d = 2(z_0 - z_1) \bmod q$.
2. Binary-search its pre-sorted table of $\lbrace s_1, \dots, s_N \rbrace$ to see if any entry satisfies $0 < \bigl\lvert \lvert d \rvert - s_j \bigr\rvert \le L$.

**Zero elliptic-curve operations happen in the search loop.** Once a winning match $s_j$ is found, the signer sets $t = \bigl\lvert \lvert d \rvert - s_j \bigr\rvert$ (choosing $e = -1$ if $d$'s centered representative is positive and $e = 1$ if negative) and recovers the two ephemeral public keys directly as $A = (e s_j R - z_1 G)/r$ and $B = (-e s_j R - z_0 G)/r$—a single curve operation at the very end, with no discrete logarithms needed.

### Why Shor's algorithm gives zero advantage

There is one subtle catch when implementing this in Bitcoin Script. Script has `OP_SIZE`, which checks the **total DER byte length** $\lvert T \rvert = D$ of the short signature $T$ (tuning $L$ in steps of 256, i.e., 8 bits per byte)—but Script *cannot* parse $T$ to verify that $T$'s $x$-coordinate is actually our fixed $r$!

What if a quantum attacker with an instant discrete-log oracle cheats by forging a short signature $T = (x, t)$ using some *other* tiny $x \ne r$ (or a non-canonical sighash flag) so that $x$ and $t$ together still fit inside $D$ bytes?

Our **Lemma 1** analyzes this *relaxed* Script predicate directly by counting all pairs $(x, t)$ whose DER encoding has length $D$ and all 256 sighash flags—**with zero computational assumption on discrete logarithms**. For every relevant byte cap $D$, the relaxed acceptance probability over uniform digests $(z_0, z_1)$ is at most $p_D + \Delta_D$, where the cheating slack $\Delta_D$ is roughly **$2^{-75}$ times smaller** than the intended $p_D$ (for example, at $D = 56$, $p_{56} \approx 2^{-31}$ while $\Delta_{56} \approx 2^{-105.97}$). Even an unbounded elliptic-curve discrete-log oracle cannot meaningfully beat $p_D$.

Finally, every spend also includes an ordinary ECDSA co-signature, making the lock **hybrid**: breaking it requires breaking *both* standard ECDSA and the hash-based distance lock.

---

## Two concrete Bitcoin constructions: trading relayability for security and speed

Instantiating our framework and the distance puzzle on real Bitcoin yields two constructions with complementary trade-offs:

### 1. PQSB-segwit: standard mempool relay, lower in-flight security, longer signing

Modern Bitcoin nodes enforce standardness rules on P2P relay, most cleanly met by **SegWit v0 (P2WSH)** outputs (capped at 3,600 script bytes and 201 counted operations). However, SegWit removes a legacy quirk (`FindAndDelete`) that allows independent per-slot digests—so all $h = 8$ distance positions must be solved together in a single nonce search over a shared pool of $N = 113$ commitments.

Naive pool opening would leak $8! = 40,320$ valid permutations ($\mu = 8!$), throwing away over 15 bits of security. To reclaim those bits inside the 201-op budget, we reuse each `OP_HASH160` commitment as a **two-link hash chain** ($\operatorname{RIPEMD160}(\operatorname{SHA256}(\Sigma))$): along with the 8 full scalar openings, the script derives 3 **multi-position pin** indices arithmetically from the chosen positions (checking each pin before the positions it binds so the fetched stack indices are reused) and verifies only their 32-byte intermediate SHA-256 tags via `OP_RIPEMD160`. The signer releases a spend only when the resulting 8 openings and 3 tags have a *unique* valid arrangement ($\mu = 1$).

* **Pros:** Fits inside standard **P2WSH relay policy** (2,686-byte witness script, 201 ops, 43-byte funding output, ~1,222 vB spend) — **broadcasts through the ordinary Bitcoin mempool** without special miner deals.
* **Trade-offs:** Lower **in-flight** security (once a spend is broadcast and awaiting confirmation) and slower signing (expected times projected from measured search rates):
    * **88-bit in-flight security** (~150-bit at rest): signs in **~8.8 seconds** on an RTX 5090 (**~5.6 minutes** on an Apple M3 laptop).
    * **96-bit in-flight security** (~150-bit at rest): signs in **~37 minutes** on an RTX 5090 (~24 hours on an Apple M3 laptop).
    * *Laptop benchmark note:* Laptop times use an Apple M3 MacBook Pro running its integrated GPU and 8 CPU cores (with ARMv8 SHA-256 instructions) together; on the M3 GPU alone, 88-bit signing projects to ~14 minutes.
    * Note that in-flight security applies *only* during the ~10-minute confirmation window (before spending, coins sit behind ~150-bit hash preimage security plus a 256-bit P2WSH script hash). Even at 88 bits, forging one spend costs roughly 1,000 blocks (~1 week) of the *entire* Bitcoin network's SHA-256 hashpower; at 96 bits, roughly 5 years of the entire network.
    * *Validation:* We verified the 113-commitment lock end-to-end on regtest (mempool relay, mining, and Bitcoin Core consensus-library checks), and validated our expected-runtime model and Bitcoin mainnet P2WSH spends against a prior version of the SegWit scheme.

### 2. PQSB-legacy: high security and laptop-speed signing, sent directly to a miner

In **legacy bare Script** (up to 10,000 bytes, 201 ops), `OP_CHECKMULTISIG`'s historical `FindAndDelete` rule removes matched witness pushes from the script before hashing the transaction. That quirk lets us build $k = 4$ slots where slots 1–3 each select a small disjoint subset from a shared 3-link auxiliary hash chain ($\operatorname{RIPEMD160} \circ \operatorname{SHA256}^2$), giving each slot $\approx 2^{26}$ independent challenges per nonce while locking malleability to $\mu = 1$! This unlocks the full additive-vs.-multiplicative advantage of introspection signatures.

* **Pros:** Full **124-bit** (up to 140-bit) classical security and fast generation — at 124 bits, signing takes **under 1 second** on an RTX 5090 and **~20 seconds on an ordinary Apple M3 laptop** (~1,795 vB spend).
* **Trade-offs:** The ~10 KB bare funding script exceeds Bitcoin Core's default mempool standardness policy, so transactions are not relayed by default peers and must be submitted directly to a cooperating miner (we mined our 124-bit mainnet demonstration with MARA Pool).

---

## Machine-checked proofs and takeaway

Because security proofs over adaptive random-oracle games, malleable base schemes, and subtle ECDSA corner cases are notoriously error-prone, we formalized the core theory in **Lean 4** (standard axioms only):

* **Game-based security (`introspection-lean`, using VCVio):** Theorem 1 (single-round introspection signatures), Corollary 1 (retrying signer, including cap-independent bounds), Proposition 1 for *both* plain commitments and arbitrary-length hash chains, and Theorem 2 (Script introspection unforgeability).
* **Counting, ECDSA, and construction bounds (`pqsb-lean`, using Mathlib):** unconditional soundness of the relaxed distance predicate (Lemma 1), search simulators (Proposition 3), work bounds (Proposition 2), and the concrete security targets and stack-depth/resource invariants for both PQSB-legacy and PQSB-segwit.

Introspection signatures are not meant to replace a clean post-quantum soft fork on Bitcoin—native PQ opcodes would avoid off-chain grinding, enable reusable addresses, and shrink transactions dramatically. What this work shows is that even in a maximally constrained, non-introspective scripting environment, hash-based post-quantum authorization is already practical today—giving Bitcoin a concrete fallback if quantum hardware or AI-driven cryptanalysis moves faster than consensus.
