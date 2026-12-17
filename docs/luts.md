# Bundled LUTs

Loopdrift bundles six `.cube` lookup tables in `assets/luts/`. The project generated them itself, so it owns them:

| File | Title in file |
| --- | --- |
| `animate_diff_pop.cube` | AnimateDiff Pop |
| `bleach_bypass.cube` | Bleach Bypass |
| `cool_moonlight.cube` | Cool Moonlight |
| `cyberpunk_neon.cube` | Cyberpunk Neon |
| `teal_and_orange.cube` | Teal and Orange |
| `warm_film.cube` | Warm Film |

Each file is a 17 x 17 x 17 table. The presets are parametric color transforms (gamma, saturation, pivot contrast, and shadow and highlight tints) written by `tool/generate-luts.mjs`.

## Regenerating

Run from the repository root with Node.js:

    node tool/generate-luts.mjs

The script overwrites the six files in place. Running it again produces the same bytes. This was checked by running it into a temporary directory and comparing the output with the committed files.

## Origin

`tool/generate-luts.mjs` was copied from the video-clip-editor project (`scripts/generate-luts.mjs`). Only the output directory and file names changed.

No third-party LUT files are bundled. The app can import `.cube` files chosen by the user at runtime. Those files are not part of the repository.
