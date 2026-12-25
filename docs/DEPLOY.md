# Publicação na nuvem

Como colocar o EstudEnem no ar com domínio próprio, HTTPS, escala automática e anúncios do Google, gastando
perto de zero enquanto o tráfego é pequeno.

## Arquitetura

```
                 www.estudenem.com.br (Registro.br)
                              │ HTTPS (certificado grátis da Azure)
                              ▼
   ┌───────────────── Azure Container Apps · Brasil (São Paulo) ─────────────────┐
   │  réplica 1   réplica 2   …   réplica N      (0 a N, pelo número de acessos) │
   │  cada uma é a imagem única: API ASP.NET Core + Angular + imagens das questões│
   └──────────────────────────────────┬───────────────────────────────────────────┘
                                      ▼
                        Neon · PostgreSQL gerenciado

   push em main ─► GitHub Actions: testes ─► imagem no GitHub Container Registry ─► nova versão no ar
```

**A mudança na arquitetura.** No Docker Compose são três containers (nginx com o Angular, API e banco). Na nuvem o
`Dockerfile` da raiz gera **uma imagem só**: a API serve também o build do Angular, faz o cache e a compressão que o
nginx fazia e responde `/ads.txt`. Como o estado fica todo no PostgreSQL (o login é por JWT, sem sessão no
servidor), a plataforma pode rodar quantas cópias dessa imagem quiser. Quando várias sobem juntas, um *advisory
lock* do PostgreSQL faz só uma aplicar as migrations. O Compose do desenvolvimento continua igual.

### Por que estes serviços

| Peça | Escolha | Motivo |
|---|---|---|
| Aplicação | **Azure Container Apps** | Roda o container no Brasil, com domínio próprio e certificado HTTPS grátis. Escala de 0 a N réplicas sozinho. A cota grátis mensal (180 mil vCPU-segundos e 2 milhões de requisições) cobre um site pequeno, e o **Azure for Students** dá US$ 100 por ano sem cartão de crédito |
| Banco | **Neon** (plano Free) | PostgreSQL gerenciado sem prazo de expiração: 1 GB por projeto e dorme sem uso. O banco de questões ocupa poucos MB |
| Imagens Docker | **GitHub Container Registry** | Grátis para pacotes públicos, sem precisar do registro pago da Azure |
| Domínio | **Registro.br** | Cerca de R$ 40 por ano para um `.com.br`. O AdSense exige um domínio próprio, e não aprova subdomínios de plataformas |

Alternativas consideradas: o **Google Cloud Run** é parecido, mas em São Paulo o domínio próprio exige um load
balancer pago (cerca de US$ 18/mês). O **Render** é mais simples, mas o banco grátis expira em 30 dias e os planos
pagos começam em cerca de US$ 13/mês. Uma **VPS** é barata, mas não escala sozinha e deixa atualizações e backups com
vocês. A imagem é um container comum: se um dia trocar de plataforma, ela roda em qualquer uma dessas sem mudanças.

### Custo esperado

| Item | Tráfego pequeno | Com tráfego |
|---|---|---|
| Domínio `.com.br` | ~R$ 40/ano | ~R$ 40/ano |
| Container Apps, `MIN_REPLICAS=0` | US$ 0 (dentro da cota grátis) | proporcional ao uso |
| Container Apps, `MIN_REPLICAS=1` (sem espera na 1ª visita) | da ordem de US$ 10–15/mês, coberto pelo crédito de estudante | idem + réplicas extras quando houver pico |
| Neon Free | US$ 0 | plano Launch quando passar de 1 GB ou da cota de computação |

Com `MIN_REPLICAS=0`, o site dorme sem acesso. A primeira visita depois disso espera de 5 a 15 segundos (o container
sobe e o Neon acorda). Comece assim e passe para 1 quando houver usuários de verdade. Os preços mudam: confira na
[calculadora da Azure](https://azure.microsoft.com/pricing/calculator/) e em [neon.com/pricing](https://neon.com/pricing).

## Passo a passo

### 1. Domínio

Registre o domínio em [registro.br](https://registro.br) (ex.: `estudenem.com.br`). Por enquanto não mexa no DNS; os
registros entram no passo 6. Opcional: delegar o DNS à Cloudflare (plano grátis), que tem um painel melhor.

### 2. Banco de dados (Neon)

1. Crie a conta em [neon.com](https://neon.com) e um projeto com **Postgres 16**, na região mais próxima do Brasil
   (AWS São Paulo, se aparecer na lista; senão US East).
2. Em **Connect**, copie os dados da conexão **direta**, com o *pooled connection* desligado (o host **sem**
   `-pooler`). O lock da inicialização precisa de uma sessão de verdade, que o pooler em modo transação não garante.
3. Monte a string no formato do Npgsql:

   ```
   Host=ep-xxxx.sa-east-1.aws.neon.tech;Database=neondb;Username=neondb_owner;Password=...;SSL Mode=Require;Maximum Pool Size=20
   ```

   `Maximum Pool Size=20` limita as conexões de cada réplica, para que 5 réplicas não passem do limite do plano.

Não é preciso criar tabelas: na primeira subida a API aplica as migrations e carrega as 185 questões.

### 3. Imagem (GitHub Actions)

1. Leve a branch com estas mudanças até `main` (PRs nos submódulos e no principal, como no CONTRIBUTING).
2. O workflow **deploy** (`.github/workflows/deploy.yml`) roda os testes e publica
   `ghcr.io/joao-paulo-yudi/estudenem`. Ele também pode ser disparado à mão em **Actions → deploy → Run workflow**.
   O job `deploy` fica pulado até o passo 5.
3. O pacote precisa ser **Public**, para a Azure baixar a imagem sem senha. Como o repositório é público, o pacote
   já nasce Public: só confira em github.com → seu perfil → **Packages → estudenem**. Se estiver Private, mude em
   **Package settings → Change visibility → Public**. A imagem não tem segredos: senhas e chaves só entram como
   variáveis no passo 4.

### 4. Azure Container Apps

1. Crie a assinatura da Azure:
   - **Estudante:** ative o [Azure for Students](https://azure.microsoft.com/free/students) com o e-mail do IFSP.
   - **Quem não é estudante:** crie a [conta gratuita da Azure](https://azure.microsoft.com/free). Ela pede um
     cartão de crédito para verificar a identidade e dá um crédito para gastar nos primeiros 30 dias. O crédito
     expira: antes disso, passe a assinatura para **pagamento por uso** (*Pay-As-You-Go*) no portal, em
     **Assinaturas → Atualizar**. Senão a assinatura é desativada e o site sai do ar. No pagamento por uso, com
     `MIN_REPLICAS=0`, o tráfego pequeno continua dentro da cota grátis mensal do Container Apps.

   > Entrar no portal com uma conta pessoal que ainda não tem assinatura dá um erro de locatário (*tenant*) com o
   > nome **"Microsoft Services"**. Não é problema da conta: o erro some quando a assinatura existe.
2. No [portal da Azure](https://portal.azure.com), abra o **Cloud Shell** (ícone `>_` no topo) em modo **Bash**.
3. Baixe e rode o script de provisionamento:

   ```bash
   curl -fsSLO https://raw.githubusercontent.com/joao-paulo-yudi/StudyENEM/main/deploy/azure/provisionar.sh
   export DATABASE_URL='Host=ep-...;Database=neondb;Username=...;Password=...;SSL Mode=Require;Maximum Pool Size=20'
   export JWT_KEY="$(openssl rand -hex 32)"      # guarde-a: trocar a chave desconecta todo mundo
   export GOOGLE_CLIENT_ID='...apps.googleusercontent.com'   # opcional
   bash provisionar.sh
   ```

O script cria o grupo de recursos `rg-estudenem`, o ambiente e o app `estudenem` em `brazilsouth`, guarda a string do
banco e a chave do JWT como **segredos**, desliga as contas de demonstração (`Demo__Enabled=false`) e cria a
identidade que o GitHub usa para publicar. No fim ele mostra o endereço provisório
(`https://estudenem.<...>.brazilsouth.azurecontainerapps.io`) e os valores dos passos 5 e 6. Rodá-lo de novo
atualiza a configuração.

> Se a assinatura de estudante não permitir criar a identidade (`az ad app create` falha), o site funciona do mesmo
> jeito. Nesse caso publique cada versão nova no Cloud Shell com
> `az containerapp update -n estudenem -g rg-estudenem --image ghcr.io/joao-paulo-yudi/estudenem:latest`.

### 5. Publicação automática

No repositório principal do GitHub, em **Settings → Secrets and variables → Actions**, cadastre os valores
mostrados pelo script:

- Secrets: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`
- Variables: `AZURE_CONTAINER_APP`, `AZURE_RESOURCE_GROUP` e `SITE_URL`

A partir daí, cada merge em `main` testa, gera a imagem, publica e confere o `/health`. O ambiente `producao` aparece
em **Settings → Environments**; lá dá para exigir aprovação manual antes de cada publicação.

### 6. Domínio próprio

No DNS do domínio (Registro.br ou Cloudflare), crie os registros com os valores que o script mostrou:

| Tipo | Nome | Valor |
|---|---|---|
| CNAME | `www` | endereço do app (`estudenem.<...>.azurecontainerapps.io`) |
| TXT | `asuid.www` | código de verificação |
| A | vazio (o domínio sem `www`) | IP do ambiente |
| TXT | `asuid` | código de verificação |

No Registro.br, o registro A do domínio sem `www` fica com o **nome vazio**, porque o `@` não é aceito. Em outros
painéis de DNS, como o da Cloudflare, esse mesmo registro usa o nome `@`.

Depois que o DNS propagar (minutos a algumas horas), no Cloud Shell:

```bash
for host in www.estudenem.com.br estudenem.com.br; do
  az containerapp hostname add  -n estudenem -g rg-estudenem --hostname "$host"
done
az containerapp hostname bind -n estudenem -g rg-estudenem --environment cae-estudenem \
  --hostname www.estudenem.com.br --validation-method CNAME
az containerapp hostname bind -n estudenem -g rg-estudenem --environment cae-estudenem \
  --hostname estudenem.com.br --validation-method HTTP
```

A Azure emite e renova os certificados HTTPS sozinha. Atualize a variável `SITE_URL` do GitHub para o domínio.

> **Cloudflare com a nuvem laranja (proxy):** deixe os registros como *DNS only* (nuvem cinza) até os certificados
> serem emitidos. Se depois ligar o proxy, rode o script de novo com `CLOUDFLARE_PROXY=1`, para a API ler o IP do
> usuário corretamente atrás de dois proxies.

### 7. Login com Google

No [Google Cloud Console](https://console.cloud.google.com/apis/credentials), no cliente OAuth do EstudEnem, inclua
`https://www.estudenem.com.br` e `https://estudenem.com.br` em **Origens JavaScript autorizadas**.

### 8. Anúncios (Google AdSense)

A receita dos anúncios paga a hospedagem, o banco e o domínio. Os anúncios ficam **desligados** até
`Ads__PublisherId` ser configurado, e o ambiente acadêmico continua sem eles.

1. Crie a conta em [adsense.google.com](https://adsense.google.com) e adicione o site pelo **domínio raiz**
   (`estudenem.com.br`). O AdSense não aceita `www.estudenem.com.br` em **Adicionar site**, e o domínio raiz já
   cobre o `www` e os outros subdomínios.
2. Configure o ID de editor (**Conta → Informações da conta**, formato `ca-pub-0000000000000000`):

   ```bash
   az containerapp update -n estudenem -g rg-estudenem --set-env-vars \
     Ads__PublisherId=ca-pub-0000000000000000 Site__Url=https://www.estudenem.com.br
   ```

   Com isso o site passa a ter:

   - `/ads.txt`, que autoriza o Google a vender os espaços;
   - a meta tag `google-adsense-account` em todas as páginas.

   Como o site é cadastrado pelo domínio raiz, o AdSense procura o `ads.txt` em `https://estudenem.com.br/ads.txt`.
   Ele já responde nesse endereço, porque os dois hostnames (com e sem `www`) estão ligados ao app no passo 6.

   Na tela **Conectar seu site** do AdSense, use o método **Snippet de metatag** ou **ads.txt**. O "código do
   AdSense" não serve: o script só carrega com a permissão do visitante, e o robô de verificação não o veria.
3. Peça a revisão do site e espere a aprovação, que leva de alguns dias a algumas semanas.
4. Depois de aprovado, em **Anúncios → Por bloco de anúncios**, crie um bloco **de display**, quadrado e
   responsivo, chamado `EstudEnem padrão`, e configure o ID dele:

   ```bash
   az containerapp update -n estudenem -g rg-estudenem --set-env-vars Ads__Slots__padrao=1234567890
   ```

   Um bloco serve todas as telas. Para medir cada tela separadamente, crie um bloco para ela e configure
   `Ads__Slots__<tela>`, que tem prioridade sobre o padrão. As telas são `inicio`, `questoes`, `questao`,
   `materiais`, `material`, `home`, `resultado`, `desempenho` e `plano`. O bloco fica sempre no fim da tela, depois
   do conteúdo e dos botões; não há anúncio no simulado, no login, na conta, no Como funciona nem nas páginas legais.
5. Não ative os **anúncios automáticos** (Auto ads) no AdSense. Eles inseririam anúncios em qualquer lugar,
   inclusive durante o simulado, e sem respeitar o consentimento do aviso de cookies.

Como funciona no app:

- **Onde aparecem:** um bloco discreto, com o rótulo "Publicidade":
  - no fim das telas públicas (início, lista de questões e cada questão);
  - no fim das telas Início, Resultado, Desempenho e Plano.

  Nunca aparecem durante o simulado, no login, na tela Conta nem nas páginas legais.
- **Só com consentimento.** O aviso de cookies tem a opção "Anúncios". Sem a permissão, o script do Google nem é
  carregado.
- **Sempre não personalizados** (`requestNonPersonalizedAds`). O público inclui adolescentes de 13 a 17 anos
  (LGPD, art. 14), então nenhum perfil de interesse é usado. A receita por anúncio é menor que a dos personalizados.
- **Textos legais.** Com os anúncios ligados, a Política de Privacidade, a de Cookies, os Termos e a página Sobre
  descrevem os anúncios e dizem que toda a receita mantém o serviço.
- **Sem anúncio disponível:** com bloqueador de anúncios ou sem anúncio para mostrar, o bloco some sem deixar buraco.

**Conteúdo para a aprovação.** O AdSense recusa sites sem conteúdo próprio visível sem login. Por isso o EstudEnem
tem páginas públicas:

- a página inicial (`/`), que explica a plataforma e a TRI;
- a lista das questões (`/enem/2022`);
- uma página por questão (`/enem/2022/questao/42`), com enunciado, alternativas para responder, gabarito,
  habilidade e dificuldade.

O servidor já entrega o texto dessas páginas no HTML, com título e descrição próprios, para os robôs que não
executam JavaScript. Também publica `robots.txt` e `sitemap.xml`. Cadastre o sitemap no
[Google Search Console](https://search.google.com/search-console) para as páginas aparecerem nas buscas, que são a
principal fonte de visitas. Logo depois da emissão do certificado HTTPS, o Search Console pode mostrar "Não foi
possível buscar o sitemap". O erro se resolve sozinho quando o Google tenta de novo; não é preciso reenviar.

**Regras que derrubam contas do AdSense:**

- nunca clique nos próprios anúncios nem peça cliques ("clique para ajudar o projeto");
- não ponha anúncios colados a botões;
- não compre tráfego de baixa qualidade.

**Público fora do Brasil.** Para visitantes do Espaço Econômico Europeu e do Reino Unido, o Google exige uma
plataforma de consentimento certificada (CMP). O público do EstudEnem é brasileiro. Se isso mudar, ative a mensagem
de consentimento do próprio Google em **Privacidade e mensagens** no AdSense.

**Recebimento.** O Google paga quando o saldo atinge o limite de pagamento da moeda da conta (veja **Pagamentos**
no AdSense), por transferência para uma conta bancária no nome do titular da conta do AdSense, que precisa ter 18
anos ou mais. Combinem entre a equipe quem é o titular e como a
receita é registrada.

## Escalar

- **Mais réplicas:** `az containerapp update -n estudenem -g rg-estudenem --max-replicas 20`. Uma réplica nova sobe a
  cada 50 requisições simultâneas (regra `http` criada pelo script).
- **Sem espera na primeira visita:** `--min-replicas 1`.
- **Réplicas maiores:** `--cpu 1 --memory 2Gi`.
- **Banco:** observe o uso em neon.com. Ao passar do plano Free, o Launch cobra por uso. Com mais de ~5 réplicas,
  reduza o `Maximum Pool Size` ou use o endpoint com `-pooler` para as consultas, mantendo o direto só para a
  inicialização.
- **Imagens das questões:** já são servidas com cache de 7 dias. Com muito tráfego, a Cloudflare na frente (passo 6)
  as entrega pela CDN dela, sem custo.
- **Limite de tentativas de login:** é contado por réplica (20 por minuto por IP em cada uma). Com várias réplicas o
  limite efetivo cresce proporcionalmente, o que é aceitável para o objetivo, que é frear a tentativa e erro de
  senhas.

## Operação

| Tarefa | Como |
|---|---|
| Logs ao vivo | `az containerapp logs show -n estudenem -g rg-estudenem --follow` ou portal → app → **Fluxo de log** |
| Voltar uma versão | `az containerapp update -n estudenem -g rg-estudenem --image ghcr.io/joao-paulo-yudi/estudenem:<sha anterior>` |
| Saúde da API e do banco | `https://estudenem.com.br/health` (`Healthy`/`Unhealthy`) |
| Backup do banco | O Neon guarda o histórico para restauração (o prazo depende do plano). Para uma cópia própria: `pg_dump "<string de conexão>" > backup.sql` |
| Nova migration | Entra no próximo deploy e é aplicada sozinha na subida da primeira réplica |
| Mudar uma configuração | `az containerapp update -n estudenem -g rg-estudenem --set-env-vars Nome=valor` (cria uma revisão nova) |

### Configurações da imagem

| Variável | Uso |
|---|---|
| `ConnectionStrings__Default` | String de conexão do PostgreSQL (segredo `db`) |
| `Jwt__Key` | Chave dos tokens, com 32 caracteres ou mais (segredo `jwt`) |
| `Demo__Enabled` | `false` na nuvem: nenhuma conta de demonstração, nem a `joao@studyenem.com` de senha conhecida |
| `ForwardedHeaders__TrustAllProxies` / `ForwardLimit` | IP real do usuário atrás do proxy da Azure (`1`) ou da Azure e da Cloudflare (`2`) |
| `Google__ClientId` | Login com Google (opcional) |
| `Site__Url` | Endereço público (ex.: `https://www.estudenem.com.br`), usado no sitemap e no endereço canônico |
| `Ads__PublisherId`, `Ads__Slots__padrao`, `Ads__Slots__<tela>` | Anúncios (opcional) |

## Decisões sobre os anúncios

- **Finalidade da receita.** Toda a receita é usada para manter o serviço: hospedagem, banco de dados e domínio. Os
  textos legais dizem isso quando os anúncios estão ligados, e a natureza do projeto continua "gratuito e sem fins
  lucrativos" (`LEGAL.nature`). Se um dia a receita passar dos custos, decidam o destino do excedente e ajustem os
  textos.
- **Versão dos termos.** `LEGAL.version` e `LegalTerms.CurrentVersion` subiram para `2026-12-16`. Quem aceitou a
  versão anterior vê a faixa "Atualizamos os Termos" e confirma o novo aceite em `/conta`. O aviso de cookies também
  pede de novo a permissão, agora com a opção de anúncios.
- **IFSP.** O sistema foi desenvolvido como TCC. Vale informar a orientadora e, se for o caso, o setor de inovação do
  campus, de que o site ficará aberto ao público com anúncios para custear a hospedagem.
- **Contato do encarregado.** Com o site aberto ao público, preencham `LEGAL.contactEmail` (pendência já registrada
  em [CONFORMIDADE.md](CONFORMIDADE.md)).
