import { readFileSync } from 'node:fs';
import { createServer } from 'node:https';
import { openDatabase } from './db.js';
import { createApp } from './app.js';

// Etapa 8: toda configuração vem do ambiente (arquivo .env, fora do Git).
// Ver .env.example para a lista de variáveis.
const PORT = Number(process.env.PORT) || 3000;
const DB_FILE = process.env.DB_FILE || 'data/treinolog.db';
const { TLS_CERT_FILE, TLS_KEY_FILE, API_TOKEN } = process.env;

const db = openDatabase(DB_FILE);
const app = createApp(db);

// Com certificado configurado, o servidor fala HTTPS. Sem ele, HTTP simples,
// aceitável só em desenvolvimento local (o app em release recusa http://).
const usarHttps = Boolean(TLS_CERT_FILE && TLS_KEY_FILE);
const servidor = usarHttps
  ? createServer({ cert: readFileSync(TLS_CERT_FILE), key: readFileSync(TLS_KEY_FILE) }, app)
  : app;

// '0.0.0.0' aceita conexões de outros dispositivos da rede
// (ex: celular físico na mesma Wi-Fi), não só do próprio computador.
servidor.listen(PORT, '0.0.0.0', () => {
  console.log(`TreinoLog API rodando em ${usarHttps ? 'https' : 'http'}://localhost:${PORT}`);
  console.log(`Banco de dados: ${DB_FILE}`);
  console.log(API_TOKEN ? 'Autenticação por token: ativada' : 'Autenticação por token: DESATIVADA (defina API_TOKEN)');
  if (!usarHttps) console.warn('Aviso: sem TLS_CERT_FILE/TLS_KEY_FILE, a API usa HTTP. Use só em desenvolvimento.');
});
