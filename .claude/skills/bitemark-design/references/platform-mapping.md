# bitemark: platform mapping

## Fonts

```html
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;500;700;800&display=swap">
```

A native app must bundle the font file.

## CSS

```css
:root, [data-theme="dark"] {
  --background: #0D0D0D;
  --surface1: #161514;
  --surface2: #1D1B19;
  --surface3: #23211E;
  --border: #23211E;
  --border-visible: #3A3733;
  --text1: #FFFFFF;
  --text2: #A3A3A3;
  --text3: #7F7F7F;
  --text4: #646464;
  --accent: #DC223C;
  --accent-text: #EE455B;
  --accent-action: #EE455B;
  --accent-action-hover: #F47A8A;
  --accent-subtle: #2C1013;
  --on-accent: #0D0D0D;
  --success: #8CB571;
  --warning: #D1BD8D;
  --error: #EE455B;
  --success-bg: #20271B;
  --warning-bg: #2A2418;
  --error-bg: #2C1013;
}
[data-theme="light"] {
  --background: #F4F3F0;
  --surface1: #EAE8E4;
  --surface2: #E3E1DD;
  --surface3: #D6D3CD;
  --border: #D6D3CD;
  --border-visible: #A3A3A3;
  --text1: #0D0D0D;
  --text2: #3A3733;
  --text3: #646464;
  --text4: #7F7F7F;
  --accent: #DC223C;
  --accent-text: #BE1A32;
  --accent-action: #EE455B;
  --accent-action-hover: #F47A8A;
  --accent-subtle: #FCD9DD;
  --on-accent: #0D0D0D;
  --success: #4B7034;
  --warning: #745C1C;
  --error: #BE1A32;
  --success-bg: #E4ECDD;
  --warning-bg: #F0E9D6;
  --error-bg: #FCD9DD;
}
```

## Tailwind v4

```css
@theme inline {
  --color-background: var(--background);
  --color-surface1: var(--surface1);
  --color-surface2: var(--surface2);
  --color-surface3: var(--surface3);
  --color-border: var(--border);
  --color-border-visible: var(--border-visible);
  --color-text1: var(--text1);
  --color-text2: var(--text2);
  --color-text3: var(--text3);
  --color-text4: var(--text4);
  --color-accent: var(--accent);
  --color-accent-text: var(--accent-text);
  --color-accent-action: var(--accent-action);
  --color-accent-action-hover: var(--accent-action-hover);
  --color-accent-subtle: var(--accent-subtle);
  --color-on-accent: var(--on-accent);
  --color-success: var(--success);
  --color-warning: var(--warning);
  --color-error: var(--error);
  --color-success-bg: var(--success-bg);
  --color-warning-bg: var(--warning-bg);
  --color-error-bg: var(--error-bg);
  --font-mono: "JetBrains Mono", ui-monospace, monospace;
}
```

## Blood `ui`

Only the color constructor was checked, against `app/editor.blood` in the bitemark repo. Shadows and font loading are untested in Blood.

```text
background           ui.Color.srgb(13, 13, 13, 1.0)
surface1             ui.Color.srgb(22, 21, 20, 1.0)
surface2             ui.Color.srgb(29, 27, 25, 1.0)
surface3             ui.Color.srgb(35, 33, 30, 1.0)
border               ui.Color.srgb(35, 33, 30, 1.0)
border_visible       ui.Color.srgb(58, 55, 51, 1.0)
text1                ui.Color.srgb(255, 255, 255, 1.0)
text2                ui.Color.srgb(163, 163, 163, 1.0)
text3                ui.Color.srgb(127, 127, 127, 1.0)
text4                ui.Color.srgb(100, 100, 100, 1.0)
accent               ui.Color.srgb(220, 34, 60, 1.0)
accent_text          ui.Color.srgb(238, 69, 91, 1.0)
accent_action        ui.Color.srgb(238, 69, 91, 1.0)
accent_action_hover  ui.Color.srgb(244, 122, 138, 1.0)
accent_subtle        ui.Color.srgb(44, 16, 19, 1.0)
on_accent            ui.Color.srgb(13, 13, 13, 1.0)
success              ui.Color.srgb(140, 181, 113, 1.0)
warning              ui.Color.srgb(209, 189, 141, 1.0)
error                ui.Color.srgb(238, 69, 91, 1.0)
success_bg           ui.Color.srgb(32, 39, 27, 1.0)
warning_bg           ui.Color.srgb(42, 36, 24, 1.0)
error_bg             ui.Color.srgb(44, 16, 19, 1.0)
```
