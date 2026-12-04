# 3-Way Speed Benchmark: Standard Shor’s vs. OpenAI Exact EQP vs. EmeraldShore

## Overview

This simulation benchmarks the ideal-compute wall-clock speed of three quantum order-finding pipelines against streamed data generated from six distinct pseudorandom number generators (PRNGs), ranked from structurally flawed linear congruential generators (`RANDU`) up to cryptographic streams (`ChaCha20` + OS CSPRNG).

Rather than modeling hardware qubit deficits, the simulation isolates **algorithmic mechanics under ideal compute** to show *why* each algorithm wins or yields depending on the entropy and structural predictability of the underlying stream $D_k$.

---

## Why the Three Algorithms Perform Differently

### 1. Standard Shor’s Algorithm (BQP Baseline — `1.00x`)
* **Mechanism:** Prepares a uniform superposition $H^{\otimes 2n}$ over the entire candidate period space without inspecting external stream telemetry $D_k$, followed by modular exponentiation, inverse Quantum Fourier Transform ($\text{QFT}^\dagger$), continued-fraction post-processing, and classical $\gcd$ checks.
* **Why It Behaves This Way:** Because Shor’s operates in bounded-error quantum polynomial time (**BQP**) over a blind uniform superposition, its runtime is completely invariant to PRNG quality. Whether the stream comes from a broken 1960s LCG or a 256-bit cryptographic cipher, Shor’s pays the exact same multi-shot retry overhead when measured phases yield trivial or non-coprime factors.

### 2. OpenAI Exact Quantum Factoring (EQP — Deterministic `~1.38x–1.44x` Speedup)
* **Mechanism:** Replaces BQP probabilistic retries with an Exact Quantum Polynomial-Time (**EQP**) construction. Using deferred quantum filters over a fixed finite gate set, it prepares an initial state angle of $\theta_0 = 30^\circ$ ($25\%$ target amplitude) so a single deterministic amplitude amplification step rotates the state by $2\theta_0$ directly to $90^\circ$ ($100\%$ measurement certainty).
* **Why It Wins on High-Entropy Streams (`MT19937`, `PCG32`, `ChaCha20`):**
  * **Zero-Retry Determinism:** By eliminating probabilistic measurement failures and multi-shot classical restarts, OpenAI Exact EQP achieves a consistent, unconditional speedup over Standard Shor’s across every PRNG tier.
  * **Stream Agnosticism:** Like Shor’s, it does not exploit statistical structure in $D_k$. Consequently, its speedup curve stays flat regardless of whether the PRNG is predictable or cryptographically uniform—making it the fastest algorithm whenever the stream leaks zero exploitable entropy.

### 3. Transition-Gated EmeraldShore (Adaptive Stream-Pruned Speedup)
* **Mechanism:** Continuously monitors the live sample channel $D_k$ using a sliding statistical window, computing:
  1. **Shannon Bit Entropy** (bits/byte relative to the $8.00$ uniform ideal),
  2. **Lag-1 Serial Autocorrelation** $|r_1|$, and
  3. **Structural / Lattice Periodicity** (e.g., 3D hyperplane residual tests $u_{k+2} - 6u_{k+1} + 9u_k \pmod 1$ for `RANDU`, modular low-bit periodicity for LCGs, and $\text{GF}(2)$ linear recurrence signatures for `Xorshift32`).
* **The Gating Rule ($\Gamma \in \{0, 1\}$):**
  $$\Gamma = \mathbb{I}\!\left[\Delta H(r \mid D_k) \ge \tau(n)\right]$$
* **Why It Wins on Biased/Structured Streams (`RANDU`, `Park-Miller LCG`, `Xorshift32`):**
  * When a PRNG exhibits lattice planes, low-bit periodicity, or linear state reversibility, the conditional entropy drop $\Delta H(r \mid D_k)$ crosses the threshold $\tau(n)$ and opens the Bayesian gate ($\Gamma = 1$).
  * EmeraldShore collapses the candidate period search space $r$ prior to modular exponentiation, allowing it to overtake **both** Standard Shor’s and OpenAI Exact EQP.
* **Why It Reverts to Shor Parity (`~1.00x`) on Cryptographic Streams (`MT19937`, `PCG32`, `ChaCha20`):**
  * High-entropy generators produce uniform white noise where $\Delta H(r \mid D_k) < \tau(n)$.
  * Rather than wasting quantum state-preparation cycles on uninformative priors, EmeraldShore keeps its gate closed ($\Gamma = 0$) and executes a pure $H^{\otimes 2n}$ fallback—guaranteeing zero state-preparation penalty while yielding first place to OpenAI Exact EQP’s deterministic 1-shot amplification.

---

## PRNG Stream Tier Breakdown (Worst to Best)

| Tier | Generator | Structural Vulnerability / Property | Dominant Algorithm | Why |
| :--- | :--- | :--- | :--- | :--- |
| **Tier 1 (Worst)** | **RANDU 32-bit LCG** ($a=65539, m=2^{31}$) | Severe low-byte periodicity & 15-hyperplane 3D lattice correlation | **EmeraldShore** | Continuous $\Delta H \ge \tau(n)$ triggers rapid Bayesian order pruning |
| **Tier 2 (Poor)** | **Park-Miller LCG** ($a=16807, m=2^{31}-1$) | Quantized 12-bit modular timing correlation & serial autocorrelation | **EmeraldShore** | Frequent $\Gamma=1$ peeks compress candidate space ahead of EQP |
| **Tier 3 (Moderate)** | **Xorshift32** | Passes basic histograms, but linear over $\text{GF}(2)$ with reversible state | **EmeraldShore** | Linear complexity leak triggers periodic Bayesian acceleration |
| **Tier 4a (Good)** | **Mersenne Twister (MT19937)** | 624-word twisted GFSR; high-dimensional equidistribution | **OpenAI Exact EQP** | $\Delta H < \tau(n)$ keeps $\Gamma=0$; 1-shot EQP beats Shor retries |
| **Tier 4b (Good+)** | **PCG32 (XSH-RR)** | Output permutation destroys LCG hyperplane & bit-shift artifacts | **OpenAI Exact EQP** | Uniform stream; EmeraldShore stays in fallback while EQP finishes first |
| **Tier 5 (Best)** | **ChaCha20 + OS CSPRNG** | 20-round 256-bit ARX cryptographic stream seeded via `crypto.getRandomValues()` | **OpenAI Exact EQP** | Zero statistical leakage ($\Gamma=0$); deterministic EQP holds top speed |

---

## Summary Takeaway

* **Exploitable Stream Bias ($\Delta H \ge \tau$):** **EmeraldShore** is fastest because domain/stream entropy pruning reduces the effective search space before quantum period-finding completes.
* **Uniform / Cryptographic Entropy ($\Delta H < \tau$):** **OpenAI Exact EQP** is fastest because no stream side-channel exists to prune, leaving deterministic single-shot amplitude amplification ($\theta_0 = 30^\circ \to 90^\circ$) as the optimal asymptotic path over multi-shot BQP Shor’s.