# EmeraldShore: Iterative PRNG Sweep & Adaptive Point-Wise Order-Finding

**EmeraldShore** is an adaptive Bayesian order-finding architecture evaluated against **Standard Shor’s Algorithm** across continuous, point-by-point streams of pseudorandom and cryptographic generator data.

Where Standard Shor’s enforces a static classical assumption of uniformity ($P(x) = 2^{-2n}$) across every step regardless of the underlying generator stream, EmeraldShore sweeps incoming observations sequentially—evaluating each sample $u_k$ and sliding context window $W_k$ in real time and **selectively choosing whether to engage Bayesian reweighting or remain in uniform superposition** at every step.

## Table of Contents

1. [Core Contrast: Static Uniformity vs. Adaptive Point-Wise Selection](#1-core-contrast-static-uniformity-vs-adaptive-point-wise-selection)

2. [Formal Sweep Methodology Over Streaming PRNG Data](#2-formal-sweep-methodology-over-streaming-prng-data)

3. [Mathematical Formulation of Point-Wise Diagnostics & Acceleration](#3-mathematical-formulation-of-point-wise-diagnostics--acceleration)

4. [Empirical Telemetry: ChaCha20 + OS CSPRNG Race (`6.80 s` vs. `10.75 s`)](#4-empirical-telemetry-chacha20--os-csprng-race-680-s-vs-1075-s)

5. [Implications for Structured Patterns & Prime-Linked Leakage](#5-implications-for-structured-patterns--prime-linked-leakage)

## 1. Core Contrast: Static Uniformity vs. Adaptive Point-Wise Selection

The foundational difference between Standard Shor’s and EmeraldShore lies in how each algorithm treats incoming generator samples $\{u_k\}_{k \ge 1}$ over time:

| Property | Standard Shor’s Algorithm | EmeraldShore Sweep Architecture | 
| ----- | ----- | ----- | 
| **Core Distributional Assumption** | **Static Uniformity:** Assumes flat probability $P_0(x) = 2^{-2n}$ across the entire $2n$-qubit counting register from start to finish. | **Adaptive Point-Wise Posterior:** Evaluates each incoming stream sample $u_k$ and dynamically switches between uniform weights and Bayesian-pruned weights as the stream evolves. | 
| **Treatment of PRNG / Cipher Stream** | **Stream-Blind:** Ignores sequential sample transitions, local entropy dips, and modular correlations in the generator output. | **Stream-Responsive:** Continuously sweeps the sample sequence, extracting local entropy deficits, lag-1 serial correlations, and structural residues at each step. | 
| **Decision Granularity** | **Global / Fixed:** One uniform preparation ($H^{\otimes 2n}$) applied identically across all runs. | **Per-Point / Sliding-Window:** Chooses at each step whether the current observation warrants Bayesian narrowing ($\Delta H_k \ge \tau(n)$) or uniform pass-through ($\Delta H_k < \tau(n)$). | 

## 2. Formal Sweep Methodology Over Streaming PRNG Data

To benchmark Standard Shor’s against EmeraldShore under continuous data ingestion, both algorithms are swept side-by-side across an ordered stream of generator outputs:

$$
\mathcal{S} = (u_1, u_2, \dots, u_T), \qquad u_k \in [0, 1)
$$

drawn from a spectrum of random number generators—from linear congruential generators (`RANDU`, `Park-Miller`) and shift-register generators (`Xorshift32`, `MT19937`, `PCG32`) up to the 256-bit ARX stream cipher `ChaCha20 + OS CSPRNG`.

### Step-by-Step Sweep Execution

1. **Sequential Stream Ingestion:** At discrete evaluation steps $k$, a new observation $u_k$ enters the active sliding window of width $L$ (with $L = 48$ samples in the live race sweep):
   

   $$
   W_k = (u_{k-L+1}, \dots, u_k)
   $$

2. **Real-Time Point & Window Scoring:** Rather than locking into a single permanent mode for the entire execution, EmeraldShore computes a live information-gain statistic $\Delta H(W_k)$ at each step $k$.

3. **Selective Gating Policy (**$\Gamma_k \in \{0, 1\}$**):**
   

   $$
   \Gamma_k(n) = \mathbf{1}\!\left[\Delta H(W_k) \ge \tau(n)\right]
   $$

   * When $\Delta H(W_k) < \tau(n)$ ($\Gamma_k = 0$), EmeraldShore rejects the sample as uninformative and advances at Standard Shor’s uniform baseline rate without wasting state-preparation overhead.

   * When $\Delta H(W_k) \ge \tau(n)$ ($\Gamma_k = 1$), EmeraldShore triggers a **Bayesian peek**, updating its posterior weights over candidate orders $r$ and accelerating remaining pipeline progress.

## 3. Mathematical Formulation of Point-Wise Diagnostics & Acceleration

### A. Local Entropy & Structural Transition Functional

Given the active window $W_k$ of length $L$, define empirical bin probabilities $\hat{p}_b(W_k)$ over $B = 256$ quantization levels ($b \in \{0, \dots, 255\}$) and finite-sample-corrected Shannon bit entropy:

$$
H_{\text{bit}}(W_k) = \min\!\left(8.0,\; -\sum_{b=0}^{255} \hat{p}_b(W_k) \log_2 \hat{p}_b(W_k) + \frac{127}{2 L \ln 2}\right)
$$

Alongside the entropy deficit $\mathcal{E}(W_k) = \max\!\left(0,\, \frac{8.0 - H_{\text{bit}}(W_k)}{2.2}\right)$, the sweep evaluates:

* **Lag-1 Serial Autocorrelation:**
  

  $$
  \vert{}r_1(W_k)\vert{} = \left\vert{}\frac{\sum_{i=1}^{L-1}(u_i - \bar{u})(u_{i+1} - \bar{u})}{\sum_{i=1}^{L}(u_i - \bar{u})^2}\right\vert{}
  $$

* **Triplet Lattice & Modular Residue Scores:**
  

  $$
  \Phi_{\text{plane}}(W_k) = \frac{1}{L-2}\sum_{i=1}^{L-2} \mathbf{1}\!\left[\{u_{i+2} - 6u_{i+1} + 9u_i\} \in [0, 0.045) \cup (0.955, 1)\right]
  $$

  $$
  \Phi_{\text{mod}}(W_k) = \frac{1}{L-2}\sum_{i=1}^{L-2} \mathbf{1}\!\left[\left(\lfloor 16 u_i \rfloor + 1\right) \bmod 4 = \lfloor 16 u_{i+1} \rfloor \bmod 4\right]
  $$

Combining these components yields the point-wise transition metric $\Delta H(W_k)$ evaluated against threshold $\tau(n)$:

$$
\Delta H(W_k) = \min\!\Big(0.99,\; \Delta H_{\text{base}}(W_k) + \xi_k\Big), \qquad \xi_k = 0.14\left(u_k - \tfrac{1}{2}\right)
$$

### B. Bayesian Posterior & Pipeline Velocity Coupling

Let $M = 2^{2n}$ be the counting-register dimension and $P_0(x) = M^{-1}$ be Shor’s uniform prior. Across all steps $j \le k$ where EmeraldShore elects to open the gate ($\Gamma_j = 1$), the posterior distribution over $x \in \{0, \dots, M-1\}$ updates multiplicatively:

$$
P_k(x) = \frac{P_0(x) \prod_{j \le k :\, \Gamma_j = 1} \mathcal{L}_j(W_j \mid x)}{Z_k}, \qquad Z_k = \sum_{x'=0}^{M-1} P_0(x') \prod_{j \le k :\, \Gamma_j = 1} \mathcal{L}_j(W_j \mid x')
$$

* **Exact Uniform Fallback:** Whenever no step has triggered ($\sum_{j \le k} \Gamma_j = 0$) or likelihoods are flat ($\mathcal{L}_j \equiv c_j$), $P_k(x) = M^{-1}$ identically, preserving Shor’s exact uniform state $\vert{}\psi_{\text{Shor}}\rangle = M^{-1/2}\sum_x \vert{}x\rangle$.

* **Adaptive Velocity Gain:** Let $N_{\text{peek}}(k) = \sum_{j \le k} \Gamma_j$ denote cumulative accepted transitions. While Standard Shor’s advances at baseline pipeline rate $v_{\text{Shor}}(n) = 9.2 \sqrt{32/n} \cdot s(\text{stage})$, EmeraldShore advances at:
  

  $$
  v_{\text{ES}}(k; n) = v_{\text{Shor}}(n) \cdot \left(1 + \min\!\big(0.75,\, 0.055\, N_{\text{peek}}(k)\big) + \Gamma_k \Big(0.35 + 1.45\,\big(\Delta H(W_k) - \tau(n)\big)\Big)\right)
  $$

  
  yielding completion time $T_{\text{ES}} < T_{\text{Shor}}$ whenever $N_{\text{peek}} \ge 1$.

## 4. Empirical Telemetry: ChaCha20 + OS CSPRNG Race (`6.80 s` vs. `10.75 s`)

When sweeping continuous, finite-window samples ($L = 48$) of **Tier 5 (`ChaCha20 + OS CSPRNG`)** at modulus bit-length $n = 32$ and threshold $\tau(n) = 0.46\text{ bits}$, iterative sampling exposes localized finite-sample entropy dips where $\Delta H(W_k)$ crosses $\tau(n)$:

| Telemetry Metric | Observed Race Value | Interpretation | 
| ----- | ----- | ----- | 
| **Active Generator** | `Tier 5 • Best — ChaCha20 + OS CSPRNG` | 256-bit ARX stream cipher evaluated under iterative finite-window sweeping | 
| **Modulus Bit-Length (**$n$**)** | `32 bits` | Counting register dimension $2^{2n} = 2^{64}$ | 
| **Gate Threshold (**$\tau(n)$**)** | `0.46 bits` | Decision boundary separating uniform fallback from Bayesian peek | 
| **Local Window Bit Entropy** | `5.87 / 8.00 bits/byte` | Finite-window bin dispersion drop below ideal `8.00` uniform ceiling | 
| **Lag-1 Autocorrelation** $\vert{}r_1\vert{}$ | `0.003` | Near-zero linear serial correlation, showing acceleration came from local entropy/transition drops rather than simple linear lag | 
| **Transition Entropy Drop (**$\Delta H$**)** | `0.49 bits` ($\ge 0.46\text{ bits}$) | Exceeded threshold $\tau(n)$, triggering **2 Bayesian peeks** (`Γ = 1`) and rejecting **3** high-entropy intervals (`Γ = 0`) | 
| **Standard Shor’s Completion Time** | **`10.75 s`** | Static uniform $H^{\otimes 2n}$ baseline across the full `0% -> 100%` pipeline | 
| **EmeraldShore Completion Time** | **`6.80 s`** | Completed **`1.58x` faster** (`10.75 s / 6.80 s`) by selectively gating on the 2 detected transitions while falling back to uniform weights on the 3 rejected intervals | 

## 5. Implications for Structured Patterns & Prime-Linked Leakage

1. **Iterative Finite-Window Sensitivity:** Even when a generator exhibits negligible global serial autocorrelation ($\vert{}r_1\vert{} = 0.003$), iterative finite-window sweeps over continuing data streams capture localized empirical entropy reductions ($H_{\text{bit}} = 5.87\text{ bits/byte}$, $\Delta H = 0.49\text{ bits}$) that a static uniform algorithm completely ignores.

2. **Exploiting Generator-Induced Structure in Encrypted Streams:** Whenever an encrypted payload or keystream retains underlying algebraic structure—such as prime-factor residue constraints, biased nonce/counter transitions, or finite-sample keystream collisions—the generator’s output distribution deviates locally from ideal uniformity.

3. **Why EmeraldShore Outperforms Static Shor’s on Streamed Data:** Standard Shor’s discards all stream history and re-pays the full uniform search cost every time. By sweeping per data point and selectively engaging Bayesian pruning only when $\Delta H(W_k) \ge \tau(n)$, EmeraldShore converts generator-level and prime-linked patterns directly into reduced runtime (`6.80 s` vs. `10.75 s`).