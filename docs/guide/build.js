// Builds the learning guide: head.html + chapters/*.src + tail.html
//   -> floor-master-guide.html  (a bare fragment, the file that is published as an artifact)
//   -> index.html               (the same page as a complete document, opened from the docs library)
//   -> toc.js                   (every chapter, section and paragraph as plain text, for the docs library's search)
// Run from the project folder:  node docs/guide/build.js
//
// Chapter source format:
//   @@chapter id | Part name | Title
//   ...HTML prose, with `inline code`, ```lang [title] fenced code,
//   :::backend / :::gamer / :::try / :::note / :::why callouts, :::uses chips,
//   and, so that listings can never drift from the game:
//   :::src path/to/file.gd#func_name [caption]   one function (or several: #a,b) with its doc comment
//   :::src path/to/file.gd#top                   everything above the first function
//   :::src path/to/file.gd#L10-40                a range of lines
//   :::src path/to/file.gd                       the whole file
//   :::editor name Caption text                  a picture of the Godot editor, docs/guide/editor/name.png
//   :::editors a,b,c Caption text                several of them side by side under one caption
//                                                (taken by tools/editor_shots/plugin.gd, numbered by annotate.py)
//   :::shot name Caption text                    a screenshot, docs/guide/shots/name.png (retake them all with tests/guide_shots.tscn)
const fs = require('fs');
const path = require('path');
const dir = __dirname;
const root = path.join(dir, '..', '..');
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const LABELS = { backend: 'Backend lens', gamer: 'Gamer lens', try: 'Try it', note: 'Note', why: 'Why this way' };
const shots = new Set();
const editorShots = new Set();
const LANGS = { gd: 'gdscript', gdshader: 'glsl', lua: 'lua', py: 'python', tres: 'ini', tscn: 'ini', godot: 'ini', cfg: 'ini', bat: 'bash', js: 'javascript' };

function extractFunc(lines, name, file) {
  const i = lines.findIndex(l => new RegExp('^(static )?func ' + name + '\\b').test(l));
  if (i < 0) throw new Error('no func ' + name + ' in ' + file);
  let start = i;
  while (start > 0 && /^#/.test(lines[start - 1])) start--;          // the doc comment above it
  let end = i + 1;
  while (end < lines.length && (lines[end] === '' || /^\s/.test(lines[end]))) end++;
  while (end > i && lines[end - 1].trim() === '') end--;
  return lines.slice(start, end).join('\n');
}

function source(spec) {
  const [file, part] = spec.split('#');
  const text = fs.readFileSync(path.join(root, file), 'utf8').replace(/\r\n/g, '\n').replace(/\n+$/, '');
  const lines = text.split('\n');
  if (!part) return text;
  if (part === 'top') {
    let end = lines.findIndex(l => /^(static )?func /.test(l));
    if (end < 0) end = lines.length;
    while (end > 0 && (/^#/.test(lines[end - 1]) || lines[end - 1].trim() === '')) end--;
    return lines.slice(0, end).join('\n');
  }
  const range = /^L(\d+)-(\d+)$/.exec(part);
  if (range) return lines.slice(+range[1] - 1, +range[2]).join('\n');
  return part.split(',').map(name => extractFunc(lines, name, file)).join('\n\n\n');
}

function figure(lang, title, code) {
  const cap = '<figcaption><span>' + esc(title || lang) + '</span><button class="copy" type="button">Copy</button></figcaption>';
  return '<figure class="code">' + cap + '<pre><code class="language-' + lang + '">' + esc(code) + '</code></pre></figure>';
}

function render(src) {
  const blocks = [];
  const keep = html => { blocks.push(html); return '\u0000' + (blocks.length - 1) + '\u0000'; };
  // listings pulled from the project
  src = src.replace(/^:::src[ \t]+(\S+)(?:[ \t]+([^\n]+))?$/gm, (m, spec, caption) => {
    const file = spec.split('#')[0];
    const lang = LANGS[file.split('.').pop()] || 'text';
    const part = spec.split('#')[1];
    const label = caption ? caption.trim() : file + (part && part !== 'top' && !/^L\d/.test(part) ? '  ·  ' + part.split(',').map(n => n + '()').join(', ') : '');
    return keep(figure(lang, label, source(spec)));
  });
  // screenshots, kept beside the page in shots/
  src = src.replace(/^:::shot[ \t]+(\S+)[ \t]+([^\n]+)$/gm, (m, name, caption) => {
    if (!fs.existsSync(path.join(dir, 'shots', name + '.png'))) throw new Error('missing screenshot ' + name);
    shots.add(name);
    return keep('<figure class="shot"><img src="shots/' + name + '.png" width="640" height="360" loading="lazy" alt="' + esc(caption.trim()).replace(/"/g, '&quot;') +
      '"><figcaption>' + esc(caption.trim()) + '</figcaption></figure>');
  });
  // pictures of the Godot editor, kept beside the page in editor/
  const picture = name => {
    const file = path.join(dir, 'editor', name + '.png');
    if (!fs.existsSync(file)) throw new Error('missing editor picture ' + name);
    const head = fs.readFileSync(file).subarray(16, 24);         // a PNG stores its width and height here
    editorShots.add(name);
    return { name, width: head.readUInt32BE(0), height: head.readUInt32BE(4) };
  };
  // shown at two thirds of their pixel size: the editor was at 150% scale when they were taken
  const img = (pic, alt) => '<img src="editor/' + pic.name + '.png" width="' + pic.width + '" height="' + pic.height +
    '" style="max-width:min(100%,' + Math.round(pic.width / 1.5) + 'px)" loading="lazy" alt="' + esc(alt).replace(/"/g, '&quot;') + '">';
  src = src.replace(/^:::editor[ \t]+(\S+)[ \t]+([^\n]+)$/gm, (m, name, caption) =>
    keep('<figure class="shot editor">' + img(picture(name), caption.trim()) + '<figcaption>' + esc(caption.trim()) + '</figcaption></figure>'));
  src = src.replace(/^:::editors[ \t]+(\S+)[ \t]+([^\n]+)$/gm, (m, names, caption) =>
    keep('<figure class="shot editor"><div class="row">' + names.split(',').map(n => img(picture(n), caption.trim())).join('') +
      '</div><figcaption>' + esc(caption.trim()) + '</figcaption></figure>'));
  // fenced code
  src = src.replace(/^```(\w+)(?:[ \t]+([^\n]+))?\n([\s\S]*?)\n```[ \t]*$/gm, (m, lang, title, code) => keep(figure(lang, title && title.trim(), code)));
  // chips
  src = src.replace(/^:::uses[ \t]+(.+)$/gm, (m, list) =>
    '<div class="uses"><b>Godot features used</b>' + list.split('|').map(s => '<span>' + esc(s.trim()) + '</span>').join('') + '</div>');
  // callouts
  src = src.replace(/^:::(backend|gamer|try|note|why)\n([\s\S]*?)\n:::[ \t]*$/gm, (m, kind, body) =>
    '<aside class="lens ' + kind + '"><b>' + LABELS[kind] + '</b>' + body + '</aside>');
  // inline code
  src = src.replace(/`([^`\n]+)`/g, (m, c) => '<code>' + esc(c) + '</code>');
  // tables
  src = src.replace(/<table/g, '<div class="table-wrap"><table').replace(/<\/table>/g, '</table></div>');
  return src.replace(/\u0000(\d+)\u0000/g, (m, i) => blocks[+i]);
}

const files = fs.readdirSync(path.join(dir, 'chapters')).filter(f => f.endsWith('.src')).sort();
let out = '';
let count = 0;
const ids = new Set();
const toc = [];
for (const f of files) {
  const text = fs.readFileSync(path.join(dir, 'chapters', f), 'utf8').replace(/\r\n/g, '\n');
  for (const p of text.split(/^@@chapter[ \t]+/m).slice(1)) {
    const nl = p.indexOf('\n');
    const [id, part, title] = p.slice(0, nl).split('|').map(s => s.trim());
    if (!/^[a-z0-9-]+$/.test(id) || ids.has(id)) throw new Error('bad or repeated id ' + id);
    ids.add(id);
    const body = p.slice(nl + 1);
    const uses = [...body.matchAll(/^:::uses[ \t]+(.+)$/gm)].flatMap(m => m[1].split('|').map(u => u.trim()));
    // Every section heading gets an address, "chapter--words-of-the-heading", so a link
    // can open the chapter and jump to the section: href="#setup--input-map-name-the-action".
    // inline tags vanish, block tags become a space, so "<code>move_up</code>." stays "move_up."
    const plain = t => t.replace(/<\/?(code|b|i|em|strong|kbd|a|span|small)[^>]*>/g, '').replace(/<[^>]+>/g, ' ').replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>')
      .replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/\s+/g, ' ').trim();
    const rendered = render(body).replace(/<h2>([\s\S]*?)<\/h2>/g, (m, inner) => {
      let slug = plain(inner).toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 48).replace(/-+$/, '');
      let sectionId = id + '--' + slug;
      for (let n = 2; ids.has(sectionId); n++) sectionId = id + '--' + slug + '-' + n;
      ids.add(sectionId);
      return '<h2 id="' + sectionId + '">' + inner + '</h2>';
    });
    // The search index for the docs library: for each section, the plain text of every
    // paragraph, list item, table row and picture caption in it, and (below) its code listings.
    const sections = [];
    const pieces = rendered.split(/(?=<h2 id=")/);
    for (const piece of pieces) {
      const head = /^<h2 id="([^"]+)">([\s\S]*?)<\/h2>/.exec(piece);
      const prose = piece.replace(/<figure class="code">[\s\S]*?<\/figure>/g, '');
      const text = [];
      for (const m of prose.matchAll(/<(p|li|tr|figcaption)\b[^>]*>([\s\S]*?)<\/\1>/g)) {
        const inner = m[1] === 'tr' ? m[2].replace(/<\/t[dh]>\s*<t[dh][^>]*>/g, ' · ') : m[2];
        const line = plain(inner);
        if (line.length > 2) text.push(line);
      }
      // the code listings of the section, in order: caption and source, as plain text
      const unescape = t => t.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, '&');
      const code = [...piece.matchAll(/<figure class="code"><figcaption><span>([\s\S]*?)<\/span>[\s\S]*?<pre><code[^>]*>([\s\S]*?)<\/code><\/pre><\/figure>/g)]
        .map(m => ({ caption: unescape(m[1]), source: unescape(m[2]) }));
      sections.push({ id: head ? head[1] : id, title: head ? plain(head[2]) : '', text, code });
    }
    toc.push({ id, part, title, uses, sections });
    out += '\n<section class="chapter" id="' + id + '" data-part="' + esc(part) + '" data-title="' + esc(title) + '">\n' +
      '<div class="eyebrow">' + esc(part) + '</div>\n<h1>' + esc(title) + '</h1>\n' + rendered + '\n</section>\n';
    count++;
  }
}
// every link to a chapter or a section must lead somewhere
for (const m of out.matchAll(/href="#([a-z0-9-]+)"/g)) if (!ids.has(m[1])) throw new Error('link to missing chapter #' + m[1]);
const html = fs.readFileSync(path.join(dir, 'head.html'), 'utf8') + out + fs.readFileSync(path.join(dir, 'tail.html'), 'utf8');
if (/\u0000/.test(html) || /^:::/m.test(out) || /^```/m.test(out)) throw new Error('unprocessed markup left in output');
fs.writeFileSync(path.join(dir, 'floor-master-guide.html'), html);

// The same page as a complete document, for opening from the files (docs/guide/index.html),
// with a link back to the docs library. The file above stays a bare fragment: that is what
// the published artifact wants.
const standalone = '<!doctype html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n<meta name="viewport" content="width=device-width, initial-scale=1">\n' +
  '<style>body{margin:0}.library-link{font-family:var(--font-mono);font-size:.72rem;text-transform:uppercase;letter-spacing:.1em;color:var(--accent);text-decoration:none}' +
  '.library-link:hover{text-decoration:underline}</style>\n' +
  html.replace('<div class="brand">', '<a class="library-link" href="../index.html">← Docs library</a>\n  <div class="brand">') +
  '\n</body>\n</html>\n';
fs.writeFileSync(path.join(dir, 'index.html'), standalone);

// The chapter list, for the docs library's search (docs/index.html loads this file).
fs.writeFileSync(path.join(dir, 'toc.js'), '// Written by build.js: the text of the guide, section by section, for the docs library\'s search.\nwindow.GUIDE_TOC = ' + JSON.stringify(toc) + ';\n');
console.log(count + ' chapters, ' + Math.round(html.length / 1024) + ' KB, ' + shots.size + ' screenshots: ' + [...shots].join(' ') + '\n' + editorShots.size + ' editor pictures: ' + [...editorShots].join(' '));
