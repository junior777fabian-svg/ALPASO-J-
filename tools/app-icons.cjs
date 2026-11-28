// Genera el ícono y la pantalla de arranque de la app a partir del dibujo
// en vector de docs/marca/. Uso, desde la raíz: npm run app:icons
//
// Ícono de Al Paso (parte 7D): una cama en perla dentro de un marco dorado,
// sobre carbón. Idea elegida por el dueño, dibujada en vector.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const GOLD = '#C9A84C';
const PEARL = '#F5F0E8';
const CHAR = '#111111';

// Cama vista de frente: cabecera, dos almohadas, colchón con el doblez de la
// sábana y patas. Geometría base de 320 de ancho, centrada en (0, 0).
function bed(cx, cy, s) {
  return `<g transform="translate(${cx} ${cy}) scale(${s})">
    <rect x="-122" y="-140" width="244" height="130" rx="34" fill="${PEARL}"/>
    <rect x="-116" y="-66" width="106" height="42" rx="21" fill="${PEARL}" stroke="${CHAR}" stroke-width="8"/>
    <rect x="10" y="-66" width="106" height="42" rx="21" fill="${PEARL}" stroke="${CHAR}" stroke-width="8"/>
    <rect x="-160" y="-26" width="320" height="108" rx="22" fill="${PEARL}" stroke="${CHAR}" stroke-width="9"/>
    <rect x="-160" y="18" width="320" height="10" fill="${CHAR}"/>
    <rect x="-148" y="80" width="30" height="55" rx="9" fill="${PEARL}"/>
    <rect x="118" y="80" width="30" height="55" rx="9" fill="${PEARL}"/>
  </g>`;
}

function frame(side, rx, stroke) {
  const o = (1024 - side) / 2;
  return `<rect x="${o}" y="${o}" width="${side}" height="${side}" rx="${rx}" fill="none" stroke="${GOLD}" stroke-width="${stroke}"/>`;
}

function svg(body, background) {
  const back = background ? `<rect width="1024" height="1024" fill="${CHAR}"/>` : '';
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">${back}${body}</svg>\n`;
}

// Completo: iPhone, Android antiguo, web y tiendas.
const full = frame(780, 165, 46) + bed(512, 520, 1.42);
// Primer plano del ícono adaptable de Android: dentro de la zona segura
// (66 de 108 dp), porque cada teléfono lo recorta con otra forma.
const foreground = frame(500, 108, 30) + bed(512, 517, 0.91);

const designs = {
  'icono-completo': svg(full, true),
  'icono-adaptable-primer-plano': svg(foreground, false),
  'icono-adaptable-mascara': svg(foreground, true),
  'arranque': svg(full, false),
};

const root = path.resolve(__dirname, '..');
const app = path.join(root, 'apps/mobile');
const out = (p) => path.join(app, p);

// [diseño, tamaño en píxeles, archivo, transparente]
const targets = [];
const android = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
for (const [d, k] of Object.entries(android)) {
  targets.push(['icono-completo', 48 * k, `android/app/src/main/res/mipmap-${d}/ic_launcher.png`, false]);
  targets.push(['icono-adaptable-primer-plano', 108 * k, `android/app/src/main/res/mipmap-${d}/ic_launcher_foreground.png`, true]);
  targets.push(['arranque', 160 * k, `android/app/src/main/res/drawable-${d}/splash_logo.png`, true]);
}
const iosDir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
const contents = JSON.parse(fs.readFileSync(out(`${iosDir}/Contents.json`), 'utf8'));
for (const image of contents.images) {
  const px = Math.round(parseFloat(image.size) * parseFloat(image.scale));
  targets.push(['icono-completo', px, `${iosDir}/${image.filename}`, false]);
}
for (const [scale, suffix] of [[1, ''], [2, '@2x'], [3, '@3x']]) {
  targets.push(['arranque', 160 * scale, `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage${suffix}.png`, true]);
}
targets.push(['icono-completo', 192, 'web/icons/Icon-192.png', false]);
targets.push(['icono-completo', 512, 'web/icons/Icon-512.png', false]);
targets.push(['icono-adaptable-mascara', 192, 'web/icons/Icon-maskable-192.png', false]);
targets.push(['icono-adaptable-mascara', 512, 'web/icons/Icon-maskable-512.png', false]);
targets.push(['icono-completo', 32, 'web/favicon.png', false]);

(async () => {
  const marca = path.join(root, 'docs/marca');
  fs.mkdirSync(marca, { recursive: true });
  for (const [name, content] of Object.entries(designs)) {
    fs.writeFileSync(path.join(marca, `${name}.svg`), content);
  }
  // Para las tiendas: 1024 (App Store) y 512 (Google Play).
  targets.push(['icono-completo', 1024, '../../docs/marca/icono-1024.png', false]);
  targets.push(['icono-completo', 512, '../../docs/marca/icono-512.png', false]);

  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 1 });
  for (const [name, size, file, transparent] of targets) {
    await page.setViewportSize({ width: size, height: size });
    const data = Buffer.from(designs[name]).toString('base64');
    await page.setContent(
      `<html><body style="margin:0;background:${transparent ? 'transparent' : CHAR}">` +
        `<img src="data:image/svg+xml;base64,${data}" style="display:block;width:${size}px;height:${size}px"></body></html>`,
    );
    await page.waitForFunction(() => document.images[0].complete);
    fs.mkdirSync(path.dirname(out(file)), { recursive: true });
    await page.screenshot({ path: out(file), omitBackground: transparent });
    console.log(`${size}px  ${file}`);
  }
  await browser.close();
})();
