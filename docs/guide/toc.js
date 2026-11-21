// Written by build.js: the guide's chapters, for the docs library.
window.GUIDE_TOC = [
  {
    "id": "overview",
    "part": "Start here",
    "title": "Overview",
    "sections": [
      "The game in one paragraph",
      "What you'll be able to do after it",
      "Which Godot feature builds which part of the game",
      "The project at a glance"
    ],
    "uses": []
  },
  {
    "id": "how-to-read",
    "part": "Start here",
    "title": "How to read this manual",
    "sections": [
      "The two lenses",
      "What every build chapter contains",
      "Two ways through",
      "Running the project",
      "Conventions"
    ],
    "uses": []
  },
  {
    "id": "mental-model",
    "part": "Foundations",
    "title": "How Godot thinks",
    "sections": [
      "1. Nodes: everything is a tree",
      "2. Scenes: a saved branch of the tree",
      "3. Signals: how nodes talk without knowing each other",
      "4. Resources: data as files",
      "The frame loop",
      "Autoloads: the globals",
      "Where each idea shows up in this project"
    ],
    "uses": []
  },
  {
    "id": "editor",
    "part": "Foundations",
    "title": "The editor",
    "sections": [
      "Install",
      "The panels",
      "Keys worth learning on day one",
      "The loop you'll repeat a thousand times",
      "While the game runs",
      "Files Godot creates"
    ],
    "uses": []
  },
  {
    "id": "editor-steps",
    "part": "Foundations",
    "title": "The editor, step by step",
    "sections": [
      "1. The window",
      "2. Open the project and run it",
      "3. Make a scene and add nodes",
      "4. The Inspector",
      "5. Attach a script and use the script editor",
      "6. Collision layers and masks",
      "7. Signals",
      "8. Bring in art and sound",
      "9. Animations from a sprite sheet",
      "10. Scenes inside scenes, and inherited scenes",
      "11. Room templates and the room scene",
      "12. UI scenes and the theme",
      "13. Project settings you will use",
      "14. Shaders and audio buses",
      "15. Debugging a running game",
      "16. Export a build",
      "Keys worth learning"
    ],
    "uses": []
  },
  {
    "id": "gdscript",
    "part": "Foundations",
    "title": "Learning GDScript",
    "sections": [
      "Why GDScript and not C#",
      "The language in one screen",
      "If you know Python or TypeScript",
      "The parts that are new",
      "Habits to unlearn from backend work",
      "Use static types everywhere",
      "Style",
      "A learning path that takes about two weeks of evenings",
      "The maths you'll use"
    ],
    "uses": []
  },
  {
    "id": "setup",
    "part": "Build the game",
    "title": "Project setup",
    "sections": [
      "Screen: a small picture, scaled up",
      "Input Map: name the action, not the key",
      "Collision layers: who can touch whom",
      "Autoloads: the five globals",
      "Importing the art"
    ],
    "uses": [
      "Project Settings",
      "stretch mode",
      "texture filter",
      "Input Map",
      "collision layers",
      "autoloads"
    ]
  },
  {
    "id": "player",
    "part": "Build the game",
    "title": "The player",
    "sections": [
      "The scene",
      "Movement",
      "Animation: sprite sheets to named animations",
      "Attacking",
      "Tuning lives in a resource"
    ],
    "uses": [
      "CharacterBody2D",
      "move_and_slide()",
      "AnimatedSprite2D",
      "SpriteFrames",
      "AtlasTexture",
      "@export",
      "@onready",
      "Input"
    ]
  },
  {
    "id": "combat",
    "part": "Build the game",
    "title": "Combat parts",
    "sections": [
      "The four parts",
      "How one hit travels",
      "Three ways of not being hit",
      "Burning and slowed",
      "Alternatives"
    ],
    "uses": [
      "Area2D",
      "area_entered",
      "signals",
      "composition",
      "export NodePath"
    ]
  },
  {
    "id": "rooms",
    "part": "Build the game",
    "title": "Rooms and doors",
    "sections": [
      "The room scene",
      "Templates: where things may appear",
      "Drawing order: Y-sort",
      "Doors made from the room image",
      "Locking the player in",
      "Alternatives"
    ],
    "uses": [
      "Scenes inside scenes",
      "Marker2D",
      "PackedScene",
      "y_sort_enabled",
      "z_index",
      "StaticBody2D",
      "Area2D trigger",
      "region_rect",
      "_draw()"
    ]
  },
  {
    "id": "generator",
    "part": "Build the game",
    "title": "The map generator",
    "sections": [
      "What it produces",
      "How it works",
      "Seeds that survive play order",
      "The camera moves a screen at a time",
      "The minimap draws itself",
      "Alternatives"
    ],
    "uses": [
      "RandomNumberGenerator",
      "hash()",
      "Dictionary",
      "Vector2i",
      "static func",
      "RefCounted",
      "Camera2D",
      "Tween",
      "_draw()"
    ]
  },
  {
    "id": "enemies",
    "part": "Build the game",
    "title": "Enemies",
    "sections": [
      "One scene, many stats files",
      "The state machine",
      "Finding the way: AStarGrid2D",
      "Being hit: flash, knockback, death",
      "The one enemy with its own script",
      "What a room spawns: a threat budget"
    ],
    "uses": [
      "Custom Resource",
      "inherited scenes",
      "enum and match",
      "AStarGrid2D",
      "canvas item shader",
      "ShaderMaterial",
      "Tween",
      "virtual functions"
    ]
  },
  {
    "id": "hud",
    "part": "Build the game",
    "title": "HUD, items and shops",
    "sections": [
      "The signal bus",
      "The HUD scene",
      "Run: the state of one run",
      "Pickups",
      "The power slash and mana",
      "Treasure chest and shop"
    ],
    "uses": [
      "CanvasLayer",
      "Control",
      "TextureProgressBar",
      "Label",
      "Theme",
      "unique names (%)",
      "signals",
      "Tween"
    ]
  },
  {
    "id": "bosses",
    "part": "Build the game",
    "title": "Bosses and floors",
    "sections": [
      "The five",
      "Three layers of script",
      "A whole boss",
      "Warnings drawn in code",
      "Projectiles, summons and burning floor",
      "Stairs and the next floor"
    ],
    "uses": [
      "Inheritance",
      "virtual functions",
      "super()",
      "_draw()",
      "queue_redraw()",
      "await",
      "Events"
    ]
  },
  {
    "id": "menus",
    "part": "Build the game",
    "title": "Menus and saving",
    "sections": [
      "Scenes and how the game moves between them",
      "Pausing",
      "Controller and keyboard in menus",
      "Rebinding controls at runtime",
      "Saving",
      "The hero page",
      "Exporting a build"
    ],
    "uses": [
      "change_scene_to_file()",
      "get_tree().paused",
      "process_mode",
      "InputMap",
      "_input()",
      "ConfigFile",
      "user://",
      "focus"
    ]
  },
  {
    "id": "audio",
    "part": "Build the game",
    "title": "Sound and music",
    "sections": [
      "Buses",
      "Sound effects",
      "Music",
      "Where the sounds came from"
    ],
    "uses": [
      "AudioStreamPlayer",
      "audio buses",
      "AudioServer",
      "linear_to_db()",
      "Tween",
      "node_added"
    ]
  },
  {
    "id": "mechanics",
    "part": "Build the game",
    "title": "Extra mechanics",
    "sections": [
      "Dash",
      "Relics: effects as data",
      "Breakable props",
      "The secret basement",
      "The daily run"
    ],
    "uses": [
      "Data tables (const Dictionary)",
      "static func",
      "CPUParticles2D",
      "hash()",
      "Time",
      "composition"
    ]
  },
  {
    "id": "art-feel",
    "part": "Build the game",
    "title": "Art and game feel",
    "sections": [
      "Weapons as data",
      "Drawing an animation without an animation node",
      "Making the art with Aseprite",
      "Damage numbers: a pool",
      "Screen shake and hit-pause",
      "Low-health warning"
    ],
    "uses": [
      "Sprite sheets",
      "draw_texture_rect_region()",
      "Aseprite batch mode",
      "object pooling",
      "Camera2D.offset",
      "Engine.time_scale",
      "Tween"
    ]
  },
  {
    "id": "shaders",
    "part": "Build the game",
    "title": "Shaders",
    "sections": [
      "The model",
      "The character shader: five effects in one",
      "Shine: one material for many sprites",
      "Torchlight: a full-screen overlay",
      "The wipe between floors",
      "UI shaders",
      "Attaching a shader"
    ],
    "uses": [
      "Shader",
      "ShaderMaterial",
      "uniforms",
      "TIME",
      "UV, SCREEN_UV, FRAGCOORD",
      "discard",
      "set_shader_parameter()"
    ]
  },
  {
    "id": "testing",
    "part": "Working practices",
    "title": "Checking the game",
    "sections": [
      "A check is a scene",
      "Driving the game",
      "What a check cannot see",
      "Bugs the checks found",
      "When a check is wrong",
      "Alternatives"
    ],
    "uses": [
      "--headless",
      "--fixed-fps",
      "Input.action_press()",
      "physics_frame",
      "get_tree().quit()",
      "viewport screenshots"
    ]
  },
  {
    "id": "pitfalls",
    "part": "Working practices",
    "title": "Mistakes worth knowing",
    "sections": [
      "Physics and areas",
      "Scenes, scripts and resources",
      "Game logic",
      "Things that surprised a backend developer"
    ],
    "uses": []
  },
  {
    "id": "next",
    "part": "Working practices",
    "title": "Where to go next",
    "sections": [
      "Change this game",
      "Things this game does not use",
      "Where to learn more",
      "Glossary"
    ],
    "uses": []
  }
];
