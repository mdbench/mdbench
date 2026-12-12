# RubySurge — MP3 Room Juncture Grader & RANDU Mic Sweetspot Confirm

RubySurge is a self-contained, single-file browser acoustic analysis tool for grading audio tracks and room playback by modeling RANDU counter-phase wave superposition, tracking live playback against juncture events, and confirming physical sweetspots with a microphone.

---

## How RubySurge Works

RubySurge evaluates song and room acoustic behavior by searching for **Ring junctures**—moments across time and room geometry where simultaneous positive wave crests (`+Ψ`) and negative counter-phase troughs (`−Ψ`) meet or exceed a configurable `±Ψ` threshold (`0.10` to `0.65`, default `0.28`).

* **Audio Input & Synthetic Demo Generation**
  * Accepts local audio files (`.mp3`, `.wav`, `.ogg`, `.flac`, `.m4a`) via file picker or drag-and-drop and decodes them with `AudioContext.decodeAudioData()`.
  * Includes a synthetic RANDU demo generator (`24.0s` at `44100 Hz`) that synthesizes kick and melodic notes using a seeded RANDU PRNG (`createRanduPRNG`) and normalizes peak amplitude.
* **RANDU Ray & Room Superposition Engine**
  * Models a front computer/stage source (`x = roomW * 0.5`, `y = 0.2`) and `4` to `24` wall-bounce rays using a locked **RANDU** PRNG (`Math.imul(65539, s) & 0x7fffffff`, default seed `48271`).
  * Supports room presets for **Studio Hall (`12m × 10m`)**, **Listening Room (`8m × 6m`)**, **Chamber Venue (`18m × 14m`)**, and **Concert Atrium (`24m × 18m`)**, calculating propagation delays with `SPEED_OF_SOUND = 343.0` m/s and ray polarities (`+1` / `-1`).
  * Scans the track in `0.020s` (`20 ms`) frames across a `14 × 12` interior room grid and `12` sample micro-offsets, tracking `+Ψ` crests, `−Ψ` troughs, rolling novelty deltas (`noveltyDelta`), and causal weighting (`causalWeight`).
  * Logs juncture events spaced at least `0.25s` apart with exact timestamps (`MM:SS.mmm`), seconds, room `(X, Y)` coordinates, crest/trough values, and normalized juncture scores.
* **Song & Acoustic Grading (`S`–`F`, `0–100`)**
  * Computes a `0–100` score from juncture presence (`25` pts max), juncture density per minute (`30` pts max), peak balance (`25` pts max), and room grid coverage (`20` pts max).
  * Assigns letter grades **S** (`>= 90`), **A** (`>= 80`), **B** (`>= 68`), **C** (`>= 52`), **D** (`>= 30`), or **F** (`< 30`), reports the first hit timestamp, and estimates standing/listening offsets relative to the computer source.

---

## Interface & Tabs

* **01 MP3 Analyzer & Room**
  * File dropzone, **Analyze Loaded Track**, **Load & Analyze Synthetic Demo**, **Play Track** / **Pause Track** / **Resume Track**, **Enable Mic & Confirm Sweetspot**, and **Stop** controls with scan progress bar and live status/telemetry box.
  * Room preset selector, locked **RANDU** engine selector, seed input, ray count slider (`4–24`), and `±Ψ` threshold slider (`0.10–0.65`).
  * **Realtime Juncture Timeline** (`#rtTimelineCanvas`) showing `+Ψ` crest, `−Ψ` trough, juncture markers, and the live playhead.
  * Grade banner, four summary cards (**Ring Junctures Found**, **First Hit Timestamp**, **Peak High / Low (±Ψ)**, **Mic Sweetspot Hits**), and **2D Room Sweet-Spot Heatmap** (`#roomHeatmapCanvas`) plotting the computer/stage source, RANDU wall bounce points, juncture hotspots, and confirmed mic points.
* **02 Song Juncture Timeline**
  * Full-song counter-phase superposition chart (`#timelineCanvas`).
  * Filterable juncture event table (up to `250` visible rows) by timestamp or coordinate, with a **3s Snippet** audition button (`auditionTimestamp`).
* **03 IndexedDB Leaderboard**
  * Top-10 track grade comparison bar chart (`#compareCanvas`).
  * Ranked table of stored tracks from `RoomJunctureDB` (`tracks` store, version `2`) with per-row **Delete**, **Export Leaderboard JSON** (`rubysurge_leaderboard.json`), and **Clear IndexedDB History**.

---

## Microphone Sweetspot Confirmation

* Uses `navigator.mediaDevices.getUserMedia({ audio: true, video: false })` and an `AnalyserNode` (`fftSize = 2048`, `smoothingTimeConstant = 0.25`) to read live time-domain samples.
* Computes normalized crest, trough, and frame-to-frame novelty (`|crest - prevCrest| + |trough - prevTrough|`), triggering a confirmed mic sweetspot hit (debounced at `600 ms`) when crest and trough each reach `threshold * 0.85` and `novelty >= 0.035`.
* Matches the active playback second against analyzed juncture events to estimate room coordinates and standing offset relative to the computer.

---

## RubySplash: 1.00s Structural Comparison & What the Splash Reveals

`rubysplash.html` (*PRNG Audio Entropy & 1.00s Splash Structural Analyzer*) isolates the first **1.00s** (`44,100` samples at `44,100 Hz`) of a water splash reference (`universfield-water-splash-02-352021.mp3`, with a `1.00s` synthesized splash fallback) and compares it against six PRNGs (`PCG32`, `Mulberry32`, `Xorshift128`, `Math.random`, `LCG (glibc)`, and `RANDU`) across envelope matching (`Splash-Envelope-Matched` vs. `Raw Unmodulated Stream`), codec simulation (`128 kbps MP3 Psychoacoustic Sim` vs. `Raw Uncompressed PCM`), 3D lag-triplet phase space `(xₙ, xₙ₊₁, xₙ₊₂)`, `16³` voxel occupancy (`4,096` cells), FFT power spectra, and `7×7` Jensen-Shannon Divergence (JSD).

### What This Indicates About the Splash We Found
* **Auditory Similarity vs. Structural Divergence:** When a PRNG stream is shaped by the splash's amplitude envelope (`getEnvelope`) and/or passed through the `16.2 kHz` MDCT / quantization codec (`simulateMp3Codec`), its short-term loudness contour and psychoacoustic bandwidth can sound like a splash to the ear while remaining structurally distinct at the sample and lag-triplet level.
* **Causal Hydrodynamic Continuity vs. Algorithmic Noise:** A real water splash is governed by physical fluid dynamics—initial impact, bubble resonance chirps, and decaying turbulence—producing strong sample-to-sample correlation (`r₁`), non-Gaussian tail behavior (`κ`), and a **Causal Diagonal** trajectory in 3D phase space rather than independent or linearly constrained pseudo-random draws.
* **Spectral & Divergence Signatures:** Comparing FFT power spectral density (`psdDb`), Wiener spectral flatness (`flatness`), and pairwise JSD (`jensenShannon`) separates the splash's physical resonance structure from flat or band-limited algorithmic noise even when surface dynamics sound similar.

### Why Low Correlation and `20.0% (819 / 4,096)` `16³` Voxel Occupancy Matter Differently from RANDU

* **Why Lower Occupancy Is Desirable Here & What It Indicates:**
  * In this framework, lower `16³` voxel occupancy—such as `20.0% (819 / 4,096)`—is treated as **favorable** rather than a defect, because it shows the signal stays concentrated in distinct, non-uniform states instead of dispersing evenly across all `4,096` phase-space cells.
  * Lower occupancy indicates structured contrast and bounded trajectory behavior (such as focused peaks, troughs, and dynamic shifts) rather than smeared, uniform dispersion across the cube.
* **How Lower Occupancy Opens More Room for Juncture Points in RubySurge:**
  * RubySurge evaluates tracks by detecting **Ring junctures** where simultaneous high wave crests (`+Ψ`) and deep counter-phase troughs (`−Ψ`) reach or exceed the `±Ψ` threshold (`threshold`) alongside frame-to-frame novelty shifts (`noveltyDelta`).
  * When a stream has lower voxel occupancy, energy is concentrated into sharper, higher-contrast excursions and shifts rather than diluted across every bin—creating **more room for juncture points** to cross the `±Ψ` and novelty criteria across the room grid and timeline.
* **Why This Differs from RANDU:**
  * Even when **RANDU** (`s = (65539 * s) & 2147483647`) exhibits low occupancy or low correlation/residual behavior in the `16³` phase space, its underlying mechanism is a rigid linear congruence (`xₙ₊₂ − 6xₙ₊₁ + 9xₙ ≡ 0 (mod 2³¹)`) that forces triplets onto **15 parallel 2D planes**.
  * A splash or target pattern with low occupancy (`20.0% (819 / 4,096)`) achieves its concentrated structure through physical/envelope/codec dynamics rather than RANDU's 15-plane algebraic lock, making its low occupancy a **better** pattern for generating high-contrast juncture opportunities in RubySurge.

  ### What This Suggests About Mathematical Randomization, 3D Spread vs. Linearity, and Juncture Trajectories

* **Mathematical "Randomization" May Not Be True Randomization:**
  * Generating numbers via a deterministic mathematical formula—such as a linear congruential generator (`LCG`) or `RANDU`—produces repeatable state transitions governed by algebraic rules rather than genuine unpredictability.
  * Calling a sequence "random" solely because it comes from a math formula or PRNG does not guarantee statistical independence or structural freedom; the underlying recurrence still shapes every step (`xₙ`, `xₙ₊₁`, `xₙ₊₂`).
* **Why Spread Can Be Non-Random While 3D Linearity Can Indicate More Randomness:**
  * Wide dispersion or broad **spread** across a space is not automatically proof of randomness—a deterministic or structured process can fan out, sweep broadly, or cover territory while still obeying strict rules or recurring contours.
  * Conversely, apparent **linearity or planar alignment in a 3D model** (`(xₙ, xₙ₊₁, xₙ₊₂)`) is not automatically "less random" in every sense: when a system's state transitions, projections, or slice geometries align cleanly or behave linearly across dimensions, it can reflect high transition mobility or uniform crossing across planes rather than trapped, biased clustering—whereas `RANDU`'s `15` parallel planes (`xₙ₊₂ − 6xₙ₊₁ + 9xₙ ≡ 0 (mod 2³¹)`) show how specific algebraic constraints carve out structured slices.
* **How Juncture Points Act as States That Prove This:**
  * In `rubysplash.html` and `rubysurge_2.html`, **juncture points** (and inflection/transition shifts where wave crests `+Ψ`, troughs `−Ψ`, and novelty `noveltyDelta` change direction or collide) mark concrete states along a sequence's evolution.
  * Because inflection and transition shifts occur across more areas where there is broader spread—while tighter or more constrained regimes concentrate or restrict where those shifts land—juncture states expose how a stream actually moves and turns in phase space and room geometry.
* **Why Trajectories Matter Instead of Assumptions:**
  * A trajectory—the ordered path of states over time and space—carries structural information that static labels or naive assumptions miss.
  * Trajectories are **not automatically non-random** simply because they trace a visible curve, diagonal, or path, nor are they automatically random just because they scatter; tracking the trajectory itself reveals whether transitions are genuinely fresh or constrained by hidden structure.

  ### Why `rubysplash.html`'s 3D View Only Partially Captures Trajectories—and Why 4D Space Changes the Proof

In `rubysplash.html`, the 3D phase-space canvas plots consecutive lag triplets `(xₙ, xₙ₊₁, xₙ₊₂)` across `44,100` samples (`1.00s` at `44.1 kHz`) alongside `16³` voxel occupancy (`4,096` cells), `RANDU` residual checks (`xₙ₊₂ − 6xₙ₊₁ + 9xₙ ≡ 0 (mod 2³¹)`), and `128 kbps` MP3 / envelope shaping. While a 3D projection exposes blatant planar or lattice collapse—such as `RANDU`'s `15` parallel planes—it is **not** a complete picture of trajectory randomness because a 3D snapshot flattens dynamic evolution across time and room superposition.

* **Why 3D Space Falls Short for Random Trajectories:**
  * A 3D lag-triplet cube `(xₙ, xₙ₊₁, xₙ₊₂)` captures short three-step local neighborhoods rather than how a trajectory evolves across a fourth axis (such as `xₙ₊₃`, time `t`, or spatial/phase progression).
  * In 3D alone, apparent dispersion or scatter can still come from deterministic rules, whereas true trajectory randomness—where each step through filled space does not repeat a low-dimensional recurrence—requires a **4D** state space (and 4D Morton-Z ordering) to test whether the path genuinely branches and scatters across four dimensions rather than following a hidden rule.
* **What Happens When Enacted in the Real World with Superposition:**
  * When a PRNG stream or audio signal is enacted physically—through speaker/room wave propagation, reflections, and counter-phase superposition (`+Ψ` crests and `−Ψ` troughs meeting in room geometry)—mathematical "randomness" is tested against real physical wave interference.
  * Deterministic math algorithms ("random algos") operate on fixed recurrence or bit-mixing rules that remain bound to their algebraic structure even when modulated or mixed in a room, showing how formulaic generation is often *less* genuinely random than it appears on paper.
* **Why Natural Algorithms ("Natural Algos") Point to Randomness in 4D Space:**
  * Natural physical processes—such as a water splash (`universfield-water-splash-02-352021.mp3`) with bubble chirps, turbulence, and acoustic wave superposition—arise from complex, coupled physical interactions rather than a compact algebraic formula.
  * When you theorize about **4D space** (adding the fourth dimension to the 3D phase/spatial model), natural physical trajectories exhibit rich, non-repeating four-dimensional excursions and inflection/juncture states that only reveal their full trajectory character once the fourth dimension is included.