import yaml,pathlib,re
O=pathlib.Path(__file__).resolve().parent.parent; M=yaml.safe_load((O/'design-model.yaml').read_text()); P=M['primitives']['colors']; T=M['tokens']; C=M['components']
def res(v):
    m=re.fullmatch(r'\{(\w+)\.(\w+)\}',v); return {str(k):x for k,x in P[m[1]].items()}[m[2]] if m else v
n=lambda k:'--'+k.replace('_','-')
def tb(h,rows): return '| '+' | '.join(h)+' |\n|'+'---|'*len(h)+'\n'+''.join('| '+' | '.join(str(c) for c in r)+' |\n' for r in rows)+'\n'
D,L=T['colors']['dark'],T['colors']['light']; ty={k:v for k,v in T['typography'].items() if isinstance(v,dict)}
(O/'references/tokens.md').write_text('# bitemark: tokens\n\nGenerated from `design-model.yaml`. Dark is the primary mode; light is derived.\n\n## Primitives\n\n'
+''.join(f'**{k}**: '+', '.join(f'{s} `{h}`' for s,h in d.items())+'\n\n' for k,d in P.items())
+'## Color roles\n\n'+tb(['Token','Dark','Light'],[[f'`{n(k)}`',f'`{res(D[k])}`',f'`{res(L[k])}`'] for k in D])
+'''Rules:

- `--accent` marks a state or an annotation: ink labels, active underline, nodes, arrows, boxes. It is never a text color.
- `--accent-text` is red text. `--accent-action` is anything filled that can be clicked.
- Near-black on `--accent` is 4.0:1. Use it only for ink labels of one to three bold words.
- `--text4` is 3.3:1. Disabled text and decoration only.
- Green and gold are statuses and code literals. They never decorate.

## Typography

'''+tb(['Token','Size','Weight','Line height','Tracking'],[[f'`{n(k)}`',v['size'],v['weight'],v['line_height'],v['letter_spacing']] for k,v in ty.items()])
+f"JetBrains Mono everywhere (OFL, Google Fonts). {T['typography']['observed_style']}\n\nTitles, tabs and state labels are uppercase. Sentences are lowercase.\n\n## Spacing, radii, elevation, motion\n\n"
+tb(['Token','Value'],[[f'`--space-{k}`',f'{v}px'] for k,v in T['spacing'].items()]+[[f'`--radius-{k}`',f'{v}px'] for k,v in T['radii'].items()]+[['`--shadow-window` dark',f"`{T['elevation']['window']}`"],['`--shadow-window` light',f"`{T['elevation']['window_light']}`"],['`--fast`',T['motion']['duration_fast']],['`--normal`',T['motion']['duration_normal']],['`--ease`',f"`{T['motion']['easing']}`"]])
+f"## Icons\n\nPhosphor Bold webfont, for the HTML views only: `{T['iconography']['fallback_kit']['cdn']}`. {T['iconography']['fallback_kit']['match_reasoning']}\n")
def fmt(v): return ', '.join(f'{a}: {b}' for a,b in v.items()) if isinstance(v,dict) else v
(O/'references/components.md').write_text('# bitemark: components\n\n`observed` was in the reference image. `derived` follows from it, with the reason. Live versions: `component-library.html`.\n\n'
+''.join(f"## {k.replace('_',' ').capitalize()} ({v['source']})\n\n"+tb(['Property','Value'],[[a.replace('_',' '),fmt(b)] for a,b in v.items() if a!='source']) for k,v in C.items())
+'''## Shared states

| State | Treatment |
|---|---|
| Hover | one surface step up; links underline |
| Pressed | `--border-visible` fill; primary drops to `--accent` |
| Focus | 2px `--accent-action` outline, 2px offset; fields turn their border red |
| Disabled | `--text4`, dashed border where there is one |
| Selected row | `--surface2` with a 3px `--accent` bar on the left |

## Ink label shape

Almost a rectangle, like a strip of paper cut by hand: six points, straight smooth sides, no two corners level. The outline is irregular, the edge is not.

- Corners move up to 2.5px. The text stays level and keeps 9px of padding, so the cut never touches a letter.
- Four fixed outlines rotate so neighbours differ. They never change between renders.
- Only ink labels have this shape. Buttons, inputs, tabs and panels stay square, so a label never looks clickable.
- Native: one filled polygon with six points.
- Dropped: torn, dithered, dry-marker and crossed-scratch edges. They hurt reading at this size, and a cross at the end looks like a close button.

The hero headline of the landing page has a few hairline scratches (`--slits`). They never appear inside an app.

## Arrow

Same seven points and order as `arrow_outline` in `core/document.blood`: tail, neck, barb, tip, barb, neck, tail. `w` is the width, already shrunk for short arrows, and `len` the length.

| Point | Along | Side |
|---|---|---|
| tail | 0 | ±0.24w |
| neck | len - 2.18w | ±0.24w |
| barb | len - 2.60w | ±1.00w |
| tip | len | 0 |

Straight body, symmetric head. The arrow is exact; only the label has an irregular cut.

Nothing covers the tip: handles and cursors stay off it.

## Text field

No effects. The border turns red on focus and the system caret is red. An error adds a tinted fill and a message, so it never depends on the border alone.

## Dithered art

`dither()` in any of the HTML views: 4x4 ordered matrix, 3px cells, light from the top left. Pixelated regions use `mosaic()` with flat greys so they are not confused with art.
''')
def rows(m): return '\n'.join(f'  {n(k)}: {res(v)};' for k,v in m.items())
def ink(h): return ', '.join(str(int(h[i:i+2],16)) for i in (1,3,5))
(O/'references/platform-mapping.md').write_text(f'''# bitemark: platform mapping

## Fonts

```html
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;500;700;800&display=swap">
```

A native app must bundle the font file.

## CSS

```css
:root, [data-theme="dark"] {{
{rows(D)}
}}
[data-theme="light"] {{
{rows(L)}
}}
```

## Tailwind v4

```css
@theme inline {{
{chr(10).join(f"  --color-{k.replace('_','-')}: var({n(k)});" for k in D)}
  --font-mono: "JetBrains Mono", ui-monospace, monospace;
}}
```

## Blood `ui`

Only the color constructor was checked, against `app/editor.blood` in the bitemark repo. Shadows and font loading are untested in Blood.

```text
{chr(10).join(f"{k:20} ui.Color.srgb({ink(res(v))}, 1.0)" for k,v in D.items())}
```
''')
(O/'SKILL.md').write_text('''---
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
''')
