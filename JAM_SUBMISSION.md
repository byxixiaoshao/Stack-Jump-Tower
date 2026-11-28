# Game Off 2026 Submission — Stack Jump

## Short description

Stack Jump is a small 3D arcade game about timing, overlap, and constant change. Hold to charge, release to launch a block, and cut the block that lands on the tower. Perfect hits keep the full block size and build a score combo.

## Theme: SHIFT

- **Shift mode:** switch between day and night; palette, fog, camera feel, and UI all change.
- **Shift skin:** 18 block skins can be previewed and applied from the main menu; aurora, magma, and galaxy animate albedo, emission, bump, roughness, and metalness.
- **Shift perspective:** replay mode supports vertical panning, horizontal orbit, and wheel/pinch zoom around the tower.
- **Shift position:** every launch, landing, cut, and tower offset changes the next move.
- **Shift state:** the charge bar is always visible, so the current state stays readable.

## How to play

1. Press `PLAY` on the main menu.
2. Hold to charge the launcher, then release to fire a block.
3. The overlap between the falling block and the top of the tower is kept; the rest is cut away.
4. A perfect landing keeps the full block size and increases the combo multiplier.
5. A miss offers one free revive. If declined or used, the run ends.
6. The result screen offers retry, return to the main menu, and replay for the best run.

## Controls

| Context | Controls |
| --- | --- |
| Game | Touch and hold to charge, release to launch; on desktop hold `Space` to charge and release to launch; releasing inside the marker band corrects the jump to the target distance |
| Replay | Drag up/down to pan, left/right to orbit; mouse wheel or two-finger pinch zooms the orthographic camera (10–40), `Esc` to go back |
| Main menu | Open `SETTINGS` for language, music, day/night mode, graphics quality, and privacy policy; the main menu also has skin and history buttons |

The charge bar shows a narrow bright perfect band and a wider faint segmented reference band in the same color family. Only releases inside the perfect band lock to the target distance; everything outside is trimmed by actual offset with graded feedback from slight, close, good, offset, wide, to edge. The history popup switches between run history and career records.

## Features

- One-free-revive loop with a visible revive choice panel.
- Local history with deletable recent runs (32 max), three side-by-side pinned slots for best rating, most blocks and best score, replay of any kept run, and a career tab with accumulated runs, score, blocks, time, and best achievements.
- Day/night SHIFT mode with distinct palettes and transition effects.
- 18 scene-based toon-style block skins, with editable base, block, and tower-block scenes for future 3D models; three shader-driven skins animate emission, bump, roughness, and metalness in addition to color.
- Simplified Chinese and English localization; game language follows the system locale when possible.
- Main-menu settings panel with low / medium / high graphics quality for mobile performance.
- An unbounded run rating starting from 0.01: logarithmic score scaled by run length, endurance, and points-per-block efficiency; old records are recalculated with the current formula on load.
- Four local achievements viewable from the main menu, with a non-blocking top-right unlock toast.
- A procedural panorama sky that shifts into a star field from 200 to 240 stacked blocks; replaying and panning the camera upward fades the same sky in.
- No ads, leaderboards, accounts, analytics, or network services.

## AI disclosure

- Code was generated with opencode Big Pickle, model ID `opencode/big-pickle`.
- Background music was generated with YuE2 6B.
- Sound effects are procedurally synthesized; no third-party samples or AI music models were used for them.
- The author reviewed, edited, and assembled the final game.

Development started at **2026-11-27 00:46 local time**. Full disclosure: `AI_DISCLOSURE.md`.

## Licenses

- Source code, shaders, scenes, and configuration: **AGPL-3.0-only** (`LICENSE`).
- Game assets: **CC BY-NC-SA 4.0** (`LICENSE-ASSETS.txt`, `assets/ASSET_LICENSE.md`).
- Godot Engine 4.7 is MIT-licensed and is not included in this repository.

## Repository

https://github.com/byxixiaoshao/Stack-Jump-Tower
