# Etapa 8 – Segurança, Testes e Qualidade de Código

## Resumo

| Item | Solução adotada |
|---|---|
| Informações sensíveis | Nada sensível no código: token, URL de produção, certificados e banco vêm de variáveis de ambiente (`.env` no backend, `--dart-define` / `env.json` no app), todos no `.gitignore` |
| Comunicação segura | HTTPS obrigatório. O app recusa `http://` em release, e o Android bloqueia tráfego sem criptografia fora do build de debug. O backend sobe em HTTPS quando recebe certificado |
| Tokens / credenciais | Token opcional da API (`API_TOKEN`), enviado no cabeçalho `Authorization: Bearer` e comparado no servidor em tempo constante |
| Testes automatizados | **100 testes no app** (58 unitários + 42 de widget) e **17 no backend**, todos passando |
| Cobertura | App: **94,9 %** das linhas de **todo** o `lib/` (34 arquivos). Backend: **95,8 %**. Mínimo exigido: 70 % |
| Análise estática | `flutter analyze` com `flutter_lints` + 21 regras extras e `strict-casts`. **ESLint 9** no backend. Os dois sem nenhum apontamento |
| Organização | Pacote renomeado para `treinolog`, testes separados por tipo e funcionalidade, cliente HTTP injetável, utilitário de datas compartilhado |

---

## 1. Informações sensíveis e como são protegidas

| Informação | Onde fica | Proteção |
|---|---|---|
| Token de acesso à API (`API_TOKEN`) | Backend: `backend/.env`. App: `env.json` ou `--dart-define` | Os dois arquivos estão no `.gitignore`. O repositório só tem os modelos `backend/.env.example` e `env.example.json`, sem valores reais |
| Endereço do servidor de produção (`API_URL`) | `env.json` / `--dart-define` | Fora do código e do Git. O padrão no código é só o endereço local de desenvolvimento |
| Certificado e chave privada TLS | Caminhos em `TLS_CERT_FILE` / `TLS_KEY_FILE` | Os arquivos ficam fora do repositório. `*.pem`, `*.key` e `*.crt` estão no `.gitignore` do backend |
| Banco de dados SQLite (treinos do usuário) | `backend/data/` | Pasta no `.gitignore`. Caminho configurável por `DB_FILE` |
| Chaves de assinatura Android | `key.properties`, `*.jks`, `*.keystore` | Já ficam no `.gitignore` para quando o app for publicado |
| Catálogo wger | — | API pública, **não usa chave nem login**. Não há credencial para guardar |

Os testes também seguem a regra. O token usado em `backend/test/seguranca.test.js` é gerado aleatoriamente a cada execução, e o teste `secure_url_test.dart` confere que o app **não tem token embutido** (`ApiConfig.token` vazio quando não há `--dart-define`).

O que **não** mudou e por quê: o app não guarda senha nem dado pessoal sensível. O nome do usuário e a meta de água ficam no `SharedPreferences`, que é a área privada do app no aparelho. Por isso não foi preciso adicionar armazenamento criptografado.

## 2. Estratégia de comunicação segura

**No app (`lib/config/secure_url.dart`):** toda URL de serviço passa por `validarUrlBase` antes de ser usada.

- `https://` é sempre aceito.
- `http://` só é aceito se o app estiver em **modo debug** e o endereço for **local**: `localhost`, `127.0.0.1`, `10.0.2.2` (emulador) ou faixas de rede privada `10.x`, `172.16–31.x` e `192.168.x` (celular na mesma Wi-Fi).
- Qualquer outro caso lança erro, e o usuário vê *"Configuração do servidor inválida: Conexão insegura bloqueada…"*. O app **nunca** envia dados por HTTP para a internet.
- O catálogo wger (`WgerConfig`) aceita **só HTTPS**, sem exceção, mesmo se alguém trocar a URL com `--dart-define=WGER_URL=...`.

**No Android:** o manifesto principal (`android/app/src/main/AndroidManifest.xml`) declara `android:usesCleartextTraffic="false"`. Só o manifesto de **debug** (`android/app/src/debug/AndroidManifest.xml`) libera HTTP, para o desenvolvedor falar com o backend local. Com isso, um APK de release é bloqueado pelo próprio sistema operacional se tentar usar HTTP. São duas camadas de proteção: o código Dart e o Android.

**No backend (`backend/src/server.js`):** com `TLS_CERT_FILE` e `TLS_KEY_FILE` configurados, a API sobe em **HTTPS** (`node:https`). Sem eles, sobe em HTTP e mostra um aviso no terminal de que esse modo é só para desenvolvimento. Na prática, em produção o certificado pode ficar no próprio Node ou num proxy reverso (Nginx, Caddy, serviço de hospedagem).

**Cabeçalhos de segurança (`backend/src/app.js`):** toda resposta leva `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer` e `Cache-Control: no-store`. O cabeçalho `X-Powered-By: Express` foi removido. O CORS aceita só a origem definida em `CORS_ORIGIN`.

## 3. Armazenamento e uso de tokens

O backend pode exigir um token de acesso. A regra é **ligada por configuração**: sem `API_TOKEN`, a API fica aberta, como nas etapas anteriores, para facilitar o desenvolvimento local.

| Etapa | Como funciona |
|---|---|
| Geração | `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"` (instrução no `.env.example`) |
| Armazenamento no servidor | Variável de ambiente `API_TOKEN`, lida do `backend/.env` com `node --env-file-if-exists=.env` (recurso nativo do Node, sem biblioteca extra) |
| Armazenamento no app | Constante de compilação `String.fromEnvironment('API_TOKEN')`, preenchida por `--dart-define-from-file=env.json`. Não aparece no código-fonte |
| Envio | Cabeçalho `Authorization: Bearer <token>` (`ApiService.cabecalhos`). **Nunca** vai na URL, para não aparecer em logs de servidor ou proxy |
| Verificação | Middleware `exigirToken` (`backend/src/auth.js`) em todas as rotas `/workouts`. `/health` continua público para monitoramento |
| Comparação | `tokensIguais` aplica SHA-256 nos dois lados e compara com `crypto.timingSafeEqual`. Isso evita ataque de tempo (*timing attack*) e não revela o tamanho do token correto |
| Token ausente ou errado | Resposta `401` com `{ "erro": "Acesso não autorizado: token ausente ou inválido" }`. O app mostra essa mensagem ao usuário |

**Limitação conhecida:** um token embutido no app pode ser extraído do APK por quem tiver o arquivo. Ele protege a API contra acesso de terceiros que não têm o app, mas não substitui login por usuário. Login individual (ex: JWT por usuário) fica como evolução futura, porque o TreinoLog ainda não tem contas de usuário.

## 4. Testes automatizados desenvolvidos

### App Flutter: 100 testes

**Testes unitários (`test/unit/`, 58 testes):**

| Arquivo | Testes | O que verifica |
|---|---|---|
| `api_service_test.dart` | 8 | CRUD completo contra o servidor simulado, cabeçalhos (JSON, token `Bearer` só quando configurado), erros 400 / 401 / 502, servidor desligado (offline) e tempo esgotado (relógio falso) |
| `workout_provider_test.dart` | 6 | Sincronização e ordenação, cache local quando sem conexão, cache corrompido, adicionar / editar / excluir, 404 ao excluir, erros do servidor que não alteram a lista |
| `secure_url_test.dart` | 7 | HTTPS aceito, HTTP para a internet recusado, HTTP local só em debug, URLs inválidas, faixas de IP privadas, nenhum token embutido, formatação de datas |
| `hydration_reminders_test.dart` | 15 | Cálculo dos horários dos lembretes, contador de água (salvar, zerar no dia seguinte), permissões de notificação, plataforma sem suporte, texto compartilhado do treino |
| `wger_service_test.dart` | 13 | Conversão dos dados do wger (tradução, HTML, itens incompletos), busca e detalhes, erros de rede / 404 / 503 / JSON inválido |
| `validators_models_test.dart` | 9 | Regras do formulário (nome, séries, repetições, carga) e conversão JSON dos modelos |

**Testes de widget (`test/widget/`, 42 testes):** cada tela é desenhada com os **Providers de verdade** e um backend falso, sem rede e sem celular.

| Arquivo | Testes | O que verifica |
|---|---|---|
| `home_screen_test.dart` | 8 | Saudação, treinos do dia, registrar / desfazer copo, meta atingida, textos dos lembretes, faixa "sem conexão" com "Tentar de novo", abrir o catálogo |
| `new_workout_screen_test.dart` | 6 | Treino vazio, erros de validação, adicionar / remover / salvar, falha do servidor (exercícios continuam na tela), escolher exercício do catálogo e salvar o `wgerId`, remover vínculo |
| `history_details_screen_test.dart` | 15 | Lista com data formatada, lista vazia, excluir com confirmação / cancelar, erro e "Tentar novamente", editar exercício (validação, cancelar, falha), ver no catálogo, trocar pelo catálogo, compartilhar com plano B (copiar texto) |
| `catalog_screens_test.dart` | 5 | Termo curto não consulta (debounce), resultados, busca vazia, erro de rede e nova tentativa, tela de detalhes, exercício inexistente |
| `profile_progress_screen_test.dart` | 7 | Salvar nome, alterar meta, ligar lembretes / mudar intervalo / testar / desligar, permissão negada, erro ao agendar, aparelho sem notificações, gráfico de progresso |
| `app_navigation_test.dart` | 1 | App completo: navega pelas 5 abas e reage ao app voltar para a tela |

**Dublês de teste (`test/helpers/`):**

- `servidor_falso.dart`: backend em memória que responde como a API real (GET / POST / PUT / DELETE), com opções para simular "offline" e erros HTTP.
- `agendador_falso.dart`: substitui as notificações do Android e registra o que seria agendado.
- `wger_fixtures.dart`: respostas no formato real da API do wger.
- `app_de_teste.dart`: monta qualquer tela com os três Providers.

### Backend: 17 testes (`node:test`, nativo do Node)

| Arquivo | Testes | O que verifica |
|---|---|---|
| `api.test.js` | 9 | Fluxo completo de CRUD, validações (treino vazio, valores inválidos, `wgerId`), JSON malformado, 404 |
| `db.test.js` | 1 | Migração do banco da Etapa 5 (coluna `wger_id`) |
| `seguranca.test.js` | 7 | **Etapa 8:** 401 sem token, com token errado e em formato errado; acesso com token correto; `/health` público; cabeçalhos de segurança; CORS restrito; comparação em tempo constante |

## 5. Arquivos e módulos testados

Cobertura de linhas do app, medida em **todos** os arquivos de `lib/`. O script `tool/coverage_check.dart` falha se algum arquivo ficar fora da conta, então a porcentagem não é inflada por arquivos esquecidos.

| Módulo | Arquivos | Cobertura |
|---|---|---|
| `config/` | `api_config`, `secure_url`, `wger_config` | 100 % |
| `models/` | `catalog_exercise`, `exercise`, `request_state`, `workout` | 72 – 100 % |
| `providers/` | `hydration_provider`, `settings_provider`, `workout_provider` | 93 – 100 % |
| `screens/` | as 8 telas | 95 – 100 % |
| `services/` | `api_service`, `feedback_service`, `share_service`, `wger_service` | 77 – 100 % |
| `services/` | `reminder_service` (plugin nativo de notificações) | 46 % ¹ |
| `utils/`, `widgets/`, `theme/` | todos | 100 % |
| `main.dart` | app e navegação | 67 % ² |

¹ A parte que chama o Android de verdade (`flutter_local_notifications`) só roda num aparelho. Nos testes, ela é substituída pelo `AgendadorFalso`, que usa a mesma interface `AgendadorLembretes`. O caminho "aparelho sem suporte" é testado.
² A função `main()` inicializa os plugins nativos e não roda em teste. `TreinoLogApp` e a navegação são testados.

Backend: `app.js` 92,9 %, `auth.js` 100 %, `db.js` 100 %, `repository.js` 96,0 %, `validation.js` 95,5 %. O `server.js` (só sobe o servidor) não é carregado pelos testes.

## 6. Resultado da execução dos testes

**App** (`flutter test --coverage` e depois `dart run tool/coverage_check.dart`):

```
00:27 +100: All tests passed!

100.0%      13/13  lib/config/secure_url.dart
 98.2%      56/57  lib/services/api_service.dart
100.0%      70/70  lib/providers/workout_provider.dart
 97.6%    164/168  lib/screens/workout_details_screen.dart
...
TOTAL: 94.9% (1476 de 1556 linhas) — mínimo: 70.0%
```

**Backend** (`npm run test:coverage`):

```
✔ GET /health responde ok
✔ fluxo completo: criar → listar → editar → excluir
...
✔ sem token: /workouts responde 401
✔ token errado ou em formato errado: 401
✔ token correto: acesso liberado
✔ /health continua público (monitoramento)
✔ envia cabeçalhos de segurança e esconde o X-Powered-By
✔ CORS libera só a origem configurada
✔ tokensIguais compara corretamente, inclusive tamanhos diferentes
ℹ tests 17
ℹ pass 17
ℹ fail 0
ℹ file           | line % | branch % | funcs %
ℹ  app.js        |  92.92 |    80.95 |   91.67
ℹ  auth.js       | 100.00 |   100.00 |  100.00
ℹ  db.js         | 100.00 |   100.00 |  100.00
ℹ  repository.js |  96.00 |    93.33 |  100.00
ℹ  validation.js |  95.51 |    75.00 |  100.00
ℹ all files      |  95.80 |    84.62 |   96.77
```

O script `test:coverage` usa `--test-coverage-lines=70`: o próprio Node falha o comando se a cobertura cair abaixo de 70 %.

## 7. Análise estática e lint

**App: `flutter analyze`** (`analysis_options.yaml`)

- Base: `package:flutter_lints/flutter.yaml`, as regras recomendadas pelo Flutter.
- `strict-casts` e `strict-raw-types`: proíbem usar dados `dynamic` (como JSON) sem conversão explícita.
- 21 regras extras, entre elas:
  - para pegar bugs: `unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `avoid_dynamic_calls`, `throw_in_finally`, `unnecessary_statements`;
  - para estilo: `prefer_final_locals`, `prefer_single_quotes`, `directives_ordering`, `sort_child_properties_last`.
- `unawaited_futures`, `cancel_subscriptions` e `close_sinks` foram promovidas a **erro**.
- A análise cobre `lib/`, `test/` e `tool/`.
- Resultado: `No issues found!`

**Backend: ESLint 9** (`backend/eslint.config.js`)

- Base: `@eslint/js` recomendado, com as variáveis globais do Node.
- Regras extras: `eqeqeq`, `no-var`, `prefer-const`, `curly`, e as de segurança `no-eval`, `no-implied-eval` e `no-new-func`.
- Resultado: nenhum apontamento.

Ao ligar as regras novas apareceram 8 apontamentos no app. Eles foram corrigidos com `dart fix --apply` (ordem dos imports e closures desnecessárias) e à mão (strings adjacentes numa lista do `ShareService`).

## 8. Melhorias de organização e separação de responsabilidades

1. **Nome do pacote por funcionalidade:** o pacote Dart se chamava `aprenda_brincando`, uma sobra do template inicial que não tem relação com o app. Passou a se chamar `treinolog` (`pubspec.yaml` e imports dos testes).
2. **Testes organizados por tipo e funcionalidade:** antes eram três arquivos soltos (`widget_test.dart` só tinha testes unitários). Agora estão em `test/unit/`, `test/widget/` e `test/helpers/`, com um arquivo por funcionalidade (`api_service_test`, `home_screen_test`...).
3. **Validação de URL num lugar só:** `lib/config/secure_url.dart` concentra a regra de comunicação segura, usada pelas configurações do backend e do wger.
4. **`ApiService` com cliente HTTP injetável:** antes o cliente era `final` e privado, e não dava para testar a camada de rede nem as telas sem um servidor rodando. Agora segue o mesmo padrão do `WgerService` (`static http.Client client`). Os cabeçalhos, inclusive o token, foram para um único método, `cabecalhos()`.
5. **Formatação de data sem duplicação:** o mesmo código "dd/MM/aaaa às HH:mm" existia no Histórico, nos Detalhes e no Compartilhamento. Agora existe só `formatarDataHora` em `lib/utils/formatters.dart`.
6. **Autenticação separada das rotas no backend:** `backend/src/auth.js` cuida só de token. `app.js` continua cuidando de rotas, `validation.js` de regras de negócio, `repository.js` de SQL e `server.js` de configuração e inicialização (HTTP / HTTPS).
7. **Configuração do backend injetável:** `createApp(db, { apiToken, corsOrigin })` recebe as opções como parâmetro, com o ambiente como valor padrão. Assim os testes rodam com token e sem token, sem mexer em variáveis globais.

## 9. Como executar os testes e as ferramentas de qualidade

Pré-requisitos: Flutter SDK (testado com 3.47) e Node.js 22.13 ou superior.

**App (na raiz do projeto):**

```bash
flutter pub get
flutter analyze                       # análise estática (esperado: No issues found!)
flutter test                          # 100 testes
flutter test --coverage               # gera coverage/lcov.info
dart run tool/coverage_check.dart     # cobertura por arquivo; falha se < 70 %
```

**Backend (pasta `backend/`):**

```bash
npm install
npm run lint                          # ESLint
npm test                              # 17 testes
npm run test:coverage                 # testes + cobertura; falha se < 70 %
```

**Rodando com token e HTTPS (opcional):**

```bash
# backend
cd backend
cp .env.example .env                  # preencha API_TOKEN (e TLS_* para HTTPS)
npm start

# app (outro terminal, na raiz)
cp env.example.json env.json          # preencha API_URL e o mesmo API_TOKEN
flutter run --dart-define-from-file=env.json
```

Sem `.env` e sem `env.json`, tudo funciona como nas etapas anteriores: backend local sem token e app em debug falando com `http://localhost:3000` / `http://10.0.2.2:3000`.
