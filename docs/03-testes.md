# 03 — Testes

O teste é a prova formal do módulo, não a rede de segurança de última hora. Neste projeto a forma
importa tanto quanto o comportamento: teste colocalizado, nomeado por comportamento, determinístico,
e com a garantia de compilação tratada como teste de primeira classe.

## 1. Hierarquia

|Camada|Prova|Onde|
|---|---|---|
|Compilação|O que **não** pode compilar|`tests/ui/*.rs` + `.stderr`|
|Unitário|Regra pura, uma decisão|`src/<assunto>.test.rs`|
|Integração|Contrato público entre partes do crate|`tests/<contrato>.rs`|
|E2E|Adaptador real, fluxo completo|`tests/e2e/` ou harness do adaptador|
|Propriedade|Invariante sobre entrada gerada|junto da camada que a possui|
|Fuzz|Entrada hostil contínua|`fuzz/fuzz_targets/` (workspace excluído)|
|Miri/Loom|UB e interleaving|condicional, crate que possui `unsafe`/concorrência|
|Golden|Bytes canônicos de saída|`golden/<módulo>/<verbo>.json` + sidecar|

`tests/` como pasta só existe com gatilho (volume ou framework); teste de regra pura fica ao lado do
arquivo que testa.

### 1.1 Peso das camadas

A ordem de importância é a do custo de descoberta, não a da quantidade:

1. **Prova de compilação** — tipos, fixture `tests/ui` e, quando adotada, spec Verus. É o contrato: falha antes de
   qualquer teste rodar e cobre todas as entradas.
2. **E2E de política** e **teste de falha** — provam a decisão real do adaptador e a recusa pelo
   caminho verdadeiro, não por dublê.
3. **Unitário e integração** — mínimo obrigatório onde a prova não alcança: I/O, adaptador,
   serialização, estado externo e a fronteira `trusted` do Verus quando adotado.

Regra: teste de runtime que só repete o que a prova já garante é redundante; caminho que a prova não
alcança e não tem teste é buraco. Nenhuma camada obrigatória substitui a outra; Verus só entra
quando o módulo optou por ele.

## 2. Local e forma

```text
<módulo>/src/authority.rs
<módulo>/src/authority.test.rs      # mesmo assunto, sufixo .test.rs
<módulo>/tests/boundary_imports.rs  # integração na superfície
<módulo>/tests/ui.rs                # harness trybuild
<módulo>/tests/ui/<invariante>.rs   # fixture compile-fail
<módulo>/tests/ui/<invariante>.stderr
<módulo>/golden/<módulo>/<verbo>.json
<módulo>/golden/<módulo>/<verbo>.meta.json
```

Fiação do teste colocalizado:

```rust
// authority.rs
#[cfg(test)]
#[path = "authority.test.rs"]
mod tests;
```

Regras:

- Um arquivo de teste por assunto, não por função.
- Nome do teste descreve comportamento: `rejects_unknown_cookie_without_echo`, não `test_parse_2`.
- Sem prefixo `test_`, sem numeração, sem nome de implementação.
- Arrange/act/assert visível; **um** act por teste.
- Sem `if`, `for` ou lógica no teste de comportamento: se precisa de lógica, é caso parametrizado
  ou teste de propriedade. Harness de stress/crash-injection é exceção nomeada.
- Helper de teste é fixture, não reimplementação do código.
- Teste não acessa item privado de outro módulo para "provar" integração.

## 3. Determinismo

- Relógio, id, aleatoriedade, locale e ambiente entram injetados. Sem `sleep`, sem `SystemTime::now`,
  sem `env::var` no teste.
- Sem rede externa. Listener local e `tempdir` são permitidos e isolados.
- Nenhum teste depende de ordem de execução, paralelismo ou estado global.
- Seed de propriedade e regressão é commitada (`tests/proptest-regressions/`).
- Fixture não contém PII, token real, caminho absoluto, usuário ou timestamp.
- O mesmo vale para ordem, float e tempo: o conjunto de determinismo está em
  [13](13-otimizacao-determinismo-e-garantia.md) §2.

## 4. Garantia de compilação (`trybuild`)

Toda invariante que o compilador garante tem uma fixture que falha ao compilar. É o teste mais
importante do contrato: API que "só lembra de não usar" não é garantia. O propósito principal do
AUY é a garantia de falha em tempo de compilação: o erro potencial aparece no compilador, não no
deploy.

Harness (`tests/ui.rs`):

```rust
#[test]
fn ui() {
    let t = trybuild::TestCases::new();
    t.compile_fail("tests/ui/*.rs");
    t.pass("tests/ui-pass/*.rs");
}
```

Cabeçalho obrigatório da fixture:

```rust
// invariant: route.typed.params
// expected: error[E0277] `Path<String>` não implementa `PathParams`
```

Regras:

- Uma fixture por invariante; ela falha **pelo motivo declarado**, não por erro em cascata.
- `tests/ui-pass/` prova o que **deve** compilar; compile-fail sem pass é meia prova.
- `.stderr` é golden textual: revisado em diff, nunca aceito às cegas (`TRYBUILD=overwrite` só local).
- O snapshot não contém caminho absoluto, usuário nem hash de compilador. Normalize o que for
  ambiente; o que sobrar é contrato.
- O texto do diagnóstico é parte do golden: o crate fixa a toolchain exata, inclusive patch, quando
  o snapshot depende dele.
- Rode o UI nos dois conjuntos de features quando a superfície muda com feature.
- Fixture que passou a compilar é falha de gate: restaurar a garantia ou registrar a mudança de API
  com ADR.
- Todo teste de sucesso tem par de falha quando a falha é possível: a mesma entrada inválida é
  rejeitada em compilação (`tests/ui`) ou devolve erro estruturado em execução. Teste que só prova o
  caminho feliz é meia prova.
- Invariante do `MODULE.md` nomeia a prova que a fecha: fixture compile-fail, impossibilidade de tipo ou
  spec Verus (opcional) ([12](12-verificacao-formal-e-qualidade.md)).

### 4.1 Ergonomia da prova

- O menor programa correto é doctest e `examples/minimal.rs`: compila e roda no gate.
- `tests/ui` prova o caminho errado: configuração depois do `mount`, `Path<String>` no handler,
  captura órfã, dois contextos, operação fora do registry. Cada fixture falha pelo motivo declarado.
- A mensagem de erro é asserção: lista opções válidas, não ecoa valor sensível e resolve em ≤ 2
  passos.
- Ergonomia não se prova por opinião: sem exemplo, contagem ou fixture, é alegação.

### 4.2 Rigor do código de teste

- Padrão estrito (template): `unwrap`/`expect`/`panic`/`print`/indexação proibidos também em
  teste. Exceção transitória de migração exige ADR com validade ([08](08-adocao.md) §4).
- Nos testes use `?` quando o teste retorna `Result`, `assert!(matches!(...))`,
  `let Some(x) = ... else { return; }`, `.ok() == Some(valor)`.
- `let _ = expr;` é proibido sempre (`let_underscore_must_use`): nomeie ou use
  `let _ignored = expr;`.

## 5. Integração

- Exercita a superfície pública (o crate de superfície ou os módulos `pub`), não detalhe interno.
- Um arquivo por contrato; nomes de teste comportamentais.
- Fronteira real do crate: sem mock do próprio contrato; dublê só em porta externa.
- Erro estruturado é asserção: `code`, `message`, `reproduce` presente; `hint` não repete valor
  sensível.
- Caso de sucesso tem caso de erro correspondente: o contrato recusa o que promete recusar.

## 6. E2E

- Só com adaptador real: servidor local em porta efêmera, banco em `tempdir`, sem serviço externo.
- Entrada por request real; saída por golden de resposta (status, headers canônicos, corpo) com
  redação.
- Timeout declarado; nada de `sleep` para sincronizar, use sinal de prontidão.
- Um e2e feliz por fluxo, mais um por falha de política; não duplique o que a integração já cobre.
- Evidência de navegador/leitor de tela é `manual`, nunca inferida de e2e.

### 6.1 Evidência de produto (E0–E4)

Gate de produto verde fica em E1 (automação). Nível E2+ exige especialista em tecnologia
assistiva; E3, pessoas afetadas com baseline e variância; E4, estudo longitudinal. O nível é
declarado, nunca presumido, e o registro é `exclusion-evidence/1` (MAIA 22 §8;
`specs/exclusion-evidence.schema.json`). `evidence.semantic` é tri-estado: `pass`, `fail` ou
`not_verified` com dono e próximo comando.

## 7. Propriedade

- `proptest` com estratégia limitada e invariante nomeada.
- O teste afirma propriedade (round-trip, idempotência, monotonicidade, equivalência), não exemplo.
- Contador de caso pequeno por padrão; `PROPTEST_CASES` fica no `MODULE.md` quando muda o orçamento.
- Regressão encontrada vira seed commitada **e** teste determinístico com o exemplo mínimo.

## 8. Fuzz

- `fuzz/` é workspace excluído, nightly, fora do `verify`.
- Alvo fuzz alcança parser/decodificador/fronteira não confiável.
- Corpus não é commitado, exceto sementes pequenas e nomeadas.
- Crash vira fixture de regressão determinística no teste normal, antes de fechar o achado.
- Fuzz não prova ausência de bug; prova que um caminho não crashou naquela execução.

## 9. Miri, Loom, Kani

- `miri`: obrigatório só em crate com `unsafe` (adaptador/FFI). A biblioteca proíbe `unsafe`.
- `loom`: só para primitiva de sincronização própria; teste normal continua cobrindo o caminho.
- `kani`: experimental; harness com invariante nomeada, ADR e alvo. Nunca gate padrão.
- Nenhum dos três substitui teste comportamental.

### 9.1 Crash-injection e stress

- Crate com persistência: injete falha de escrita e de rename nos pontos-chave (tmp→rename,
  nota→evento, rebuild do derivado) e prove que o leitor vê o estado antigo ou o novo, nunca o
  parcial.
- Crate com concorrência: stress determinístico em adaptador real (N escritores × M operações),
  sem lost update, sem índice parcial e sem deadlock ABBA.
- Miri smoke: suíte mínima sob interpretação (segundos), com `-Zmiri-disable-isolation` quando a
  proptest chama `getcwd` e `PROPTEST_DISABLE_FAILURE_PERSISTENCE=1`; a cobertura funcional fica no
  `verify`.

## 10. Golden e sidecar

Golden é snapshot pequeno, normalizado e versionado; sidecar tem exatamente oito chaves nesta ordem:

```json
{
  "format": "golden.meta/1",
  "generator": "repo gen",
  "module": "route",
  "verb": "mount",
  "contract_schema": "...",
  "input_fingerprint": "sha256:<64 hex>",
  "marker": "@generated by repo gen — do not edit",
  "golden_sha256": "<64 hex>"
}
```
Normalização antes de comparar: raiz temporária vira `<ROOT>` e nome do projeto vira `<NAME>`;
nunca grave caminho absoluto, usuário ou timestamp.

Regras:

- Golden é gerado, nunca editado à mão; `repo gen --check` compara bytes.
- Sem timestamp, caminho absoluto, id aleatório, usuário ou segredo.
- Golden nunca entra em `ctx`.
- Regerar golden é diff revisado: a mudança de bytes é a mudança de contrato.
- Sidecar é derivado do golden; divergência de hash é falha.

## 11. Orçamentos

|Teste|Teto|
|---|---|
|Unitário|10 ms|
|Integração|1 s|
|E2E|5 s|
|Suíte do módulo|Segundos|
|`verify --strict`|60 s|

Teste lento é sintoma: I/O real sem necessidade, espera fixa, ou escopo grande demais. Bench de
desempenho fica em `benches/`, não na suíte.

## 12. O que não testar

- Fiação de framework, getter/setter, `assert!(true)`, "não lançou".
- Texto do código-fonte ou implementação (a menos que o contrato seja o texto do diagnóstico).
- Código gerado por ferramenta já testada.
- Default incidental de biblioteca.
- Comportamento que você acabou de escrever só para ter teste.

## 13. Flaky, ignore e cobertura

- Teste flaky é bug: corrija ou delete. Não existe quarentena.
- `#[ignore]` exige dono, motivo e data de expiração no comentário; sem isso é falha de gate.
- Cobertura de linha é informativa; nenhum percentual é gate. A pergunta é "que bug plausível este
  teste pega?", não "quantas linhas passaram".
