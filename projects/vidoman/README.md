# VidoMan — Overview, What Worked, and What Did Not

## Overview
VidoMan is an purposefully basic browser-based video and audio signal digest workflow designed to compress a video file into lightweight numerical and visual cues—such as sampled frame luminance, dominant/average color, pixel-change percentages and deltas, and audio RMS/peak/delta values—so riddle clues and video dynamics can be evaluated without sending raw video files directly. The goal is to give an AI as little information as possible in a complex format that mimicks deterministic social cues without randomization. If it can use this basic information to answer a couple sentence riddle, it passes the test. Otherwise, it fails.

## What Worked
- **Clue-paired digest evaluation:** When both the riddle/clue text and a structured VidoMan digest were provided (`tension.mp4`), mapping the numerical arcs (audio RMS/peaks, luminance swings, warm/cool shifts, and pixel change rates) onto the wording of the riddle produced accurate, well-grounded answers.
- **Browser-side signal extraction & export:** Sampling frames along the timeline, computing pixel deltas and color/luma metrics, pairing audio amplitude/delta windows, and exporting a compact text/JSON digest worked reliably in a single-file HTML workflow.

## What Did Not Work
- **Direct video file inspection with no clue:** AI could not evaluate any video without multiple sentence clues under any circumstance. Further testing is needed but preliminary results indicate that even with pattern analysis pixel complexity is too high for it to correctly capture and understand video with audio context in +/- time as long as video varies. 
    - **What does this mean?** It is unlikely any AI company can analyze movies and TV Show content with any type of complexity analysis, even if it can identify persons, places, and things. We either need to develop AI "eyeball" algo or we need to develop a method for pattern analysis to occur at the pixel level in ways where P approaches to equal NP. Otherwise, AI, and even AGI, will never become a legitimate Super Intelligence (SI). 