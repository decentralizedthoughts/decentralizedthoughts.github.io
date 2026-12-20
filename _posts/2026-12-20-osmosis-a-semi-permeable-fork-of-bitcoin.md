---
title: "Osmosis: A Semi-Permeable Fork of Bitcoin"
author: Ittay Eyal, Michael Mirkin
date: 2026-12-20 10:05:00 +02:00
tags: [bitcoin, cryptography]
---

In [Part 1](/2026-12-20-bitcoins-quantum-dilemma/), we imagined a 50 BTC output from 2009. Freezing it would keep a thief from spending it, but would also lock out the original miner. Leaving it spendable preserves the miner’s options, but what happens to everyone else if a thief suddenly brings millions of dormant coins to market?

Can users disagree about that risk and still share a chain? We propose letting each recipient decide which coins to accept and at what price.

## The Proposal: Osmosis

<img src="/uploads/osmosis-wrought-iron-door-key.jpg" alt="Medieval wrought-iron door key" style="float: right; width: 40%; margin: 0.3em 0 1em 1.5em;">
Suppose Bitcoin adopts a soft fork that enables post-quantum signatures (*PQ-sigs*). **Osmosis requires no further changes to Bitcoin’s consensus rules.** Users can agree that Nakamoto’s transaction is valid and still disagree about what his coins are worth. In that sense, the fork is in what users accept as money.

We choose a **migration cutoff** far enough after activation to give owners time to move their coins. The cutoff changes how participating wallets classify coins. It leaves legacy spending paths open.

Here we focus on the risk that dormant pay-to-public-key (`P2PK`) coins like Nakamoto’s enter circulation. The label **Bitcoin** says nothing about whether an output is quantum-resistant. For example, if Nakamoto moves the 50 BTC to a `P2PKH` output before the cutoff, they count as Bitcoin even though he never used a PQ-sig.

## Following the coins

Participating wallets, exchanges and block explorers label each unspent transaction output (UTXO) using its history.

* **Legacy Bitcoin** includes every `P2PK` output (also reused P2PKH etc.) still unspent at the cutoff or created later, and every output descended from one of them.
* **Bitcoin** includes all other outputs. 

Suppose the miner moves the 50 BTC to a PQ-sig output just before the cutoff. The recipient sees Bitcoin. Make the same transfer one block after the cutoff and the recipient sees Legacy Bitcoin. The new signature protects the next spend. 

The boundary is **semi-permeable**. Bitcoin can become Legacy Bitcoin, but Legacy Bitcoin can never become Bitcoin. We call this mechanism *Osmosis*.

For example, mixing one legacy input with nine Bitcoin inputs makes every output Legacy Bitcoin, including change. Wallets would need to keep the two balances separate and warn users before combining them.

## What would each trade for?

<img src="/uploads/osmosis-skeleton-keys-sunlight.jpg" alt="Vintage skeleton keys in warm sunlight" style="float: right; width: 33%; margin: 0.3em 0 1em 1.5em;">
Because the PQ-sig upgrade is a **soft fork**, legacy clients do not reject PQ-sig coins. Every Bitcoin is also a valid Legacy Bitcoin: it can be downgraded and traded seamlessly with non-updated clients. Thus, every seller who accepts Legacy Bitcoin can accept Bitcoin on the same terms, which implies that in a frictionless market **Bitcoin trades at least as high as Legacy Bitcoin**.

Users wary of rushing into a new signature scheme -- or skeptical of an imminent ECDSA break -- are not forced to switch; as long as the practical break risk remains low, the two prices can stay close. At the same time, users concerned about AI or quantum threats can migrate to PQ-sigs without disconnecting from the full Bitcoin market. If evidence of a break emerges, stolen dormant coins flood Legacy Bitcoin and its discount grows, without diluting the supply classified as Bitcoin.

In this way, Nakamoto can still spend his coins as Legacy Bitcoin (**individual resilience**), while theft of unmigrated coins cannot inflate the Bitcoin supply (**macro-economic stability**). Neither property guarantees price stability -- a broader loss of confidence could affect both markets -- but the outcome is decided gradually by the market rather than forced by consensus.

## What happens to mining fees?

To prevent Legacy Bitcoin from being laundered into Bitcoin via miner transaction fees, the same client rule applies to coinbase outputs: only the longest prefix of outputs totaling at most the block subsidy plus Bitcoin fees counts as **Bitcoin**.
Any fees collected from Legacy Bitcoin transactions must go to separate coinbase outputs (which inherit **Legacy Bitcoin** status), or else a commingled coinbase output is treated as Legacy Bitcoin.
