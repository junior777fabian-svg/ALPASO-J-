// Arma las capturas para las tiendas: título dorado arriba y la captura del
// emulador debajo, sobre fondo carbón, en los tamaños de Google Play y App
// Store. Uso, desde la raíz:
//   npm run store:screenshots              (finales)
//   npm run store:screenshots -- --borrador (con la marca BORRADOR)
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '..');
const dir = path.join(root, 'docs/tiendas/capturas');
const { capturas } = JSON.parse(fs.readFileSync(path.join(dir, 'capturas.json'), 'utf8'));
const draft = process.argv.includes('--borrador');

// La letra de títulos de la app (parte 9A), embebida en la página.
const titleFont = fs
  .readFileSync(path.join(root, 'apps/mobile/assets/fonts/BricolageGrotesque-ExtraBold.ttf'))
  .toString('base64');

const sizes = {
  'google-play': { width: 1080, height: 1920 },
  'app-store': { width: 1290, height: 2796 },
};

function page(title, image, { width, height }) {
  const k = width / 1080;
  return `<!DOCTYPE html><html><head><meta charset="utf-8"><style>
    @font-face{font-family:Titulos;font-weight:800;src:url(data:font/ttf;base64,${titleFont}) format('truetype')}
    body{margin:0;width:${width}px;height:${height}px;background:#111;font-family:Titulos,sans-serif;
      display:flex;flex-direction:column;align-items:center;overflow:hidden;position:relative}
    h1{color:#E8C96B;font-weight:800;font-size:${68 * k}px;line-height:1.1;letter-spacing:-${1.5 * k}px;text-align:center;
      margin:${110 * k}px ${80 * k}px ${60 * k}px;min-height:2.3em;
      display:flex;align-items:center;justify-content:center}
    .shot{flex:1;min-height:0;display:flex;align-items:flex-start;padding-bottom:${70 * k}px}
    .frame{height:100%;aspect-ratio:1080/2304;overflow:hidden;border-radius:${44 * k}px;border:${6 * k}px solid #2E2E2E}
    /* Sin la barra de estado del teléfono (96 de 2400 px): margen en % del ancho. */
    img{display:block;width:100%;margin-top:-8.9%}
    .draft{position:absolute;top:${40 * k}px;right:${40 * k}px;background:#D9480F;color:#fff;font-weight:700;
      font-size:${30 * k}px;letter-spacing:${3 * k}px;padding:${8 * k}px ${20 * k}px;border-radius:${12 * k}px}
  </style></head><body>
    <h1>${title}</h1><div class="shot"><div class="frame"><img src="${image}"></div></div>
    ${draft ? '<div class="draft">BORRADOR</div>' : ''}
  </body></html>`;
}

(async () => {
  const browser = await chromium.launch();
  for (const [store, size] of Object.entries(sizes)) {
    const out = path.join(dir, draft ? `borrador-${store}` : store);
    fs.mkdirSync(out, { recursive: true });
    const tab = await browser.newPage({ viewport: size, deviceScaleFactor: 1 });
    for (const [i, { origen, titulo }] of capturas.entries()) {
      const data = fs.readFileSync(path.join(root, origen)).toString('base64');
      await tab.setContent(page(titulo, `data:image/png;base64,${data}`, size));
      await tab.waitForFunction(() => document.images[0].complete);
      const file = path.join(out, `${String(i + 1).padStart(2, '0')}.png`);
      await tab.screenshot({ path: file });
      console.log(path.relative(root, file));
    }
    await tab.close();
  }
  await browser.close();
})();
