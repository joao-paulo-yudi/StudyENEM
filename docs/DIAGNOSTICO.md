# Diagnóstico além do conteúdo: BNCC, habilidades fundamentais e domínio estimado

A banca do TCC sugeriu avaliar o estudante não só pelo **conteúdo** das questões, mas também por dificuldades
mais fundamentais: interpretar textos, ler gráficos, fazer contas básicas. Este documento descreve o que foi
implementado em resposta (dezembro de 2026), os métodos usados, as decisões tomadas e o que ainda falta validar.

Resumo do contexto do projeto em [CONTEXTO.md](CONTEXTO.md). A explicação para estudantes está na página pública
`/como-funciona` da plataforma.

---

## 1. Visão geral

| Peça | O que faz | Onde está |
|---|---|---|
| Taxonomia BNCC | Substitui as disciplinas e conteúdos da Matriz de Referência por **área → componente curricular → objeto de conhecimento** (4 áreas, 13 componentes, 79 objetos), com código, unidade temática e habilidades EM13 | `tools/enem-import/taxonomia_bncc.py`, migration `TaxonomiaBncc` |
| Matriz Q | Associa cada questão às **habilidades fundamentais** que ela exige (12) e ao **eixo cognitivo** do ENEM (5) | `tools/enem-import/classificar_bncc.py`, tabelas `componente` e `questao_componente` |
| Diagnóstico pelo resíduo da TRI | Compara os acertos do estudante em cada habilidade com o que a TRI prevê para a proficiência dele | `Domain/Analytics/FoundationalSkillDiagnosis.cs`, `GET /api/diagnosis` |
| Domínio estimado (BKT) | Estima a probabilidade de domínio de cada conteúdo a partir da sequência de respostas; ordena o plano | `Domain/Analytics/KnowledgeTracing.cs` |
| Aulas próprias | 91 aulas (79 objetos + 12 habilidades), ligadas ao plano e ao diagnóstico | `Infrastructure/Materials/Conteudo/*.md`, `GET /api/materials` |
| Telas | Aba **Habilidades fundamentais** em Desempenho, seção **Habilidades a reforçar** no Plano, **Materiais** e **Como funciona** | `frontend/src/app/features/` |

Fluxo:

```
questão ──(classificar_bncc.py)──► objeto da BNCC + habilidades fundamentais (matriz Q)
                                          │
respostas do estudante ──► θ por área (TRI/EAP) ──► P(acerto) esperada por questão
                                          │
             ┌────────────────────────────┴───────────────────────────┐
   resíduo por habilidade (observado × esperado)        BKT por conteúdo (domínio 0–1)
             │                                                        │
   dificuldade / atenção / ponto forte                  prioridade alta / média / baixa
             └──────────────► plano de estudos: aulas + treino focado ◄┘
```

---

## 2. Taxonomia da BNCC

A BNCC do Ensino Médio organiza a aprendizagem por **áreas** e **competências específicas**, com habilidades
codificadas (EM13LGG101, EM13MAT314…). Ela não lista "conteúdos" como a Matriz de Referência do ENEM; por isso a
plataforma usa uma taxonomia em quatro níveis, compatível com as duas:

| Nível | Exemplo | Tabela |
|---|---|---|
| Área do conhecimento | Matemática e suas Tecnologias | `area` (a sigla do INEP continua como chave, porque a TRI é por área do ENEM) |
| Componente curricular | Matemática | `disciplina` |
| Unidade temática | Números | `conteudo.unidade_tematica` |
| Objeto de conhecimento | MAT-PRO — Razão, proporção e regra de três (EM13MAT314, EM13MAT103) | `conteudo` (código, habilidades da BNCC, resumo) |

**Reclassificação** (`classificar_bncc.py`): em Linguagens, a habilidade do INEP define o objeto; nas demais
áreas, parte-se da classificação anterior (que já incluía a revisão manual de 2022) e, quando um conteúdo antigo
foi dividido em objetos mais específicos, palavras-chave escolhem o sucessor. Simulados e fontes de estudo
ligados à taxonomia anterior foram levados para a nova. O script SQL gerado confere, no fim, que nenhuma questão
ficou sem objeto da BNCC; se ficar, a migration falha e é desfeita.

---

## 3. Matriz Q das habilidades fundamentais

A **matriz Q** (Tatsuoka, 1983) é a base dos modelos de diagnóstico cognitivo: uma tabela questões × atributos em
que cada célula diz se a questão exige o atributo. Aqui, os atributos são competências transversais, que não
dependem do conteúdo:

| Grupo | Código | Habilidade | Questões |
|---|---|---|---|
| Leitura e representações | LEITURA | Leitura e interpretação de texto | 353 |
| | GRAFICO | Leitura de gráficos | 71 |
| | TABELA | Leitura de tabelas e quadros | 73 |
| | MAPA | Leitura de mapas | 19 |
| | IMAGEM | Leitura de imagens e linguagem não verbal | 373 |
| Matemática básica | CALCULO | Cálculos e operações básicas | 264 |
| | PROPORCAO | Proporção e porcentagem | 121 |
| | UNIDADES | Grandezas, unidades e conversões | 89 |
| | ALGEBRA | Modelagem algébrica e fórmulas | 81 |
| | ESPACIAL | Visualização espacial e geometria | 90 |
| Raciocínio | ARGUMENTACAO | Análise de argumentos e pontos de vista | 123 |
| | EXPERIMENTO | Interpretação de experimentos e método científico | 43 |

Cada questão recebe também um dos 5 **eixos cognitivos** da Matriz de Referência do ENEM (dominar linguagens,
compreender fenômenos, enfrentar situações-problema, construir argumentação, elaborar propostas), deduzido do
verbo da sua habilidade. São 2.970 associações no total, com média de 1,34 habilidade fundamental por questão.

**Como as habilidades são atribuídas.** Regras explicáveis, que olham a **estrutura** da questão (tamanho do
texto-base, Texto I/II, tabelas em Markdown, imagens no enunciado ou nas alternativas, alternativas numéricas ou
algébricas, unidades de medida), as **palavras** do enunciado ("gráfico", "escala", "hipótese", "tese"…), a
**habilidade do INEP** e o **objeto de conhecimento**. As regras estão em `habilidades_fundamentais()` no
classificador e são descritas em [backend/tools/enem-import/README.md](../backend/tools/enem-import/README.md#bncc-e-matriz-q).

> **Limitação principal:** a matriz Q é automática e **não foi revisada à mão nem validada por especialistas**.
> Os modelos de diagnóstico cognitivo pressupõem uma matriz Q definida por especialistas; uma revisão por
> professores (ou ao menos de uma amostra, com `classificar_bncc.py --amostra N`) é o próximo passo antes de
> usar os resultados como evidência.

---

## 4. Diagnóstico pelo resíduo da TRI

### A ideia

A taxa bruta de acerto numa habilidade engana: quem erra muitas questões com gráfico pode estar errando porque
elas são difíceis, ou porque vai mal na área inteira. O diagnóstico isola a dificuldade **específica**: compara os
acertos do estudante nas questões que exigem a habilidade com os acertos que **o próprio nível dele** prevê para
**aquelas questões**. É a ideia da análise de subescores e do método do espaço de regras (*rule space*, Tatsuoka,
1983), que comparam o padrão de respostas com o previsto pela TRI.

### O cálculo

1. **Proficiência por área.** θ estimado por EAP (o mesmo cálculo da nota), com a resposta mais recente de cada
   questão.
2. **Probabilidade esperada de cada questão.** P = c + (1 − c) / (1 + e^(−a(θ − b))), com os parâmetros oficiais
   do item. Itens sem parâmetros (excluídos pelo INEP) usam a taxa de acerto do estudante na área, suavizada:
   (acertos + 1) / (n + 2).
3. **Para cada habilidade k**, nas questões que a exigem:
   - O = acertos observados; E = Σ P; V = Σ P·(1 − P);
   - **diferença** = (O − E) / n, em pontos percentuais;
   - **resíduo padronizado** z = (|O − E| − 0,5) / √V com o sinal de O − E (correção de continuidade de Yates).
4. **Classificação**, exigindo ao mesmo tempo significância estatística e importância prática:

| Situação | Critério |
|---|---|
| Poucos dados | menos de 5 questões respondidas com a habilidade |
| Dificuldade | z ≤ −1,28 (abaixo do esperado com 90% de confiança, unilateral) **e** diferença ≤ −8 p.p. |
| Atenção | z ≤ −0,67 (75% de confiança) **e** diferença ≤ −4 p.p. |
| Ponto forte | z ≥ 1,28 **e** diferença ≥ 8 p.p. |
| Dentro do esperado | os demais casos |

**Exemplo.** Um estudante que vai bem em Matemática respondeu 12 questões com gráfico, cada uma com 70% de chance
de acerto para o nível dele. A TRI previa E = 8,4 acertos; ele acertou O = 5 (42%). Diferença de −28 p.p.;
V = 12 × 0,7 × 0,3 = 2,52; z = −(3,4 − 0,5)/√2,52 ≈ −1,83 → **dificuldade** em leitura de gráficos, mesmo indo bem
na área.

### Evolução ao longo do tempo

O diagnóstico é recalculado com as respostas dadas até o fim de cada um dos 15 simulados mais recentes. O gráfico
de evolução mostra a diferença (observado − esperado) de cada habilidade; a linha do zero é o esperado. Assim o
estudante vê se uma habilidade trabalhada deixou de estar abaixo do esperado.

### Por que este método

- **Consolidado:** TRI de 3 parâmetros (a mesma do ENEM, já validada contra notas oficiais), matriz Q e análise
  de resíduos são técnicas estabelecidas em psicometria.
- **Explicável:** cada resultado se traduz numa frase ("você acertou 42%; para o seu nível, o esperado era 70%").
- **Sem treinamento com dados de terceiros:** a plataforma não tem base de estudantes para treinar modelos
  como DINA/G-DINA ou redes neurais; o resíduo usa só os parâmetros oficiais do INEP e as respostas do próprio
  estudante.
- **Robusto a amostras pequenas:** o limiar duplo (z e diferença) e o mínimo de 5 questões evitam alarmes com
  poucas respostas.

---

## 5. Domínio estimado por Bayesian Knowledge Tracing

O plano de estudos precisava de uma medida de desempenho **ao longo do período**, que considerasse a quantidade
de respostas, a dificuldade de cada questão e o tempo desde a última prática. Foi usado o **Bayesian Knowledge
Tracing** (Corbett; Anderson, 1995), na variante **KT-IDEM** (Pardos; Heffernan, 2011), em que o acerto casual e o
descuido dependem do item.

A cada resposta, a probabilidade de domínio P(L) é atualizada pelo teorema de Bayes e depois pela transição de
aprendizagem:

```
acerto: P(L | acerto) = P(L)·(1 − s) / [P(L)·(1 − s) + (1 − P(L))·g]
erro:   P(L | erro)   = P(L)·s       / [P(L)·s       + (1 − P(L))·(1 − g)]
depois: P(L) ← P(L | resposta) + (1 − P(L | resposta))·T
```

| Parâmetro | Valor | Origem |
|---|---|---|
| P(L₀) domínio inicial | 0,3 | suposição conservadora |
| T aprendizagem por questão corrigida | 0,1 | valor típico da literatura de BKT |
| g acerto casual | P(acerto) de quem está em θ = −1 (≈ 400 pontos) | TRI do item |
| s descuido | 1 − P(acerto) de quem está em θ = +1 (≈ 600 pontos) | TRI do item |
| g, s sem parâmetros TRI | 0,2 e 0,3 | 1 em 5 alternativas; descuido moderado |
| Limite de g e s | no máximo 0,3 cada | evita o modelo degenerado (Baker; Corbett; Aleven, 2008) |
| Esquecimento | só o domínio acima de P(L₀) volta em direção a P(L₀), com meia-vida de 90 dias | |
| Evidência insuficiente | menos de 3 respostas | sinalizado como "poucas respostas" e no máximo prioridade média |

Assim, acertar uma questão fácil prova pouco e errar uma muito difícil pesa pouco. Um conteúdo dominado há meses e
nunca revisto volta a subir no plano.

Dois cuidados evitam conclusões erradas:

- **Esquecimento só para baixo.** O esquecimento puxa o domínio de volta ao valor inicial apenas quando ele está
  acima desse valor. Sem esse cuidado, um conteúdo com muitos erros antigos "subiria" até 30% só com o passar do
  tempo, como se o estudante tivesse aprendido sem estudar.
- **Limite no chute e no descuido.** Com g ou s altos, errar passa a ser compatível com dominar (o modelo
  degenerado descrito por Baker, Corbett e Aleven, 2008), e 16 erros em 16 questões chegavam a 36% de domínio.
  Com os dois limitados a 0,3, errar sempre nunca aumenta o domínio estimado.

**Prioridade no plano:** alta abaixo de 40% de domínio, média abaixo de 70%, baixa a partir de 70%. Um conteúdo
com menos de 3 respostas fica no máximo em prioridade média, porque a estimativa ainda reflete mais o valor inicial
do que o estudante. Os itens são ordenados primeiro pela faixa de prioridade e, dentro dela, por 1 − domínio, para
que um item de prioridade média nunca apareça acima de um de prioridade alta. O **índice de dificuldade** da monografia continua calculado e exibido em cada item.

> **Decisão que altera o comportamento avaliado no TCC.** Na versão avaliada, o plano era ordenado pelo índice
> de dificuldade bruto. A troca resolve a limitação 1 do [CONTEXTO.md](CONTEXTO.md) (o índice ignora o tamanho da
> amostra) de forma mais completa que o índice suavizado proposto na monografia, mas muda um resultado discutido
> no texto. Para voltar à ordenação original, basta chamar `StudyPlanner.BuildItems` sem o domínio.

---

## 6. Plano de estudos e aulas próprias

- Cada conteúdo do plano mostra o domínio estimado, o índice de dificuldade, a **aula do EstudEnem** daquele
  objeto, as fontes externas e o botão **Treinar** (simulado focado no objeto).
- A seção **Habilidades a reforçar** lista as habilidades em dificuldade ou atenção, com a aula da habilidade e
  um **treino focado**: um simulado só com questões que exigem aquela habilidade (`simulado?skill=GRAFICO`).
- O cronograma semanal inclui até 2 sessões de prática de habilidade, de 30 minutos.

**As aulas** (91 arquivos Markdown) seguem a mesma estrutura, pensada para estudo autônomo: *O que você vai
aprender*, *A ideia central*, *Conceitos essenciais*, *Exemplo resolvido*, *Como cai no ENEM*, *Erros comuns*,
*Resumo para revisar* (quadro), uma dica, e *Pratique* (3 exercícios com respostas). Todos os exemplos são
originais; as fórmulas usam notação Unicode. Cada arquivo tem um cabeçalho com código, título, tipo, área,
componente, unidade temática, habilidades da BNCC, tempo estimado e resumo. As aulas são públicas (`/materiais`),
renderizadas também no servidor para os buscadores, e o teste `MaterialCatalogTests` garante que todo objeto da
BNCC e toda habilidade fundamental tenha a sua.

> As aulas foram redigidas com apoio de IA generativa e revisadas pelo autor do código, mas **não passaram por
> revisão de professores** de cada componente. Isso deve ser declarado na monografia (Apêndice C) e é um
> trabalho futuro.

---

## 7. API

```
GET /api/diagnosis          # (autenticado) diagnóstico das habilidades fundamentais
GET /api/materials          # (público) índice das aulas
GET /api/materials/{codigo} # (público) aula completa em Markdown
GET /api/studyplan          # (autenticado) plano, agora com domínio estimado e habilidades a reforçar
```

`DiagnosisDto`: `answeredQuestions`, `priorities` (habilidades a reforçar), `groups` (todas as habilidades por
grupo, com observado, esperado, diferença, z, situação e aula), `timeline` (diferença por habilidade em cada
simulado; as chaves do dicionário são os códigos das habilidades) e `byBnccUnit` (acertos por unidade temática).

---

## 8. Limitações e próximos passos

1. **Matriz Q sem validação por especialistas** (seção 3). Próximo passo: revisão por professores, ao menos de
   uma amostra estratificada por área, e medida de concordância (kappa de Cohen) entre o classificador e os
   revisores.
2. **Reclassificação pela BNCC sem revisão manual.** A revisão de 2022 foi aproveitada, mas os objetos novos
   (desmembramentos) foram escolhidos por palavras-chave.
3. **Atributos não exclusivos.** Uma questão com gráfico também exige o conteúdo; se o estudante não sabe o
   conteúdo, erra a questão e o erro conta para as duas coisas. O resíduo da TRI atenua isso (compara com o
   nível do próprio estudante), mas não separa as causas como um modelo DINA calibrado separaria.
4. **Parâmetros do BKT não ajustados.** P(L₀), T e a meia-vida são valores típicos, não estimados com dados
   da plataforma. Com uma base de estudantes, podem ser ajustados por máxima verossimilhança.
5. **Sem avaliação com usuários.** Nenhuma destas funcionalidades passou pela avaliação heurística nem pelo
   TAM3 da monografia; não há evidência de que melhorem o estudo. Não escreva que o diagnóstico "identifica a
   causa" do erro: ele aponta **indícios** de dificuldade específica.
6. **Ciclo de Learning Analytics:** a predição agora é parcial (BKT); o refinamento (ajustar os modelos com o
   resultado das intervenções) continua fora.

---

## Referências

- BAKER, R. S. J. d.; CORBETT, A. T.; ALEVEN, V. More accurate student modeling through contextual estimation of
  slip and guess probabilities in Bayesian knowledge tracing. In: *ITS 2008*. Springer, 2008. p. 406–415.
- CORBETT, A. T.; ANDERSON, J. R. Knowledge tracing: modeling the acquisition of procedural knowledge. *User
  Modeling and User-Adapted Interaction*, v. 4, p. 253–278, 1995.
- PARDOS, Z. A.; HEFFERNAN, N. T. KT-IDEM: introducing item difficulty to the knowledge tracing model. In:
  *UMAP 2011*. Springer, 2011. p. 243–254.
- TATSUOKA, K. K. Rule space: an approach for dealing with misconceptions based on item response theory.
  *Journal of Educational Measurement*, v. 20, n. 4, p. 345–354, 1983.
- DE LA TORRE, J. The generalized DINA model framework. *Psychometrika*, v. 76, p. 179–199, 2011.
- HAMBLETON, R. K.; SWAMINATHAN, H.; ROGERS, H. J. *Fundamentals of item response theory*. Sage, 1991.
- HABERMAN, S. J. When can subscores have value? *Journal of Educational and Behavioral Statistics*, v. 33,
  n. 2, p. 204–229, 2008.
- BRASIL. Ministério da Educação. *Base Nacional Comum Curricular: Ensino Médio*. Brasília: MEC, 2018.
- INEP. *Matriz de Referência do ENEM*. Brasília: INEP, 2009.
- ELIAS, T. *Learning Analytics: definitions, processes and potential*. 2011.
