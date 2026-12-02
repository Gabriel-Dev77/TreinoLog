## TreinoLog

Aplicativo mobile para registro e acompanhamento de treinos de musculação, com controle de hidratação diária, desenvolvido de forma progressiva ao longo da disciplina.

## Sobre o projeto

Este repositório contém o desenvolvimento progressivo da aplicação TreinoLog, elaborada como trabalho da disciplina de Desenvolvimento Mobile.

A proposta completa do projeto (problema, público-alvo, funcionalidades, telas, fluxo de navegação e tecnologias) está disponível em [`docs/proposta.md`](docs/proposta.md).

## Arquitetura

A partir da Etapa 5, o projeto é dividido em **frontend mobile** (Flutter) e **backend** (API REST), que se comunicam por HTTP com JSON. Detalhes em [`docs/etapa-05.md`](docs/etapa-05.md).

Na Etapa 6, o app passou a consultar também um **serviço externo**: o catálogo público de exercícios do [wger](https://wger.de). O usuário pode pesquisar exercícios, ver como executá-los e quais músculos trabalham, e vincular os exercícios dos seus treinos ao catálogo. Detalhes em [`docs/etapa-06.md`](docs/etapa-06.md).

Na Etapa 7, o app passou a usar **estado global com Provider**: treinos, configurações do usuário e hidratação são compartilhados entre as telas. Também passou a usar **recursos nativos do celular**: notificações com lembretes de beber água, que chegam mesmo com o app fechado, e o compartilhamento do resumo de um treino. Detalhes em [`docs/etapa-07.md`](docs/etapa-07.md).

Na Etapa 8, o projeto ganhou **segurança, testes e qualidade de código**:
- HTTPS obrigatório fora do ambiente local de desenvolvimento;
- token de acesso opcional da API, lido de variáveis de ambiente (nada sensível no código ou no Git);
- 100 testes no app (unitários e de widget) e 17 no backend, com cobertura de 94,9 % e 95,8 %;
- lint com `flutter analyze` e ESLint.

Detalhes em [`docs/etapa-08.md`](docs/etapa-08.md).

## Tecnologias utilizadas

- **Frontend mobile:** Flutter (Dart), pacote `http` para consumo da API
- **Estado global:** `provider` (ChangeNotifier)
- **Recursos nativos:** `flutter_local_notifications` (lembretes de hidratação) e `share_plus` (compartilhar treino)
- **Backend:** Node.js + Express (API REST)
- **Banco de dados:** SQLite (módulo nativo `node:sqlite`), no servidor
- **Cache local no app:** `shared_preferences` (permite consultar os treinos sem conexão)
- **Serviço externo:** API REST pública do wger (`https://wger.de/api/v2`), catálogo de exercícios, sem necessidade de chave
- **Testes:** `flutter_test` (unitários e de widget) e `node:test` (backend), com cobertura medida nos dois
- **Análise estática:** `flutter analyze` (`flutter_lints` + regras extras) e ESLint 9 no backend

## Estrutura do projeto

```
TreinoLog/
├── backend/                  # API REST (Node.js + Express + SQLite)
│   ├── src/
│   │   ├── server.js         # ponto de entrada (porta 3000, HTTP ou HTTPS)
│   │   ├── app.js            # rotas HTTP e cabeçalhos de segurança
│   │   ├── auth.js           # autenticação por token (Etapa 8)
│   │   ├── validation.js     # regras de validação
│   │   ├── repository.js     # acesso ao banco (SQL)
│   │   └── db.js             # conexão e criação das tabelas
│   ├── test/                 # testes da API, do banco e de segurança
│   ├── .env.example          # modelo das variáveis de ambiente (o .env não vai para o Git)
│   ├── eslint.config.js      # lint do backend
│   └── package.json
├── lib/                      # App Flutter
│   ├── main.dart
│   ├── config/               # endereços dos serviços e validação de HTTPS
│   ├── models/               # Workout, Exercise, CatalogExercise, RequestState
│   ├── providers/            # estado global: treinos, configurações, hidratação
│   ├── screens/              # telas
│   ├── services/             # ApiService, WgerService, notificações, compartilhamento, FeedbackService
│   ├── theme/
│   ├── utils/                # validadores, formatação de datas e cálculo dos lembretes
│   └── widgets/              # componentes reutilizáveis
├── test/
│   ├── unit/                 # testes unitários (serviços, providers, regras)
│   ├── widget/               # testes de widget de cada tela
│   └── helpers/              # servidor e agendador falsos, dados de exemplo
├── tool/coverage_check.dart  # confere a cobertura mínima de 70 %
├── docs/                     # documentação de cada etapa
├── analysis_options.yaml     # regras de lint do app
├── env.example.json          # modelo de configuração do app (o env.json não vai para o Git)
├── pubspec.yaml
└── README.md
```

## Como executar

Pré-requisitos: Flutter SDK e Node.js 22.13 ou superior.

**1. Backend** (deixe rodando em um terminal):
```bash
cd backend
npm install
npm start
```

**2. App** (em outro terminal):
```bash
flutter pub get
flutter run
```

O app se conecta a `http://localhost:3000` (Web/desktop) ou `http://10.0.2.2:3000` (emulador Android). Para celular físico, use `flutter run --dart-define=API_URL=http://IP-DO-SEU-PC:3000`.

O catálogo de exercícios (wger) só precisa de acesso à internet: não há chave nem login para configurar.

Os lembretes de hidratação usam as notificações do Android: rode o app num celular ou emulador Android e ligue-os na aba **Perfil**. No navegador, o recurso aparece como indisponível e o restante do app funciona normalmente.

**Configuração com token / produção (opcional):** copie `backend/.env.example` para `backend/.env` e `env.example.json` para `env.json`, preencha os valores e rode o app com `flutter run --dart-define-from-file=env.json`. Em build de release, o app só aceita endereços `https://`. Detalhes em [`docs/etapa-08.md`](docs/etapa-08.md).

## Testes e qualidade de código

**App** (na raiz):
```bash
flutter analyze                       # análise estática
flutter test --coverage               # 100 testes (unitários e de widget)
dart run tool/coverage_check.dart     # cobertura por arquivo; falha se < 70 %
```

**Backend** (dentro de `backend/`):
```bash
npm run lint                          # ESLint
npm run test:coverage                 # 17 testes + cobertura; falha se < 70 %
```

## Autor

- Gabriel Pereira Oliveira
- Disciplina: Tecnologia de Construção de Software 2

## Status do desenvolvimento

- Etapa 1: Proposta e planejamento (ver [`docs/proposta.md`](docs/proposta.md))
- Etapa 2: Protótipo de interface (ver [`docs/etapa-02.md`](docs/etapa-02.md))
- Etapa 3: Navegação, UX e acessibilidade (ver [`docs/etapa-03.md`](docs/etapa-03.md))
- Etapa 4: Persistência local de dados (ver [`docs/etapa-04.md`](docs/etapa-04.md))
- Etapa 5: Primeira versão funcional com backend (ver [`docs/etapa-05.md`](docs/etapa-05.md))
- Etapa 6: Integração com serviço externo, catálogo de exercícios wger (ver [`docs/etapa-06.md`](docs/etapa-06.md))
- Etapa 7: Estado global (Provider) e recursos nativos: notificações e compartilhamento (ver [`docs/etapa-07.md`](docs/etapa-07.md))
- Etapa 8: Segurança, testes e qualidade de código (ver [`docs/etapa-08.md`](docs/etapa-08.md))
