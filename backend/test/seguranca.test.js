// Etapa 8: autenticação por token e cabeçalhos de segurança.
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { openDatabase } from '../src/db.js';
import { createApp } from '../src/app.js';
import { tokensIguais } from '../src/auth.js';

process.env.NODE_ENV = 'test';

// Valor só de teste, gerado na hora: nenhum segredo real no repositório.
const TOKEN = `teste-${Math.random().toString(36).slice(2)}`;

let server;
let base;

before(async () => {
  const app = createApp(openDatabase(':memory:'), {
    apiToken: TOKEN,
    corsOrigin: 'https://app.exemplo.com',
  });
  await new Promise((resolve) => {
    server = app.listen(0, resolve);
  });
  base = `http://localhost:${server.address().port}`;
});

after(() => server.close());

const get = (caminho, headers = {}) => fetch(base + caminho, { headers });

test('sem token: /workouts responde 401', async () => {
  const r = await get('/workouts');
  assert.equal(r.status, 401);
  assert.match((await r.json()).erro, /não autorizado/);
});

test('token errado ou em formato errado: 401', async () => {
  assert.equal((await get('/workouts', { Authorization: 'Bearer errado' })).status, 401);
  assert.equal((await get('/workouts', { Authorization: TOKEN })).status, 401);
  assert.equal((await get('/workouts', { Authorization: `Basic ${TOKEN}` })).status, 401);
});

test('token correto: acesso liberado', async () => {
  const r = await get('/workouts', { Authorization: `Bearer ${TOKEN}` });
  assert.equal(r.status, 200);
  assert.deepEqual(await r.json(), []);
});

test('/health continua público (monitoramento)', async () => {
  assert.equal((await get('/health')).status, 200);
});

test('envia cabeçalhos de segurança e esconde o X-Powered-By', async () => {
  const r = await get('/health');
  assert.equal(r.headers.get('x-content-type-options'), 'nosniff');
  assert.equal(r.headers.get('x-frame-options'), 'DENY');
  assert.equal(r.headers.get('x-powered-by'), null);
});

test('CORS libera só a origem configurada', async () => {
  const r = await get('/health', { Origin: 'https://app.exemplo.com' });
  assert.equal(r.headers.get('access-control-allow-origin'), 'https://app.exemplo.com');
});

test('tokensIguais compara corretamente, inclusive tamanhos diferentes', () => {
  assert.equal(tokensIguais('abc', 'abc'), true);
  assert.equal(tokensIguais('abc', 'abd'), false);
  assert.equal(tokensIguais('a', 'abcdef'), false);
});
