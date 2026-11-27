# Floor Master

A roguelite dungeon crawler made in Godot 4.7 with GDScript.

Fifty generated floors in ten sections, each section with its own look, music and furniture. A boss guards every floor; the five that come round on the way down learn a new move each time, and the Demon King waits on floor 50. Beat him and the run can go on into endless floors below. Along the way: ten enemies, relics, four weapons, eleven mana spells, gear found in chests and shops and unlocked by what you achieve, a shop and a secret basement on every floor, a score and a history of every run, and Continue after closing the game.

The game has two art styles, switched in Settings: **New** (the default), drawn to the rules of the hero's sprite, and **Classic**, the art the game was first built with.

## Play

Download the Windows build from the [latest release](https://github.com/Jocriaus/floor-master/releases/latest), unzip it and run `FloorMaster.exe`.

Or open `project.godot` in Godot 4.7 or newer and press F5. A Windows build is made with Project → Export (preset included); it is written to `build/`.

## Docs

Read them online at **https://jocriaus.github.io/floor-master/**, or open **`docs/index.html`** in a browser (or double-click `docs/open-docs.bat`). That is the docs library: it lists and searches everything written about the project and opens it.

| Document | What it is |
|---|---|
| `docs/guide/index.html` | The learning guide: how the game is built in Godot, chapter by chapter, with the real code |
| `docs/design/index.html` | The art style: the rules, and the review sheets each stage of the redraw was approved on |
| `docs/plan/index.html` | The plan the game was first built from |
| `docs/unity-reference/` | Files of the Unity prototype this game started from |

The guide is built from `docs/guide/chapters/*.src` with `node docs/guide/build.js`; its code listings are read from the project's files at build time.

## Art

Most art is drawn by scripts, so it can be redrawn and stays consistent:

| Script | Draws |
|---|---|
| `python tools/style/make_enemies.py` | Creatures in the new style (`assets/enemies_new/`) |
| `python tools/style/make_props.py` | Props in the new style (`assets/props_new/`, new props in `assets/props/`) |
| `python tools/style/make_prop_scenes.py` | The scenes of the props that exist only in the new style |
| `python tools/style/make_rooms.py` | Room floors and walls in the new style (`assets/rooms_new/`) |
| `python tools/style/make_style_proposal.py` | The art style proposal sheet |
| `tools\aseprite\build_art.bat "<path to Aseprite.exe>"` | With Aseprite: weapon attacks, standing animations, gear, extra props, spells, the Demon King, the icon |
| `python tools/style/remove_goggles.py` | Took the goggles off the hero's head (originals in `art/player/original/`) |
| `python tools/split_player_parts.py` | Cuts the hero into head, body and feet layers |
| `python tools/make_placeholder_audio.py` | Sound effects and music |

## Checks

Each check is a scene that prints PASS or FAIL lines and exits:

```
godot --headless --fixed-fps 60 --path . res://tests/phase5_check.tscn
```

There are 22 of them in `tests/` (`phase2` to `phase12`, `phase10a`, `phase10b`, `shaders`, `gear`, `continue`, `props`, `history`, `deep`, `rank`, `predict`, `spell`, `art`). `phase9_check` must be run without `--fixed-fps`. Together they hold 812 checks.
