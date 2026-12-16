// Writes Interface/Art.luau from art/ui/out/uploads.json (ids) and the PNG sizes. Never edit Art.luau by hand.
//   node art/ui/write.js <path to Art.luau>
const fs = require('fs'), path = require('path');
const dir = path.join(__dirname, 'out');
const ups = JSON.parse(fs.readFileSync(path.join(dir, 'uploads.json'), 'utf8'));
const rows = Object.keys(ups).sort().map(key => {
  const file = key.split(':')[0], b = fs.readFileSync(path.join(dir, file));
  return `\t${file.replace('.png', '')} = { "rbxassetid://${ups[key]}", ${b.readUInt32BE(16)}, ${b.readUInt32BE(20)} },`;
});
fs.writeFileSync(process.argv[2], `-- Art: name -> { image, width, height }. WRITTEN by art/ui/write.js from art/ui/out (drawn by art/ui/make.py). Do not edit.\nreturn {\n${rows.join('\n')}\n}\n`);
console.log(rows.length + ' pictures');
