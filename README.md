# EstudEnem

Plataforma de apoio ao planejamento de estudos para o ENEM baseada em Learning Analytics
(TCC — Bacharelado em Ciência da Computação, IFSP Campus Salto).

Chegando agora? Comece por [docs/CONTEXTO.md](docs/CONTEXTO.md): o contexto do projeto, as limitações conhecidas e
um resumo da monografia.

## Stack

- **Backend**: C# / ASP.NET Core 8 (API REST) + Entity Framework Core 8 (migrations) + **PostgreSQL 16**, autenticação por **JWT**
- **Frontend**: Angular 17 (standalone components) + Chart.js
- **Infra**: Docker + Docker Compose (nginx servindo o SPA e encaminhando `/api` e `/midia` ao backend) no
  desenvolvimento; na nuvem, uma imagem única (API + SPA) no Azure Container Apps com PostgreSQL no Neon

## Funcionalidades

| Requisito | Implementação |
|---|---|
| RF01 | Cadastro e login por e-mail/senha com token JWT e **login com a conta Google** (veja [Login com Google](#login-com-google)). A integração com a Microsoft ainda não foi feita, e o botão dela não é exibido |
| RF02 | Simulado **geral** no formato do ENEM (até a prova completa de 180 questões, na ordem do caderno) ou **focado** em uma área ou conteúdo; escolha da língua estrangeira |
| RF03 / RF09 | Banco com as **provas completas do ENEM de 2017 a 2023** (1.270 questões; inglês só em 2022 e 2023), organizado pela **BNCC** (área → componente curricular → objeto de conhecimento, 79 objetos), habilidade da matriz do ENEM e ano, com gabarito oficial e dificuldade TRI |
| RF04 | Correção automática com desempenho por área e por conteúdo (tabela `resultado`) |
| RF05 | Dashboard: taxa de acerto por área, evolução temporal geral e por área, comparação com o simulado anterior |
| RF06 | Plano de estudos priorizado pelo **domínio estimado** de cada conteúdo (Bayesian Knowledge Tracing), com o índice de dificuldade exibido ao lado, tempo de estudo e número de questões sugeridos, a **aula da própria plataforma**, **videoaulas, exercícios e materiais recomendados** para cada conteúdo, as **habilidades fundamentais a reforçar**, **cronograma semanal** e botão para treinar (veja [Recomendação de materiais](#recomendação-de-materiais)) |
| Diagnóstico | **Habilidades fundamentais** (leitura de texto, gráficos, tabelas, mapas e imagens; cálculo, proporção, unidades, álgebra, geometria; argumentação e método científico): cada questão é associada às habilidades que exige (matriz Q) e o desempenho é comparado ao esperado pela TRI para a proficiência do estudante (veja [docs/DIAGNOSTICO.md](docs/DIAGNOSTICO.md)) |
| Materiais | **91 aulas próprias** (uma por objeto de conhecimento e uma por habilidade fundamental), públicas em `/materiais`, com exemplo resolvido, erros comuns, resumo e exercícios |
| Como funciona | Página pública `/como-funciona` explicando Learning Analytics, TRI, BNCC, o diagnóstico de habilidades, o domínio estimado e o processo de criação da plataforma |
| RF08 | Histórico completo; cada simulado abre o resultado detalhado |
| RF10 | Cronômetro com tempo limite (3 min por questão), alerta no fim e envio automático |
| RNF03 | Endpoints protegidos por JWT; cada estudante só acessa os próprios dados |
| LGPD | Política de Privacidade, Termos de Uso, Política de Cookies e página Sobre (`/legal/...`); aceite com faixa etária e autorização do responsável para 13–17 anos; aviso de cookies; tela **Conta e privacidade** (`/conta`) com cópia dos dados em JSON e exclusão da conta (veja [docs/CONFORMIDADE.md](docs/CONFORMIDADE.md)) |
| Acessibilidade | Atalho "Pular para o conteúdo", foco visível, contraste AA, diálogos com teclado, gráficos com descrição textual |

**Métricas de desempenho** (Seção 3.1.2 do relatório):

1. taxa de acerto por área;
2. taxa de acerto por conteúdo;
3. evolução temporal;
4. índice de dificuldade por conteúdo;
5. tempo médio por questão.

Além delas, há a **nota estimada pela TRI**. Ela é calculada como no ENEM (modelo logístico de 3 parâmetros, EAP,
parâmetros oficiais dos itens) e foi validada contra notas oficiais dos microdados do INEP.

A origem dos dados, a metodologia de classificação e a validação da TRI estão em
[backend/tools/enem-import/README.md](backend/tools/enem-import/README.md).

## Recomendação de materiais

Cada conteúdo do plano de estudos começa pela **aula do EstudEnem**: um texto próprio, versionado no repositório
(`backend/src/Estudenem.Infrastructure/Materials/Conteudo/<CÓDIGO>.md`, embutido no assembly), com objetivos, ideia
central, conceitos, exemplo resolvido, como o tema cai no ENEM, erros comuns, quadro-resumo e exercícios com
respostas. Há uma aula por objeto de conhecimento da BNCC e uma por habilidade fundamental; o cabeçalho de cada
arquivo liga a aula ao código do conteúdo ou da habilidade.

```
GET /api/materials          # índice público: habilidades fundamentais e depois os conteúdos por área
GET /api/materials/MAT-PRO  # aula completa, em Markdown
```

Além da aula, cada conteúdo vem com videoaulas, exercícios e materiais de apoio externos. As fontes ficam na tabela
`recurso`, curadas por disciplina, e o que é guardado é a **fonte**, não um vídeo específico: a coluna `url_modelo`
tem um marcador `{consulta}` que a API troca pelo nome do conteúdo em que o estudante mais erra. Assim a
recomendação cobre os 79 objetos de conhecimento do banco, acompanha o catálogo de questões quando ele cresce e não depende de
links que saem do ar.

Cada conteúdo recebe até quatro vídeos (os canais da disciplina e, por último, a busca geral do YouTube), três
bancos de exercícios e dois materiais de apoio, sempre da fonte mais específica para a mais genérica: primeiro as do
próprio conteúdo, depois as da disciplina e por fim as gerais. Para incluir uma fonte nova basta um `INSERT` em
`recurso` — nenhum código muda.

```
GET /api/studyplan    # plano completo: conteúdos, domínio estimado, habilidades a reforçar, recomendações e cronograma
GET /api/diagnosis    # diagnóstico das habilidades fundamentais: prioridades, grupos, evolução e unidades da BNCC
```

O cronograma distribui os conteúdos mais críticos em seis dias de estudo, mandando cada um para o dia mais vago que
ainda não tem a sua área — a semana não concentra a mesma matéria num dia só — até que todos cheguem a cerca de duas
horas. As habilidades fundamentais em dificuldade entram como tarefas de prática (aula da habilidade + simulado
focado nas questões que a exigem). O domingo fecha com um simulado e a revisão dos erros.

## Clonando o projeto

> ⚠️ O backend e o frontend são **submódulos** Git. Clone com `--recurse-submodules`:

```bash
git clone --recurse-submodules https://github.com/joao-paulo-yudi/StudyENEM.git
```

Se você já clonou sem os submódulos:

```bash
git submodule update --init --recursive
```

Repositórios dos submódulos:

- Backend: https://github.com/joao-paulo-yudi/StudyENEM-backend
- Frontend: https://github.com/joao-paulo-yudi/StudyENEM-frontend

## Subir com Docker (recomendado)

```bash
docker compose up --build
```

- Frontend: http://localhost:4200
- API: http://localhost:8080/api
- Swagger: só no desenvolvimento local (`dotnet run`, veja abaixo); no Docker a API roda em `Production`
- Conta de demonstração: `joao@studyenem.com` / `1234`. O histórico dela é gerado pelo próprio modelo da TRI, só para demonstrar os dashboards.

Na primeira subida, o backend aplica as migrations: cria as tabelas e carrega o banco de questões (veja [Banco de dados](#banco-de-dados)).

> ⚠️ **Banco criado por versão anterior:** o banco agora é criado por migrations, com as tabelas do DER (`usuario`,
> `simulado`, `resposta`, `questao`, `alternativa`, `resultado`, `area`, `disciplina`, `conteudo`), além de `habilidade`
> e `escala_tri`. Se o volume do PostgreSQL foi criado por uma versão anterior, sem migrations, o backend encerra com uma
> mensagem pedindo para recriá-lo:
>
> ```bash
> docker compose down -v && docker compose up --build
> ```

> ⚠️ **Projeto dentro do OneDrive:** o BuildKit não consegue ler os arquivos do contexto de build quando eles estão em
> uma pasta sincronizada do OneDrive. Mesmo baixados, eles continuam sendo *pontos de nova análise*, e o build falha com
> `invalid file request <arquivo>`. Para contornar, crie um arquivo `.env` na raiz com:
>
> ```
> DOCKER_BUILDKIT=0
> ```
>
> O compose passa a usar o builder clássico, que lê esses arquivos sem problema. Como esse builder é legado, a solução
> definitiva é manter o repositório fora do OneDrive ou desligar os Arquivos Sob Demanda.

Fora do ambiente de desenvolvimento, defina a chave dos tokens em um arquivo `.env` na raiz: `JWT_KEY=<ao menos 32 caracteres>`.

## Login com Google

O login com a conta Google é opcional: o navegador obtém um *ID token* pelo Google Identity Services e o backend o
valida em `POST /api/auth/google`. Sem configuração, a tela não mostra o botão e o acesso continua por e-mail e senha.

Para habilitar, defina `GOOGLE_CLIENT_ID` no `.env` (Docker) ou nos user-secrets (`dotnet run`). O passo a passo do
Google Cloud Console, as origens a cadastrar e o comportamento de vínculo de contas estão em
[docs/LOGIN_GOOGLE.md](docs/LOGIN_GOOGLE.md).

## Avaliação remota

Para publicar a plataforma desta máquina durante a avaliação heurística, há um ambiente separado: um override do
Compose com nginx como entrada única (acesso aberto, com portão de convite opcional), Tailscale Funnel (URL https gratuita, sem domínio) e as
contas demo01..demoNN, todas com o mesmo histórico.
Ele é operado por `scripts/avaliacao.sh`. O passo a passo está em [docs/AVALIACAO_REMOTA.md](docs/AVALIACAO_REMOTA.md).

## Publicação na nuvem

O `Dockerfile` da raiz gera uma **imagem única**: a API serve também o build do Angular, sem nginx e sem CORS. Ela
roda no **Azure Container Apps** (São Paulo, de 0 a N réplicas conforme o acesso, HTTPS e domínio próprio grátis),
com o banco no **Neon** (PostgreSQL gerenciado, plano grátis). A cada merge em `main`, o GitHub Actions
(`.github/workflows/deploy.yml`) testa, publica a imagem no GitHub Container Registry e atualiza o app.

Os anúncios do **Google AdSense** pagam a hospedagem. Eles ficam desligados até `Ads__PublisherId` ser
configurado, só carregam com o consentimento do usuário e são sempre não personalizados. Para o AdSense e os
buscadores há páginas públicas, sem login: a inicial (`/`), as questões de cada edição do ENEM (`/enem/2023`, `/enem/2022`…), uma
página por questão, os materiais de estudo (`/materiais` e uma página por aula) e `/como-funciona`. O servidor entrega o texto delas já no HTML e publica `robots.txt` e `sitemap.xml`.

Passo a passo (domínio, banco, Azure, publicação automática, AdSense e como escalar): [docs/DEPLOY.md](docs/DEPLOY.md).

## Banco de dados

O esquema e o banco de questões são criados por **migrations do EF Core** (`backend/src/Estudenem.Infrastructure/Persistence/Migrations/`),
aplicadas automaticamente quando a API sobe:

| Migration | Conteúdo |
|---|---|
| `CriacaoInicial` | Tabelas do DER, além de `habilidade` e `escala_tri` |
| `CargaEnem2022` | Executa `Sql/enem_2022.sql`: 4 áreas, 120 habilidades, 15 disciplinas, 58 conteúdos, escalas da TRI, 185 questões e 925 alternativas |
| `LoginComGoogle` | Colunas do login social em `usuario` |
| `RecursosDeEstudo` | Tabela `recurso` e a curadoria de fontes de estudo (`Sql/recursos_estudo.sql`) |
| `ConsentimentoLgpd` | Colunas do aceite em `usuario`: versão e data dos termos, faixa etária e autorização do responsável |
| `CargaEnem2017` … `CargaEnem2023` | Uma carga por edição (2017 a 2021 e 2023), cada uma com o seu `Sql/enem_<ano>.sql` |
| `TaxonomiaBncc` | Executa `Sql/bncc_taxonomia.sql`: troca os conteúdos pelos 13 componentes e 79 objetos de conhecimento da BNCC (com código, unidade temática, habilidades EM13 e resumo), reclassifica as questões, cria `componente` (12 habilidades fundamentais e 5 eixos cognitivos) e a matriz Q `questao_componente` |

As questões ficam no banco, carregadas por esses scripts. As **imagens são arquivos** em
`backend/src/Estudenem.Api/wwwroot/midia/`, servidos pelo backend em `/midia`, que é o caminho usado no Markdown das
questões. Tanto o script quanto as imagens são gerados pelo importador a partir de dados públicos, principalmente do
INEP (veja [backend/tools/enem-import/README.md](backend/tools/enem-import/README.md)).
O código C# só cria a conta de demonstração e o histórico dela (`DemoSeeder`), que não fazem parte do banco de questões.

Comandos úteis, a partir de `backend/`:

```bash
dotnet tool restore                                   # instala o dotnet-ef na versão fixada no repositório
EF="--project src/Estudenem.Infrastructure --startup-project src/Estudenem.Api"
dotnet ef database update $EF                                                  # aplica as migrations sem subir a API
dotnet ef migrations add <Nome> $EF --output-dir Persistence/Migrations        # após alterar o modelo
dotnet ef migrations has-pending-model-changes $EF                             # confere se o modelo bate com as migrations
```

## Desenvolvimento local

### Backend

```bash
cd backend/src/Estudenem.Api
dotnet run            # requer PostgreSQL em localhost:5432 (usuário/senha/banco: studyenem); aplica as migrations na subida
```

O `Properties/launchSettings.json` sobe a API em `http://localhost:8080` no ambiente `Development`, o único em que
ficam ligados o Swagger (http://localhost:8080/swagger — use **Authorize** com o token de `POST /api/auth/login`) e o
CORS para o `ng serve` em `http://localhost:4200`.

### Testes

```bash
dotnet test Estudenem.sln   # na raiz; inclui a validação da TRI contra 264 notas oficiais do ENEM (2017 a 2023)
```

### Frontend

```bash
cd frontend
npm install
npm start
```

> Em desenvolvimento, o frontend acessa `http://localhost:8080/api` e as imagens em `http://localhost:8080/midia`.

### Regenerar o banco de questões

```bash
cd backend
python tools/enem-import/importar_enem.py [ANO ...]   # reescreve os scripts de carga em src/Estudenem.Infrastructure/Persistence/Migrations/Sql/
```

> Uma migration já aplicada não roda de novo. Depois de regenerar o script, recrie o banco (`docker compose down -v`).

## Contribuindo

Branches, padrão de commits, pull requests e testes estão em [CONTRIBUTING.md](CONTRIBUTING.md).

## Arquitetura

O backend segue a **Clean Architecture**, com as dependências apontando sempre para dentro:

| Projeto | Responsabilidade | Depende de |
|---|---|---|
| `Estudenem.Domain` | Entidades e regras puras: TRI (`TriScorer`), indicadores (`PerformanceCalculator`), diagnóstico de habilidades (`FoundationalSkillDiagnosis`), domínio estimado (`KnowledgeTracing`), seleção de questões, prioridade e cronograma do plano (`StudyPlanner`), recomendação de materiais, regras de aceite (LGPD) | — |
| `Estudenem.Application` | Casos de uso (`AuthService`, `ExamService`, `DashboardService`, `StudyPlanService`, `DiagnosisService`, `MaterialService`, `AccountService`, ...), DTOs, portas (`IApplicationDbContext`, `IPasswordHasher`, `IAccessTokenIssuer`, `IGoogleIdentityVerifier`) e exceções tipadas | Domain |
| `Estudenem.Infrastructure` | EF Core + PostgreSQL (um `IEntityTypeConfiguration` por entidade, migrations), catálogo das aulas em Markdown, PBKDF2, emissão de JWT, validação do Google, carga de demonstração | Application |
| `Estudenem.Api` | Controllers finos, composição (DI), autenticação, *rate limiting* no login/cadastro, erros no formato **ProblemDetails** (RFC 9457), health check | Infrastructure |

Pacotes e versões ficam centralizados em `Directory.Packages.props`; analisadores e regras de compilação em
`Directory.Build.props` (avisos de nulidade são tratados como erro). Erros da API seguem o ProblemDetails: `detail`
traz a mensagem para o usuário e `code`, quando existe, identifica casos tratados pela tela (ex.: `consent_required`).

O frontend separa **core** (modelos dos contratos, um serviço de API por recurso, sessão, interceptor, utilitários) de
**shared** (componentes de interface: logo, ícones, cabeçalho, rodapé, gráfico) e **features** (uma pasta por tela,
carregada sob demanda). O visual usa um sistema único de tokens em `src/styles.css`.

## Estrutura

```
StudyENEM/
├── Estudenem.sln
├── backend/
│   ├── src/
│   │   ├── Estudenem.Domain/          # Entities/, Analytics/, Exams/, StudyPlans/, Legal/, Common/
│   │   ├── Estudenem.Application/     # Auth/, Account/, Questions/, Exams/, Dashboard/, StudyPlans/, Diagnosis/, Materials/, Common/
│   │   ├── Estudenem.Infrastructure/  # Persistence/ (AppDbContext, Configurations/, Migrations/ + Sql/, Seed/), Materials/Conteudo/ (aulas), Security/
│   │   └── Estudenem.Api/             # Controllers/, Http/ (pipeline, ProblemDetails, rate limit), wwwroot/midia/
│   ├── tests/Estudenem.Tests/         # xUnit: validação da TRI, diagnóstico, knowledge tracing, materiais, plano de estudos, LGPD
│   └── tools/enem-import/             # importador dos dados do ENEM e classificador BNCC/matriz Q (Python) que geram o SQL da carga
├── Dockerfile                         # imagem única de produção (API + Angular), veja docs/DEPLOY.md
├── deploy/azure/provisionar.sh        # cria a infraestrutura no Azure Container Apps (Cloud Shell)
├── .github/workflows/deploy.yml       # testes, imagem no GHCR e publicação a cada merge em main
├── frontend/
│   └── src/app/
│       ├── core/      # models/, api/, auth/ (sessão JWT, guard, interceptor, Google), http/, charts/, utils/, legal/
│       ├── shared/    # ui/ (logo, ícones), layout/ (cabeçalho, rodapé), chart, Markdown, aviso de cookies, aceite, anúncios
│       └── features/  # inicio, enem, materiais e como-funciona (públicas), login, home, simulado, resultado, desempenho, plano, questoes, conta, legal
└── docker-compose.yml
```
