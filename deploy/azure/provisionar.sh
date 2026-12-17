#!/usr/bin/env bash
# Cria a infraestrutura do EstudEnem no Azure Container Apps e a identidade que o GitHub Actions usa
# para publicar novas versões. Rode no Azure Cloud Shell (Bash), que já tem a CLI "az" e o login feito.
# Passo a passo completo em docs/DEPLOY.md.
#
#   export DATABASE_URL='Host=ep-....sa-east-1.aws.neon.tech;Database=neondb;Username=...;Password=...;SSL Mode=Require;Maximum Pool Size=20'
#   export JWT_KEY="$(openssl rand -hex 32)"
#   bash provisionar.sh
#
# Opcionais: SITE_URL (endereço público, ex.: https://www.estudenem.com.br, usado no sitemap e no endereço
# canônico das páginas), GOOGLE_CLIENT_ID (login com Google), ADS_PUBLISHER_ID e ADS_SLOT_PADRAO (anúncios: um
# bloco responsivo serve o site todo; ADS_SLOT_<TELA> troca o de uma tela: INICIO, QUESTOES, QUESTAO, HOME,
# RESULTADO, DESEMPENHO, PLANO), MIN_REPLICAS (0 = dorme sem acesso e não custa nada; 1 = sem espera na primeira
# visita), MAX_REPLICAS, CLOUDFLARE_PROXY=1 (Cloudflare com a nuvem laranja na frente do site).
# Rodar de novo atualiza a configuração do app existente.
set -euo pipefail

: "${DATABASE_URL:?defina DATABASE_URL com a string de conexão do PostgreSQL (Neon, sem o -pooler)}"
: "${JWT_KEY:?defina JWT_KEY, por exemplo: export JWT_KEY=\$(openssl rand -hex 32)}"

RG="${RG:-rg-estudenem}"
LOCATION="${LOCATION:-brazilsouth}"
ENV_NAME="${ENV_NAME:-cae-estudenem}"
APP="${APP:-estudenem}"
GITHUB_REPO="${GITHUB_REPO:-joao-paulo-yudi/StudyENEM}"
IMAGE="${IMAGE:-ghcr.io/${GITHUB_REPO%%/*}/estudenem:latest}"
MIN_REPLICAS="${MIN_REPLICAS:-0}"
MAX_REPLICAS="${MAX_REPLICAS:-5}"
# Proxies entre o navegador e a API: o da Azure e, com a Cloudflare na frente, também o dela.
FORWARD_LIMIT=$([ "${CLOUDFLARE_PROXY:-0}" = 1 ] && echo 2 || echo 1)

echo "==> Extensão e provedores do Container Apps"
az extension add --name containerapp --upgrade --only-show-errors
az provider register --namespace Microsoft.App --wait
az provider register --namespace Microsoft.OperationalInsights --wait

echo "==> Grupo de recursos $RG ($LOCATION)"
az group create --name "$RG" --location "$LOCATION" --output none

if ! az containerapp env show --name "$ENV_NAME" --resource-group "$RG" --output none 2>/dev/null; then
  echo "==> Ambiente $ENV_NAME"
  # Sem Log Analytics: a ingestão de logs é cobrada à parte. Os logs ao vivo continuam em
  # "az containerapp logs show" e no portal (Fluxo de log).
  az containerapp env create --name "$ENV_NAME" --resource-group "$RG" --location "$LOCATION" \
    --logs-destination none --output none
fi

ENV_VARS=(
  "ConnectionStrings__Default=secretref:db"
  "Jwt__Key=secretref:jwt"
  "Demo__Enabled=false"
  "ForwardedHeaders__TrustAllProxies=true"
  "ForwardedHeaders__ForwardLimit=$FORWARD_LIMIT"
)
if [ -n "${SITE_URL:-}" ]; then ENV_VARS+=("Site__Url=$SITE_URL"); fi
if [ -n "${GOOGLE_CLIENT_ID:-}" ]; then ENV_VARS+=("Google__ClientId=$GOOGLE_CLIENT_ID"); fi
if [ -n "${ADS_PUBLISHER_ID:-}" ]; then ENV_VARS+=("Ads__PublisherId=$ADS_PUBLISHER_ID"); fi
for screen in padrao inicio questoes questao home resultado desempenho plano; do
  var="ADS_SLOT_${screen^^}"
  if [ -n "${!var:-}" ]; then ENV_VARS+=("Ads__Slots__${screen}=${!var}"); fi
done

if ! az containerapp show --name "$APP" --resource-group "$RG" --output none 2>/dev/null; then
  echo "==> Container App $APP ($IMAGE)"
  # Escala pelo número de requisições simultâneas: uma réplica nova a cada 50, até MAX_REPLICAS.
  az containerapp create --name "$APP" --resource-group "$RG" --environment "$ENV_NAME" \
    --image "$IMAGE" --ingress external --target-port 8080 \
    --cpu 0.5 --memory 1.0Gi \
    --min-replicas "$MIN_REPLICAS" --max-replicas "$MAX_REPLICAS" \
    --scale-rule-name http --scale-rule-type http --scale-rule-http-concurrency 50 \
    --secrets "db=$DATABASE_URL" "jwt=$JWT_KEY" \
    --env-vars "${ENV_VARS[@]}" \
    --output none
else
  echo "==> Atualizando a configuração de $APP"
  az containerapp secret set --name "$APP" --resource-group "$RG" \
    --secrets "db=$DATABASE_URL" "jwt=$JWT_KEY" --output none
  az containerapp update --name "$APP" --resource-group "$RG" \
    --min-replicas "$MIN_REPLICAS" --max-replicas "$MAX_REPLICAS" \
    --set-env-vars "${ENV_VARS[@]}" --output none
fi

FQDN=$(az containerapp show --name "$APP" --resource-group "$RG" --query properties.configuration.ingress.fqdn -o tsv)

echo "==> Identidade do GitHub Actions (login por OIDC, sem senha)"
APP_ID=$(az ad app list --display-name "github-$APP" --query "[0].appId" -o tsv)
if [ -z "$APP_ID" ]; then
  APP_ID=$(az ad app create --display-name "github-$APP" --query appId -o tsv)
  az ad sp create --id "$APP_ID" --output none
  # O workflow publica no ambiente "producao" do GitHub; o token dele traz esse ambiente no "subject".
  az ad app federated-credential create --id "$APP_ID" --parameters "{
    \"name\": \"github-producao\",
    \"issuer\": \"https://token.actions.githubusercontent.com\",
    \"subject\": \"repo:${GITHUB_REPO}:environment:producao\",
    \"audiences\": [\"api://AzureADTokenExchange\"]
  }" --output none
fi
RG_ID=$(az group show --name "$RG" --query id -o tsv)
# Só pode mexer neste grupo de recursos.
az role assignment create --assignee "$APP_ID" --role Contributor --scope "$RG_ID" --output none 2>/dev/null || true

cat <<EOF

Pronto. O site está em: https://$FQDN

No GitHub (repositório $GITHUB_REPO > Settings > Secrets and variables > Actions):
  Secrets:
    AZURE_CLIENT_ID       = $APP_ID
    AZURE_TENANT_ID       = $(az account show --query tenantId -o tsv)
    AZURE_SUBSCRIPTION_ID = $(az account show --query id -o tsv)
  Variables:
    AZURE_CONTAINER_APP   = $APP
    AZURE_RESOURCE_GROUP  = $RG
    SITE_URL              = https://$FQDN   (troque pelo seu domínio depois de configurá-lo)

Para o domínio próprio (docs/DEPLOY.md, passo 6), use:
  Endereço do app (CNAME):   $FQDN
  IP do ambiente (registro A): $(az containerapp env show --name "$ENV_NAME" --resource-group "$RG" --query properties.staticIp -o tsv)
  Código de verificação (TXT asuid): $(az containerapp show --name "$APP" --resource-group "$RG" --query properties.customDomainVerificationId -o tsv)
EOF
