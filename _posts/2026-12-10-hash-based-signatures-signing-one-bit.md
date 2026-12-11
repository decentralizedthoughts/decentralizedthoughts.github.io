---
title: "Hash Based Signatures: Signing One Bit"
author: Ittai Abraham, Dan Boneh, Gilad Stern
date: 2026-12-10 00:00:00 -0500
tags:
  - cryptography
  - signatures
continue_reading:
  - /2026-12-11-hash-based-signatures-signing-a-message-once/
---

Alice must decide whether to approve or reject a public proposal. Her decision may pass from person to person. How can we guarantee that the bit received is the one Alice decided on?

Before deciding, Alice generates a **secret key** and a corresponding **public key**. She publishes the public key and later uses her secret key to sign her chosen bit. Now anyone who receives the bit and signature can use Alice’s public key to check that she signed that bit.

This is the first post in our series on hash based signatures. We develop the one bit construction following Section 14.1 of [Boneh and Shoup][book]. This is the basic ingredient of [Lamport signatures][lamport] (watch Leslie Lamport recall how he [devised the scheme][lamport-clip]).

A sufficiently capable quantum computer could break many widely used digital signature schemes (including those based on [factoring or discrete logarithms][shor]). *Hash based signatures* can remain secure if the relevant hash properties hold against computationally bounded adversaries with access to quantum computers. Our eventual goal in this series is to understand the ideas behind [XMSS][xmss], Ethereum’s [leanSig][leansig], [SLH-DSA][fips205], and [SHRINCS][shrincs], a proposed signature scheme for Bitcoin.

## What we need from a hash function

A [hash function][hashes] maps a string of data to a fixed length output called its **hash**. We assume the function is deterministic and efficient to compute.

In this post we need just one property, **one wayness**. Given the hash of a long random string, finding any string of the same length with that hash is computationally infeasible.


**Main claim.** *Correctness*: Whenever Alice signs a bit, her signature passes verification with her public key. *Security*: Assuming one wayness of the hash function, even an attacker who chooses which bit Alice signs and sees the resulting signature cannot feasibly output a valid signature on the other bit.

## Generating the secret key and the public key

Alice independently generates two random strings of an agreed length, $x\_0$ and $x\_1$. Her **secret key** is

$$
(x_0,x_1).
$$

Her **public key** is the pair of hashes

$$
(y_0,y_1),
$$

where

$$
y_0=H(x_0)\quad\text{and}\quad y_1=H(x_1).
$$


## Signing by revealing the chosen secret

To sign a bit $b$, Alice simply reveals $x\_b$.

## Verifying a signature

The recipient hashes the signature and checks that the result equals $y\_b$. This check passes because Alice set $y\_b=H(x\_b)$ when she generated her public key.

## Why is the other bit hard to forge?

Suppose Alice signed $1$. An attacker trying to forge a signature on $0$ must find a string whose hash is $y\_0$. Note that the revealed string $x\_1$ was chosen independently of $x\_0$.

Given only $y\_0$, we can sample $x\_1$ ourselves, compute $y\_1=H(x\_1)$, and give the attacker the public key $(y\_0,y\_1)$ and the signature $x\_1$ on $1$. This is exactly what it would see if Alice signed that bit. So every time the attacker forges a signature on $0$, it gives us a string whose hash is $y\_0$. This allows us to use the attacker to show that $H$ is not one way.

But if we assume that $H$ is one way, then no such attacker can exist. Note that we do not know how to prove that any hash function is one way. In fact, such a proof would be a major breakthrough, bigger than any result we have seen so far. It would imply $P \ne NP$ and go much further by showing [average-case hardness][five-worlds].

All that we can show in a proof of security for a scheme that is based on using a cryptographic hash function, and what we show in this post, is a **reduction**. We show that any efficient way to forge Alice’s signature on the other bit would also give us an efficient way to break the one wayness assumption.

## What comes next

In this post, we showed a one time signature for a single bit. In the [next post](/2026-12-11-hash-based-signatures-signing-a-message-once/), we show how to sign a large message. Later posts will use hash chains (aka Winternitz chains) to reduce signature sizes, and [Merkle trees][merkle] to authenticate many signing keys with one short public key.

## Technical details

### Signature algorithms

Let $\lambda$ be the **security parameter**. Each of Alice’s two secret strings will be of $\lambda$ bits. The notation $1^\lambda$ denotes a string of $\lambda$ ones.

A signature scheme for bit messages consists of three algorithms:

$$
\begin{aligned}
\mathsf{KeyGen}(1^\lambda)&\longrightarrow (sk,pk),\\
\mathsf{Sign}\Bigl(sk,\ b \in \{0,1\}\Bigr)&\longrightarrow \sigma,\\
\mathsf{Verify}(pk,b,\sigma)&\longrightarrow \{0,1\}.
\end{aligned}
$$

The *randomized* key generation algorithm outputs a secret key $sk$ and a public key $pk$. The signing algorithm uses the secret key to output a signature. The verification algorithm uses the public key and returns $1$ if the bit and signature are valid relative to the public key.


We say an algorithm is **efficient** if its running time is bounded by a fixed polynomial in $\lambda$ for all choices of the random bits. For the security proof to work, we need key generation, signing, and verification to be efficient.


### Required properties: correctness and one time unforgeability

**Correctness** requires that, for every key pair $(sk,pk)$ that key generation outputs and every $b\in\lbrace 0,1\rbrace$, a signature generated by $sk$ passes verification relative to $pk$.

$$
\Pr\!\left[\mathsf{Verify}(pk,b,\mathsf{Sign}(sk,b))=1\right]=1.
$$

The probability here is over any randomness used by signing.

#### One time unforgeability

The adversary receives the public key $pk$ and may request a signature on at most one message $m$ of its choice. One time unforgeability means that it is computationally infeasible for the adversary to output a valid signature on a message $m^\*$ it has not asked to have signed.

In the special case of this post, the message space is $\lbrace 0,1\rbrace$. In the experiment below, we use $b$ for the requested bit and $b^\*$ for the bit in the proposed forgery.




More precisely, we model the attacker as an efficient algorithm $\mathcal A$. For a security parameter $\lambda$, consider the following *signature experiment*.

1. Generate $(sk,pk)\leftarrow\mathsf{KeyGen}(1^\lambda)$ and give $(1^\lambda,pk)$ to $\mathcal A$. Initialize $Q=\varnothing$, the set of requested bits.
2. After seeing $pk$, the adversary may make at most one signing request, on a bit $b\in\lbrace 0,1\rbrace$. Return $\sigma\leftarrow\mathsf{Sign}(sk,b)$ and set $Q=\lbrace b\rbrace$.
3. The adversary outputs a bit $b^\*$ and a proposed signature $\sigma^\*$.

The adversary’s probability of winning is

$$
\operatorname{ForgeProb}_{\mathcal A}(\lambda)
:=\Pr\!\left[b^*\in\{0,1\},\ b^*\notin Q,\ \mathsf{Verify}(pk,b^*,\sigma^*)=1\right].
$$

The probability is over the randomness of key generation, signing, and the adversary. Note that the adversary can choose its request after seeing the public key.

A probability $\mu(\lambda)$ is **[negligible][book-negligible]** if, for every constant $d>0$, $\mu(\lambda)<1/\lambda^d$ for all sufficiently large $\lambda$.

For example, $2^{-\lambda}$ is negligible, whereas $1/\lambda$ is not.


A signature scheme is **one time unforgeable** if, for every efficient adversary $\mathcal A$, $\operatorname{ForgeProb}\_{\mathcal A}(\lambda)$ is negligible as a function of $\lambda$.


### Can we prove one time unforgeability?


Unfortunately, we currently do not know of any public key signature scheme that we can prove is **one time unforgeable**. As we said above, such a proof would be a major breakthrough! Clearly this also implies that for the specific scheme above, we don’t know of any specific hash function $H$ for which we can prove that this scheme is one time unforgeable.


What we can do is a reduction: prove that some property of the hash function implies our signature scheme is *one time unforgeable*. For this we will formally define the property we require from the hash function: one wayness.


### The one wayness assumption on the hash family

Let $(H\_\lambda)\_{\lambda\geq1}$ be a family of public functions $H\_\lambda:\lbrace 0,1\rbrace^\lambda\to\lbrace 0,1\rbrace^\lambda$, where $\lbrace 0,1\rbrace^\lambda$ is the set of all strings of $\lambda$ bits. A single algorithm computes $H\_\lambda(x)$ in time polynomial in $\lambda$.

For an inverter $\mathcal I$ and security parameter $\lambda$, consider the following *inversion experiment*.

1. Sample $X$ uniformly from $\lbrace 0,1\rbrace^\lambda$ and compute $y=H\_\lambda(X)$.
2. Give $(1^\lambda,y)$ to $\mathcal I$.
3. The inverter outputs a proposed preimage $X^{\prime}$.

The inverter’s probability of winning is

$$
\operatorname{InvertProb}_{\mathcal I}(\lambda)
:=\Pr\!\left[X'\in\{0,1\}^\lambda,\ H_\lambda(X')=y\right].
$$

The probability is over the uniform choice of $X$ and the inverter's randomness. Any matching preimage counts, even if $X^{\prime}\neq X$.

The hash family $(H\_\lambda)\_{\lambda\geq1}$ is *one way* if, for every efficient inverter $\mathcal I$, $\operatorname{InvertProb}\_{\mathcal I}(\lambda)$ is negligible as a function of $\lambda$.



### The construction

**KeyGen.** Independently sample uniform $x\_0,x\_1\in\lbrace 0,1\rbrace^\lambda$ and return

$$
sk=(x_0,x_1),\qquad
pk=(y_0,y_1)=(H_\lambda(x_0),H_\lambda(x_1)).
$$

**Sign.** On input $sk=(x\_0,x\_1)$ and $b\in\lbrace 0,1\rbrace$, return $\sigma=x\_b$.

**Verify.** On input $pk=(y\_0,y\_1)$, $b$, and $\sigma$, accept exactly when

$$
b\in\{0,1\},\qquad \sigma\in\{0,1\}^\lambda,\qquad H_\lambda(\sigma)=y_b.
$$

**Correctness.** Signing returns $x\_b$, and key generation sets $y\_b=H\_\lambda(x\_b)$, so verification accepts. Correctness holds for every choice of the hash family.

### Proving one time unforgeability assuming a one way hash function


If an efficient attacker can forge a signature with non-negligible probability, we will use it to invert the hash with non-negligible probability. One wayness rules out such an efficient inverter. We call this use of a forger to build an inverter a *security reduction*.

**Theorem.** If the hash family $(H\_\lambda)\_{\lambda\geq1}$ is one way, then the signature scheme above is one time unforgeable.


To prove this we will construct a protocol $\mathcal R^{\mathcal A}$ that is an algorithm running $\mathcal R$ with black box access to $\mathcal A$. Here, this means that $\mathcal R$ supplies the inputs and sees the outputs from $\mathcal A$ but does not see $\mathcal A$'s code or internal state.

**Lemma.** There is a randomized reduction $\mathcal R$ such that, for every efficient adversary $\mathcal A$, the inverter $\mathcal I=\mathcal R^{\mathcal A}$ runs $\mathcal A$ once as a black box and performs only polynomial additional work. For every $\lambda$,

$$
\operatorname{InvertProb}_{\mathcal I}(\lambda)\geq\tfrac12\,\operatorname{ForgeProb}_{\mathcal A}(\lambda).
$$



**Proof.** Fix an efficient adversary $\mathcal A$. We construct an inverter $\mathcal I=\mathcal R^{\mathcal A}$. Roughly speaking, the inverter wants to use the adversary to forge on the bit whose public hash is the inversion challenge.

The inverter receives a challenge $y=H\_\lambda(X)$ without knowing $X$. It samples a uniform bit $c$, sets $y\_c=y$, and independently samples $x\_{1-c}$ uniformly from $\lbrace 0,1\rbrace^\lambda$. It computes $y\_{1-c}=H\_\lambda(x\_{1-c})$ and gives $(1^\lambda,(y\_0,y\_1))$ to the adversary.

| Challenge position | Public key supplied | Signing request the inverter can answer | Forgery that inverts $y$ |
| --- | --- | --- | --- |
| $c=0$ | $(y,H\_\lambda(x\_1))$ | Bit $1$, returning $x\_1$ | Bit $0$ |
| $c=1$ | $(H\_\lambda(x\_0),y)$ | Bit $0$, returning $x\_0$ | Bit $1$ |

If the adversary requests a signature on $1-c$, the inverter returns $x\_{1-c}$. If it requests a signature on $c$, the inverter stops and reports failure: it does not know a preimage of $y$. If the adversary outputs a valid signature $\sigma^\*$ on $c$, the inverter returns $\sigma^\*$. Verification guarantees that $H\_\lambda(\sigma^\*)=y$. In every other case, the inverter reports failure.

Observe that $\mathcal R$ is the same for every $\mathcal A$: it runs the adversary once and does polynomial work, so $\mathcal I$ is efficient whenever $\mathcal A$ is efficient.

#### How often does the inverter succeed?

Let $p\_0$ be the probability that the adversary forges a signature on $0$ in the usual signature experiment, and let $p\_1$ be the probability that it forges on $1$. Its total forgery probability is $p\_0+p\_1$.

Can the adversary tell which public hash is the inverter’s challenge? The challenge is the hash of a uniformly random secret. The inverter computes the other hash from a second, independently chosen uniform secret. So whether the inverter puts the challenge first or second, the ordered pair $(y\_0,y\_1)$ has exactly the same distribution. Even with unlimited computation, the adversary cannot guess the challenge position from the public key with probability greater than $1/2$.

Suppose the inverter puts its challenge $y$ in position $0$. Consider any run of the usual signature experiment in which the adversary forges on $0$. If it asked for a signature, it must have asked for one on $1$. The inverter knows $x\_1$, so it can give exactly the answer Alice would give. If there was no request, the public key is all the adversary saw. In either case, with the same public key and random choices, the adversary outputs the same forgery $\sigma^\*$. Since it verifies on $0$, we have $H\_\lambda(\sigma^\*)=y\_0=y$.

Thus, when the inverter puts its challenge in position $0$, it succeeds with probability at least $p\_0$. By the same argument, when it puts the challenge in position $1$, it succeeds with probability at least $p\_1$. Since $c$ is uniform,

$$
\operatorname{InvertProb}_{\mathcal I}(\lambda)
\geq \frac{p_0+p_1}{2}
= \frac{\operatorname{ForgeProb}_{\mathcal A}(\lambda)}{2}.
$$

If the hash family is one way, this efficient inverter succeeds with negligible probability. The adversary’s forgery probability is at most twice that probability, so it too is negligible. This proves one time unforgeability.

[hashes]: https://decentralizedthoughts.github.io/2020-08-28-what-is-a-cryptographic-hash-function/
[merkle]: https://decentralizedthoughts.github.io/2020-12-22-what-is-a-merkle-tree/
[book]: https://toc.cryptobook.us/book.pdf#page=600
[lamport]: https://lamport.azurewebsites.net/pubs/pubs.html#dig-sig
[lamport-clip]: https://x.com/a16zcrypto/status/2074223608894017861
[fips205]: https://csrc.nist.gov/pubs/fips/205/final
[xmss]: https://www.rfc-editor.org/rfc/rfc8391.html
[leansig]: https://github.com/leanEthereum/leanSig
[shor]: https://arxiv.org/abs/quant-ph/9508027
[shrincs]: https://github.com/SHRINCS/shrincs-bip/blob/main/SHRINCS.md
[five-worlds]: https://www.cs.columbia.edu/~tal/3261/Impagliazzo5worlds.pdf#page=1
[book-negligible]: https://toc.cryptobook.us/book.pdf#page=44
