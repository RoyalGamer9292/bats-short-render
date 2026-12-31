# Scene slot — FILLED: bats in the golf net (proof only, do not publish)

Our own film files (39 s, 1170 frames, own script/visuals):

- `film.json` — frames/cuts/views/groups/words (captions timed to voice.wav)
- `scene.blood` — our scene code (the only .blood file allowed in repo)
- `sounds.csv` — sound cues (flaps, rustle, snips, release)
- `voice.wav` — Kokoro narration, loudness-normalised

No skill files here. The build concatenates the kit from the skill copy that
the workflow downloads at run time. Run `bash ci/verify_no_skill.sh`
from the repo root before pushing. In a public repo these files are public.
