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

GitHub Actions uses [BigWigs Packager](https://github.com/BigWigsMods/packager) to publish stable releases to CurseForge when a new `vMAJOR.MINOR.PATCH` tag is pushed. The workflow checks the TOC version, runs the Lua 5.1 tests, packages the addon and generates a changelog from Git history. Forever compatibility is detected from the TOC interface version.

### One-time setup

In the GitHub repository, open **Settings → Secrets and variables → Actions** and configure the following:

| Type | Name | Value |
| --- | --- | --- |
| Repository variable | `CF_PROJECT_ID` | The numeric Project ID from the ForeverLatency CurseForge project page. |
| Repository secret | `CF_API_TOKEN` | An upload token generated in your [CurseForge account](https://www.curseforge.com/account/api-tokens). |

The CurseForge project must exist before publishing. Keep the token in GitHub's encrypted secret store.

### Releasing a new version

1. Update `## Version:` in `ForeverLatency.toc` to the new version (for example, `1.3.2`).
2. Commit the release changes and push them to the default branch. Ensure the release workflow is included.
3. Create and push a new annotated tag matching the TOC version:

   ```sh
   git tag -a v1.3.2 -m "Release v1.3.2"
   git push origin v1.3.2
   ```

4. Monitor the **Publish to CurseForge** workflow in GitHub Actions and confirm the file appears on the CurseForge project. CurseForge may require moderation before the file becomes public.

Use a unique tag for each release. Ordinary branch pushes and changes to existing tags do not publish. If a workflow fails, review the logs and check CurseForge for an existing upload before rerunning it.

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
