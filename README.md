# Chunked CPU render for our 3D Short (GitHub Actions)

Renders our own film scene in parallel frame chunks on GitHub-hosted
Ubuntu runners, using Mesa llvmpipe (software Vulkan) — no GPU anywhere.

## Licence boundary (read first)

The 3d-what-if-shorts skill licence allows using it ourselves and
publishing/monetising the videos, but forbids giving away, sharing,
publishing or uploading the skill itself, whole or in part. So:

- This repo contains **only our own work**: the film scene, this workflow,
  and small mechanical patch/setup scripts.
- The skill zip is **downloaded at run time from the author's own public
  link** (the Google Drive file linked from the author's doc), verified
  against a pinned SHA-256, patched in the runner's home directory, and
  never committed, cached as a repo file, or uploaded as an artifact.
- The tools it needs (Blood, Bloodshot SDK, OIDN, wgpu, FFmpeg source) are
  fetched by the skill's own hash-checked installer from their original
  publishers. The Actions cache holds only those installed third-party
  tools (`~/.3d-what-if-shorts`), never the skill.
- Run `bash ci/verify_no_skill.sh` before every push. If it complains,
  do not push.

## Public vs private (why this design exists)

- **Public repo:** standard GitHub-hosted runners are free with no minute
  cap, and the Linux runner is **4 vCPU / 16 GB RAM** (14 GB SSD).
- **Private repo (GitHub Free):** ~2,000 included Linux minutes/month
  ($12 of compute at $0.006/min), and the same `ubuntu-24.04` label is
  only **2 vCPU / 8 GB** — so each frame is also slower, roughly up to 2x.
- Making a repo public only briefly and then private again does **not**
  undo the exposure: anyone could have cloned it, and logs/artifacts were
  visible during the window. That is exactly why the skill must never be
  in here even for one minute — but our own scene would be exposed.

**Visibility warning:** in a public repo our scene code, workflow logs,
proof frames and the finished video artifact are public while they exist.
Download the final artifact promptly, then delete the artifacts (and flip
the repo private or delete it) if the film should not stay public. If the
scene itself must stay secret, use a private repo and accept the minute
limit — the workflow is identical.

## How a run works

Dispatch **Actions → Render Short → Run workflow**:

1. `plan` — reads `scene/film.json`, splits frames into chunks
   (default 60 frames/chunk; 1140 frames = 19 chunks).
2. `proof` — apt deps, tool cache restore, skill download + patches,
   doctor → install → doctor, first-picture (glass ball), then renders
   proof frames (first/middle/last, or your list) and uploads them.
   **Always run `mode=proof` first on a new scene/runner change** and
   look at the proof frames before a full render.
3. `chunks` (full mode) — up to 20 chunk jobs in parallel (Free-plan
   concurrency limit). Each renders its frame range and encodes an x264
   segment (crf 12) so artifacts total ~100 MB instead of 1–2 GB of PNGs
   (Free artifact storage is only 500 MB; segments expire after 1 day).
4. `assemble` — full skill build once (lint/scout/caption checks + audio
   mix), joins segments, muxes the mix, encodes crf 14 with system
   ffmpeg/libx264, verifies frame count, uploads `final-short` (3 days).

Note: the skill's private Linux ffmpeg has no libx264 (its own final
encode on Linux would be MPEG-4), so segment/final encoding here uses
Ubuntu's ffmpeg with libx264 — same frames, better codec. Audio mix and
all checks are the skill's own.

## Time / minute estimates (1140 fine frames, 38 s film)

Measured locally on a shared 4-vCPU VM: 26.7 s/fine frame (simple scene),
5.7 s/quick frame. Runner CPU speed and scene richness are unknown until
the proof run measures them — treat these as planning ranges, and read
the proof job's timing to recalibrate.

| | Public (4 vCPU) | Private (2 vCPU) |
|---|---|---|
| Render job-minutes (1140 × ~27 s, private ~2x/frame) | ~510 | ~850–1,010 |
| Overhead (apt/cache/compile per chunk, proof, assemble) | ~110 | ~140 |
| **Total billed minutes per film** | **0 (unlimited)** | **~990–1,150** |
| Films per month on Free | unlimited* | ~1.7–2.0 |
| Wall time (19 chunks in parallel) | ~35–50 min | ~55–75 min |

\* Still bounded by 20 concurrent jobs, 6 h/job, artifact storage, and
fair-use/ToS — this is for rendering our own films, not a general farm.

Quick (540×960) full render: ~110 render-minutes public. Proof-only run:
~8–15 min wall (first run slower: tool downloads + FFmpeg compile,
roughly +5–10 min; the cache makes later runs fast).

Chunk size: 60 balances overhead vs wall time. 30 = 38 jobs in 2 waves,
more overhead, similar wall. 120 = 10 jobs, less overhead, ~1 h wall
public. A richer scene (2–3x s/frame) scales all numbers linearly —
increase chunk count rather than chunk size.

## Updating the skill pin

If the author publishes a new zip, the SHA-256 check fails on purpose.
Re-download from the author's doc link, verify it is really the author's
release, update `SKILL_URL`/`SKILL_SHA256` in the workflow and the cache
key version, and re-check `ci/patch_skill.py` anchors (it fails loudly if
the skill changed). Never commit the zip to "fix" a failed download.

## Failure notes

- Cache evicts after 7 days unused (10 GB/repo limit; our cache ~0.6 GB).
  A cold run just re-downloads and recompiles FFmpeg.
- If a chunk fails, re-run only failed jobs; segments already uploaded
  stay valid for 1 day.
- `doctor` failing on CPU flags: runners must have AVX2/BMI2 etc. (the
  skill checks `/proc/cpuinfo`). Standard x64 runners normally do; if a
  runner lacks them, re-run the job.
