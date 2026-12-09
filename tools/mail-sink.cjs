#!/usr/bin/env node
// Buzón de correo mínimo para el servidor local, cuando no se puede descargar
// el de Supabase (mailpit). Recibe por SMTP lo que envía el servicio de
// cuentas y lo muestra con las mismas direcciones de mailpit que usan las
// pruebas:
//
//   GET /api/v1/search?query=to:<correo>   los correos a esa dirección, el más nuevo primero
//   GET /api/v1/message/<ID>               un correo con su texto
//
// No guarda nada en disco. Solo para pruebas.
//
// Uso (lo lanza tools/mail-sink.sh dentro de la red de Supabase):
//   node tools/mail-sink.cjs [puerto SMTP] [puerto HTTP]

const net = require('node:net');
const http = require('node:http');

const smtpPort = Number(process.argv[2] ?? 1025);
const httpPort = Number(process.argv[3] ?? 8025);
const messages = [];
let nextId = 1;

function decodeQuotedPrintable(text) {
  const bytes = [];
  const clean = text.replace(/=\r?\n/g, '');
  for (let i = 0; i < clean.length; i++) {
    const hex = clean.slice(i + 1, i + 3);
    if (clean[i] === '=' && /^[0-9A-F]{2}$/i.test(hex)) {
      bytes.push(parseInt(hex, 16));
      i += 2;
    } else bytes.push(...Buffer.from(clean[i], 'utf8'));
  }
  return Buffer.from(bytes).toString('utf8');
}

// Asunto con acentos: =?UTF-8?q?...?= o =?UTF-8?b?...?=
function decodeHeader(value) {
  return value.replace(/=\?utf-8\?([qb])\?([^?]*)\?=/gi, (_, kind, data) =>
    kind.toLowerCase() === 'b'
      ? Buffer.from(data, 'base64').toString('utf8')
      : decodeQuotedPrintable(data.replace(/_/g, ' ')),
  );
}

function parse(raw) {
  const split = raw.search(/\r?\n\r?\n/);
  const head = split < 0 ? raw : raw.slice(0, split);
  let body = split < 0 ? '' : raw.slice(split).trim();
  const headers = {};
  for (const line of head.replace(/\r?\n[ \t]+/g, ' ').split(/\r?\n/)) {
    const at = line.indexOf(':');
    if (at > 0) headers[line.slice(0, at).trim().toLowerCase()] = line.slice(at + 1).trim();
  }
  const encoding = (headers['content-transfer-encoding'] ?? '').toLowerCase();
  if (encoding === 'base64') body = Buffer.from(body.replace(/\s+/g, ''), 'base64').toString('utf8');
  else body = decodeQuotedPrintable(body);
  const text = body.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim();
  return { headers, html: body, text };
}

net
  .createServer((socket) => {
    let buffer = '';
    let inData = false;
    let to = [];
    const reply = (line) => socket.write(`${line}\r\n`);
    reply('220 buzon-local');
    socket.on('data', (chunk) => {
      buffer += chunk.toString('utf8');
      while (true) {
        if (inData) {
          const end = buffer.indexOf('\r\n.\r\n');
          if (end < 0) return;
          const raw = buffer.slice(0, end).replace(/^\.\./gm, '.');
          buffer = buffer.slice(end + 5);
          inData = false;
          const mail = parse(raw);
          messages.unshift({
            ID: String(nextId++),
            To: to.map((Address) => ({ Name: '', Address })),
            Subject: decodeHeader(mail.headers.subject ?? ''),
            Created: new Date().toISOString(),
            Text: mail.text,
            HTML: mail.html,
          });
          to = [];
          reply('250 recibido');
          continue;
        }
        const newline = buffer.indexOf('\r\n');
        if (newline < 0) return;
        const line = buffer.slice(0, newline);
        buffer = buffer.slice(newline + 2);
        const command = line.slice(0, 4).toUpperCase();
        if (command === 'EHLO' || command === 'HELO') reply('250 buzon-local');
        else if (command === 'MAIL') reply('250 ok');
        else if (command === 'RCPT') {
          const match = /<([^>]+)>/.exec(line);
          if (match) to.push(match[1].toLowerCase());
          reply('250 ok');
        } else if (command === 'DATA') {
          inData = true;
          reply('354 adelante');
        } else if (command === 'QUIT') {
          reply('221 chao');
          socket.end();
          return;
        } else reply('250 ok');
      }
    });
    socket.on('error', () => {});
  })
  .listen(smtpPort);

http
  .createServer((request, response) => {
    const url = new URL(request.url, 'http://buzon');
    const send = (status, body) => {
      response.writeHead(status, { 'content-type': 'application/json' });
      response.end(JSON.stringify(body));
    };
    if (url.pathname === '/api/v1/messages') {
      return send(200, { total: messages.length, messages: messages.map(({ Text, HTML, ...m }) => m) });
    }
    if (url.pathname === '/api/v1/search') {
      const query = url.searchParams.get('query') ?? '';
      const match = /to:"?([^"\s]+)"?/.exec(query);
      const address = match ? match[1].toLowerCase() : '';
      const found = messages.filter((m) => !address || m.To.some((t) => t.Address === address));
      return send(200, { total: found.length, messages: found.map(({ Text, HTML, ...m }) => m) });
    }
    const one = /^\/api\/v1\/message\/([^/]+)$/.exec(url.pathname);
    if (one) {
      const message = messages.find((m) => m.ID === one[1]);
      return message ? send(200, message) : send(404, { error: 'no existe' });
    }
    send(404, { error: 'no existe' });
  })
  .listen(httpPort);

console.log(`buzón local: SMTP ${smtpPort}, HTTP ${httpPort}`);
