# Guia de contribuição

Como trabalhar no EstudEnem: branches, commits, pull requests e testes. Vale para os três repositórios:

| Repositório | Conteúdo |
|---|---|
| [StudyENEM](https://github.com/joao-paulo-yudi/StudyENEM) | Repositório principal: Docker Compose, documentação e os submódulos |
| [StudyENEM-backend](https://github.com/joao-paulo-yudi/StudyENEM-backend) | API ASP.NET Core, migrations e testes xUnit (submódulo `backend/`) |
| [StudyENEM-frontend](https://github.com/joao-paulo-yudi/StudyENEM-frontend) | Aplicação Angular (submódulo `frontend/`) |

## Branches

```
main ◄── develop ◄── feat/…, fix/…, docs/…, refactor/…, chore/…
```

- **`main`**: versão estável, a que é apresentada e implantada. Só recebe merge de `develop` (ou de um `hotfix/…`) por pull request.
- **`develop`**: integração. Toda branch de trabalho sai dela e volta para ela por pull request.
- **Branches de trabalho**: saem de `develop` atualizada e têm vida curta. Nome: `<tipo>/<descricao-curta>`, em minúsculas, sem acentos, palavras separadas por hífen. O tipo é o mesmo dos commits:
  - `feat/plano-cronograma-semanal`
  - `fix/timer-envio-automatico`
  - `docs/guia-de-contribuicao`
- **`hotfix/<descricao>`**: correção urgente em produção. Sai de `main`, volta para `main` por PR e depois é mesclada em `develop`.
- Ninguém faz commit direto em `main` nem em `develop`.

### Mudanças que atravessam os submódulos

Quando uma mudança mexe no backend, no frontend ou nos dois:

1. Use **o mesmo nome de branch** em cada repositório afetado e no principal.
2. Faça os commits e o push **primeiro nos submódulos**.
3. No repositório principal, registre os novos commits dos submódulos (`git add backend frontend`) num commit `chore: atualiza submódulos ...` e faça o push.
4. Abra um PR em cada repositório e cite os outros na descrição. Mescle **os dos submódulos primeiro** e só depois o do principal.

```bash
# começar uma branch nos três repositórios
git switch develop && git pull
git -C backend switch develop && git -C backend pull
git -C frontend switch develop && git -C frontend pull
git switch -c feat/minha-mudanca
git -C backend switch -c feat/minha-mudanca
git -C frontend switch -c feat/minha-mudanca
```

## Commits

Seguimos [Conventional Commits](https://www.conventionalcommits.org/pt-br/v1.0.0/), com a descrição **em português**:

```
<tipo>(<escopo opcional>): <descrição no imperativo, minúscula, sem ponto final>

<corpo opcional: o porquê da mudança e o que não é óbvio no diff>

<rodapé opcional: BREAKING CHANGE: …, Refs #12>
```

| Tipo | Quando usar |
|---|---|
| `feat` | Funcionalidade nova para o usuário |
| `fix` | Correção de defeito |
| `docs` | Só documentação |
| `style` | Aparência (CSS, cores, espaçamento), sem mudar comportamento |
| `refactor` | Mudança de código que não altera o comportamento |
| `test` | Testes novos ou corrigidos |
| `build` | Dependências, Docker, configuração de build |
| `ci` | Pipelines de integração contínua |
| `chore` | Manutenção (ponteiros de submódulo, arquivos ignorados) |
| `perf` | Melhoria de desempenho |

Escopos usados: `auth`, `conta`, `privacidade`, `a11y`, `simulado`, `resultado`, `desempenho`, `plano`, `questoes`, `tri`, `db`, `docker`.

Exemplos:

```
feat(conta): permite baixar os dados da conta em JSON
fix(simulado): envia as respostas quando o tempo acaba com a aba em segundo plano
style(a11y): ajusta as cores de texto ao contraste AA
build: serve a fonte Inter pelo próprio app
```

Regras:

- **Um commit, uma ideia.** Cada commit deve compilar e passar nos testes, para que `git bisect` e `git revert` funcionem.
- **Descrição em até 72 caracteres.** O corpo explica o *porquê*; o *como* está no diff.
- **Autoria real.** O autor do commit é quem fez a mudança, com o nome e o e-mail configurados no git. Não adicione
  `Co-authored-by` gerado por ferramentas nem outra atribuição automática.
- **Nada de segredos.** `.env`, chaves, senhas e `appsettings.*.json` com credenciais ficam fora do repositório (o modelo é o `.env.example`).
- **Migrations** vão no mesmo commit da mudança de modelo que as gerou.
- Histórico anterior a este guia usa descrições em inglês. Daqui em diante, português.

## Pull requests

- **Destino:** `develop`. Só `develop` (ou um `hotfix/…`) abre PR para `main`.
- **Título:** no formato de commit, por exemplo `feat(conta): tela Conta e privacidade`.
- **Tamanho:** prefira PRs pequenos. Se o diff passar de umas 400 linhas de código (fora migrations, dados gerados e lockfiles), considere dividir.
- **Mesclagem:** *merge commit*, para manter os commits atômicos no histórico. Apague a branch depois do merge.
- **Revisão:** pelo menos uma aprovação de outro integrante quando houver; a pessoa que abriu o PR não mescla sem revisão, salvo combinação explícita.

Descrição (copie e preencha):

```markdown
## Resumo
O que muda, em uma ou duas frases.

## Motivação
Por que a mudança é necessária (requisito, achado da avaliação, issue).

## Mudanças
- …

## Como testar
1. …

## Checklist
- [ ] `dotnet test Estudenem.sln` passa (se mexeu no backend)
- [ ] `npm run build` passa sem avisos (se mexeu no frontend)
- [ ] Migration nova testada num banco vazio (`docker compose down -v && docker compose up -d --build`)
- [ ] Testado no navegador, inclusive no celular e só com o teclado (se mexeu na interface)
- [ ] Dados pessoais: nada novo é coletado sem constar na Política de Privacidade (docs/CONFORMIDADE.md)
- [ ] README ou docs atualizados

## PRs relacionados
- backend: …
- frontend: …
```

## Testes

### Antes de todo commit

```bash
# backend (na raiz do repositório principal)
dotnet test Estudenem.sln

# frontend
cd frontend && npm run build
```

> Se a máquina só tiver runtimes do .NET mais novos que o 8, rode com `DOTNET_ROLL_FORWARD=Major dotnet test Estudenem.sln`.

### Backend

- Testes em `backend/tests/Estudenem.Tests` (xUnit), um arquivo por serviço: `<Servico>Tests.cs`.
- Regra de negócio nova (cálculos da TRI, índices, plano de estudos, validação de aceite) precisa de teste.
- Nome do teste: `Metodo_Situacao_ResultadoEsperado`, por exemplo `Validate_AdolescenteSemResponsavel_RetornaErro`.
- Mudou o modelo? Gere a migration (`dotnet ef migrations add <Nome> --project src/Estudenem.Infrastructure --startup-project src/Estudenem.Api --output-dir Persistence/Migrations`,
  dentro de `backend/`) e confira se ela sobe num banco vazio.

### Frontend

- O projeto ainda não tem testes unitários. O mínimo é `npm run build` **sem erros nem avisos**.
- Teste manual no navegador com a stack do Docker (`docker compose up -d --build`, http://localhost:4200):
  - o fluxo afetado, de ponta a ponta;
  - largura de celular (360–400 px);
  - **só com o teclado**: Tab até o fim da tela, foco sempre visível, Esc fecha diálogos;
  - textos novos com contraste de pelo menos 4,5:1.

### Antes de abrir um PR para `main`

- Suba do zero (`docker compose down -v && docker compose up -d --build`) e percorra cadastro, simulado, resultado,
  desempenho, plano de estudos e a tela Conta e privacidade.
- Confira se `LEGAL.version` (frontend) e `LegalTerms.CurrentVersion` (backend) continuam iguais.
