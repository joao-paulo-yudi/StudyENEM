# Contexto do projeto EstudEnem

Leitura de entrada para quem chega ao projeto: o que é o EstudEnem (chamado StudyENEM na monografia), de onde ele veio, o que a pesquisa
mostrou e o que ainda está em aberto. A primeira parte descreve o projeto e o código; a segunda resume a
monografia que o fundamenta.

Para rodar o sistema, veja o [README](../README.md). Para contribuir, o [CONTRIBUTING](../CONTRIBUTING.md).

---

## Parte 1 — O projeto

### Em uma frase

O EstudEnem é uma plataforma web gratuita em que o estudante faz simulados com questões do ENEM, vê o
próprio desempenho em painéis e recebe um plano de estudos que prioriza os conteúdos em que mais erra.

### Identificação

| | |
|---|---|
| Título da monografia | *StudyENEM: Sistema de Apoio ao Planejamento de Estudos baseado em Learning Analytics* |
| Natureza | Trabalho de Conclusão de Curso, projeto acadêmico gratuito e sem fins lucrativos |
| Curso | Bacharelado em Ciência da Computação |
| Instituição | Instituto Federal de São Paulo (IFSP), Campus Salto |
| Autores | Gustavo Romano Bronzeri e João Paulo Yudi Pojo Kuchiki |
| Orientação | Profa. Dra. Suéllen Rodolfo Martinelli |
| Ano | 2026 |

### O problema

O ENEM tem 180 questões em quatro áreas e é a principal porta de entrada no ensino superior, com mais de
três milhões de inscritos por ano. Diante dessa amplitude, o estudante tem dificuldade de saber **o que
estudar primeiro**. Os simulados disponíveis costumam mostrar o total de acertos no fim da prova e param
aí: cabe ao estudante transformar o resultado em decisão de estudo. Além disso, o ENEM é corrigido pela
Teoria de Resposta ao Item (TRI), então o total de acertos não equivale à nota. As plataformas que fazem
mais do que isso costumam ser pagas, justamente para o público que mais depende do exame.

### A proposta

Fechar o ciclo **simulado → diagnóstico → plano de estudos** num só lugar:

1. **Simulado** no formato do ENEM: prova geral (até as 180 questões), focado numa área ou num conteúdo,
   com ou sem cronômetro.
2. **Diagnóstico**: acertos por área e por conteúdo, nota estimada pela TRI na escala do ENEM (com
   erro-padrão), evolução ao longo dos simulados e tempo médio por questão.
3. **Plano de estudos**: conteúdos ordenados pelo domínio estimado (veja [Depois da monografia](#depois-da-monografia);
   na versão avaliada, pelo índice de dificuldade), com prioridade, tempo sugerido, a aula da própria
   plataforma, videoaulas, exercícios e materiais de fontes gratuitas (Khan Academy, Brasil Escola, INEP),
   as habilidades fundamentais a reforçar, cronograma semanal e um atalho "Treinar" que abre um simulado
   daquele conteúdo ou habilidade.

**Público-alvo:** quem se prepara para o ENEM de forma autônoma, sem cursinho ou professor orientando o
que estudar (concluintes do ensino médio, muitas vezes trabalhando, e quem vai refazer a prova),
sobretudo sem acesso a plataformas pagas.

### O que a personalização é, e o que não é

Este é o ponto de escopo mais importante do projeto, e a monografia insiste nele:

- É **personalização baseada em desempenho**: o histórico de respostas decide quais conteúdos aparecem,
  em que ordem e com quais materiais.
- **Não diagnostica a causa do erro, mas dá indícios.** Na versão avaliada, o sistema sabia apenas *em que
  conteúdo* o estudante erra. Desde dezembro de 2026, ele também aponta **habilidades fundamentais** (ler
  gráficos, interpretar textos, fazer contas…) em que o estudante acerta menos do que a TRI prevê para a
  proficiência dele. Isso é um indício estatístico, não um diagnóstico da causa: a associação das questões às
  habilidades é automática e não foi revisada à mão (veja [DIAGNOSTICO.md](DIAGNOSTICO.md)).
- **Não é adaptativo.** As questões de um simulado não mudam conforme as respostas, e o plano não se
  reajusta conforme o estudante o cumpre.
- **Não há evidência de melhora da aprendizagem.** As avaliações mediram percepção numa única sessão. Não
  escreva no app nem na documentação que o EstudEnem "melhora a nota".

No ciclo de Learning Analytics de Elias (2011), a versão avaliada cobria **seleção, captura, agregação e
relato, e uso** dos dados; **predição e refinamento** não estavam implementados. Desde dezembro de 2026 a
**predição é parcial**: um modelo de Bayesian Knowledge Tracing estima a probabilidade de domínio de cada
conteúdo, e é ela que ordena o plano. O refinamento (reajustar o modelo com o resultado das intervenções)
continua fora.

### Métricas de desempenho

| Métrica | Definição |
|---|---|
| Taxa de acerto por área | Questões corretas ÷ respondidas, por área |
| Taxa de acerto por conteúdo | Idem, por conteúdo específico |
| Evolução temporal | Taxa de acerto ao longo de simulados consecutivos |
| Índice de dificuldade por conteúdo | Erros ÷ questões respondidas no conteúdo, no histórico acumulado |
| Tempo médio por questão | Registrado durante o simulado |
| Nota estimada pela TRI | Proficiência por área na escala do ENEM, com erro-padrão |

Questões em branco contam como erro, como no ENEM.

### A nota pela TRI

- Modelo logístico unidimensional de **três parâmetros** (discriminação, dificuldade, acerto casual), com
  os parâmetros oficiais dos itens divulgados pelo INEP nos microdados.
- Proficiência estimada por **EAP** (média a posteriori), com priori normal padrão e 40 pontos de quadratura.
- Conversão para a escala do ENEM por uma transformação linear por área e edição, estimada por regressão
  com as notas oficiais de 3.000 participantes por área. **Erro quadrático médio de 0,03 ponto** em relação
  à nota oficial, equivalente ao arredondamento do INEP.
- **Controle de qualidade:** em seis áreas (2017 CH, CN e MT; 2018 CN; 2019 MT; 2020 LC) os parâmetros
  publicados pelo INEP não reproduzem a nota oficial (erro de 14 a 60 pontos), embora o gabarito confira.
  Essas áreas ficam sem nota TRI naquela edição; as questões continuam valendo para acertos e para o índice.
- Um teste automatizado confere a nota de 264 participantes reais (12 por área com escala em cada edição),
  com tolerância de 0,2 ponto.
- Itens que o INEP excluiu da nota continuam respondíveis, mas não entram no cálculo.
- **Cuidado de leitura:** em simulados curtos a estimativa puxa para perto de 500 pontos (efeito da
  priori) e o erro-padrão cresce. A nota de um simulado parcial é uma estimativa da proficiência na área,
  não a nota que o estudante tiraria na prova completa.

Detalhes e validação em [backend/tools/enem-import/README.md](../backend/tools/enem-import/README.md).

### O banco de questões

- Provas do **ENEM de 2017 a 2023**, as edições no formato atual com texto em fontes públicas:
  **1.270 questões**, as 180 de cada prova e, em 2022 e 2023, as 5 da segunda língua estrangeira. De 2017
  a 2021 não há as questões de inglês (nenhuma fonte pública tem o texto delas). 2024 ficou de fora: a única
  fonte textual é a versão para ledor, com a matemática escrita por extenso.
- Enunciados, alternativas e imagens da API pública enem.dev, completados pelo conjunto de dados da
  Maritaca AI (inglês de 2022 e 2023) e por questões transcritas dos cadernos oficiais. Gabarito, habilidade
  e parâmetros da TRI vêm dos microdados do INEP. As alternativas de 2022 e 2023 foram conferidas com os
  cadernos oficiais.
- Classificação pela **BNCC**: 4 áreas, 13 componentes curriculares e **79 objetos de conhecimento** (cada um
  com código, unidade temática, habilidades EM13 e resumo). A reclassificação usa a habilidade do INEP, o
  conteúdo anterior e palavras-chave (`classificar_bncc.py`); as 37 correções manuais de 2022 da versão
  anterior foram levadas em conta, mas a nova classificação ainda não foi revista à mão.
- **Matriz Q:** cada questão também é associada às habilidades fundamentais que exige (12, como leitura de
  gráficos, cálculo e argumentação) e aos eixos cognitivos do ENEM: 2.970 associações, 1,34 habilidade por
  questão em média. Mesma ressalva: automática, sem revisão manual.
- No simulado, o estudante sorteia questões entre todas as edições ou escolhe uma edição; com 180 questões,
  faz a prova inteira na ordem do caderno.
- Gerado pelo importador em Python (`backend/tools/enem-import/`) como script SQL e carregado por
  migration. As imagens ficam em `backend/src/Estudenem.Api/wwwroot/midia/`.

### Arquitetura

```
Navegador ──► Nginx (SPA Angular + proxy reverso) ──► API ASP.NET Core 8 ──► PostgreSQL 16
                       /api, /midia, /health                EF Core + migrations
```

- **Frontend** ([repositório](https://github.com/joao-paulo-yudi/StudyENEM-frontend), submódulo `frontend/`):
  Angular 17 com componentes standalone e signals, rotas carregadas sob demanda e protegidas por guarda de
  autenticação, um serviço de API por recurso, gráficos com Chart.js e navegação no topo da tela.
- **Backend** ([repositório](https://github.com/joao-paulo-yudi/StudyENEM-backend), submódulo `backend/`):
  API REST em C# em quatro camadas (Clean Architecture): **Domain** com as entidades e as regras puras
  (`TriScorer`, `PerformanceCalculator`, `FoundationalSkillDiagnosis`, `KnowledgeTracing`, `QuestionSelector`,
  `StudyPlanner`, `StudyResourceRecommender`),
  **Application** com os casos de uso e os DTOs, **Infrastructure** com EF Core, segurança e carga de
  demonstração, e **Api** com controladores finos, erros em ProblemDetails e limite de tentativas no login.
  Testes xUnit em `tests/Estudenem.Tests`.
- **Banco:** 12 entidades do DER em três grupos: atividade do estudante (`usuario`, `simulado`, `resposta`,
  `resultado`), banco de questões (`area`, `disciplina`, `conteudo`, `habilidade`, `questao`,
  `alternativa`) e apoio às análises (`escala_tri`, `recurso`), mais `componente` e `questao_componente`
  (matriz Q), criadas depois da monografia. Nomes de tabelas e colunas em português.
- **Aulas:** 91 textos em Markdown (`Estudenem.Infrastructure/Materials/Conteudo/`), embutidos no assembly
  e servidos em `/api/materials`.
- **Segurança:** JWT assinado com HMAC-SHA256 (expira em 8 h), senhas com PBKDF2-SHA256 e sal, login com
  Google pelo Google Identity Services (o backend valida o token), credenciais em variáveis de ambiente.
- **Implantação:** Docker Compose com três serviços (banco, API, frontend), imagens em múltiplos estágios e
  *health checks* encadeados. O Nginx é a entrada única, então não há CORS em produção.

### Estado dos requisitos

Os 11 requisitos funcionais da monografia (RF01–RF11) estão implementados. Dos não funcionais:

| RNF | Situação |
|---|---|
| RNF01 Responsivo em desktop e celular | Parcial: as avaliações cobriram só a versão web em computador |
| RNF02 Páginas em até 5 s | Atendido |
| RNF03 Autenticação por JWT | Atendido |
| RNF04 50 usuários simultâneos | Não verificado (sem teste de carga) |
| RNF05 Boas práticas e Git | Atendido |
| RNF06 Dados seguros, credenciais fora do código | Atendido |

### Depois da monografia

A monografia descreve a versão avaliada em outubro de 2026. Desde então, o repositório recebeu
(dezembro de 2026):

- **LGPD:** Política de Privacidade, Termos de Uso, Política de Cookies e página Sobre; aceite com faixa
  etária no cadastro (13 a 17 anos com autorização do responsável; menores de 13 bloqueados); aviso de
  cookies; o script do Google só carrega com permissão; tela **Conta e privacidade** com cópia dos dados em
  JSON e exclusão da conta. Detalhes e pendências em [CONFORMIDADE.md](CONFORMIDADE.md).
- **Acessibilidade:** contraste AA, navegação por teclado, foco visível, descrições para leitores de tela.
- **Textos:** removidas afirmações que os resultados não sustentam ("Horas estudadas", "Recomendação
  inteligente", promessa de melhora da média).
- **Processo:** fluxo `main` ← `develop` ← branches de trabalho, Conventional Commits em português e PRs
  obrigatórios ([CONTRIBUTING.md](../CONTRIBUTING.md)).
- **Sugestão da banca: dificuldades além do conteúdo** (detalhes em [DIAGNOSTICO.md](DIAGNOSTICO.md)):
  - categorias trocadas pelas da **BNCC** (trabalho futuro 4);
  - **matriz Q** com 12 habilidades fundamentais e os 5 eixos cognitivos, e diagnóstico pelo **resíduo da TRI**
    (acerto observado × esperado para a proficiência do estudante), com evolução ao longo do tempo
    (trabalho futuro 3, "indicadores por habilidade e por tipo de suporte");
  - **domínio estimado** por Bayesian Knowledge Tracing (KT-IDEM), que passa a ordenar o plano;
  - **91 aulas próprias**, uma por objeto de conhecimento e uma por habilidade, ligadas ao plano;
  - página pública **Como funciona** (`/como-funciona`), que explica LA, TRI, BNCC, o diagnóstico e o
    processo de criação.

  Nada disso passou pelas avaliações da monografia: são funcionalidades novas, sem evidência de uso.

Observação: as avaliações da monografia tiveram só participantes com 18 anos ou mais, por exigência do
Comitê de Ética. O app agora aceita adolescentes a partir de 13 anos com autorização do responsável, mas
esse público nunca avaliou a plataforma.

### Limitações conhecidas (não "conserte" sem discutir)

1. **O índice de dificuldade ignora o tamanho da amostra.** Um erro em uma questão (índice 1,00) empata com
   quinze erros em quinze questões. A monografia propõe uma estimativa suavizada, `d = (e + k·p) / (n + k)`.
   **Situação (dezembro de 2026):** o índice continua calculado e exibido exatamente como na monografia. O que
   mudou é a **ordenação do plano**, que agora usa o domínio estimado pelo Bayesian Knowledge Tracing: ele leva
   em conta quantas questões foram respondidas, a dificuldade TRI de cada uma e a ordem das respostas, e
   conteúdos com menos de três respostas aparecem como "poucas respostas". Isso **altera o comportamento
   avaliado no TCC** (a prioridade não é mais o índice bruto); se a banca preferir, a ordenação antiga volta
   chamando `StudyPlanner.BuildItems` sem o domínio (`mastery: null`) no `StudyPlanService`: o planejador cai
   no índice de dificuldade e nas faixas originais (`FromDifficulty`).
2. **O índice não explica o erro.** **Situação (dezembro de 2026):** parcialmente resolvida pela matriz Q e
   pelo diagnóstico de habilidades fundamentais ([DIAGNOSTICO.md](DIAGNOSTICO.md)), que separam dificuldade de
   leitura (texto, gráfico, tabela, mapa, imagem), de matemática básica e de raciocínio da lacuna de conteúdo.
   A associação questão → habilidade é automática (palavras-chave, habilidade do INEP e imagens) e ainda não
   foi revisada à mão nem validada com especialistas.
3. **Banco incompleto:** sete edições (2017 a 2023), sem o inglês de 2017 a 2021 e sem nota TRI em seis
   áreas; a classificação por conteúdo só foi revista à mão em 2022.
4. **Celular fora das avaliações**, embora a persona use o celular como dispositivo principal.
5. **Público avaliado ≠ público-alvo:** ninguém nas avaliações estava se preparando para o ENEM.
6. **571 imagens** de questões (99 delas de 2022) ainda sem descrição em texto (acessibilidade).

---

## Parte 2 — Resumo da monografia

### Questão de pesquisa

> Em que medida uma plataforma web fundamentada em Learning Analytics, desenvolvida segundo o Design
> Centrado no Usuário, é percebida por especialistas e por potenciais usuários como utilizável e útil para
> apoiar a identificação de dificuldades de aprendizagem e a organização dos estudos para o ENEM?

O efeito sobre a aprendizagem fica **fora** da questão: exigiria um estudo longitudinal.

### Capítulo 1 — Introdução

Apresenta o ENEM (SISU, ProUni, FIES), o problema da falta de ferramentas acessíveis que integrem simulado,
análise de desempenho e planejamento, e a justificativa: a avaliação deve ser diagnóstica e formativa
(Luckesi, 2011); a TRI torna o total de acertos um mau estimador da nota; os trabalhos relacionados mostram o
resultado sem convertê-lo em estratégia de estudo (Matcha et al., 2020); e as soluções mais completas são
pagas. Os objetivos específicos incluem revisão bibliográfica, requisitos, banco de questões, métricas,
dashboards em Angular, cálculo pela TRI e as duas avaliações, aprovadas pelo Comitê de Ética do IFSP
(Resolução CNS nº 466/2012).

### Capítulo 2 — Conceitos e fundamentos

- **ENEM:** criado em 1998, reformulado em 2009 com o SISU; quatro cadernos de 45 questões e redação; nota
  pela TRI.
- **Learning Analytics:** medição, coleta, análise e comunicação de dados de aprendizagem para compreender
  e aprimorar o ensino (Elias, 2011). Distinção em relação à mineração de dados educacionais; ciclo de sete
  processos de Elias; personalização × adaptação (Sahin; Yurdugül, 2020). Aqui fica delimitado o conceito de
  *personalização baseada em desempenho*.
- **Dashboards (LADs):** exibições interativas, históricas e analíticas (Verbert et al., 2013); o LAPA (Park;
  Jo, 2015) mostra que a satisfação depende da compreensão das visualizações e que exibir dados não garante
  efeito sobre o desempenho.
- **Avaliação:** avaliação heurística com as 10 heurísticas de Nielsen (1994), de 3 a 5 avaliadores e
  severidade de 0 a 4; e o TAM/TAM3 (Davis, 1989; Venkatesh; Bala, 2008), com o instrumento adaptado de Moura,
  Martinelli e Zaina (2024): escala Likert de 4 pontos, sem ponto neutro, e perguntas abertas por constructo.

### Capítulo 3 — Levantamento bibliográfico

Busca entre março e maio de 2026 no Google Acadêmico, na ACM Digital Library e na SOL/SBC, com dois eixos
de termos (Learning Analytics/personalização × ENEM/apoio ao estudo), publicações de 2010 a 2026. Foram
selecionados 11 trabalhos, mais as 2 obras de referência dos métodos, num total de 13. Limitação declarada:
o número de resultados descartados em cada etapa não foi registrado.

Trabalhos relacionados comparados: Rosa (2023, UFOP), SimuLab (Rezende; Lopes, 2025, UFRRJ),
SIMULA-ENADE (Oliveira et al., 2023), Franco et al. (2020) e Questione (Barbosa; Carvalho, 2020). Nenhum
combina Learning Analytics, Design Centrado no Usuário e geração automática de plano de estudos. Eles usam
a taxa bruta de acertos, entregam o resultado como relatório e não relatam o processo de design.

**Lacuna declarada:** faltam evidências sobre como o público do ENEM percebe um painel que converte o
diagnóstico (calculado com o modelo de pontuação do próprio exame) em plano de estudos acionável, e sobre
os obstáculos de interface dessa conversão.

### Capítulo 4 — Arquitetura da solução

Metodologia em **duas rodadas do UCD** (Pesquisa, Ideação, Prototipação e Avaliação), mais a pesquisa do
estado da arte e a comunicação dos resultados.

- **1º ciclo:**
  - requisitos (11 funcionais, 6 não funcionais);
  - persona e jornada do usuário, a partir da literatura e de observações informais no campus;
  - modelo de dados (DER com 12 entidades), banco de questões e métricas;
  - protótipos de alta fidelidade já em Angular: login, seleção e execução de simulado, dashboard e plano
    de estudos;
  - **planejamento** dos instrumentos das duas avaliações, revisados pela orientadora e sem piloto.
- **2º ciclo:**
  - implementação completa e entrada da TRI (RF11) e do login com Google;
  - publicação a partir do ambiente de desenvolvimento por túnel de rede, num ambiente de avaliação isolado;
  - contas de demonstração com histórico idêntico e reinicialização dos dados entre participantes;
  - registro das duas limitações do índice de dificuldade.
- **Condução:** os dois estudos aconteceram em outubro de 2026, de forma remota e assíncrona, com aprovação
  do CEP-IFSP (Resoluções CNS 466/2012 e 510/2016).

### Capítulo 5 — Resultados

**Avaliação heurística** (10 convidados, 5 respostas, 1 descartada por preenchimento não sério, **n = 4**,
todos desenvolvedores e 3 sem familiaridade com as heurísticas):

- as 24 execuções de tarefa foram concluídas; 20,8% com dificuldade, concentrada na T1 (ler o desempenho
  a partir da tela inicial);
- 12 registros de violação; a **H1 (visibilidade do estado do sistema)** é a única com convergência entre
  avaliadores (3 citações na T1);
- severidade máxima **2** e média 0,62; nenhum problema grave ou catastrófico;
- **PU1:** a tela inicial não mostra se a nota estimada subiu ou caiu nem o conteúdo mais difícil; o
  avaliador chegou à tela Desempenho por acaso. Oportunidades de melhoria: atalho do cronograma para o
  conteúdo (OM1), filtro por matéria e assunto no plano (OM2) e cronograma editável (OM3);
- visualizações consideradas claras e o plano considerado compreensível e acionável pelos quatro avaliadores.

**Avaliação com potenciais usuários (TAM3)**, aplicada entre 22 e 28 de outubro de 2026, após uma
apresentação na IFCIÊNCIA 2026. Foram 14 respostas: 1 sem consentimento e 2 de quem não conseguiu acessar,
restando **n = 11**, todos com 18 anos ou mais e nenhum em preparação ativa para o exame.

| Constructo | Média (1–4) | Concordância |
|---|---|---|
| Utilidade percebida | **3,76** | 100% |
| Facilidade de uso percebida | 3,58 (3,75 sem o item E2) | 90,9% |
| Intenção de uso futuro | 3,42 | 81,8% |
| **Geral (143 respostas)** | 3,62 | **92,3%** |

- O item **E2** ("exige pouco esforço mental") foi provavelmente lido ao contrário por causa da construção
  negativa: correlação item-total de +0,04, e o alfa do constructo sobe de 0,58 para 0,88 sem ele. Foi
  tratado como falha do instrumento.
- Alfa de Cronbach: 0,92 (utilidade), 0,77 (intenção) e 0,87 no geral.
- **Intenção:** recomendar a outros (I3 = 3,82) é bem mais alto do que usar o sistema pessoalmente
  (I1 = 3,09), o que é coerente com uma amostra que não está se preparando para o exame.
- Nas respostas abertas, o valor citado é o **diagnóstico**, saber o que estudar (6 de 11), e não o
  simulado em si. Uma sugestão pedia algo que o plano já faz, outro indício do problema de visibilidade.

**Leitura conjunta:** os dois estudos convergem em três pontos: a interface não impõe barreira, o ponto
frágil é encontrar a informação a partir da tela inicial (PU1 e o item E4 = 3,55) e o valor central é o
diagnóstico. O que os dados **sustentam**: ausência de problemas graves de usabilidade, o ponto frágil na
tela inicial e utilidade percebida. O que **não sustentam**: adoção por estudantes em preparação, melhora
da aprendizagem, identificação das causas das dificuldades, confirmação do TAM3 e generalização para todo o
público-alvo.

**Lições aprendidas:**
- escrever os itens dos questionários em forma afirmativa e exigir a descrição do problema sempre que uma
  heurística for marcada;
- publicar em infraestrutura dedicada, com credenciais individuais;
- verificar a elegibilidade dos participantes antes da coleta.

### Capítulo 6 — Conclusão

A resposta à questão de pesquisa é **positiva no plano da percepção**: a plataforma é compreendida sem
instrução e percebida como útil, com o ponto frágil no acesso à informação a partir da tela inicial. O
efeito sobre a aprendizagem não foi medido.

**Contribuições:**
- um artefato que operacionaliza o ciclo de Learning Analytics com indicadores pela TRI e com os microdados
  do INEP, convertendo o diagnóstico em plano de estudos acionável;
- evidência inicial de que é essa conversão que o público valoriza;
- a documentação do processo de design, como recomendam Bodily e Verbert (2017).

**Trabalhos futuros:**
1. Corrigir o PU1: variação da nota e conteúdo mais difícil na tela inicial, ou um atalho para o painel de
   desempenho.
2. Dar mais controle ao estudante: filtro e busca por matéria e assunto no plano, e cronograma editável.
3. Melhorar dados e indicadores:
   - incluir outras edições do ENEM, com a escala da TRI calibrada para cada uma;
   - usar o índice suavizado;
   - calcular indicadores por habilidade e por tipo de suporte da questão.
4. Alinhar a classificação das questões e as recomendações à BNCC.
5. Fazer uma avaliação longitudinal com estudantes em preparação, inclusive no celular, medindo:
   - uso;
   - adesão ao plano;
   - aprendizagem: variação da TRI e queda do índice nos conteúdos priorizados;
   - autorregulação;
   - e repetindo o TAM3 ao final.

### Declaração de uso de IA

A monografia declara (Apêndice C) que a IA generativa foi usada apenas na revisão gramatical e ortográfica
do texto.

---

## Glossário rápido

| Termo | Significado aqui |
|---|---|
| Learning Analytics (LA) | Uso de dados de aprendizagem para compreender e apoiar o estudo |
| LAD | *Learning Analytics Dashboard*, o painel de desempenho voltado ao estudante |
| TRI | Teoria de Resposta ao Item, o modelo de correção do ENEM |
| EAP | *Expected a Posteriori*, o método de estimativa da proficiência |
| Índice de dificuldade | Proporção de erros do estudante num conteúdo (não é a dificuldade do item) |
| UCD | *User-Centered Design* (Design Centrado no Usuário) |
| TAM3 | *Technology Acceptance Model 3*: facilidade de uso, utilidade e intenção de uso |
| PU1 | O problema de visibilidade da tela inicial, achado central da avaliação heurística |
| CEP-IFSP | Comitê de Ética em Pesquisa do IFSP, que aprovou as avaliações |
| BNCC | Base Nacional Comum Curricular; aqui, a taxonomia área → componente → objeto de conhecimento |
| Habilidade fundamental | Competência transversal exigida pela questão (ler gráfico, calcular, argumentar…), independente do conteúdo |
| Matriz Q | Tabela que associa cada questão às habilidades que ela exige (Tatsuoka, 1983) |
| Resíduo da TRI | Diferença entre a taxa de acerto observada e a esperada pela TRI para a proficiência do estudante |
| BKT / KT-IDEM | *Bayesian Knowledge Tracing*, modelo que estima a probabilidade de domínio a partir da sequência de respostas; a variante IDEM usa a dificuldade de cada item |
