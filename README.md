<picture>
  <source media="(prefers-color-scheme: dark)" srcset="brand/readme-dark.png">
  <img src="brand/readme-light.png" alt="Leave a bite mark. Bitemark is a screenshot tool that gets your point across.">
</picture>

# Bitemark

Bitemark is a screenshot tool for macOS. Press a hotkey, select an area, and it is already on your clipboard. Point at what matters, copy again and paste it anywhere.

It lives in the menu bar. There is no account and nothing is uploaded.

> **Early build.** It works, and it can still change a lot. It is written in [Blood](https://github.com/anomalyco/blood), a pre-alpha language.

## Install

You need a Mac with Apple silicon and macOS 15 or later.

**With a command.** It downloads the last release, checks who signed it and puts it in Applications. Run it again to update. You can [read it first](scripts/install.sh).

```bash
curl -fsSL https://raw.githubusercontent.com/codentide/bitemark/main/scripts/install.sh | bash
```

**With the disk image.** Download it from the [last release](https://github.com/codentide/bitemark/releases/latest) and drag Bitemark to Applications. macOS blocks it the first time, because it is not signed with an Apple Developer account:

1. Open Bitemark, and choose **Done** in the warning. Do not move it to the Trash.
2. Go to **System Settings > Privacy & Security**, and at the end choose **Open Anyway**.

Either way, macOS asks for a permission called screen and system audio recording on the first capture. Bitemark only takes still pictures, when you ask for one. It does not record sound.

## What it does

- **Copies right away:** the capture is ready to paste when you let go of the mouse. Settings has what happens next: show it, copy it, save it.
- **Waits quietly:** about 17 MB of memory in the menu bar, and no processor.
- **Marks:** arrows, boxes and text on red labels. A mark can be moved and resized after drawing it, with the Move tool or with the one that made it. Double click a text to correct it.
- **Captures:** an area, the whole screen, or the whole screen after 3 seconds.
- **Opens:** an image file, or the image on your clipboard.
- **Keeps your original:** marks are added on export. Draw past the edge and the image grows to fit.
- **Speaks:** English and Spanish, following your system.

## Shortcuts

| Keys | Action |
|---|---|
| `⇧⌘2` | Capture an area from any app. Change it in Settings |
| `⌘C` | Copy the image with its marks, and close the editor. Settings can keep it open |
| `⌘S` | Save a PNG in your screenshots folder |
| `⌘Z` | Undo the last change |
| `⇧⌘Z` | Redo it |
| `⌫` | Delete the selected mark |
| `Esc` | Let go of the selected mark, and then close the editor |
| `Enter` / `Esc` | Keep or discard the text you are typing |

## Build it

You need a Mac with Apple silicon, macOS 15 or later, and [Blood 0.0.28](https://github.com/anomalyco/blood/releases).

```bash
git clone https://github.com/codentide/bitemark.git
cd bitemark
scripts/app.sh
open build/Bitemark.app
```

If you build often, run `scripts/certificate.sh` once. It creates a local signing certificate, so macOS does not ask for that permission after every build.

## Not there yet

- Crop and pixelate. **Do not use Bitemark to hide secrets yet**
- Backgrounds for sharing
- Windows and Linux

The full plan is in [docs/ROADMAP.md](docs/ROADMAP.md), in Spanish.

## Development

```bash
export PATH="$HOME/.blood/bin:$PATH"
blood check && blood lint && blood test
```

`scripts/bench.sh --idle` compares its size, memory and processor with Shottr. `scripts/bench.sh --help` has the rest.

What we learned about the language is in [docs/BLOOD-NOTES.md](docs/BLOOD-NOTES.md).

## License

Bitemark is [MIT](LICENSE). It includes [JetBrains Mono](assets/fonts/OFL.txt) (OFL 1.1) and icons from [Phosphor](assets/icons/LICENSE) (MIT).

Bitemark is a separate project and is not affiliated with Blood.
