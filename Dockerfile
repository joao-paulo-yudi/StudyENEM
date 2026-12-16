# Imagem única de produção (nuvem): a API ASP.NET Core serve também o build do Angular.
# Um só container atende o site e a API na mesma origem, sem nginx e sem CORS, e pode ter quantas
# réplicas a plataforma quiser: o estado fica todo no PostgreSQL.
#
#   docker build -t estudenem .     (na raiz, com os submódulos baixados)
#
# O Docker Compose do desenvolvimento continua usando backend/Dockerfile e frontend/Dockerfile.

# ── 1. Frontend (Angular) ───────────────────────────────────────────────────
FROM node:20-alpine AS web
WORKDIR /web
COPY frontend/package*.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build:prod

# ── 2. Backend (.NET 8) ─────────────────────────────────────────────────────
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS api
WORKDIR /src
# Restaura só com os projetos e as configurações de build: a camada fica em cache até eles mudarem.
COPY backend/Directory.Build.props backend/Directory.Packages.props backend/.editorconfig ./
COPY backend/src/Estudenem.Domain/Estudenem.Domain.csproj src/Estudenem.Domain/
COPY backend/src/Estudenem.Application/Estudenem.Application.csproj src/Estudenem.Application/
COPY backend/src/Estudenem.Infrastructure/Estudenem.Infrastructure.csproj src/Estudenem.Infrastructure/
COPY backend/src/Estudenem.Api/Estudenem.Api.csproj src/Estudenem.Api/
RUN dotnet restore src/Estudenem.Api/Estudenem.Api.csproj
COPY backend/src/ src/
RUN dotnet publish src/Estudenem.Api/Estudenem.Api.csproj -c Release -o /app/publish --no-restore

# ── 3. Execução ─────────────────────────────────────────────────────────────
FROM mcr.microsoft.com/dotnet/aspnet:8.0
WORKDIR /app
COPY --from=api /app/publish .
# O Angular vai para wwwroot, ao lado das imagens das questões (wwwroot/midia).
COPY --from=web /web/dist/estudenem/browser ./wwwroot/
ENV ASPNETCORE_URLS=http://+:8080 \
    ASPNETCORE_ENVIRONMENT=Production
EXPOSE 8080
# Sem privilégios de root dentro do container.
USER app
ENTRYPOINT ["dotnet", "Estudenem.Api.dll"]
