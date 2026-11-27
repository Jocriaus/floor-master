// The list of documents shown by the docs library (docs/index.html).
// To add a document, add an entry here. Nothing else needs changing.
//
//   title    what the card is called
//   kind     a short label: Manual, Plan, Reference ...
//   href     where it opens, relative to the docs folder
//   summary  one or two sentences
//   tags     words the search box should also match
//   toc      optional: the name of a global list of chapters (see guide/toc.js),
//            which makes every chapter searchable and openable from the library
//   opens    optional: a note shown on the card, e.g. "Opens a folder"
//   web      optional: where it opens when the library is a website (GitHub
//            Pages), for a folder a website cannot list
//   webOpens optional: the note shown then
window.DOCS = [
  {
    title: "Floor Master Godot Guide",
    kind: "Manual",
    href: "guide/index.html",
    summary: "Learn Godot 4 and GDScript by taking this game apart: how Godot thinks, the editor step by step with pictures, and one chapter for every part of the game with its real code, the alternatives and why each choice was made.",
    tags: ["godot", "gdscript", "tutorial", "learning", "editor", "shaders", "signals", "scenes", "nodes"],
    toc: "GUIDE_TOC"
  },
  {
    title: "Floor Master Art Style",
    kind: "Design",
    href: "design/index.html",
    summary: "The rules every new picture follows (one pixel size, a black outline, three tones, light from the upper left, a shadow under everything), and the review sheets each stage of the redraw was approved on: the proposal, the enemies and bosses, the props.",
    tags: ["art", "style", "pixel art", "sprites", "props", "enemies", "palette", "redraw", "classic", "new"]
  },
  {
    title: "Floor Master Godot Plan",
    kind: "Plan",
    href: "plan/index.html",
    summary: "The plan the game was first built from: what came over from the Unity prototype, the structure, the 13 phases with their checklists, and the decisions taken. Written before the build, so read it as intent; the guide describes what was actually made.",
    tags: ["roadmap", "phases", "design", "unity", "decisions"]
  },
  {
    title: "Unity reference files",
    kind: "Source material",
    href: "unity-reference/",
    summary: "The scripts, prefabs, animation clips and settings of the original Unity prototype, kept for comparison, plus the two JSON files the room layouts were converted from. The guide refers to these when it says \"the Unity prototype did...\".",
    tags: ["unity", "prefab", "c#", "templates.json", "objects.json"],
    opens: "Opens a folder listing",
    web: "https://github.com/Jocriaus/floor-master/tree/main/docs/unity-reference",
    webOpens: "Opens the folder on GitHub"
  }
];
