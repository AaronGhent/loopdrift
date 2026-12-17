/**
 * Generates the six parametric .cube LUTs into assets/luts.
 *
 * Copied from the video-clip-editor project (scripts/generate-luts.mjs) for
 * provenance. Changed here: the output directory and the file names.
 *
 * The presets are color transforms we own (contrast/saturation/tint
 * curves — no third-party material), tuned for VJ projector playback
 * and AnimateDiff vid2vid guidance (high contrast + saturation shape
 * the diffusion output more strongly).
 *
 * Usage: node tool/generate-luts.mjs (run from the repository root)
 * Re-running overwrites the generated files in place.
 */

import { writeFileSync, mkdirSync } from 'node:fs'
import { join, resolve } from 'node:path'

const OUT_DIR = resolve(process.cwd(), 'assets/luts')

// File names used by the committed assets.
const FILE_NAMES = {
  'AnimateDiff Pop': 'animate_diff_pop',
  'Teal and Orange': 'teal_and_orange',
  'Cyberpunk Neon': 'cyberpunk_neon',
  'Bleach Bypass': 'bleach_bypass',
  'Warm Film': 'warm_film',
  'Cool Moonlight': 'cool_moonlight',
}
const SIZE = 17 // LUT_3D_SIZE — 17³ is compact and universally supported

mkdirSync(OUT_DIR, { recursive: true })

/**
 * Transform definition. All inputs/outputs are channel values in [0,1].
 * Order: gamma → saturation (rec709 luma) → pivot contrast (linear
 * around 0.5) → shadow/highlight split toning.
 */
function makeTransform({ contrast = 0, saturation = 1, gamma = 1, shadowTint = [0, 0, 0], highlightTint = [0, 0, 0] }) {
  return (r, g, b) => {
    // Gamma per channel
    let [rr, gg, bb] = [r, g, b].map((v) => Math.pow(v, gamma))

    // Saturation around rec709 luma
    if (saturation !== 1) {
      const luma = 0.2126 * rr + 0.7152 * gg + 0.0722 * bb
      rr = luma + (rr - luma) * saturation
      gg = luma + (gg - luma) * saturation
      bb = luma + (bb - luma) * saturation
    }

    // Pivot contrast (linear around mid gray; k > 1 expands, 0..1 contracts)
    if (contrast !== 0) {
      const k = 1 + contrast
      const pc = (v) => (v - 0.5) * k + 0.5
      rr = pc(rr)
      gg = pc(gg)
      bb = pc(bb)
    }

    // Shadow/highlight split toning (weighted by rec709 luma)
    const luma = 0.2126 * rr + 0.7152 * gg + 0.0722 * bb
    const shadowW = Math.pow(1 - luma, 2)
    const highlightW = Math.pow(luma, 2)
    rr += shadowTint[0] * shadowW + highlightTint[0] * highlightW
    gg += shadowTint[1] * shadowW + highlightTint[1] * highlightW
    bb += shadowTint[2] * shadowW + highlightTint[2] * highlightW

    // Clamp
    const clamp = (v) => Math.min(1, Math.max(0, v))
    return [clamp(rr), clamp(gg), clamp(bb)]
  }
}

const PRESETS = {
  'AnimateDiff Pop': makeTransform({ contrast: 0.6, saturation: 1.35, gamma: 0.95 }),
  'Teal and Orange': makeTransform({
    contrast: 0.35,
    saturation: 1.15,
    shadowTint: [0.0, 0.06, 0.08],
    highlightTint: [0.1, 0.03, -0.05],
  }),
  'Cyberpunk Neon': makeTransform({
    contrast: 0.45,
    saturation: 1.4,
    shadowTint: [0.08, 0.0, 0.1],
    highlightTint: [0.0, 0.06, 0.1],
  }),
  'Bleach Bypass': makeTransform({ contrast: 0.55, saturation: 0.45 }),
  'Warm Film': makeTransform({
    contrast: 0.25,
    saturation: 1.05,
    shadowTint: [0.02, 0.03, -0.02],
    highlightTint: [0.08, 0.04, -0.03],
  }),
  'Cool Moonlight': makeTransform({
    contrast: 0.3,
    saturation: 1.0,
    shadowTint: [0.0, 0.02, 0.1],
    highlightTint: [0.0, 0.03, 0.08],
  }),
}

function formatChannel(v) {
  // 6 decimal places is plenty for 17³
  return v.toFixed(6)
}

for (const [name, transform] of Object.entries(PRESETS)) {
  const lines = []
  lines.push(`TITLE "${name}"`)
  lines.push(`LUT_3D_SIZE ${SIZE}`)
  lines.push('DOMAIN_MIN 0.0 0.0 0.0')
  lines.push('DOMAIN_MAX 1.0 1.0 1.0')
  lines.push('')

  // .cube iteration order: R changes fastest, then G, then B
  for (let bi = 0; bi < SIZE; bi++) {
    for (let gi = 0; gi < SIZE; gi++) {
      for (let ri = 0; ri < SIZE; ri++) {
        const r = ri / (SIZE - 1)
        const g = gi / (SIZE - 1)
        const b = bi / (SIZE - 1)
        const [rr, gg, bb] = transform(r, g, b)
        lines.push(`${formatChannel(rr)} ${formatChannel(gg)} ${formatChannel(bb)}`)
      }
    }
  }

  const file = join(OUT_DIR, `${FILE_NAMES[name] ?? name}.cube`)
  writeFileSync(file, lines.join('\n') + '\n')
  console.log(`wrote ${file} (${lines.length} lines)`)
}
