# Hand-drawn Canvas Animation Skill

Maakrop adapter plus a pinned upstream snapshot for Part 86.

- `SKILL.md` — Maakrop integration contract; it does not replace upstream creative guidance.
- `MAAKROP.md` — runtime, Canvas, validation, security, and progressive-disclosure environment differences.
- `upstream/` — byte-for-byte mirror of `alesha-pro/tools/skills/hand-drawn-canvas-animation` at commit `dc0083c0d17581f04ebbca962771e36f82f31af8`.
- `upstream/UPSTREAM.json` — provenance, source tree SHA, and per-file Git blob hashes for the complete mirror.

Runtime policy in Maakrop:
- `core.js` is always injected.
- `studio.js`, `cels.js`, `materials.js`, `sand.js`, `paper3d.js`, and `roto.js` are optional trusted modules selected per artifact; `cels` implies `studio`.
- Upstream preprocessing/render/verify/package scripts (`photo.mjs`, `roto.py`, `render.mjs`, `verify.mjs`), external download/transcode pipelines, ffmpeg/MP4/PNG-sequence/WAV delivery, and Remotion instructions are retained only for mirror fidelity and maintainer audits. They are not current Maakrop authoring capabilities.

The upstream project is MIT licensed. Preserve attribution and update the pinned snapshot intentionally rather than fetching latest files at runtime.
