---
name: hand-drawn-canvas-animation
description: Create, edit, and extend hand-drawn Canvas animations in Maakrop using the pinned upstream skill and Maakrop's Canvas/runtime/validation environment.
---

# Maakrop hand-drawn canvas animation adapter

This file defines Maakrop integration only. The creative and animation-authoring guidance lives in `upstream/SKILL.md` and its linked references/examples.

## Read order

1. Read `MAAKROP.md` for environment/runtime differences.
2. Read `upstream/SKILL.md` as the authoritative animation-craft skill.
3. Follow the upstream links progressively for drawing, motion, materials, scene design, timing, and quality guidance. Read any additional file when the current dependency, defect, implementation question, or review task requires it.
4. Maakrop overrides upstream workflows that require local preprocessing/build/delivery tooling. Do not run or ask for `scripts/render.mjs`, `scripts/verify.mjs`, `scripts/photo.mjs`, `scripts/roto.py`, npm installation, system Chrome, curl/download pipelines, ffmpeg, PNG-frame sequences, WAV export, MP4 rendering, Remotion integration, or video-file delivery. The current product deliverable is the editable self-contained HTML Canvas artifact plus Maakrop preview/validation evidence.
5. Do not treat this adapter as a replacement for upstream creative guidance, quality gates, references, or examples.

There is no hard whitelist of readable skill files. Maakrop exposes the complete pinned repository bundle through a read-only local skill tool. For ordinary authoring, prefer upstream references/examples/assets; upstream render/verify/package scripts are retained for source fidelity and maintainer compatibility audits, not for execution by the model.

## Maakrop execution contract

- Keep the result as editable HTML/CSS/JavaScript in the existing AI Canvas document.
- For a large self-contained film, do not depend on one giant Canvas create call. Create one structurally complete first revision, then use bounded exact patches on the same document. Inspect/search/read the current revision before dependent patches.
- Include the Maakrop animation metadata and runtime placeholder documented in `MAAKROP.md`.
- Maakrop injects the pinned shared production runtime for preview/export. Skill-container files are authoring references; they are not browser URLs.
- The authored document must remain self-contained with no remote runtime dependencies.
- Treat every saved Canvas revision and its validation result as a checkpoint.
- Reserve the last model round for the concise user-facing completion message; do not start another edit after the final verification pass.
- The local skill reader is read-only and must not expose Maakrop secrets, cookies, school credentials, internal databases, arbitrary filesystem paths, shell access, or network access.

## Editing lifecycle

For a local change, inspect/search/read the relevant block and its dependencies, patch the smallest correct scope, then verify.

For a broad redesign, intentionally inspect/read broader regions and continue editing the same document. Correctness and completion outrank artificial token or line-count limits.
