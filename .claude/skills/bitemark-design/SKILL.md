---
name: bitemark-design
description: "This skill should be used when the user explicitly says 'Bitemark style', 'Bitemark design', '/bitemark-design', or directly asks to use/apply the Bitemark design system. NEVER trigger automatically for generic UI or design tasks."
version: 1.0.0
allowed-tools: [Read, Write, Edit, Glob, Grep]
---

# bitemark

When this skill is active, every UI decision follows this design language. Load JetBrains Mono first (see `references/platform-mapping.md`).

## 1. Philosophy

A lab instrument with one red light. The grid is strict, the type is one monospaced family and almost everything is grey on black. Then one red shows up, flat and solid, like a strip of paper stuck on a report. It draws on terminals, one-bit computer graphics and marked-up paperwork. The tension is precision against alarm: a calm tool with one loud color.

## 2. Principles

1. **Red is a signal.** If a red thing is neither a state, an action nor an annotation, it is wrong.
2. **Usable first.** Controls are square and clean. Only ink labels have an irregular outline, and it is smooth. The nod to Blood is the red, the monospaced type and the dithered art.
3. **One family.** Hierarchy comes from case, weight and grey.
4. **Flat until it is a window.** Only windows and dialogs have a shadow or a 6px radius.
5. **Say what to do.** A red triangle comes before every instruction.
6. **Art is dithered.** No photos, no gradients, no outline illustrations.

## 3. Craft rules

| Layer | What | How |
|---|---|---|
| 1 | The state or claim | ink label, at most four per view |
| 2 | What to read | `--text1`, sentence in lowercase |
| 3 | Context | `--text2` |
| 4 | Metadata | `--text3`, `--caption` |

- **Layout:** title and two or three lines in a 240px left column, the demo on the right. Do not alternate sides.
- **Type budget:** three sizes per view. The display size appears once.
- **Spacing:** 64 to 96 between sections, 8 to 24 inside them.
- **Copy:** short, dry, lowercase. Uppercase for titles, tabs and labels.
- **Squint test:** blurred, a view shows one or two red spots. If there are more, remove labels.

## 4. Never

- No second accent color.
- No gradients or glows.
- No radius above 6px and no pills.
- No shadow on panels, buttons or cards.
- No sans or serif font.
- No ink label longer than three words outside an annotation.
- No torn, scratched or dithered edges on any control or label.
- No dither outside the art.
- No fades: motion moves in steps.
- No `--accent` as a text color.
- No Blood logo, drop or illustrations: this is a separate project.

## Logo and art

- Logo: `logos/bitemark.svg`, a window with fangs. One flat color, same drawing at every size. No dots or title bar on it: the app is not only for macOS.
- Hero art: the bitten window. The logo bites, the art is what it leaves.
- In running text the name never goes alone the first time: "Bitemark, a screenshot tool".
- The other files in `logos/` were rejected. `cap.svg` is the old Bloody Cap logo.

## 5. Workflow

1. Load the font and set the tokens from `references/tokens.md`.
2. Build with `references/components.md`.
3. Do the squint test.
4. Check dark, then light.
5. Test long file names, an empty list and 100 items.

## 6. Files

| File | Contains |
|---|---|
| `design-model.yaml` | source of truth; change it first |
| `references/tokens.md` | colors, type, spacing, motion |
| `references/components.md` | component specs and states |
| `references/platform-mapping.md` | CSS, Tailwind and Blood colors |
| `source/` | page sources; rebuild with `uv run --with pyyaml python source/build.py`, then the same with `source/docs.py` |
| `component-library.html`, `preview.html`, `landing-page.html`, `app-screen.html` | live views |
