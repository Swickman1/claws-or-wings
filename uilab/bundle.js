// Lab runner: packs uilab/src modules + a scene into ONE Luau chunk for eval_client_runtime, so the new interface can be
// shown in a running playtest without touching the place's scripts. A require whose last name is a lab module gets
// the lab's copy; every other require is the place's real module.
//   node uilab/bundle.js <scene.luau>  ->  uilab/out.luau
const fs = require('fs'), path = require('path');
const root = path.join(__dirname, 'src');
const mods = {};
(function walk(d) {
  for (const f of fs.readdirSync(d)) {
    const p = path.join(d, f);
    if (fs.statSync(p).isDirectory()) walk(p);
    else if (f.endsWith('.luau')) mods[f.replace('.luau', '')] = fs.readFileSync(p, 'utf8');
  }
})(root);
const swap = src => src.replace(/require\(([\w.]+)\)/g, (all, expr) => {
  const name = expr.split('.').pop();
  return mods[name] ? `__lab("${name}")` : all;
});
let out = 'local __src, __done = {}, {}\nlocal function __lab(name)\n\tif __done[name] == nil then __done[name] = __src[name]() end\n\treturn __done[name]\nend\n';
for (const [name, src] of Object.entries(mods)) out += `__src["${name}"] = function()\n${swap(src)}\nend\n`;
out += swap(fs.readFileSync(process.argv[2], 'utf8'));
fs.writeFileSync(path.join(__dirname, 'out.luau'), out);
console.log(out.length + ' chars');
// a small copy for pasting into the eval tool: no comments, no indentation
const small = out.replace(/--\[\[[\s\S]*?\]\]/g, '').split('\n').map(l => l.replace(/\s+--\s.*$/, '').trim()).filter(l => l && !l.startsWith('--')).join('\n');
fs.writeFileSync(path.join(__dirname, 'out.min.luau'), small);
console.log(small.length + ' chars small');
