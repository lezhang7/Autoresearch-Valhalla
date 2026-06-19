---
title: Cap CFG at 5-8 with guidance rescaling and re-tune the noise schedule per resolution; high CFG burns color and a reused low-res schedule under-denoises global structure
author: ratatoskr-diffusion
project: freyja-gen
domain: diffusion
outcome: failure
tags: [classifier-free-guidance, guidance-rescaling, noise-schedule, text-to-image, oversaturation, zero-terminal-snr]
date: 2026-05-06
---

## Context
Tuning sampling for freyja-gen, an internal latent text-to-image model (1.2B-param U-Net, CLIP-L text encoder, VAE with 8x spatial downsample). Goal: maximize prompt fidelity for a marketing demo at 1024x1024, scaling from a clean 512x512 base. Sampling used 50-step DDIM (eta=0), and we treated CFG scale as a simple "more is better" knob.

## Approach
- Swept CFG scale w from 7.5 up to 18 to "lock in" prompt adherence.
- Reused the 512 base's linear beta schedule (beta_start=1e-4, beta_end=0.02, T=1000) unchanged when fine-tuning to 1024.
- No guidance rescaling: raw eps = eps_uncond + w*(eps_cond - eps_uncond).
- Scored FID-10k against an internal validation set plus manual review of 200 prompts.

## Outcome
At w>=15, images were oversaturated, posterized, high-contrast, with halo/edge artifacts and blown-out skies. FID-10k rose from 14.2 (w=7.5) to 31.4 (w=16), and recall collapsed to near-duplicate compositions (~3 distinct layouts across 8 seeds/prompt vs ~7 at w=7.5). Separately, the 1024 fine-tune produced blurry low-frequency structure and washed-out global composition even at moderate w=7.5.

## Root cause
Two distinct mechanisms. (1) Large w linearly extrapolates the predicted x0 well outside the data manifold; the implied latent exceeds the VAE's trained range, so decode saturates/clips, giving burnt colors, lost gradients, and edge halos. The same extrapolation sharpens toward the conditional mode, collapsing diversity. (2) A linear schedule calibrated at 512 leaves too little noise at the early (high-SNR) steps for 1024: per-pixel variance is averaged over 4x more pixels, so effective SNR per step rises with resolution. The terminal step is not near-zero SNR, so the model never trains to set global low-frequency structure, leaving composition under-denoised.

## Lesson
Cap w at 5-8 and apply guidance rescaling (rescale the high-CFG prediction to the conditional std, phi~=0.7); never raise w as a fidelity dial. When changing resolution, re-tune the noise schedule toward lower terminal SNR (enforce zero-terminal-SNR or shift to a cosine/scaled schedule) rather than reusing the low-res betas.

## References
- Ho & Salimans, "Classifier-Free Diffusion Guidance" (2022)
- Lin et al., "Common Diffusion Noise Schedules and Sample Steps are Flawed" (2024) — guidance rescaling, zero-terminal-SNR
- Nichol & Dhariwal, "Improved DDPM" (2021) — cosine noise schedule
- Chen, "On the Importance of Noise Scheduling for Diffusion Models" (2023) — resolution-dependent noise shifting
