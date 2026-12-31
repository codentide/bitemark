# bitemark: components

`observed` was in the reference image. `derived` follows from it, with the reason. Live versions: `component-library.html`.

## Ink label (observed idea, own shape)

| Property | Value |
|---|---|
| background | {accent} |
| color | {on_accent} |
| padding | 0 9px |
| height | 24px |
| radius | 0 |
| edge | smooth irregular cut: six points, corners off by up to 2.5px, four variants |
| weight | 700 |
| case | upper, or as typed inside code |

## Annotation (derived)

| Property | Value |
|---|---|
| color | {accent} |
| arrow | seven points, symmetric; straight body 0.48w, head 2.6w long and 2w wide, base notched 0.42w |
| box | 4px stroke, square |
| justified by | It points at a detail, so it stays thin and exact. The body is close to the box stroke. Only the label has an irregular cut. |

## Tab (observed)

| Property | Value |
|---|---|
| active | text1 with 3px accent line |
| inactive | text2 with 1px border-visible underline |
| case | upper |
| gap | 24px |

## Panel (observed)

| Property | Value |
|---|---|
| background | {surface1} |
| border | none |
| padding | 16px 24px |
| radius | {radii.control} |

## Window (observed)

| Property | Value |
|---|---|
| background | {background} |
| border | 1px solid {border} |
| radius | {radii.container} |
| shadow | {elevation.window} |
| titlebar | 40px, {surface1} |

## Button secondary (observed)

| Property | Value |
|---|---|
| background | {surface1} |
| color | {text1} |
| padding | 0 16px |
| height | 44px |
| radius | {radii.control} |
| hover | {surface3} |

## Button primary (derived)

| Property | Value |
|---|---|
| background | {accent_action} |
| color | {on_accent} |
| padding | 0 16px |
| height | 44px |
| radius | {radii.control} |
| weight | 700 |
| hover | {accent_action_hover} |
| justified by | Reference has no filled button. Extends the ink label: near-black on red, using the brighter red so the text reaches 5.2:1. |

## Button ghost (observed)

| Property | Value |
|---|---|
| color | {accent_text} |
| background | none |
| hover | underline |

## Timeline (observed)

| Property | Value |
|---|---|
| line | 2px {accent} |
| node | 10px disc |
| current | 16px disc |

## Diff row (observed)

| Property | Value |
|---|---|
| removed | {error_bg} |
| added | {success_bg} |

## Instruction (observed)

| Property | Value |
|---|---|
| pattern | text2 context, accent triangle, text1 action |

## Input (derived)

| Property | Value |
|---|---|
| background | {surface1} |
| border | 1px solid {border_visible} |
| focus | 1px {accent_action} border and a red system caret |
| error | 1px {error} border, {error_bg} fill, message below |
| height | 44px |
| radius | {radii.control} |
| justified by | Same surface as the install box. Typing needs a clear state, not an effect. |

## Checkbox (derived)

| Property | Value |
|---|---|
| size | 16px |
| checked | {accent_action} square with a near-black tick |
| justified by | Square like every handle. No radius on elements. |

## Switch (derived)

| Property | Value |
|---|---|
| form | two-cell block, 36x18, square |
| justified by | Radii primitives stop at 6 and pills do not exist in the reference. |

## Slider (derived)

| Property | Value |
|---|---|
| form | timeline line with a 16px disc |
| justified by | Reuses the observed timeline. |

## Dialog (derived)

| Property | Value |
|---|---|
| form | window with title bar |
| justified by | The reference only raises windows. |

## Toast (derived)

| Property | Value |
|---|---|
| form | panel with an ink label for the status |
| justified by | Status is always an ink label followed by a sentence. |

## Shared states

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
