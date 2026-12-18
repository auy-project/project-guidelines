# 04 — Documentação

Documentação é artefato do contrato, não sobra do trabalho. A regra nova: **tudo que não é
`MODULE.md`, README de porta ou rustdoc vive em `/docs`**. Fora de `docs/` não nasce pasta de
documentação, wiki paralela, `NOTES.md` solto ou PDF de desenho.

## 1. Fontes e autoridade

|Fonte|Papel|Autoridade|
|---|---|---|
|`MODULE.md`|Manifesto do módulo: id, token, dono, contrato, invariantes, comandos|Contrato; vence em conflito|
|Rustdoc (`///`, `//!`)|Referência da API, no código|Contrato da superfície|
|`docs/design/`|Por quê, arquitetura, limites, alternativas|Racional registrado|
|`docs/adr/`|Decisão datada, com consequência e gatilho de reavaliação|Decisão mais recente vence o design|
|`docs/ref/`|Referência derivada: API, comparações, glossário, matriz|Derivado; nunca editado à mão|
|`docs/usage/`|Wiki operacional: como usar, receitas, migração|Operacional|
|`docs/ops/`|Runbook, telemetria, SLO, dashboards, incidente|Operacional|
|`docs/evidence/`|Medição com instrumento, commit e população|Evidência, não contrato|
|`README.md`|Porta de entrada curta|Derivado do manifesto em resumo|
|`llms*.txt`|Material para agente|Derivado; nunca normativo|
|`SKILL.md`|Material para agente|Auxiliar autoral; metadado de módulo nele é derivado; nunca normativo|

Um assunto, um dono. Se `MODULE.md` já diz, o README não repete a tabela inteira: linka.

## 2. Árvore canônica

```text
docs/
├── README.md                 # mapa: o que existe, em que nível está, por onde começar
├── design/
│   ├── 00-principios.md
│   ├── 01-arquitetura.md
│   └── NN-<tema>.md
├── adr/
│   ├── README.md             # índice dos ADRs (título, status, um por linha)
│   ├── TEMPLATE.md
│   └── NNNN-<decisao>.md
├── ref/
│   ├── api.txt               # derivado (cargo public-api)
│   ├── comparacao.md
│   ├── divergencias.md       # borda × risco × mitigação × teste que trava
│   ├── matriz-aceitacao.md   # por verbo: pipe, --json, erro/exit, estado, teste
│   └── glossario.md
├── usage/
│   └── <tema>.md
├── ops/
│   ├── telemetria.md
│   └── runbook.md
└── evidence/
    └── AAAA-MM-DD-<medicao>.md
```

Regras:

- Nome: minúsculo, kebab-case, ASCII, sem espaço, `.md`.
- `design/` é numerado com dois dígitos (`NN-`); ADR com quatro (`NNNN-`). `ref/` usa nome estável do
  assunto (`divergencias.md`, `matriz-aceitacao.md`), citado por link.
- Número é estável: nunca reutilize nem renumere. Tema novo recebe o próximo número.
- `docs/README.md` é o mapa: lista curta, um por arquivo, com status. Não duplica o conteúdo.
- Caminhos de migração: `docs/implementation/` existente vira `design/` (plano) ou `ops/`
  (runbook); `docs/integration/` vira `design/` ou `ref/`. Sem pasta legada nova depois da adoção.

`ref/divergencias.md` cataloga toda borda em que o contrato mais óbvio não vale (Unicode, ordem,
lock, atomicidade, hash, framing) com risco, mitigação e o teste que a trava.
`ref/matriz-aceitacao.md` tem uma linha por verbo/ferramenta pública: formato pipe, `--json`, erro e
exit code, estado esperado e teste. As duas derivam da operação real: divergência sem teste é
achado; verbo sem linha é superfície sem prova.

## 3. Forma de um documento

Sem front matter. Primeiro título `#`, depois uma linha de status quando o documento afirma algo:

```markdown
# 12 — Entrega de scripts e hints

**Status: contrato.** Medido em 2026-12-10, commit `abc1234`.
O que depende de navegador real está marcado `manual`.
```

Vocabulário de status: `rascunho`, `contrato`, `medido`, `manual pendente`, `superseded por
docs/adr/NNNN-...`. Documento sem status que afirma desempenho, segurança ou acessibilidade é
achado.

Conteúdo mínimo de um documento de desenho:

1. problema e população afetada;
2. o que fica de fora;
3. alternativas reais (não espantalho);
4. escolha e por quê;
5. consequência e gatilho de reavaliação;
6. prova: comando, teste, golden ou medição.

Regras de escrita:

- Frase de forma primeiro; tabela só para comparação; diagrama só para estrutura.
- Nenhuma afirmação sem instrumento: se não mediu, diga `[não medido]` ou `manual pendente`.
- Sem marketing, sem adjetivo de entusiasmo, sem "simplesmente".
- Um documento, um idioma. Normativo em pt-BR; material para agente (`llms*.txt`, `SKILL.md`) em
  inglês, como hoje. Não misture idiomas no mesmo parágrafo.
- Link relativo para o próprio repositório; URL absoluta só para fonte externa fixada por
  tag/commit. Nunca link para `main` de outro repositório.
- Sem segredo, PII, caminho absoluto, usuário, timestamp gerado ou id aleatório.

## 4. ADR

Toda decisão que dispara gatilho (abre costura além das três, muda contrato público ou evento, cria
porta de persistência/telemetria, extrai serviço, introduz DSL/gerador/padrão/gate, muda gate e
artefato fiscalizado no mesmo diff, renuncia a meio/idioma/ordem de foco/contexto padrão, afrouxa
default seguro, muda a camada de adoção, ou publica com `not_verified`/`waived`) recebe ADR no
**mesmo diff**. Template em [`templates/docs-adr-TEMPLATE.md`](../templates/docs-adr-TEMPLATE.md).

Seções obrigatórias: `Gatilho`, `Pedido`, `População afetada`, `Oráculo`, `Contraexemplo`,
`Alternativa real`, `Escolha`, `Consequência`, `Não provado`, `Gatilho de reavaliação`. ADR não é
editada depois de aceita: nova ADR a supersede e a antiga recebe uma linha `superseded por`.

## 5. Rustdoc

- `//!` no topo do crate: o que o contrato garante, o que ele **não** faz, exemplo mínimo que compila.
- `///` em todo item público. A superfície publicável promove `missing_docs` de `warn` para
  `deny`.
- Seção `# Errors` para todo `Result` público, `# Panics` quando pode entrar em panic (idealmente
  nunca), `# Safety` para `unsafe` (proibido na biblioteca).
- Exemplo de doc compila. Fence com `no_run` só com motivo (precisa de servidor).
- Link intra-doc em vez de repetir nome: `[`Markup`]`.
- `broken_intra_doc_links = "deny"`.
- Não duplique o contrato: rustdoc descreve uso da API; `MODULE.md` descreve o módulo.
- Feature aparece em doc via `#[cfg_attr(docsrs, doc(cfg(feature = "…")))]`; docs.rs compila com
  todas as features.

## 6. Derivados

- `llms.txt`, `llms-full.txt`, `index.json`, `docs/ref/api.txt` e tabelas geradas são produzidos por
  comando e trazem marcador `@generated by <comando> — do not edit`.
- `repo gen --check` (ou equivalente) compara bytes; editar derivado à mão é falha.
- `SKILL.md` é autoral (material de agente), não derivado; em conflito, `MODULE.md` vence.
- Golden não entra em documentação de contexto.
- Fakes, fixtures e handoff são derivados: gerados, byte-estáveis para os mesmos inputs, nunca
  editados à mão.

## 7. Orçamentos

|Artefato|Teto|
|---|---|
|`README.md`|60 linhas|
|`MODULE.md`|Uma tela para as oito perguntas; contrato completo pode crescer|
|ADR|1 página|
|Documento de desenho|Um tema; sem apêndice de histórico|
|`ctx --brief`|12.288 bytes|

Documento grande demais é sintoma de dois assuntos: divida por tema, não por tamanho.

## 8. Ciclo de vida

- Design antigo não é reescrito: é marcado `superseded` e mantém o histórico.
- Documento que virou código não é apagado; vira referência com status.
- `CHANGELOG.md` na raiz: toda versão publicada tem entrada com termos do usuário (sem detalhe de
  implementação), na ordem SemVer; depreciação e yank também são registrados. Template em
  [`templates/CHANGELOG.md`](../templates/CHANGELOG.md).
- Relatório de sessão não entra em `docs/`: handoff é o envelope derivado de `ctx` no fim do turno,
  byte-estável e retomável 1:1 (MAIA 24). Memória persistente é condicional e segue proposta→aceite;
  `kd rewind` pode implementá-la, mas não define o formato.

## 9. Não fazer

- Não cria `docs/` dentro de `docs/` nem wiki fora dele.
- Não duplica metadado do `MODULE.md` em README, SKILL ou llms.
- Não edita derivado à mão.
- Não publica afirmação de desempenho, segurança ou acessibilidade sem medição e população.
- Não usa captura de tela como única evidência; toda imagem tem texto alternativo e fonte.
- Não usa front matter em documento ou código (só `MODULE.md` tem).
- Não deixa link morto: o gate de links é parte do `verify`.
