---
title: "Bitcoin’s Quantum Dilemma: What Happens to Satoshi’s Coins?"
author: Ittai Abraham, Ittay Eyal, Michael Mirkin
date: 2026-12-20 10:00:00 +02:00
tags: [bitcoin, cryptography]
---

Imagine that tomorrow someone moves 50 BTC from a block mined in 2009. Was it the original miner? Or did someone else find a way to produce a valid signature? The blockchain would show us the transaction. It might tell us very little about who signed it.

Recent uncertainty around Bitcoin stems in part from the [vague warning](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/) about [the security of ECDSA](https://words.filippo.io/nsa-advisory/), which seemed safe enough when Nakamoto chose it in 2008.

Superficially, it seems like the uncertainty is due to technical concerns.
But we have strong cryptographic alternatives (post-quantum signatures, or *PQ-sigs*) to the suspect *ECDSA*, and we have a developer community that has historically overcome [potentially-devastating Bitcoin vulnerabilities](https://bitcoincore.org/en/2018/09/20/notice/) and has [concrete](https://github.com/bitcoin/bips/blob/master/bip-0360.mediawiki) and even [deployed](https://github.com/EspressoSystems/PQSB) mitigations.

So the uncertainty is elsewhere, stemming from fundamental principles of cryptocurrencies in general, and of Bitcoin in particular.
Specifically, it centers on dormant coins whose public keys are already exposed on-chain -- most visibly Nakamoto's coins, which Chaincode [estimates](https://chaincode.com/bitcoin-post-quantum.pdf) represent about 5% of the Bitcoin supply alone. 

We explain below the principal challenge and some of the proposed consensus-level mitigations, i.e., changes to how Bitcoin works.
In [Part 2, *Osmosis*](/2026-12-20-osmosis-a-semi-permeable-fork-of-bitcoin/), we propose a way to avoid forcing that choice at the consensus layer, keeping everyone on a single chain and letting users and the market price the risks themselves.

## Why This Is Hard

<img src="/uploads/quantum-dilemma-key-long-shadow.jpg" alt="Antique key and its long shadow" style="float: right; width: 28%; margin: 0.3em 0 1em 1.5em;">
Suppose Nakamoto mined those 50 BTC in 2009 and never moved them. The original pay-to-public-key (`P2PK`) output exposes Nakamoto’s public key. The arguably small chance that Nakamoto chooses to sell them has always been priced into Bitcoin. If ECDSA breaks, however, those coins become vulnerable to theft -- a risk arising not from legitimate behavior by Nakamoto, but from a cryptographic vulnerability.

Even if every other Bitcoin user migrates to PQ-sigs, who will migrate Nakamoto’s coins?

Should Bitcoin keep accepting a valid signature for those coins, even if a thief might produce one? Or should it freeze them, even if Nakamoto comes back?

Suppose some users adopt a rule freezing Nakamoto’s coins and others do not. They can coexist on the same chain for years. Then, one day, Nakamoto’s coins move. Some users accept the transaction. Others reject it. Ultimately, this is the decision of the users -- not of the developers, and not of the miners, who will follow the branch with more value. With sufficient economic and mining support on both sides, we now have two forks of Bitcoin.

Two principles are in tension.

* **Macro-economic stability:** The system should protect its users from the shock due to Nakamoto's coins being introduced into the market by thieves.
* **Individual resilience:** Nakamoto's coins should remain available to him, should he choose to move them.
Burning them away because of a hypothetical future attack is a direct violation of the intended guarantees of the system.

How much weight should we give each principle? Disagreement over that question could divide the community and the value of the currency.

## Better Options

<img src="/uploads/quantum-dilemma-seven-skeleton-keys.jpg" alt="Seven antique European skeleton keys" style="float: right; width: 40%; margin: 0.3em 0 1em 1.5em;">
Must we choose between freezing Nakamoto’s coins and leaving them vulnerable to theft? Several proposals offer a middle ground. We review them below, starting with the two extremes. For a more detailed discussion, see [Coinbase’s report](https://assets.ctfassets.net/sygt3q11s4a9/7j0jOXvCOdiLJrSms8XGZX/efa76ca97fd696fd90e9cef7ec8cb1aa/Quantum_Migration_Abandoned_Coins_V5_8June2026.pdf).

* **Do nothing.** Nakamoto can spend the 50 BTC whenever he chooses. If ECDSA breaks, a thief can also spend those coins. 

* **Set a deadline ([BIP 361](https://bips.dev/361/)).** After a transition period, a valid ECDSA signature alone no longer suffices to spend a coin. Owners must provide additional evidence of ownership. Unfortunately, for Nakamoto’s 2009 output, we know of no such evidence. The 50 BTC are effectively frozen.

* **Wait for evidence of a break.** An [earlier Bitcoin upgrade proposal](https://delvingbitcoin.org/t/design-for-a-bitcoin-cryptography-upgrade/3338) included a tripwire for P-521, a curve proposed for new outputs (later dropped in its [Waystone](https://delvingbitcoin.org/t/waystone-bitcoin-cryptography-upgrade-proposal/3789) revision). What if we applied a similar idea to `secp256k1`, the curve protecting Nakamoto’s 50 BTC? The coins would remain spendable until the tripwire was triggered. From then on, even Nakamoto could no longer spend them.

* **Prove ownership in advance ([PACTs](https://www.paradigm.xyz/writing/pacts-protecting-your-bitcoin-from-a-quantum-sunset)).** Nakamoto can privately timestamp proof of ownership today, without moving the 50 BTC or revealing that he is still around. He can later use this proof to reclaim his coins. But what if Nakamoto is not available in time for this?

* **Slow things down ([Hourglass V2](https://delvingbitcoin.org/t/hourglass-v2-update/2246/1)).** Allow at most one `P2PK` input per block, releasing at most 1 BTC. Moving Nakamoto’s 50 BTC would take at least 50 blocks. Moving all 1.7 million `P2PK` BTC would take over 30 years. The same restrictions apply to Nakamoto and the thief.

## Let the Market Decide

<img src="/uploads/quantum-dilemma-rusty-key-tray.jpg" alt="Rusty tray of vintage keys" style="float: right; width: 28%; margin: 0.3em 0 1em 1.5em;">
What if Nakamoto can spend his 50 BTC, but everyone else can decide how much they are worth?

Two recent proposals explore this idea while keeping everyone on one chain with shared mining security.

* [Bitcoin.xp](https://github.com/braulioreyna/bitcoin-xp-whitepaper) introduces two classes of coins on the same blockchain. Some users recognize both, while others recognize only one.
* [Flag](https://www.learnbitcoin.com/archive/t/2026/flag-don-t-freeze-a-market-priced-taint-for-quantum-vulnerable-bitcoin) marks vulnerable coins and prohibits mixing flagged and unflagged inputs in the same transaction. Users decide whether to accept flagged coins and at what price.

But why prohibit mixing altogether? Suppose Alice is willing to accept Nakamoto’s coins. Surely she would also be willing to accept coins that migrated before the deadline.

Can we make the boundary between the two classes of coins *semi-permeable*?

In [Part 2](/2026-12-20-osmosis-a-semi-permeable-fork-of-bitcoin/), we propose **Osmosis**.
