# Prompt para o Claude in Chrome: publicar o EstudEnem e ligar os anúncios

Copie tudo abaixo da linha e cole no Claude in Chrome, com o navegador já logado na sua conta Google e no GitHub.
A etapa 9 (blocos de anúncio) só pode ser feita depois que o AdSense aprovar o site, o que leva dias: nessa hora,
cole o prompt de novo e peça para continuar da etapa 9.

---

Você vai publicar na internet o EstudEnem, uma plataforma web de estudos para o ENEM, e ligar os anúncios do Google
AdSense na conta do usuário. A receita dos anúncios paga a hospedagem. Eu, o usuário, estou acompanhando e assumo o
controle sempre que você pedir.

O código já está pronto. Ele roda num container no Azure Container Apps, com o banco PostgreSQL no Neon, e é
publicado pelo GitHub Actions. O guia técnico completo é este, e você deve lê-lo antes de começar:
https://github.com/joao-paulo-yudi/StudyENEM/blob/main/docs/DEPLOY.md

## Regras

1. **Pare e me passe o controle** antes de:
   - qualquer login, código de verificação, autenticação em dois fatores ou CAPTCHA;
   - qualquer pagamento ou dado de cartão;
   - dados pessoais ou bancários (CPF, endereço, telefone, conta para receber);
   - verificação de estudante;
   - aceite de termos de serviço ou contratos.

   Diga o que falta, espere eu avisar que terminei e confira na tela antes de seguir.
2. **Nunca digite senhas.** Senhas geradas pelos serviços (a do banco, por exemplo) só podem ir para o Azure Cloud
   Shell, nos comandos indicados aqui. Não as escreva em nenhum outro campo, issue, chat ou documento, nem as repita
   no seu relatório.
3. **Nada fora deste roteiro.** Não crie recursos pagos que não estejam aqui. Não mude a região nem os nomes
   (`rg-estudenem`, `cae-estudenem`, `estudenem`). Não apague nada que já exista nas contas.
4. **AdSense:**
   - nunca clique em anúncios, nem nos de teste;
   - não ative os anúncios automáticos (Auto ads);
   - não altere a configuração de pagamentos.
5. **Comandos que falharem:** leia a mensagem de erro. Tente uma correção óbvia uma vez (um valor digitado errado,
   esperar a propagação do DNS). Se continuar falhando, pare e me mostre o erro.
6. **Antes de cada etapa,** diga em uma frase o que vai fazer. Ao terminar, confirme o resultado pelo critério
   **Pronto quando**.

## Antes de começar

Pergunte e anote:

- **DOMINIO**: o domínio desejado, por exemplo `estudenem.com.br`. O site vai ficar em `www.DOMINIO`.
- Se eu quero que o site fique sempre acordado (`MIN_REPLICAS=1`, cerca de US$ 10–15/mês pagos com o crédito de
  estudante) ou que durma sem acesso (`MIN_REPLICAS=0`, grátis, mas a primeira visita demora alguns segundos).
  Padrão: 0.
- Se já existe um ID de cliente OAuth do Google para o login com Google (**GOOGLE_CLIENT_ID**). Se não existir,
  deixe vazio. O login por e-mail funciona sem ele.

**Pré-requisito.** Abra https://github.com/joao-paulo-yudi/StudyENEM/blob/main/Dockerfile e
https://github.com/joao-paulo-yudi/StudyENEM/blob/main/deploy/azure/provisionar.sh. Se algum não existir, pare e me
diga que o código ainda não chegou à branch `main`. Os pull requests da branch `feat/deploy-nuvem` precisam ser
mesclados antes: primeiro os dos repositórios StudyENEM-backend e StudyENEM-frontend, depois o do StudyENEM.

## Etapa 1: domínio (Registro.br)

1. Em https://registro.br, pesquise se o DOMINIO está disponível.
2. Se estiver, me passe o controle para eu entrar na conta e pagar. Se não estiver, me mostre alternativas
   parecidas e espere eu escolher.
3. Não mexa no DNS agora.

**Pronto quando:** o domínio aparece em "Meus domínios" no painel do Registro.br.

## Etapa 2: banco de dados (Neon)

1. Em https://console.neon.tech, crie o projeto `estudenem` (me passe o controle para o login ou cadastro):
   - Postgres 16;
   - região AWS São Paulo (`sa-east-1`), se existir; senão, AWS US East (N. Virginia).
2. No painel do projeto, clique em **Connect** e **desligue a opção de conexão com pool** (*Connection pooling*):
   o host **não** pode ter `-pooler`. Leia os campos host, database, user e password.
3. Monte a string de conexão no formato abaixo e guarde-a só para a etapa 4. Não a escreva em lugar nenhum além
   do Cloud Shell.

   ```
   Host=<host>;Database=<database>;Username=<user>;Password=<password>;SSL Mode=Require;Maximum Pool Size=20
   ```

**Pronto quando:** o projeto aparece como ativo no Neon e o host da string não tem `-pooler`.

## Etapa 3: imagem do container (GitHub)

1. Abra https://github.com/joao-paulo-yudi/StudyENEM/actions/workflows/deploy.yml e use **Run workflow** na branch
   `main`.
2. Espere os jobs **test** e **image** terminarem com sucesso (de 5 a 10 minutos). O job **deploy** vai aparecer
   como pulado (*skipped*), e isso é esperado.
3. Abra https://github.com/users/joao-paulo-yudi/packages/container/package/estudenem e, em **Package settings →
   Change visibility**, torne o pacote **Public**. O GitHub pede para digitar o nome do pacote para confirmar.

**Pronto quando:** o pacote `estudenem` aparece como Public e tem a tag `latest`.

## Etapa 4: aplicação (Azure)

1. Abra https://azure.microsoft.com/free/students e confira se a conta já tem a assinatura **Azure for Students**.
   Se não tiver, me passe o controle para a verificação de estudante.
2. No https://portal.azure.com, abra o **Cloud Shell** (ícone `>_` no topo) em modo **Bash**. Se ele pedir uma
   conta de armazenamento, aceite a opção padrão e grátis, ou escolha "não é necessário armazenamento", se existir.
3. Rode os comandos abaixo no Cloud Shell, trocando os valores entre `<...>`. O `JWT_KEY` é gerado ali mesmo e não
   deve ser copiado para outro lugar.

   ```bash
   curl -fsSLO https://raw.githubusercontent.com/joao-paulo-yudi/StudyENEM/main/deploy/azure/provisionar.sh
   export DATABASE_URL='<string da etapa 2>'
   export JWT_KEY="$(openssl rand -hex 32)"
   export SITE_URL='https://www.<DOMINIO>'
   export MIN_REPLICAS=<0 ou 1>
   export GOOGLE_CLIENT_ID='<ID ou vazio>'
   bash provisionar.sh
   ```

4. Espere terminar (de 5 a 10 minutos). No fim, o script mostra o endereço do site, os valores para o GitHub e os
   valores para o DNS. Anote esses valores, que não são segredos.
5. Abra o endereço `https://estudenem.<...>.azurecontainerapps.io/health`.

**Pronto quando:** a página `/health` mostra `Healthy` e o endereço principal abre a página inicial do EstudEnem.
Se `/health` mostrar `Unhealthy` ou não abrir, rode no Cloud Shell
`az containerapp logs show -n estudenem -g rg-estudenem --tail 50`, me mostre as linhas de erro e pare.

## Etapa 5: publicação automática (GitHub)

1. Em https://github.com/joao-paulo-yudi/StudyENEM/settings/secrets/actions, crie os **Repository secrets**
   `AZURE_CLIENT_ID`, `AZURE_TENANT_ID` e `AZURE_SUBSCRIPTION_ID`, com os valores mostrados pelo script.
2. Na aba **Variables** da mesma página, crie as variáveis:
   - `AZURE_CONTAINER_APP` = `estudenem`;
   - `AZURE_RESOURCE_GROUP` = `rg-estudenem`;
   - `SITE_URL` = o endereço `azurecontainerapps.io` por enquanto. Ele será trocado na etapa 6.
3. Rode o workflow **deploy** de novo (**Run workflow**, branch `main`).

**Pronto quando:** os três jobs, inclusive o **deploy**, terminam com sucesso. Se o deploy falhar no login da
Azure, me mostre o erro: a assinatura de estudante pode não permitir a identidade do GitHub, e o guia tem uma
alternativa manual.

## Etapa 6: domínio no site

1. No Registro.br, abra o DOMINIO → **DNS** → **Editar zona** (ou **Configurar zona DNS**) e crie os registros com
   os valores do script:

   | Tipo | Nome | Valor |
   |---|---|---|
   | CNAME | `www` | o endereço `estudenem.<...>.azurecontainerapps.io` (sem `https://`) |
   | TXT | `asuid.www` | o código de verificação |
   | A | (vazio, o próprio domínio) | o IP do ambiente |
   | TXT | `asuid` | o código de verificação |

   Salve e espere a propagação.
2. Confira a propagação em `https://dns.google/resolve?name=www.<DOMINIO>&type=CNAME` e em
   `https://dns.google/resolve?name=asuid.www.<DOMINIO>&type=TXT`, recarregando a cada poucos minutos até os
   valores aparecerem. Pode levar até algumas horas. Enquanto isso, você pode adiantar a etapa 7.
3. No Cloud Shell:

   ```bash
   D='<DOMINIO>'
   az containerapp hostname add  -n estudenem -g rg-estudenem --hostname "www.$D"
   az containerapp hostname bind -n estudenem -g rg-estudenem --environment cae-estudenem --hostname "www.$D" --validation-method CNAME
   az containerapp hostname add  -n estudenem -g rg-estudenem --hostname "$D"
   az containerapp hostname bind -n estudenem -g rg-estudenem --environment cae-estudenem --hostname "$D" --validation-method HTTP
   ```

   A emissão do certificado pode levar de 5 a 20 minutos. Se o `bind` disser que o domínio não foi verificado,
   espere mais a propagação e tente de novo.
4. No GitHub, troque a variável `SITE_URL` para `https://www.<DOMINIO>`.
5. Se houver GOOGLE_CLIENT_ID, abra https://console.cloud.google.com/apis/credentials, entre no cliente OAuth do
   EstudEnem e acrescente `https://www.<DOMINIO>` e `https://<DOMINIO>` em **Origens JavaScript autorizadas**.

**Pronto quando:** `https://www.<DOMINIO>/health` mostra `Healthy` com cadeado válido e `https://www.<DOMINIO>/enem/2022`
lista as questões.

## Etapa 7: Google Search Console

1. Em https://search.google.com/search-console, adicione uma propriedade do tipo **Domínio** com o DOMINIO.
2. Copie o registro TXT de verificação que o Google mostrar e crie-o no DNS do Registro.br: tipo TXT, nome vazio
   (o próprio domínio). Ele convive com os registros da etapa 6.
3. Depois que o DNS propagar, clique em **Verificar**.
4. Em **Sitemaps**, envie `https://www.<DOMINIO>/sitemap.xml`.

**Pronto quando:** o sitemap aparece com o status "Processado" ou "Sucesso". Ele pode ficar como "Pendente" por
algumas horas; nesse caso, siga em frente.

## Etapa 8: conta e revisão do AdSense

1. Em https://adsense.google.com, comece o cadastro com o site `https://www.<DOMINIO>`. Me passe o controle para os
   dados pessoais, o endereço de pagamento, o aceite dos termos e as verificações de identidade e de telefone.
2. Em **Conta → Configurações → Informações da conta**, copie o **ID do editor** (`pub-` seguido de 16 dígitos).
3. No Cloud Shell:

   ```bash
   az containerapp update -n estudenem -g rg-estudenem --set-env-vars Ads__PublisherId=ca-pub-<16 dígitos>
   ```

4. Espere de 1 a 2 minutos e confira:
   - `https://www.<DOMINIO>/ads.txt` mostra `google.com, pub-..., DIRECT, f08c47fec0942fa0`;
   - o código-fonte de `https://www.<DOMINIO>/` (`view-source:`) tem
     `<meta name="google-adsense-account" content="ca-pub-...">`.
5. No AdSense, em **Sites → www.\<DOMINIO\>**, na etapa **Conectar seu site**, escolha **Snippet de metatag**
   (alternativa: **Snippet de ads.txt**). O código já está no site, então só confirme e clique em **Verificar**.
   **Não escolha** "Snippet de código do AdSense".
6. Clique em **Solicitar revisão**. Não ative os anúncios automáticos e não crie mensagens de consentimento da
   Europa.

**Pronto quando:** o site aparece no AdSense com o status "Preparando", "Em análise" ou "Pronto".

Pare aqui e me entregue o relatório. A aprovação leva de alguns dias a algumas semanas, e a etapa 9 fica para
depois.

## Etapa 9: blocos de anúncio (só depois da aprovação)

1. Confira em **Sites** que o status é **Pronto**. Se for "Precisa de atenção", me mostre o motivo e pare.
2. Em **Anúncios → Por bloco de anúncios → Anúncios de display**, crie o bloco `EstudEnem padrão`, quadrado e
   responsivo. Na tela do código, copie só o número de `data-ad-slot`. Não use o código no site.
3. No Cloud Shell:

   ```bash
   az containerapp update -n estudenem -g rg-estudenem --set-env-vars Ads__Slots__padrao=<número>
   ```

4. Teste numa **janela anônima**:
   - abra `https://www.<DOMINIO>/enem/2022/questao/42`;
   - no aviso de cookies, clique em **Permitir todos**;
   - role até o fim da página e confira que aparece o rótulo "Publicidade" e, logo abaixo, um anúncio ou um espaço
     reservado.

   Contas recém-aprovadas podem levar algumas horas para começar a mostrar anúncios. **Não clique no anúncio.**

**Pronto quando:** o bloco aparece na página da questão depois de permitir os cookies.

## Relatório final

Me entregue:

- o endereço do site, o status da revisão do AdSense e a situação de cada etapa (feita, pendente ou com erro);
- os valores que **não** são segredos: ID do editor, ID do bloco, nomes no Azure e região do Neon.

Não inclua a string do banco, o `JWT_KEY` nem nenhuma outra senha.
