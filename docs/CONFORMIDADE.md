# Conformidade: privacidade (LGPD), acessibilidade e transparência

Este documento registra como o EstudEnem atende a cada item da revisão de conformidade e o que ainda depende da
equipe. Os recursos ficam em áreas discretas do app: links pequenos no rodapé da barra lateral e da tela de login, o
ícone de engrenagem no cartão do usuário (tela **Conta e privacidade**) e um aviso de cookies compacto no canto da tela.

> **Antes de publicar:** preencha `contactEmail` em `frontend/src/app/core/legal.ts` com um e-mail da equipe ou da
> instituição. Enquanto ele estiver vazio, as telas mostram como contato o canal de *issues* do repositório no GitHub,
> que é **público** (por isso o texto pede para não escrever dados pessoais ali) e só serve se o repositório for público.

## Onde está cada coisa

| Recurso | Frontend | Backend |
|---|---|---|
| Documentos legais | `features/legal/` (rotas públicas `/legal/privacidade`, `/legal/termos`, `/legal/cookies`, `/legal/sobre`) | — |
| Identificação e versão | `core/legal.ts` (`LEGAL`) | `Services/LegalTerms.cs` (`CurrentVersion`) |
| Aceite no cadastro | `shared/consent/consent-fields.component.ts`, `features/login/` | `AuthService.RegisterAsync` / `GoogleLoginAsync` |
| Aviso e preferências de cookies | `shared/cookie-banner/`, `CookieConsentService` em `core/legal.ts` | — |
| Conta e privacidade | `features/conta/` (rota `/conta`) | `AccountController`, `AccountService` |

Endpoints novos (todos exigem JWT):

| Método | Rota | Uso |
|---|---|---|
| `GET` | `/api/account` | Dados do cadastro, situação do aceite e número de simulados |
| `POST` | `/api/account/consent` | Aceite da versão vigente dos termos (contas antigas ou termos atualizados) |
| `GET` | `/api/account/export` | Cópia dos dados em JSON (cadastro, simulados, respostas, resultados), sem o hash da senha |
| `DELETE` | `/api/account` | Exclusão definitiva: corpo `{ "confirmation": "EXCLUIR", "password": "..." }`; contas demo não podem ser excluídas |

`POST /api/auth/register` passou a exigir `consent`. No `POST /api/auth/google`, a primeira entrada de uma conta Google
nova sem `consent` recebe `409 { code: "consent_required" }` e a tela pede o aceite antes de criar o cadastro.

**Versão dos termos.** `LEGAL.version` (frontend) e `LegalTerms.CurrentVersion` (backend) precisam ser iguais. Ao
mudar os documentos de forma relevante, suba as duas: quem aceitou a versão anterior vê uma faixa discreta no topo
("Atualizamos os Termos...") e confirma o novo aceite em `/conta`. O uso do app não é bloqueado.

## Os 15 itens

| # | Item | Situação | O que foi feito |
|---|---|---|---|
| 1 | Política de Privacidade | Feito | `/legal/privacidade`: controlador, dados coletados e não coletados, finalidades com base legal (art. 7º), compartilhamento, transferência internacional (Google), retenção, segurança, crianças e adolescentes, direitos do titular (art. 18) e como exercê-los, contato |
| 2 | Termos de Uso | Feito | `/legal/termos`: natureza acadêmica e gratuita, não afiliação ao INEP/MEC, limites da TRI e das sugestões, idade mínima, uso aceitável, lei aplicável |
| 3 | Política de Cookies | Feito | `/legal/cookies`: tabela de cada item guardado no navegador (nome, tipo, finalidade, duração) e do único recurso de terceiros (Login com Google) |
| 4 | Consentimentos nos formulários | Feito | Cadastro e primeiro login com Google exigem faixa etária e o aceite, numa caixa **desmarcada** com links para os documentos. O backend valida de novo (`LegalTerms.Validate`) e grava versão e data do aceite |
| 5 | Sem dados desnecessários | Feito | Nenhum campo além de nome, e-mail e senha; a idade é uma **faixa** (não há data de nascimento); o campo "Nome completo" virou "Nome"; do Google só nome, e-mail e o identificador da conta; a exportação não inclui o hash da senha |
| 6 | Auditoria de SDKs de terceiros | Feito | **Google Fonts removido**: a fonte Inter vem do pacote `@fontsource-variable/inter` e é servida pelo próprio app. O **Google Identity Services** só é carregado depois de o usuário permitir (botão "Continuar com Google" ou preferências de cookies). Chart.js vai no bundle. Não há analytics, pixels nem anúncios. Links externos usam `rel="noopener noreferrer"`. Verificado com um navegador automatizado: cadastro, login e navegação sem nenhuma requisição a outro domínio (ambiente sem o Login com Google configurado) |
| 7 | Remover dark patterns | Feito | Aviso de cookies com "Só os necessários" e "Permitir todos" no **mesmo estilo**, sem bloquear a tela; nada pré-marcado; exclusão da conta acessível pela própria conta, sem contato obrigatório nem etapas artificiais (só digitar EXCLUIR e a senha); textos de alerta sem constranger o usuário |
| 8 | Aviso de consentimento de cookies | Feito | Cartão compacto no canto inferior, escondido durante a prova; reabre pelo link "Cookies" da barra lateral, pela tela Conta e pela Política de Cookies. A escolha fica em `studyenem:consent` |
| 9 | Remover afirmações sem base | Feito | "Horas estudadas" → "Tempo em simulados" (o número é o tempo nos simulados); "Recomendação inteligente" → "Sugestão a partir dos seus simulados"; "Um simulado focado pode melhorar sua média geral" saiu (a melhora não foi demonstrada na avaliação); na tela de login, "Estude com inteligência" e "recomendações personalizadas" foram trocados por descrições do que o sistema faz. Os Termos dizem que a nota TRI é uma aproximação e que não há garantia de melhora |
| 10 | Texto alternativo | Parcial | Imagens sem descrição passam a ter um `alt` que avisa isso ("Imagem do enunciado (ainda sem descrição em texto)") em vez de ficarem mudas; ícones decorativos com `aria-hidden`; gráficos com `role="img"` e um resumo dos dados em texto. **Pendente:** escrever a descrição das **571 imagens** com `![]` vazio nos `Sql/enem_<ano>.sql` (99 em 2022; pelo importador, para não perder na próxima regeneração) |
| 11 | Contraste de cores | Feito | Todos os textos com pelo menos 4,5:1 (WCAG AA): `--muted` #7B8597 → #636C7E; laranja de texto e de botão com texto branco #C2410C (`--orange-ink`, o laranja #F26B3A continua nas barras e bordas); âmbar #B8841C → #8A6214; verde #059669 → #047857; vermelho #C73A1E → #B42318; rótulos coloridos das áreas com a variante escura `ink` |
| 12 | Navegação por teclado | Feito | Atalho "Pular para o conteúdo"; `:focus-visible` em todo o app; histórico do Desempenho abre por um botão na data (antes só por clique na linha); diálogos do simulado com `role="dialog"`, foco no botão seguro e Esc para fechar; navegação de questões com `aria-current` |
| 13 | Identificação do responsável | Feito | `/legal/sobre`: natureza do projeto, instituição, curso, autores, orientadora, código-fonte e contato; rodapé do painel de login diz "Projeto acadêmico gratuito · IFSP Campus Salto". Não há CNPJ nem endereço comercial porque não existe empresa; não foram inventados |
| 14 | Consentimento para dados de menores | Feito | Faixas "18 anos ou mais", "Entre 13 e 17 anos" (exige declarar a autorização do responsável, LGPD art. 14 § 1º) e "Menos de 13 anos" (bloqueia o cadastro sem enviar nada). A política explica o tratamento de dados de adolescentes |
| 15 | Pedido de exclusão de dados | Feito | `/conta` → "Excluir minha conta": apaga na hora o usuário, os simulados, as respostas e os resultados (cascata no banco). "Baixar meus dados" atende acesso e portabilidade |

## Páginas públicas e anúncios (Google AdSense)

**Páginas públicas.** A página inicial (`/`), a lista de questões (`/enem/2022`) e cada questão
(`/enem/2022/questao/42`) abrem sem login e só mostram dados públicos do INEP. Elas não coletam nada além dos dados
técnicos do servidor, que a Política de Privacidade agora cita também para visitantes sem conta. A API delas fica em
`GET /api/public/questions/...`, sem JWT.

**Anúncios.** Na publicação em nuvem ([DEPLOY.md](DEPLOY.md)) os anúncios são ligados por configuração
(`Ads__PublisherId`), e a receita é usada para manter o serviço. Desligados, que é o padrão, nada muda. Ligados:

- o aviso de cookies ganha a categoria **Anúncios**, desligada por padrão. Quem já tinha escolhido é perguntado de
  novo, e sem a permissão o script do AdSense não é carregado (`CookieConsentService.adsAllowed`, `AdSenseService`);
- os anúncios são **sempre não personalizados** (`requestNonPersonalizedAds = 1`), porque o público inclui
  adolescentes (art. 14). Nenhum dado de cadastro ou de estudo é enviado ao Google;
- os blocos ficam no fim das telas públicas e das telas Início, Resultado, Desempenho e Plano, com o rótulo
  "Publicidade", e nunca durante o simulado (`shared/ads/ad-slot.component.ts`);
- a Política de Privacidade (dados, finalidade com base no consentimento, compartilhamento com o Google e
  transferência internacional), a Política de Cookies, os Termos e a página Sobre passam a descrever os anúncios
  e o uso da receita (`@if (ads())` em `features/legal/`).

Por causa dessa mudança, a versão dos termos subiu para `2026-12-16`.

## Pendências da equipe

1. **E-mail de contato** em `LEGAL.contactEmail` (veja o aviso no início).
2. **Descrições das 571 imagens** sem texto alternativo (item 10).
3. **Retenção dos logs do servidor.** A política promete no máximo 6 meses. Hoje o nginx escreve na saída do contêiner;
   configure a rotação dos logs do Docker (`max-size`/`max-file`) ou ajuste o texto se o prazo for outro. Na nuvem o
   ambiente é criado sem Log Analytics (`--logs-destination none`): só há o log ao vivo, sem retenção.
4. **Prazo de resposta.** A política promete resposta em até 15 dias (o prazo do art. 19, II da LGPD); combine quem
   responde.
5. **Revisão jurídica.** Os textos foram escritos para um protótipo acadêmico e não substituem a revisão de um
   profissional, nem a do setor responsável do IFSP, se a plataforma for aberta ao público.
6. **Correção de dados.** Ainda não dá para editar nome ou e-mail pela tela; a política encaminha a correção ao contato.

## Limitação conhecida (não alterada)

O índice de dificuldade por conteúdo não considera o tamanho da amostra. Isso é discutido na monografia e não foi
mexido aqui; os Termos só avisam que, com poucos simulados, os índices e as sugestões têm pouca precisão.
