# Maakrop adapter

This file describes only the differences between the upstream hand-drawn animation workflow and Maakrop's execution environment.

The pinned upstream files remain authoritative for animation craft, style, examples, timing, helper behavior, and visual quality gates. Maakrop intentionally overrides upstream instructions that exist only to build or deliver offline video files.

## Canonical reading flow

1. Read this file for Maakrop-specific runtime constraints.
2. Read `upstream/SKILL.md`.
3. Follow upstream references, examples, and asset sources as needed for the animation itself.
4. Upstream preprocessing/render/verify/package scripts (`photo.mjs`, `roto.py`, `render.mjs`, `verify.mjs`) are retained for fidelity and maintainer compatibility audits; they are not ordinary authoring instructions. Additional files may still be inspected when debugging a concrete dependency or compatibility issue.

Progressive disclosure is a context-loading strategy, not a restriction. Do not preload the entire bundle into prompt context, but do not block the model from reading any relevant skill file through Maakrop's read-only local skill tool.

## Maakrop animation document contract

For an animation created in Maakrop, put this metadata near the top of the HTML and keep it synchronized with timing, format, and runtime changes:

```html
<script type="application/json" id="maakrop-animation-metadata">
{"version":1,"runtime":"hand-drawn-v1","style":"riso","aspectRatio":"16:9","durationSeconds":30,"visualAnchor":"one glowing point","runtimeModules":[]}
</script>
<script data-maakrop-animation-runtime="hand-drawn-v1"></script>
```

System rules:

- `style` is one of `ink | riso | screen | pencil | doodle | custom`.
- `aspectRatio` uses `W:H`, for example `16:9`, `9:16`, or `1:1`.
- `durationSeconds` describes the full film and should match the authored timeline.
- `visualAnchor` is optional metadata when the brief uses one.
- `runtimeModules` is optional and system-specific. `core.js` is always injected. Add only the helpers the authored film actually uses: `studio`, `cels`, `materials`, `sand`, `paper3d`, or `roto`. Requesting `cels` automatically loads `studio` first. Omit it (or use `[]`) for core-only films.
- The second script is a placeholder, not a network URL.
- Maakrop replaces the placeholder with the pinned trusted runtime during preview/export.
- The base runtime is upstream `core.js` only. Maakrop injects requested helper modules after it in a safe dependency order; `cels` implies `studio`.
- Do not inline or fetch trusted upstream runtime modules in the authored document.
- When `runtimeModules` requests `studio`, `cels`, `materials`, `sand`, `paper3d`, or `roto`, Maakrop injects the corresponding pinned upstream source only for that artifact. Other upstream files remain available in the skill container for authoring/reference and are not automatically web-accessible from the resulting HTML.
- Include `<meta name="viewport" content="width=device-width,initial-scale=1">` and responsive layout that contains the stage within mobile and desktop viewports.

## Environment differences

The upstream project includes a local project/render pipeline (npm dependencies, system Chrome, ffmpeg, preview grids/strips, MP4 rendering, verification scripts). Those files remain in the pinned mirror for upstream fidelity and maintainer auditing, but they are not part of the current Maakrop authoring workflow.

Ordinary Maakrop authoring instead uses:

- AI Canvas as the persistent editable document;
- the injected trusted runtime described above;
- Canvas inspect/search/read/patch operations for iterative editing;
- server-side animation validation after saved revisions;
- compact contact-sheet and targeted-frame visual review when useful;
- HTML preview/export as the primary runtime artifact.

Do not assume the browser artifact can import files from the provider skill container. During ordinary Maakrop authoring, do not run `photo.mjs`, `roto.py`, `render.mjs`, `verify.mjs`, npm installs, curl/download pipelines, system-Chrome render commands, ffmpeg, Remotion, PNG-frame/WAV export, MP4 encoding, or any other external preprocessing/video-file delivery step. Doodle/photo and found-motion techniques are usable only when the required image/clip data is already available in a self-contained form that obeys Maakrop's no-remote-resource contract; do not initiate the upstream acquisition/transcoding pipeline yourself.

## Validation and review

Each saved animation revision may return `animationValidation`. A passed validator confirms the bounded runtime/pixel checks for that exact revision; it does not replace the upstream quality gates.

When semantic/visual review is useful, use Maakrop's bounded contact-sheet or targeted-frame inspection. A later patch creates a new revision and invalidates visual evidence tied to an older revision.

Before final completion, keep editing the same document until the requested work is implemented and the latest revision has the required validation/review evidence.

## Security boundary

The skill container is an authoring environment only. Do not expose Maakrop credentials, cookies, school data, database connections, or internal secrets merely to make skill files readable.
