// One-off tool: reads the Unity prop and decoration prefabs kept in docs/unity-reference
// and writes docs/unity-reference/objects.json (sprites, offsets, scale, collider flag).
// Run: node tools/unity_objects_to_json.js
const fs = require('fs');
const path = require('path');
const REF = path.join(__dirname, '..', 'docs', 'unity-reference');

const guidName = {}, guidPpu = {};
(function walk(dir) {
  for (const f of fs.readdirSync(dir)) {
    const p = path.join(dir, f);
    if (fs.statSync(p).isDirectory()) walk(p);
    else if (f.endsWith('.meta')) {
      const t = fs.readFileSync(p, 'utf8');
      const m = /^guid: (\w+)/m.exec(t);
      if (!m) continue;
      guidName[m[1]] = f.replace(/\.meta$/, '');
      const ppu = /spritePixelsToUnits: ([\d.]+)/.exec(t);
      if (ppu) guidPpu[m[1]] = +ppu[1];
    }
  }
})(REF);

const snake = s => s.replace(/\.(png|prefab)$/, '').toLowerCase().replace(/[ -]+/g, '_').replace(/_+$/, '');

function parse(file) {
  const text = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
  const gos = {}, trs = {};
  let collider = false;
  for (const chunk of text.split(/^--- /m).slice(1)) {
    const head = /^!u!\d+ &(-?\d+).*\n(\w+):/.exec(chunk);
    if (!head) continue;
    const id = head[1], cls = head[2];
    const go = (/m_GameObject: \{fileID: (-?\d+)/.exec(chunk) || [])[1];
    if (cls === 'Transform') {
      const p = /m_LocalPosition: \{x: ([-\d.e]+), y: ([-\d.e]+)/.exec(chunk);
      const s = /m_LocalScale: \{x: ([-\d.e]+), y: ([-\d.e]+)/.exec(chunk);
      const father = (/m_Father: \{fileID: (-?\d+)/.exec(chunk) || [])[1];
      trs[id] = { go, x: +p[1], y: +p[2], sx: +s[1], sy: +s[2], father };
      (gos[go] = gos[go] || {}).tr = id;
    } else if (cls === 'SpriteRenderer') {
      const sg = (/m_Sprite: \{fileID: -?\d+, guid: (\w+)/.exec(chunk) || [])[1];
      const g = (gos[go] = gos[go] || {});
      g.png = snake(guidName[sg] || sg); g.ppu = guidPpu[sg] || 25;
      g.order = +(/m_SortingOrder: (-?\d+)/.exec(chunk) || [0, 0])[1];
    } else if (/Collider2D$/.test(cls)) collider = true;
  }
  const root = Object.values(trs).find(t => t.father === '0');
  const sprites = [];
  for (const g of Object.values(gos)) {
    if (!g.png) continue;
    const t = trs[g.tr];
    const isRoot = t === root;
    // children sit at root + local * rootScale; the root's own position is where the prefab was dropped, so ignore it
    sprites.push({ png: g.png, ppu: g.ppu, order: g.order,
      x: isRoot ? 0 : +(t.x * root.sx).toFixed(3), y: isRoot ? 0 : +(t.y * root.sy).toFixed(3),
      sx: +(isRoot ? root.sx : root.sx * t.sx).toFixed(3), sy: +(isRoot ? root.sy : root.sy * t.sy).toFixed(3) });
  }
  return { collider, sprites };
}

const out = {};
for (const [dir, kind] of [['Art/Floor/Props/Prefab', 'prop'], ['Art/Floor/Untouchable/prefab', 'decor']]) {
  const d = path.join(REF, dir);
  for (const f of fs.readdirSync(d).filter(f => f.endsWith('.prefab'))) {
    out[snake(f)] = Object.assign({ unity_name: f.replace('.prefab', ''), kind }, parse(path.join(d, f)));
  }
}
fs.writeFileSync(path.join(REF, 'objects.json'), JSON.stringify(out, null, 1));
for (const [k, v] of Object.entries(out)) console.log(k, v.kind, v.collider ? 'solid' : '', v.sprites.map(s => `${s.png}@${s.x},${s.y} x${s.sx},${s.sy} ppu${s.ppu} o${s.order}`).join(' | '));
