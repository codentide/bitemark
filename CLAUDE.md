@AGENTS.md

# Bitemark

Open source screenshot app written in Blood. macOS first, then Windows and Linux.
The plan, milestones and architecture rules are in `docs/ROADMAP.md`. Read it before planning.

## Blood

Blood is a new pre-alpha language: do not write it from memory. Before writing or changing
`.blood` code, read `~/.blood/default/share/skill/SKILL.md`, and use `blood guide <topic>`
and `blood show <symbol>` to check APIs. Then read `docs/BLOOD-NOTES.md`: what we learned here.
Do not install third party Blood skills: they target older versions.

`blood` is not on `PATH`: start each command with `export PATH="$HOME/.blood/bin:$PATH"`.

## Checks

```bash
blood check && blood lint && blood test
blood build -o ./bitemark
```

## Branches (gitflow)

- `main` is what is published. Each push to it publishes `site/`, and people install from its `scripts/install.sh`.
  It only gets `release/*` and `hotfix/*`, and each of those ends in a tag `vX.Y.Z`.
- `develop` is where the next version comes together. Work starts here.
- `feature/<name>` starts from `develop` and goes back to it.
- `release/X.Y.Z` starts from `develop`: the version, the last fixes and the manual checks. It goes to `main` and back to `develop`.
- `hotfix/X.Y.Z` starts from `main`, for what cannot wait. It goes to `main` and back to `develop`.
- Merge with `--no-ff`, so that each feature and release can be seen in the history.
- The version is in `package.blood` and in `assets/app/Info.plist`: change both.
- Merging to `main`, tagging and publishing need the word of Marco each time.

## Architecture

- `core/` (document, shapes, export) imports nothing about windows or the operating system.
- `app/` (editor, window) never asks which operating system it runs on.
- Everything OS specific goes through `platform/`.
- The source image is never modified: annotations, crop and pixelate are data applied on export.
- Code comments in English.

## blueprint overrides (this repo wins over the skill and its runbook)

- **Every unit is `model: sonnet`. Never `haiku`**, in the plan or when launching a builder.
  Effort: `medium` by default, never `low`. `high` only for critical units: `platform/` (FFI),
  the document model or export in `core/`, and contracts between modules. Do not raise it "just in case".
- Every spec tells the builder to read the Blood skill above and `docs/BLOOD-NOTES.md`, and to add to its
  report a "Blood lessons" section: each error that cost time and what fixed it. Builders do not edit the notes.
- `blood check` covers the whole package, so a half written file of one builder can break the
  check of another. Until a parallel wave has been proven here, build M0 one unit at a time.
- A builder never runs `blood pkg` commands or edits `package.blood` unless its unit owns it.

## Reviews

After each milestone, run `/code-audit`.
