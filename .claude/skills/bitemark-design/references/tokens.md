# bitemark: tokens

Generated from `design-model.yaml`. Dark is the primary mode; light is derived.

## Primitives

**neutral**: 50 `#F4F3F0`, 100 `#EAE8E4`, 200 `#E3E1DD`, 300 `#D6D3CD`, 400 `#A3A3A3`, 500 `#7F7F7F`, 600 `#646464`, 700 `#3A3733`, 800 `#23211E`, 850 `#1D1B19`, 900 `#161514`, 950 `#0D0D0D`

**white**: 0 `#FFFFFF`

**brand**: 50 `#FDEEF0`, 100 `#FCD9DD`, 200 `#F9B0B9`, 300 `#F47A8A`, 400 `#EE455B`, 500 `#DC223C`, 600 `#BE1A32`, 700 `#8F1426`, 800 `#5A1019`, 900 `#2C1013`, 950 `#1D0B0D`

**green**: 50 `#E4ECDD`, 500 `#8CB571`, 700 `#4B7034`, 900 `#20271B`

**amber**: 50 `#F0E9D6`, 500 `#D1BD8D`, 700 `#745C1C`, 900 `#2A2418`

## Color roles

| Token | Dark | Light |
|---|---|---|
| `--background` | `#0D0D0D` | `#F4F3F0` |
| `--surface1` | `#161514` | `#EAE8E4` |
| `--surface2` | `#1D1B19` | `#E3E1DD` |
| `--surface3` | `#23211E` | `#D6D3CD` |
| `--border` | `#23211E` | `#D6D3CD` |
| `--border-visible` | `#3A3733` | `#A3A3A3` |
| `--text1` | `#FFFFFF` | `#0D0D0D` |
| `--text2` | `#A3A3A3` | `#3A3733` |
| `--text3` | `#7F7F7F` | `#646464` |
| `--text4` | `#646464` | `#7F7F7F` |
| `--accent` | `#DC223C` | `#DC223C` |
| `--accent-text` | `#EE455B` | `#BE1A32` |
| `--accent-action` | `#EE455B` | `#EE455B` |
| `--accent-action-hover` | `#F47A8A` | `#F47A8A` |
| `--accent-subtle` | `#2C1013` | `#FCD9DD` |
| `--on-accent` | `#0D0D0D` | `#0D0D0D` |
| `--success` | `#8CB571` | `#4B7034` |
| `--warning` | `#D1BD8D` | `#745C1C` |
| `--error` | `#EE455B` | `#BE1A32` |
| `--success-bg` | `#20271B` | `#E4ECDD` |
| `--warning-bg` | `#2A2418` | `#F0E9D6` |
| `--error-bg` | `#2C1013` | `#FCD9DD` |

Rules:

- `--accent` marks a state or an annotation: ink labels, active underline, nodes, arrows, boxes. It is never a text color.
- `--accent-text` is red text. `--accent-action` is anything filled that can be clicked.
- Near-black on `--accent` is 4.0:1. Use it only for ink labels of one to three bold words.
- `--text4` is 3.3:1. Disabled text and decoration only.
- Green and gold are statuses and code literals. They never decorate.

## Typography

| Token | Size | Weight | Line height | Tracking |
|---|---|---|---|---|
| `--display` | 72px | 800 | 1.0 | -0.05em |
| `--heading` | 20px | 500 | 1.3 | 0 |
| `--subheading` | 16px | 700 | 1.6 | 0 |
| `--body` | 16px | 400 | 1.625 | 0 |
| `--body-sm` | 14px | 400 | 1.6 | 0 |
| `--caption` | 12px | 400 | 1.5 | 0 |
| `--label` | 14px | 700 | 1.4 | 0 |

JetBrains Mono everywhere (OFL, Google Fonts). One monospaced family with a single-storey a and a descending f. Not identified. JetBrains Mono upright was compared and is not the same face.

Titles, tabs and state labels are uppercase. Sentences are lowercase.

## Spacing, radii, elevation, motion

| Token | Value |
|---|---|
| `--space-2xs` | 2px |
| `--space-xs` | 4px |
| `--space-sm` | 8px |
| `--space-md` | 16px |
| `--space-lg` | 24px |
| `--space-xl` | 32px |
| `--space-2xl` | 48px |
| `--space-3xl` | 64px |
| `--space-4xl` | 96px |
| `--radius-element` | 0px |
| `--radius-control` | 2px |
| `--radius-container` | 6px |
| `--shadow-window` dark | `0 24px 64px rgba(0, 0, 0, 0.45)` |
| `--shadow-window` light | `0 16px 40px rgba(13, 13, 13, 0.14)` |
| `--fast` | 90ms |
| `--normal` | 180ms |
| `--ease` | `steps(3, end)` |

## Icons

Phosphor Bold webfont, for the HTML views only: `https://cdn.jsdelivr.net/npm/@phosphor-icons/web@2.1.2/src/bold/style.css`. Chosen by the owner over Lucide and Material Symbols Sharp. Even, heavy strokes that match the bold mono text, drawn as filled shapes, and a checkerboard for pixelate. MIT license. Corners are slightly rounder than the labels.
