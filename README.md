<p align="center">
  <img src="assets/foreverlatency.png" alt="ForeverLatency icon" width="160">
</p>

# ForeverLatency

A lightweight, customisable FPS and latency monitor for **World of Warcraft: Forever**.

[Download on CurseForge](https://www.curseforge.com/wow/addons/foreverlatency)

## Why I created ForeverLatency

While using the gamepad UI layout, I couldn't easily see my frame rate or latency. I created ForeverLatency to provide a simple, unobtrusive way to keep an eye on game performance without changing layouts or opening additional menus.

## Features

- FPS, Home latency and World latency readings with individually configurable visibility.
- Adjustable latency and optional FPS colour ranges, with native WoW colour pickers.
- Movable panel with position locking and three positioning modes: Corner Anchoring, Absolute and Proportional.
- Saved position across sessions, with support for resolution and UI scale changes.
- Customisable font size, panel scale, background opacity and native, borderless or transparent styling.
- Horizontal and vertical layouts, with colours applied to the entire line or just the numerical value.
- Always-visible, in-combat and out-of-combat display conditions.
- Refresh intervals of 0.5, 1, 2 or 5 seconds.
- Independent character profiles, with the option to copy another character's configuration.
- Native WoW AddOns configuration interface. No external dependencies.

## Default latency colours

| Latency | Colour |
| --- | --- |
| Below 50 ms | Green |
| 50–99 ms | Yellow |
| 100–299 ms | Orange |
| 300 ms and above | Red |

Home and World latency are coloured independently. The ranges and colours are shared by both readings and can be customised. FPS colouring is optional and disabled by default.

## Installation

1. Download the release ZIP.
2. Extract its `ForeverLatency` folder into your WoW Forever `Interface/AddOns` directory.
3. Launch or restart WoW and ensure ForeverLatency is enabled in the AddOns list.

The addon is designed for WoW Forever (interface version 16001).

## Configuration

Open **Options → AddOns → ForeverLatency**, or enter `/foreverlatency` in chat.

- **Positioning:** choose an anchoring mode, lock the panel or reset its position.
- **Appearance:** customise the font, scale, background, layout and colour application.
- **Display:** choose the readings, refresh interval and combat visibility.
- **Colours:** customise latency and FPS thresholds and colours.
- **Profiles:** copy settings and panel position from another character. Profiles become available after logging in with the relevant characters.

Drag the panel with the left mouse button when its position is unlocked.

### Slash commands

| Command | Description |
| --- | --- |
| `/foreverlatency` | Open the configuration panel. |
| `/foreverlatency reset` | Restore the default position. |

## Publishing a release

GitHub Actions uses [Release Please](https://github.com/googleapis/release-please) to prepare releases from Conventional Commits merged into `master`. Release Please updates `ForeverLatency.toc`, `.release-please-manifest.json` and `CHANGELOG.md` in a release pull request. Merging that pull request creates the version tag and GitHub release.

[BigWigs Packager](https://github.com/BigWigsMods/packager) then publishes the tagged addon to CurseForge. The publishing workflow validates the tag against the TOC, runs the Lua 5.1 tests, packages the addon and uses the Release Please changelog. Forever compatibility is detected from the TOC interface version.

### One-time setup

Register a private [GitHub App](https://github.com/settings/apps/new) for Release Please:

1. Choose a unique name, such as `ForeverLatency Release Please`, and use the repository URL as its homepage.
2. Leave the callback and setup URLs empty, disable the active webhook and leave user authorisation requests disabled.
3. Under **Repository permissions**, grant **Contents**, **Issues** and **Pull requests** read and write access. GitHub grants **Metadata** read access automatically. Leave other permissions at their defaults.
4. Choose **Only on this account** and create the app.
5. On the app's settings page, copy its **Client ID** and generate a private key. Download the PEM file.
6. Under **Install App**, install it for your account and select only the ForeverLatency repository.

In [the repository's Actions settings](https://github.com/SkippyZA/ForeverLatency/settings/secrets/actions), configure these repository variables and secrets:

| Type | Name | Value |
| --- | --- | --- |
| Repository variable | `RELEASE_PLEASE_CLIENT_ID` | GitHub App Client ID. |
| Repository secret | `RELEASE_PLEASE_PRIVATE_KEY` | Complete contents of the downloaded GitHub App PEM private key. |
| Repository variable | `CF_PROJECT_ID` | The numeric Project ID from the ForeverLatency CurseForge project page. |
| Repository secret | `CF_API_TOKEN` | An upload token generated in your [CurseForge account](https://www.curseforge.com/account/api-tokens). |

The app installation token is generated for the current repository on every run. Tags it creates can trigger the separate CurseForge publishing workflow. Keep the private key and CurseForge token in GitHub's encrypted secret store. The CurseForge project must exist before publishing.

### Releasing a new version

1. Merge changes into `master` using Conventional Commit messages. A `fix:` produces a patch release, a `feat:` produces a minor release, and a breaking change produces a major release.
2. Review the release pull request opened by **Release Please**. It accumulates releasable changes and proposes the next version and changelog. The workflow can also be run manually from GitHub Actions on `master` after the app is configured.
3. When ready to release, squash-merge the generated release pull request. Release Please creates the matching `vMAJOR.MINOR.PATCH` tag and GitHub release.
4. Monitor **Publish to CurseForge** in GitHub Actions and confirm the file appears on the project. CurseForge may require moderation before the file becomes public.

Release Please is initialised from the existing `v1.3.2` release. The TOC and version manifest are updated automatically in future release pull requests. Ordinary branch pushes and changes to existing tags do not publish to CurseForge. If a publishing workflow fails, review its logs and check CurseForge for an existing upload before rerunning it.

## Building a release locally

From the repository root, run:

```sh
make package
```

On Windows, if GNU Make is unavailable, run the packaging script directly using PowerShell 7:

```powershell
pwsh -NoLogo -NoProfile -File scripts/package.ps1
```

The version is read from `ForeverLatency.toc`. The resulting CurseForge-ready archive is written to `dist/ForeverLatency-v<version>.zip`, with a single `ForeverLatency` root folder. Tests, Git metadata and build tooling are excluded.

## Testing

The automated test harness runs under Lua 5.1 and simulates WoW's APIs. With the Lua 5.1 DLL installed at the default path, run from the repository root:

```powershell
pwsh -NoLogo -NoProfile -File tests/run-tests.ps1
```

Use the `-LuaDll` parameter to specify a different Lua 5.1 DLL location if necessary.

## Author

Steven Inskip
