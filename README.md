# Floor Master

A roguelite dungeon crawler made in Godot 4.7 with GDScript: five generated floors, ten enemies, five bosses, relics, weapons, shops and a secret basement on every floor.

## Play

Open `project.godot` in Godot 4.7 or newer and press F5. A Windows build is made with Project → Export (preset included).

## Docs

Open **`docs/index.html`** in a browser, or double-click `docs/open-docs.bat`. That is the docs library: it lists and searches everything written about the project and opens it.

| Document | What it is |
|---|---|
| `docs/guide/index.html` | The learning guide: how the game is built in Godot, chapter by chapter, with the real code |
| `docs/plan/index.html` | The plan the game was built from |
| `docs/unity-reference/` | Files of the Unity prototype this game started from |

The guide is built from `docs/guide/chapters/*.src` with `node docs/guide/build.js`; its code listings are read from the project's files at build time.

## Checks

Each check is a scene that prints PASS or FAIL lines and exits:

```
godot --headless --fixed-fps 60 --path . res://tests/phase5_check.tscn
```

There are 22 of them in `tests/` (`phase2` to `phase12`, `phase10a`, `phase10b`, `shaders`, `gear`, `continue`, `props`, `history`, `deep`, `rank`, `predict`, `spell`, `art`). `phase9_check` must be run without `--fixed-fps`.
