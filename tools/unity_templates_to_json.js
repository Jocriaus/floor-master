// One-off tool: reads the Unity room template prefabs kept in docs/unity-reference
// and writes docs/unity-reference/templates.json with every spawn point in Godot pixels.
// Run: node tools/unity_templates_to_json.js
const fs = require('fs');
const path = require('path');
const REF = path.join(__dirname, '..', 'docs', 'unity-reference');
const PPU = 25; // room art pixels per Unity unit

// guid -> asset name, from every .meta file
const guidName = {};
(function walk(dir) {
  for (const f of fs.readdirSync(dir)) {
    const p = path.join(dir, f);
    if (fs.statSync(p).isDirectory()) walk(p);
    else if (f.endsWith('.meta')) {
      const m = /^guid: (\w+)/m.exec(fs.readFileSync(p, 'utf8'));
      if (m) guidName[m[1]] = f.replace(/\.meta$/, '');
    }
  }
})(REF);

const SCRIPTS = { 'RoomGenerator.cs': 'prop', 'EnemySpawn.cs': 'enemy', 'PlayerSpawn.cs': 'player' };

function parsePrefab(file) {
  const text = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
  const docs = {};
  for (const chunk of text.split(/^--- /m).slice(1)) {
    const head = /^!u!(\d+) &(-?\d+)( stripped)?\n(\w+):/.exec(chunk);
    if (!head) continue;
    docs[head[2]] = { cls: head[4], id: head[2], body: chunk };
  }
  const objs = {};       // gameObject id -> {name, transform, kind, options}
  const transforms = {}; // transform id -> {go, pos, father}
  for (const d of Object.values(docs)) {
    if (d.cls === 'GameObject') {
      objs[d.id] = objs[d.id] || {};
      objs[d.id].name = (/^  m_Name: (.*)$/m.exec(d.body) || [])[1] || '';
    } else if (d.cls === 'Transform') {
      const go = (/m_GameObject: \{fileID: (-?\d+)/.exec(d.body) || [])[1];
      const p = /m_LocalPosition: \{x: ([-\d.e]+), y: ([-\d.e]+)/.exec(d.body);
      const s = /m_LocalScale: \{x: ([-\d.e]+), y: ([-\d.e]+)/.exec(d.body);
      const father = (/m_Father: \{fileID: (-?\d+)/.exec(d.body) || [])[1];
      transforms[d.id] = { go, x: p ? +p[1] : 0, y: p ? +p[2] : 0, sx: s ? +s[1] : 1, sy: s ? +s[2] : 1, father };
      if (go) { objs[go] = objs[go] || {}; objs[go].transform = d.id; }
    } else if (d.cls === 'MonoBehaviour') {
      const go = (/m_GameObject: \{fileID: (-?\d+)/.exec(d.body) || [])[1];
      const sg = (/m_Script: \{fileID: \d+, guid: (\w+)/.exec(d.body) || [])[1];
      const kind = SCRIPTS[guidName[sg]];
      if (!go || !kind) continue;
      const list = d.body.split(/^  objects:\n/m)[1] || '';
      const options = [...list.matchAll(/^  - \{fileID: -?\d+, guid: (\w+)/gm)].map(m => (guidName[m[1]] || m[1]).replace(/\.prefab$/, ''));
      const player = (/^  player: \{fileID: -?\d+, guid: (\w+)/m.exec(d.body) || [])[1];
      objs[go] = objs[go] || {};
      objs[go].kind = kind; objs[go].options = options;
      if (player) objs[go].options = ['Player'];
    } else if (d.cls === 'SpriteRenderer') {
      const go = (/m_GameObject: \{fileID: (-?\d+)/.exec(d.body) || [])[1];
      const sg = (/m_Sprite: \{fileID: -?\d+, guid: (\w+)/.exec(d.body) || [])[1];
      const order = (/m_SortingOrder: (-?\d+)/.exec(d.body) || [])[1];
      if (go) { objs[go] = objs[go] || {}; objs[go].sprite = guidName[sg] || sg; objs[go].order = +order; }
    }
  }
  function world(tid) {
    let x = 0, y = 0, t = transforms[tid];
    const chain = [];
    while (t) { chain.push(t); t = transforms[t.father]; }
    for (let i = chain.length - 1; i >= 0; i--) {  // root first
      const parentScaleX = chain.slice(i + 1).reduce((a, c) => a * c.sx, 1);
      const parentScaleY = chain.slice(i + 1).reduce((a, c) => a * c.sy, 1);
      x += chain[i].x * parentScaleX; y += chain[i].y * parentScaleY;
    }
    return [x, y];
  }
  const out = [];
  for (const o of Object.values(objs)) {
    if (!o.transform) continue;
    const [x, y] = world(o.transform);
    out.push({ name: o.name, kind: o.kind || (o.sprite ? 'sprite' : 'group'), x: +x.toFixed(3), y: +y.toFixed(3),
      px: Math.round(320 + x * PPU), py: Math.round(180 - y * PPU), options: o.options, sprite: o.sprite, order: o.order });
  }
  // nested prefab instances (not expanded): list them
  const nested = [...text.matchAll(/m_SourcePrefab: \{fileID: \d+, guid: (\w+)/g)].map(m => guidName[m[1]] || m[1]);
  return { objects: out, nested };
}

const result = {};
const dir = path.join(REF, 'Room Generator Prefabs');
for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.prefab'))) result[f.replace('.prefab', '')] = parsePrefab(path.join(dir, f));
result['Room'] = parsePrefab(path.join(REF, 'Art', 'Floor', 'Room', 'Prefab', 'Room.prefab'));
fs.writeFileSync(path.join(REF, 'templates.json'), JSON.stringify(result, null, 1));
for (const [name, t] of Object.entries(result)) {
  const kinds = {};
  t.objects.forEach(o => kinds[o.kind] = (kinds[o.kind] || 0) + 1);
  const xs = t.objects.filter(o => o.kind !== 'group').map(o => o.x), ys = t.objects.filter(o => o.kind !== 'group').map(o => o.y);
  console.log(name, JSON.stringify(kinds), 'x', Math.min(...xs), Math.max(...xs), 'y', Math.min(...ys), Math.max(...ys), 'nested', JSON.stringify(t.nested));
}
