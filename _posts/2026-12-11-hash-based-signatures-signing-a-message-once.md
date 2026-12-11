---
title: "Hash Based Signatures: Signing a Message Once"
author: Ittai Abraham, Dan Boneh
date: 2026-12-11 15:55:29 -0500
tags:
  - cryptography
  - signatures
background:
  - /2026-12-10-hash-based-signatures-signing-one-bit/
---

In our [previous post][post1], Alice signed a single bit. Now she wants to sign a large message. Can her keys and signature stay the same size whether the message is one megabyte or one gigabyte?

The idea is simple: Alice first hashes the document to get a fixed size digest and then signs this digest bit by bit using our single bit signature scheme. As in the previous post, we assume the hash function for Alice’s secret strings is one way. For the document hash, we need to assume **[collision resistance][hashes-collisions]**. This means it must be computationally infeasible to find two different documents with the same hash.

**Main claim.** *Correctness.* Whenever Alice signs a document, her signature passes verification with her public key. *Security.* Suppose an attacker chooses a document and gets Alice’s signature on it. Under the two hash assumptions, the attacker cannot feasibly forge a signature on a different document under the same public key. Alice’s keys and signature stay the same size regardless of document length.

## Signing multiple bits

A signature scheme for messages of $\ell$ bits is simply the one bit scheme independently at each position. This is the [Lamport signature scheme][lamport], described in Section 14.1 of [Boneh and Shoup][book-lamport]. For each position, Alice samples two random strings, one for $0$ and one for $1$. All $2\ell$ strings are sampled independently. She keeps the strings secret and publishes their hashes, labeled by position and bit value.

To sign a message, Alice reveals the string for the bit at each position. The recipient accepts if the hash of each string matches the corresponding entry in Alice’s public key.

If an attacker forges a signature on a different message, then at any position where the messages differ, it has produced a valid one-bit signature on the bit Alice did not sign there.

## Hash the document, then sign the hash

If Alice signed a document bit by bit, then its signature would grow with the document size. Alice hashes her document $m$ to get $d=G(m)$, then signs the $\ell$ bits of $d$. The recipient hashes the document they received and uses Alice’s public key to verify the signature on that digest.


## Why this is secure

Suppose an attacker finds two different documents with the same hash. It can ask Alice to sign one, then attach that signature to the other. The recipient computes the same digest for both documents, so the signature passes verification on both. This is why we need collision resistance for $G$.

What if the two documents have different hashes? Then the attacker has forged a signature on a digest Alice never signed. So after one signing request, a successful forgery gives us either a collision in $G$ or a forgery on a new digest. [Section 13.2 of Boneh and Shoup][book-hash-sign] gives the general hash-then-sign construction.

## What comes next

In the next post, we will look at the tradeoff between computation and signature size. Alice will use *hash chains* to sign several bits with one string. A *checksum* will prevent an attacker from forging a signature on a different message simply by hashing farther along the chains. Later, a [Merkle tree][merkle] will let Alice authenticate many one time signing keys under one public key.

## Technical details

### Lamport signatures

Fix a positive message length $\ell=\ell(\lambda)$ that is polynomially bounded in $\lambda$. We use the same hash family $H_\lambda:\lbrace 0,1\rbrace^\lambda\to\lbrace 0,1\rbrace^\lambda$ as in the [one bit construction][post1]. We assume it is *one way*: given the hash of a uniformly random $\lambda$-bit string, an efficient algorithm has only a negligible chance of finding a string with the same hash.

#### The construction

**KeyGen.** On input $1^\lambda$, independently sample uniform $x_{i,b}\in\lbrace 0,1\rbrace^{\lambda}$ for $i\in\lbrace 1,\ldots,\ell\rbrace$ and $b\in\lbrace 0,1\rbrace$. Set $y_{i,b}=H_\lambda(x_{i,b})$ and output

$$
sk=(x_{i,b})_{i,b},\qquad pk=(y_{i,b})_{i,b}.
$$

**Sign.** On input $sk$ and $m=m_1\cdots m_\ell\in\lbrace 0,1\rbrace^{\ell}$, output

$$
\sigma=(x_{1,m_1},\ldots,x_{\ell,m_\ell}).
$$

**Verify.** Reject unless $m\in\lbrace 0,1\rbrace^{\ell}$ and $\sigma=(\sigma_1,\ldots,\sigma_\ell)$ contains $\ell$ strings of $\lambda$ bits. Otherwise accept only if

$$
H_\lambda(\sigma_i)=y_{i,m_i}
\qquad\text{for every }i\in\{1,\ldots,\ell\}.
$$

**Correctness.** Since $\sigma_i=x_{i,m_i}$, the verifier gets $H_\lambda(\sigma_i)=y_{i,m_i}$ at every position.

#### One time unforgeability

We use the [one-time forgery experiment from the previous post][bit-experiment]. After seeing the public key, $\mathcal A$ may ask Alice to sign at most one message. It wins if it produces a valid signature on a message it did not submit for signing.

Write $\operatorname{ForgeProb}^{\mathrm{Lam}}\_{\mathcal A}(\lambda)$ for its probability of winning against Lamport signatures on $\ell$-bit messages, and $\operatorname{ForgeProb}^{\mathrm{doc}}\_{\mathcal A}(\lambda)$ for its probability of winning against the document scheme on arbitrary-length messages.

**Theorem.** If the hash family $H$ is one way, then the Lamport signature scheme is one time unforgeable for messages of length $\ell$.

**Lemma.** There is a randomized reduction $\mathcal R$ such that, for every efficient adversary $\mathcal A$, the inverter $\mathcal I=\mathcal R^{\mathcal A}$ runs $\mathcal A$ once as a black box and adds only polynomial work. For every $\lambda$,

$$
\operatorname{InvertProb}_{\mathcal I}(\lambda)
\geq\frac{\operatorname{ForgeProb}^{\mathrm{Lam}}_{\mathcal A}(\lambda)}{2\ell(\lambda)}.
$$

**Proof.** First we use $\mathcal A$ to forge a signature on one bit. The adversary $\mathcal B$ receives a public key in the [one bit signature experiment][bit-experiment]. It samples a uniform position $J$ among the $\ell$ message bits and puts that public key at $J$. It independently generates the keys for the other positions and gives $\mathcal A$ the resulting public key and $1^\lambda$.

If $\mathcal A$ requests a signature on $m$, $\mathcal B$ asks for a signature on $m_J$ in the one bit experiment. It signs the other bits with its own keys and returns the full signature to $\mathcal A$. If $\mathcal A$ makes no request, neither does $\mathcal B$. When $\mathcal A$ outputs a valid forgery $(m^{\ast},\sigma^{\ast})$, $\mathcal B$ outputs the bit and signature at $J$, namely $(m^{\ast}_J,\sigma^{\ast}_J)$. Otherwise it reports failure.

Can $\mathcal A$ tell which position is $J$? Every position has an independently generated one bit public key. If $\mathcal A$ asks for a signature, it receives exactly the string Alice would reveal at each position, including $J$. Thus the signed and forged messages are independent of $J$.

Suppose $\mathcal A$ requests a signature on $m$ and then forges on $m^{\ast}$. The two messages differ in some number $d\geq1$ of positions. Even given the signed and forged messages, $J$ is still uniform, so it is one of those positions with probability $d/\ell$. At such a position, $\mathcal B$ has a valid signature on the bit it did not request. If $\mathcal A$ forges without a signing request, $\mathcal B$ wins at every position. It follows that

$$
\operatorname{ForgeProb}_{\mathcal B}(\lambda)
\geq\frac{\operatorname{ForgeProb}^{\mathrm{Lam}}_{\mathcal A}(\lambda)}{\ell(\lambda)}.
$$

The [one-bit reduction][bit-reduction] turns $\mathcal B$ into an inverter that succeeds at least half as often, giving the claimed $1/(2\ell(\lambda))$ factor. The inverter runs $\mathcal A$ once with polynomial overhead. Since $\ell$ is polynomially bounded, one wayness of $H$ implies that $\mathcal A$’s forgery probability is negligible.

#### Costs

The costs below exclude the message itself.

| Quantity | Cost |
| --- | --- |
| Secret key | $2\ell$ strings, totaling $2\ell\lambda$ bits |
| Public key | $2\ell$ hashes, totaling $2\ell\lambda$ bits |
| Signature | $\ell$ strings, totaling $\ell\lambda$ bits |
| Key generation | $2\ell$ hash evaluations |
| Signing | Select and copy $\ell$ strings |
| Verification | $\ell$ hash evaluations |

### From fixed length messages to documents

#### The construction

An efficient randomized algorithm $\mathsf{HashGen}(1^\lambda)$ samples a description $k$ of the following [hash function][book-collisions].

$$
G_{\lambda,k}:\{0,1\}^{\ast}\longrightarrow\{0,1\}^{\ell(\lambda)}.
$$

Here $\lbrace 0,1\rbrace^{\ast}$ denotes all finite bit strings. Computing $G_{\lambda,k}(m)$ from $(1^\lambda,k,m)$ is deterministic and takes time polynomial in $\lambda$ and the document length.

**KeyGen.** Generate a Lamport key pair and independently sample $k\leftarrow\mathsf{HashGen}(1^\lambda)$. Output

$$
sk_{\mathrm{doc}}=(sk_{\mathrm{Lam}},k),\qquad
pk_{\mathrm{doc}}=(pk_{\mathrm{Lam}},k).
$$

**Sign.** Given $sk\_{\mathrm{doc}}$ and $m\in\lbrace 0,1\rbrace^{\ast}$, output $\mathsf{Sign}\_{\mathrm{Lam}}(sk\_{\mathrm{Lam}},G\_{\lambda,k}(m))$.

**Verify.** Given $pk\_{\mathrm{doc}}$, $m\in\lbrace 0,1\rbrace^{\ast}$, and $\sigma$, output $\mathsf{Verify}\_{\mathrm{Lam}}(pk\_{\mathrm{Lam}},G\_{\lambda,k}(m),\sigma)$.

**Correctness.** The signer and verifier compute the same digest, so the signature on that digest verifies.

#### Collision resistance

For an algorithm $\mathcal C$ and security parameter $\lambda$, consider the following *collision experiment*.

1. Sample $k\leftarrow\mathsf{HashGen}(1^\lambda)$ and give $(1^\lambda,k)$ to $\mathcal C$.
2. $\mathcal C$ outputs two documents $m$ and $m^{\ast}$.

The algorithm wins if the documents are different and have the same hash. Its probability of winning is

$$
\operatorname{CollProb}_{\mathcal C}(\lambda)
:=\Pr\!\left[m\ne m^{\ast} \;\text{and}\;
G_{\lambda,k}(m)=G_{\lambda,k}(m^{\ast})\right].
$$

The probability is over the randomness of $\mathsf{HashGen}$ and $\mathcal C$.

The hash family $G$ is *collision resistant* if, for every efficient algorithm $\mathcal C$, $\operatorname{CollProb}_{\mathcal C}(\lambda)$ is negligible as a function of $\lambda$.

#### Document security

**Theorem.** If $H$ is one way and the document hash family $G$ is collision resistant, then the document signature scheme is one time unforgeable.

**Lemma.** Given any efficient document forger $\mathcal A$, we construct a Lamport forger $\mathcal A_{\mathrm{Lam}}$ and a collision finder $\mathcal C$ for $G$.
Each runs $\mathcal A$ once as a black box and adds only polynomial work. For every $\lambda$,

$$
\operatorname{ForgeProb}^{\mathrm{doc}}_{\mathcal A}(\lambda)
\leq\operatorname{ForgeProb}^{\mathrm{Lam}}_{\mathcal A_{\mathrm{Lam}}}(\lambda)
+\operatorname{CollProb}_{\mathcal C}(\lambda).
$$

**Proof.** Suppose $\mathcal A$ outputs a valid signature $\sigma^{\ast}$ on a document $m^{\ast}$ it never asked Alice to sign. There are two cases.

**No request, or different hashes.** Given a Lamport public key, $\mathcal A_{\mathrm{Lam}}$ independently samples $k$ using $\mathsf{HashGen}(1^\lambda)$ and gives $\mathcal A$ the resulting document public key. If $\mathcal A$ asks for a signature on $m$, $\mathcal A_{\mathrm{Lam}}$ requests a signature on $G_{\lambda,k}(m)$ and returns it to $\mathcal A$. In either case, $\mathcal A_{\mathrm{Lam}}$ never requested a signature on $G_{\lambda,k}(m^{\ast})$, so it outputs $(G_{\lambda,k}(m^{\ast}),\sigma^{\ast})$ as its forgery.

**A request and equal hashes.** Given $k$, $\mathcal C$ independently generates a Lamport key pair. It gives $\mathcal A$ the resulting document public key and answers its signing request using the secret key. If the signed document $m$ and the forged document $m^{\ast}$ have the same hash, $\mathcal C$ outputs $(m,m^{\ast})$.

Each reduction gives $\mathcal A$ exactly the keys and signing responses it would see in the document experiment. Every successful document forgery falls into one of the two cases, so the sum of the two probabilities bounds the probability of forgery.

Applying the reduction for fixed length messages to $\mathcal A_{\mathrm{Lam}}$ gives an efficient inverter $\mathcal I$ such that

$$
\operatorname{ForgeProb}^{\mathrm{doc}}_{\mathcal A}(\lambda)
\leq 2\ell(\lambda)\operatorname{InvertProb}_{\mathcal I}(\lambda)
+\operatorname{CollProb}_{\mathcal C}(\lambda).
$$

One wayness makes the first term negligible, since $\ell$ is polynomially bounded. Collision resistance makes the second term negligible.

The signature has $\ell\lambda$ bits. Each key stores $k$ and $2\ell$ strings of $\lambda$ bits each. These sizes do not depend on document length. Signing and verification each hash the document once. Verification also hashes the $\ell$ strings in the signature.

The reductions also apply to efficient quantum adversaries making classical signing requests, provided $H$ is one way and $G$ is collision resistant against efficient quantum algorithms.

### Notes

Our reduction puts the one-bit public key at a random position $J$. If the signed and forged messages differ in just one position, the reduction gets a one-bit forgery only if it chose that position. This happens with probability $1/\ell$.

* **Encode before signing.** Sign the message using an [error-correcting code][error-correcting-encoding] whose distinct codewords differ in a constant fraction of positions. Then $J$ lands on a changed bit with constant probability.

* **A tighter Lamport reduction.** [Hofheinz and Nguyen, Section 4.1][tighter-lamport] give a variant of Lamport signatures in which a forgery yields a collision in the hash used for the secret strings with constant probability.

[post1]: https://decentralizedthoughts.github.io/2026-12-10-hash-based-signatures-signing-one-bit/
[bit-experiment]: https://decentralizedthoughts.github.io/2026-12-10-hash-based-signatures-signing-one-bit/#one-time-unforgeability
[bit-reduction]: https://decentralizedthoughts.github.io/2026-12-10-hash-based-signatures-signing-one-bit/#how-often-does-the-inverter-succeed
[book-lamport]: https://toc.cryptobook.us/book.pdf#page=600
[book-hash-sign]: https://toc.cryptobook.us/book.pdf#page=548
[book-collisions]: https://toc.cryptobook.us/book.pdf#page=306
[lamport]: https://lamport.azurewebsites.net/pubs/dig-sig.pdf
[hashes-collisions]: https://decentralizedthoughts.github.io/2020-08-28-what-is-a-cryptographic-hash-function/#collision-resistance-and-the-pigeonhole-principle
[merkle]: https://decentralizedthoughts.github.io/2020-12-22-what-is-a-merkle-tree/
[tighter-lamport]: https://people.inf.ethz.ch/dhofheinz/pdf/conf/pkc/HofheinzN19.pdf#page=15
[error-correcting-encoding]: https://people.csail.mit.edu/madhu/FT04/scribe/lect10.pdf#page=2
