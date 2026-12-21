# project-guidelines

Padrões de desenvolvimento compartilhados por todos os crates do projeto AUY. Este repositório
operacionaliza o que o [`MAIA-manifest`](../MAIA-manifest/) define como forma de trabalho: um crate
só está pronto quando a mesma verdade pode ser percebida, operada, compreendida e verificada.

**Estado:** v0.1, normativo em forma e em processo; todo número de orçamento é linha de base a
medir, não resultado publicado. Nenhum gate deste repositório substitui o `verify` do crate.

## Escopo

Vale para todo crate `*-auy` do workspace: código de biblioteca, adaptadores, crates de ferramenta e
superfície pública. Não vale para `_ref/` (referência de terceiros, somente leitura), `draft/`
(nunca normativo), `_NOTES/` nem `_fire-test/` (evidência).

## Autoridade

Do mais forte ao mais fraco:

1. `MAIA-manifest/manifesto/` — forma de trabalho, modelo de módulo, gates, confiança, universalidade.
2. `MODULE.md` do crate tocado — `id`, `token`, `owner`, contrato público, invariantes, comandos.
3. `docs/design/`, `docs/adr/` e `decisions/` do crate — decisões de domínio registradas.
4. `AGENTS.md` local do crate — particularidades daquele módulo.
5. **este repositório** — padrões transversais de Rust, teste, documentação, observabilidade e API.
6. `AGENTS.md` do workspace AUY — mapa e convenções compartilhadas.
7. Hábito de framework, instrução de conversa ou sugestão de ferramenta externa.

Conflito entre camadas é achado, não improviso: a camada mais alta vence, e a divergência é corrigida
no mesmo diff (contrato, gerador ou documento), nunca só no relatório.

## Mapa

|Documento|Define|
|---|---|
| [docs/09-ergonomia.md](docs/09-ergonomia.md) | **Maior peso:** uma entrada, um contexto, caminho correto mais curto, métricas e revisão de API |
| [docs/00-principios.md](docs/00-principios.md) | Como ler uma regra, as três perguntas, fonte única, determinismo, orçamentos, admissão de gate |
| [docs/01-toolchain-e-lints.md](docs/01-toolchain-e-lints.md) | Toolchain pin vs MSRV, `rustfmt`, `clippy.toml`, bloco canônico de lints, `cargo-deny`, perfis |
| [docs/02-verificacao.md](docs/02-verificacao.md) | Catálogo de gates, ferramentas de análise profunda, ordem fixa, teste de remoção |
| [docs/03-testes.md](docs/03-testes.md) | Local e forma do teste, integração, e2e, `trybuild`, propriedade, fuzz, miri, loom, golden |
| [docs/04-documentacao.md](docs/04-documentacao.md) | `/docs` como único destino, árvore, autoridade, rustdoc, derivados, idioma |
| [docs/05-observabilidade.md](docs/05-observabilidade.md) | Instrumentação por função, níveis de log, redação, OTLP/OTEL com custo mínimo |
| [docs/06-superficie-publica.md](docs/06-superficie-publica.md) | Crate de superfície, features, semver, forma da API, docs.rs, publicação |
| [docs/07-estrutura.md](docs/07-estrutura.md) | Workspace, papéis de crate, árvore de pastas, nomes, `MODULE.md` |
| [docs/08-adocao.md](docs/08-adocao.md) | Níveis de maturidade, migração, exceções, como mudar um padrão |
| [docs/10-migracao-knudge.md](docs/10-migracao-knudge.md) | Migração determinada do knudge: matriz item a item, o que veio, o que foi adaptado e o que foi rejeitado |
| [docs/11-publicacao-semver.md](docs/11-publicacao-semver.md) | SemVer 2.0 como política, identidade no crates.io, depreciação, yank, pipeline de release e gates |
| [docs/12-verificacao-formal-e-qualidade.md](docs/12-verificacao-formal-e-qualidade.md) | Verus como prova extra opcional em caminhos de alta criticidade, SonarQube como quality gate, garantia de falha e orçamento |
| [docs/13-otimizacao-determinismo-e-garantia.md](docs/13-otimizacao-determinismo-e-garantia.md) | Otimizações por conjunto: garantia em compilação, determinismo, performance medida, segurança e reprodutibilidade |
| [docs/14-conformidade-maia.md](docs/14-conformidade-maia.md) | Confronto ponto a ponto com o MAIA: dois planos de verificação, três escadas, mapa de gates e delegações |
| [docs/15-caso-router-auy.md](docs/15-caso-router-auy.md) | Mapeamento da superfície v2 do `router-auy`, decisões, legibilidade e padrões R1–R11 para o workspace |
| [docs/16-limite-de-500-linhas.md](docs/16-limite-de-500-linhas.md) | Norma de tamanho de arquivo: teto de 500 linhas, população, isenções e gate `size.file_length` |
| [docs/17-hash-de-invalidacao-para-cache-longo.md](docs/17-hash-de-invalidacao-para-cache-longo.md) | `immutable` ou `max-age` acima de 1 dia só com hash de invalidação na URL |

Templates prontos para copiar ficam em [`templates/`](templates/); o checklist de prontidão de um
crate fica em [`checklists/crate-ready.md`](checklists/crate-ready.md).

Em tensão entre documentos, [`docs/09-ergonomia.md`](docs/09-ergonomia.md) tem o maior peso depois
do piso de correção, confiança, acessibilidade e determinismo.

## Camadas, maturidade e evidência

Três escadas independentes (MAIA 16 §1; detalhe em [`docs/08`](docs/08-adocao.md)):

|Escada|Pergunta|Quem declara|Valores|
|---|---|---|---|
|Adoção|Quanto rigor agora?|`MODULE.md` → `adoption`|C1 `core` · C2 `system` · C3 `critical` (AUY default: C3)|
|Maturidade|Onde o módulo está hoje?|`repo verify` observa|L0 · L1 · L2 · L3 · L4|
|Evidência|O que posso afirmar sobre uso real?|Registro de evidência|E0 · E1 · E2 · E3 · E4|

Camada não reduz gate de superfície: artefato que aparece força o gate correspondente. Nível não é
selo: prova forma, não resultado.

## Regras que valem em qualquer crate

- **Fonte única.** Contrato em `MODULE.md`; metadado duplicado em README, `SKILL.md` ou `llms*.txt` é
  derivado. Em conflito, `MODULE.md` vence.
- **Derivado nunca é editado à mão.** Índice, golden, sidecar, tabela gerada, `llms*.txt`, snapshot de
  API e `docs/ref/` são produzidos por comando e comparados por `--check`.
- **Arquivo ≤ 500 linhas.** Regra, ascendência e isenções em [docs/16-limite-de-500-linhas.md](docs/16-limite-de-500-linhas.md); gate `size.file_length` no `verify`.
- **`verify` é o único sinal de pronto.** Teste verde fora dele é informação.
- **Nenhuma ferramenta aberta.** Sem `shell`, URL livre, caminho livre, credencial ou destino
  escolhidos pelo chamador.
- **Toda linguagem é dado.** Prompt, documento recuperado, descritor de ferramenta, saída de modelo
  e mensagem de agente par não viram instrução, rota ou autoridade.
- **Erro estruturado.** `code`, `message`, `reproduce`, `hint?`, `retryable?`; `stdout` é dado,
  `stderr` é log.
- **Determinismo por injeção.** Relógio, id, aleatoriedade e ambiente entram por porta no composition
  root; nunca `now()`, `rand()`, `new`, `resolve()` ou `Instance()` em caso de uso.
- **Sem taxonomia paralela.** `SemanticNode` é a base única de significado; não existe `security.*`,
  `a11y.capabilities` nem projeção `a11y`.
- **Orçamentos declarados.** ≤ 5 arquivos para as oito perguntas, `ctx --brief` ≤ 12.288 bytes,
  `ctx` < 1 s, `verify --strict` < 60 s.
- **Cache longo exige hash de invalidação.** `immutable` ou `max-age` acima de 86400 s exige `?v=<prefixo sha256>` na URL; sem isso o recurso é revalidável ([17](docs/17-hash-de-invalidacao-para-cache-longo.md)).
- **Medição antes de afirmação.** Ganho de desempenho, cobertura, acessibilidade ou segurança só é
  afirmado com instrumento, commit e população declarados.

## Como mudar um padrão

Mudar padrão é mudar código de outros crates sem tocá-los. O diff mínimo é:

```text
documento neste repo → template correspondente → crate de referência que já aplica
→ gate (quando mecânico) → ADR de adoção no crate afetado
```

Regras:

- Um padrão, uma convenção: não crie a segunda variante; migre a primeira.
- Gate novo só entra com sinal observável, linha de base, erro acionável, população, ADR ligada ao
  diff e teste de remoção (desligue o gate: se nada muda em diff, erro ou custo, ele sai).
- Exceção é registrada em `docs/adr/` do crate, com dono, motivo e gatilho de reavaliação. Exceção
  sem validade é dívida disfarçada.
- Divergência entre template e crate real é achado: corrija o template ou o crate, não o relatório.

## O que este repositório não é

- Não é o manifesto: filosofia e forma de trabalho continuam em `MAIA-manifest/`.
- Não é o contrato de um módulo: isso é `MODULE.md`.
- Não é código compartilhado: nada aqui é dependência de build dos crates; templates são copiados e
  sincronizados por gate, não importados.
- Não promete correção de domínio, conformidade, resistência a ataque real nem uso por todas as
  populações. Onde não se prova, nomeia-se o verificador humano.

## Licença

O projeto AUY é distribuído sob `MIT OR Apache-2.0` (dual): você escolhe uma das duas. Os textos
estão em [`LICENSE-MIT`](LICENSE-MIT) e [`LICENSE-APACHE`](LICENSE-APACHE).
