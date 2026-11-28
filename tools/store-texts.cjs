// Comprueba que los textos de docs/tiendas/FICHA-TIENDAS.md respeten los
// límites de Google Play y App Store, y que el número anotado junto a cada
// uno ("75 de 80") sea el real. Uso: npm run store:check
const fs = require('fs');
const path = require('path');

const md = fs.readFileSync(path.join(__dirname, '..', 'docs/tiendas/FICHA-TIENDAS.md'), 'utf8');
const lines = md.split('\n');

function after(label) {
  const i = lines.findIndex((l) => l.startsWith(label));
  if (i < 0) throw new Error(`No encontré "${label}"`);
  return i;
}

// Cita en bloque que empieza después de la línea indicada.
function quoteAfter(label) {
  let i = after(label) + 1;
  while (!lines[i].startsWith('>')) i++;
  const out = [];
  for (; i < lines.length && lines[i].startsWith('>'); i++) out.push(lines[i].replace(/^> ?/, ''));
  return out.join('\n').trim();
}

function inline(label) {
  const line = lines[after(label)];
  return line.slice(line.indexOf(':') + 1).trim().replace(/^`|`$/g, '');
}

function declared(label) {
  const m = lines[after(label)].match(/\((\d+) de (\d+)\)/);
  return m ? { count: Number(m[1]), limit: Number(m[2]) } : null;
}

const checks = [
  ['Descripción corta de Google Play', quoteAfter('**Descripción corta**'), 80, declared('**Descripción corta**')],
  ['Descripción completa', quoteAfter('**Descripción completa**'), 4000, null],
  ['Subtítulo de App Store', inline('**Subtítulo**'), 30, declared('**Subtítulo**')],
  ['Texto promocional', inline('**Texto promocional**'), 170, declared('**Texto promocional**')],
  ['Palabras clave', inline('**Palabras clave**'), 100, declared('**Palabras clave**')],
];

let ok = true;
for (const [name, text, limit, note] of checks) {
  const length = [...text].length;
  const fits = length <= limit;
  const noteOk = !note || (note.count === length && note.limit === limit);
  ok = ok && fits && noteOk;
  console.log(`${fits && noteOk ? 'bien ' : 'FALLA'}  ${name}: ${length} de ${limit}` +
    (noteOk ? '' : ` (el documento dice ${note.count} de ${note.limit})`));
}
const keywords = inline('**Palabras clave**');
if (/, /.test(keywords)) {
  ok = false;
  console.log('FALLA  Palabras clave: van separadas por comas sin espacios');
}
if (!ok) process.exit(1);
console.log('Textos de las tiendas: todo dentro del límite');
