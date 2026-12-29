<div align="center">

<img src="icon.png" alt="Pixel Leap" width="112">

# Pixel Leap

**A 2D pixel art platformer built with Godot 4.8 and GDScript.**
7 levels across 5 worlds, cutscenes, original music, two languages and 82 automated tests.

[![Validate project](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/validate.yml/badge.svg)](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/validate.yml)
[![Publish web build](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/deploy-web.yml/badge.svg)](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/deploy-web.yml)
[![Release](https://img.shields.io/github/v/release/VladimirRamirez07/godot-platformer?label=release&color=f9b838)](https://github.com/VladimirRamirez07/godot-platformer/releases/latest)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![GDScript](https://img.shields.io/badge/GDScript-typed-355570)](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/)
[![Tests](https://img.shields.io/badge/tests-82%20passing-2ea44f)](#quality-automated-tests-and-ci)
[![MIT License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[Español](README.md) | **English**

<a href="https://vladimirramirez07.github.io/godot-platformer/"><img src="https://img.shields.io/badge/PLAY%20IN%20YOUR%20BROWSER-f9b838?style=for-the-badge&logo=googlechrome&logoColor=1c1628" alt="Play in your browser"></a>
<a href="https://github.com/VladimirRamirez07/godot-platformer/releases/latest"><img src="https://img.shields.io/badge/DOWNLOAD%20FOR%20WINDOWS-1c1628?style=for-the-badge&logo=windows&logoColor=white" alt="Download for Windows"></a>

<img src="docs/media/pradera.gif" alt="Gameplay in World 1" width="720">

</div>

---

## Table of contents

- [About the game](#about-the-game)
- [Features](#features)
- [Gallery](#gallery)
- [Controls](#controls)
- [Worlds and levels](#worlds-and-levels)
- [Enemies](#enemies)
- [Play or run it](#play-or-run-it)
- [Architecture](#architecture)
- [Fair, verifiable level design](#fair-verifiable-level-design)
- [Quality: automated tests and CI](#quality-automated-tests-and-ci)
- [Art, audio and languages](#art-audio-and-languages)
- [Project structure](#project-structure)
- [Version history](#version-history)
- [License and credits](#license-and-credits)
- [Author](#author)

## About the game

High on the Summit, a beacon guided the travelers of the valley until a storm put it out. **Pip**, a little fox, sets out to light it again: through meadows, a lava cavern, a kingdom of clouds and a lake, all the way to the top.

Pixel Leap is a portfolio project built end to end in 13 phases, each one on its own branch with its own Pull Request and automated validation. The focus is on **game feel**, on **level design that is verified by tests**, and on clean, documented code.

## Features

| Area | Details |
|---|---|
| **Movement** | Variable gravity, variable jump height, coyote time, jump buffer, squash and stretch and dust particles |
| **Swimming** | Slow sinking, strokes on jump, a strong jump to leave the water, bubbles and splashes |
| **Worlds** | Meadow, lava cavern (animated lava and fireballs), sky, lake and summit, each with its own palette, background and music |
| **Enemies** | 5 types with distinct behaviors on a shared base class, plus fireballs |
| **Progression** | World-based level select, unlockable levels, saved records, time limit and a height-based flag bonus |
| **Cutscenes** | Intro and ending with letterbox bars, typewriter subtitles, lighting changes, rain and credits |
| **Audio** | Original chiptune music per world and 15 sound effects, composed in code; master, music and effects volume |
| **Languages** | Spanish and English, switchable instantly from Options |
| **Styles** | Two visual styles swappable live: ForgeGUI and Kenney (CC0) |
| **Platforms** | Browser (GitHub Pages) and Windows |

## Gallery

<table>
  <tr>
    <td align="center"><img src="docs/media/menu.gif" alt="Menu and language switch" width="400"><br><sub>Main menu and live language switch</sub></td>
    <td align="center"><img src="docs/media/intro.gif" alt="Intro cutscene" width="400"><br><sub>Intro: the storm puts out the beacon</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/media/lava.gif" alt="Lava Cavern" width="400"><br><sub>2-1 Lava Cavern</sub></td>
    <td align="center"><img src="docs/media/swim.gif" alt="Swimming in the lake" width="400"><br><sub>2-3 Lake: swimming among fish</sub></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><img src="docs/media/beacon.gif" alt="The Summit beacon" width="400"><br><sub>2-4 The Summit: the beacon is the final goal</sub></td>
  </tr>
</table>

## Controls

| Action | Keyboard |
|---|---|
| Move | Arrows or A / D |
| Jump (and swim) | Space, Up arrow or W |
| Pause | Esc or P |
| Menus | Arrows, Enter or Space to choose, Esc to go back |
| Skip cutscene | Esc or Enter |

## Worlds and levels

| Level | Name | What makes it different |
|---|---|---|
| 1-1 | Meadow | A staircase of platforms and a first wide gap with a moving platform |
| 1-2 | Hills | Block pyramids, a tower climbed with a vertical platform and a crumbling bridge |
| 1-3 | Crag | Long chasms crossed platform to platform, with bats up high |
| 2-1 | Lava Cavern | Animated lava, leaping fireballs, hedgehogs and hoppers |
| 2-2 | Cloud Kingdom | Cloud islands over the void, falling bridges and flocks of bats |
| 2-3 | Lake | Deep pools to swim through, spiny fish and coins on the bottom |
| 2-4 | The Summit | The final level, mixing everything; the goal is the beacon |

## Enemies

| Enemy | Behavior | How to beat it |
|---|---|---|
| Beetle | Walks and turns at walls, ledges and the end of its route | Land on it |
| Hopper | Crouches and jumps; chases you when close, never jumping into a pit | Land on it |
| Hedgehog | Walks with spines on its back | Can't be stomped: jump over it |
| Bat | Flies side to side, bobbing up and down | Land on it |
| Spiny fish | Swims inside its pool | Can't be stomped: avoid it |
| Fireball | Leaps out of the lava every few seconds | Wait for the right moment |

## Play or run it

**In your browser:** [vladimirramirez07.github.io/godot-platformer](https://vladimirramirez07.github.io/godot-platformer/). It is published automatically on every change to `main`.

**On Windows:** download `PixelLeap-<version>-windows.zip` from [Releases](https://github.com/VladimirRamirez07/godot-platformer/releases/latest), unzip it and open `PixelLeap.exe`.

**From source:**

```bash
git clone https://github.com/VladimirRamirez07/godot-platformer.git
```

1. Open the project with [Godot 4.8](https://godotengine.org/download) (folder `godot-platformer`, file `project.godot`).
2. Press **F5** to play, or **F6** on any scene in `scenes/levels/` to try that level.

**Run the tests** (same as CI):

```bash
godot --headless --path . --import
for t in tests/test_*.gd; do godot --headless --path . --script "res://$t"; done
```

## Architecture

The game is organized into **autoloads** with a single responsibility each, and scenes that talk to them only through signals and public methods.

```mermaid
flowchart LR
    subgraph Autoloads
        GS[GameState<br/>lives, coins, score]
        PR[Progress<br/>levels and records]
        SE[Settings<br/>language, volume, style]
        SK[SkinManager<br/>styles and worlds]
        SR[SceneRouter<br/>transitions]
        AU[Audio<br/>music and effects]
    end
    MM[Main menu] --> LS[Level select]
    LS -->|first time| IN[Intro]
    IN --> LV
    LS --> LV[Level]
    LV -->|goal| LC[Level clear]
    LC -->|next| LV
    LC -->|last level| EN[Ending and credits]
    EN --> MM
    LV -->|no lives left| GO[Game over]
    GO -->|try again| LV
```

| Piece | Responsibility |
|---|---|
| `scripts/levels/level.gd` | Builds the level from **exported data** (gaps, platforms, blocks, pools, coins and goal), applies the themed world and handles lives, time and the goal |
| `scripts/player/player.gd` | Player physics, swimming, damage with knockback and invulnerability, animations |
| `scripts/enemies/enemy.gd` | Base class: stomp, damage and squash. Each enemy only defines how it moves |
| `scripts/cinematics/` | `Cutscene` (bars, subtitles, skip) and `CinematicStage` (sky, lighting, rain, beacon) |
| `scripts/autoload/` | Global state, saved progress and settings, styles, transitions and audio |

Each level is a scene with its `level.gd` and data editable from the Godot inspector: adding a new level means filling in that data and registering it in `Progress.LEVELS`.

## Fair, verifiable level design

A project rule is that **every level must be beatable**. Instead of relying only on manual playtesting, `tests/test_levels.gd` checks all 7 levels on every Pull Request:

1. It builds a **graph of standing surfaces** (ground, platforms, blocks, moving and crumbling platforms, the water surface).
2. It connects two surfaces when the **player's real jump** can reach one from the other: using its speed, jump strength and gravity with a safety margin, and rejecting jumps that would pass through solid blocks. From water it uses a weaker jump.
3. It checks that **the goal and every coin** can be reached from the start.
4. It verifies fair placement rules: room to run up and land around spikes, enemies away from the start and from the edges of gaps, fireballs only out of lava, walls at the level edges and a goal that cannot be jumped over.

To confirm the test catches broken levels, the platform that climbs the tower in 1-2 was removed on purpose: the test failed as expected.

## Quality: automated tests and CI

**82 tests in 13 suites**, all running headless on GitHub Actions for every Pull Request. Time-dependent tests were verified at 60, 30 and 20 frames per second.

| Suite | What it checks |
|---|---|
| `test_level_01` | Movement, one-way platforms and respawn |
| `test_collectibles` | Coins, lives and game over |
| `test_hazards` | Spikes, moving and crumbling platforms |
| `test_enemies` / `test_enemy_types` | Patrol, stomp, side damage and every enemy type; lava and sky worlds |
| `test_water` | Swimming, getting back to shore, fish and the final beacon |
| `test_levels` | Reachability and design rules for all 7 levels |
| `test_skins` | Both visual styles and the live switch |
| `test_menus` | Menu, options, level select, pause and transitions |
| `test_progress` | Goal, time, records, unlocking and erasing progress |
| `test_cinematics` | Intro, level card, ending and credits |
| `test_audio` | Buses, per-world music, effects on every action and volumes |
| `test_i18n` | Complete translation table and language switching |

| Workflow | When it runs | What it does |
|---|---|---|
| [`validate.yml`](.github/workflows/validate.yml) | Every PR and every push to `main` | Imports the project, runs it, looks for errors and runs every test |
| [`deploy-web.yml`](.github/workflows/deploy-web.yml) | Every push to `main` | Exports to Web and publishes to GitHub Pages |
| [`release-builds.yml`](.github/workflows/release-builds.yml) | When a Release is published | Exports Windows and Web builds and attaches them to the Release |

Godot's export templates weigh 1.3 GB; `tools/fetch_templates.py` reads the remote archive's index and downloads only the templates it needs (about 110 MB).

## Art, audio and languages

- **Art:** the hero, beetle, coins and tiles of the main style were generated with **ForgeGUI** and reduced to pixel art (`tools/build_skins.py`). The alternative style uses **Kenney - Pixel Platformer (CC0)**. The newer enemies, lava, water, flag and beacon are **original designs** drawn by script (`tools/build_enemies.py`, `tools/build_props.py`), and the worlds are recolored with custom palettes (`tools/build_themes.py`).
- **Audio:** all music and sound effects are **original**, composed in code in chiptune style (`tools/build_audio.py`): square, triangle and noise waves, no external samples. Each track is a 16-bar loop with melody, bass, arpeggio and drums.
- **Languages:** every string lives in `translations/strings.csv` (Spanish and English) and is used through Godot translation keys. On first launch the game picks the system language.

## Project structure

```
godot-platformer/
├── assets/            Art (styles, worlds, enemies, props), audio and UI
├── scenes/            Scenes: levels, player, enemies, hazards, UI and cutscenes
├── scripts/
│   ├── autoload/      GameState, Progress, Settings, SkinManager, SceneRouter, Audio
│   ├── cinematics/    Cutscene, CinematicStage, intro and ending
│   ├── enemies/       Enemy (base) and each enemy type
│   ├── hazards/       Spikes, platforms, fireballs and water
│   ├── levels/        Data-driven generic level
│   ├── player/        Player
│   ├── props/         Goal (flag and beacon)
│   └── ui/            HUD, menus, pause, options, level select and result screens
├── tests/             13 automated test suites
├── tools/             Art and audio generators, template download
├── translations/      Spanish and English strings
├── docs/media/        GIFs for this README
└── .github/workflows/ Validation, web publishing and Release downloads
```

## Version history

Each phase was merged through its own Pull Request and has its own [Release](https://github.com/VladimirRamirez07/godot-platformer/releases).

| Version | Phase |
|---|---|
| v0.1.0 | Movement with game feel |
| v0.2.0 | Tiled level and camera |
| v0.3.0 | Coins, lives and HUD |
| v0.4.0 | Hazards and special platforms |
| v0.5.0 | Enemies and score |
| v0.6.0 | Art, animations and two visual styles |
| v0.7.0 | Main menu, pause, options and transitions |
| v0.8.0 | Goal, 3 levels, level select and saved progress |
| v0.9.0 | Intro and ending cutscenes |
| v0.10.0 | Lava and sky worlds, new enemies |
| v0.11.0 | Lake with swimming and The Summit final level |
| v0.12.0 | Original music and sound effects |
| **v1.0.0** | Spanish and English, web and Windows builds |

## License and credits

- Code under the [MIT](LICENSE) license.
- Alternative art and backgrounds: [Kenney - Pixel Platformer](https://kenney.nl/assets/pixel-platformer), CC0 license (`assets/skins/kenney/LICENSE_Kenney.txt`).
- Main style art generated with [ForgeGUI](https://forgegui.com).
- Engine: [Godot Engine](https://godotengine.org) (MIT).

## Author

**Axel Vladimir Ramirez** - Software Engineering, Universidad Técnica Nacional (Costa Rica)

[![GitHub](https://img.shields.io/badge/GitHub-VladimirRamirez07-181717?logo=github)](https://github.com/VladimirRamirez07)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Vladimir%20Ramirez-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/vladimir-ramírez-303a433ba)
