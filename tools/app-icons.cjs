// Genera el ícono y la pantalla de arranque de la app a partir del dibujo
// en vector de docs/marca/. Uso, desde la raíz: npm run app:icons
//
// Ícono de Al Paso (parte 7D): una cama de líneas doradas sobre carbón.
// Idea elegida por el dueño, dibujada en vector.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const GOLD = '#C9A84C';
const GOLD_LIGHT = '#E8C96B';
const CHAR = '#111111';

// Cama vista de frente, solo con líneas doradas: cabecera, dos almohadas,
// colchón con dos franjas y patas. Es el estilo de la imagen que eligió el
// dueño (la cama rellena dentro de un marco parecía un auto). Centrada en
// (512, 515) a escala 1.
function bed(scale, centerY = 512) {
  return `<g transform="translate(512 ${centerY}) scale(${scale}) translate(-512 -515)"
      fill="none" stroke="url(#oro)" stroke-width="24" stroke-linecap="round" stroke-linejoin="round">
    <path d="M285 500 V385 Q285 340 330 340 H700 Q745 340 745 385 V500"/>
    <path d="M335 505 V448 Q335 420 363 420 H462 Q490 420 490 448 V505"/>
    <path d="M534 505 V448 Q534 420 562 420 H661 Q689 420 689 448 V505"/>
    <path d="M250 690 V560 Q250 520 290 520 H734 Q774 520 774 560 V690"/>
    <path d="M250 585 H774"/>
    <path d="M250 650 H774"/>
  </g>`;
}

const gradient = `<defs><linearGradient id="oro" gradientUnits="userSpaceOnUse" x1="240" y1="330" x2="790" y2="700">
    <stop offset="0" stop-color="${GOLD_LIGHT}"/><stop offset="1" stop-color="${GOLD}"/>
  </linearGradient></defs>`;

function svg(body, background) {
  const back = background ? `<rect width="1024" height="1024" fill="${CHAR}"/>` : '';
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">${gradient}${back}${body}</svg>\n`;
}

// Completo: iPhone, Android antiguo, web y tiendas.
const full = bed(1.12);
// Primer plano del ícono adaptable de Android: dentro de la zona segura
// (66 de 108 dp), porque cada teléfono lo recorta con otra forma.
const foreground = bed(0.86);

// Variante "Al Paso DEMO" (parte 9H): la misma cama, un poco más arriba, y un
// rótulo naranja "DEMO" como el de la pasarela demo. Todo dentro de la zona
// segura del ícono adaptable (círculo de 66 de 108 dp).
const DEMO = '#D9480F';
const PEARL = '#F5F0E8';
const demoBadge = `<g>
    <rect x="347" y="600" width="330" height="104" rx="52" fill="${DEMO}"/>
    <text x="512" y="653" text-anchor="middle" dominant-baseline="central"
      font-family="Bricolage Grotesque" font-weight="800" font-size="80"
      letter-spacing="6" fill="${PEARL}">DEMO</text>
  </g>`;
const demoForeground = `${bed(0.7, 442)}${demoBadge}`;
const demoFull = `<g transform="translate(512 512) scale(1.3) translate(-512 -512)">${demoForeground}</g>`;

const designs = {
  'icono-completo': svg(full, true),
  'icono-adaptable-primer-plano': svg(foreground, false),
  'icono-adaptable-mascara': svg(foreground, true),
  'arranque': svg(full, false),
  'icono-demo-completo': svg(demoFull, true),
  'icono-demo-adaptable-primer-plano': svg(demoForeground, false),
};

// La letra de los títulos de la app viaja dentro del dibujo al generarlo, así
// "DEMO" se ve igual en cualquier computadora.
const fontFace = `@font-face{font-family:'Bricolage Grotesque';font-weight:800;src:url(data:font/ttf;base64,${fs
  .readFileSync(path.resolve(__dirname, '../apps/mobile/assets/fonts/BricolageGrotesque-ExtraBold.ttf'))
  .toString('base64')}) format('truetype');}`;
const withFont = (design) => design.replace('<defs>', `<defs><style>${fontFace}</style>`);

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
  targets.push(['icono-demo-completo', 48 * k, `android/app/src/main/res/mipmap-${d}/ic_launcher_demo.png`, false]);
  targets.push(['icono-demo-adaptable-primer-plano', 108 * k, `android/app/src/main/res/mipmap-${d}/ic_launcher_demo_foreground.png`, true]);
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
    const data = Buffer.from(withFont(designs[name])).toString('base64');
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
