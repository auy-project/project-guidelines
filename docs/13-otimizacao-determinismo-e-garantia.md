# 13 — Otimização, determinismo e garantia

**Status: contrato.** Complementa [01](01-toolchain-e-lints.md) (lints, supply chain, perfis),
[02](02-verificacao.md) (gates), [03](03-testes.md) (formas de teste), [06](06-superficie-publica.md)
(contrato e erro) e [12](12-verificacao-formal-e-qualidade.md) (prova formal opcional).

## 0. Ordem de prioridade

`garantia > determinismo > performance`. Toda técnica deste documento pertence a um conjunto; a
ordem decide conflito:

1. **Garantia** — o erro aparece na compilação, não em produção.
2. **Determinismo** — mesma entrada, mesmo resultado, mesma ordem, em qualquer máquina e execução.
3. **Performance** — só entra com baseline, instrumento e população; nunca paga uma garantia.

|Conjunto|Quando|Ganho|Custo|
|---|---|---|---|
|A. Garantia em compilação|Sempre|Erro mais cedo, menos defesa em runtime|Nenhum em runtime|
|B. Determinismo|Sempre|Teste confiável, cache correto, diagnóstico|Disciplina de ordem e porta|
|C. Performance medida|Com baseline|Menos CPU, memória e alocação|Medição e evidência|
|D. Segurança|Sempre|Menos pânico, DoS e vazamento|Mais tipos e limites|
|E. Reprodutibilidade|Sempre|Mesmo binário, mesmo gate|Pin, `--locked`, sem `native`|

`overflow-checks = true` fica ligado em todos os perfis ([01 §8](01-toolchain-e-lints.md)): wrap
silencioso é bug de segurança e de determinismo, e o ganho medido raramente paga a perda.

## 1. Conjunto A — garantia em compilação (sempre)

O que o compilador recusa vale mais que o teste que lembraria: não há entrada nova que contorne.

- **Estado inválido irrepresentável**: enum fechado em vez de `bool` + campo opcional; newtype em
  vez de `String` em posição de confiança; `NonZero*` no lugar de "não pode ser zero".
- **Campo privado + construtor `Result`**: a invariante nasce no único ponto que valida.
- **Trait selada**: `pub trait PathParams: sealed::Sealed`, com `Sealed` em módulo privado.
- **`#[must_use]`** em todo tipo e função que produzem valor ou efeito pendente.
- **`const { assert!(…) }`** para orçamento que não pode crescer sem alguém ver.
- **`static_assertions`** (`assert_impl_all!`, `assert_not_impl_any!`) para `Send`/`Sync` e para a
  ausência de trait que permitiria uso errado.
- **`#[diagnostic::on_unimplemented]`** para a mensagem ensinar o caminho certo e listar opções.
- **Fixture `tests/ui`** por invariante, com toolchain pinada ([03 §4](03-testes.md)).
- **Spec Verus** no núcleo puro, quando declarada ([12](12-verificacao-formal-e-qualidade.md)).
- **API infalível declarada infalível**: `Result<T, !>`; com `!` nomeável (1.100) o caller
  exaustivo escreve `let Ok(v) = …;` sem `unwrap`.
- **Match exaustivo**: `#[non_exhaustive]` só na fronteira pública; dentro do crate, variante nova
  quebra o build de quem precisa decidir.

```rust
const _: () = assert!(size_of::<Event>() <= 64, "Event estourou o orçamento de fila");

#[must_use = "requisição não enviada não tem efeito"]
pub struct Pending(Request);

// `!` como tipo de erro: o match é exaustivo e não há braço de erro para esquecer.
fn infallible<T>(res: Result<T, !>) -> T {
    let Ok(value) = res;
    value
}
```

## 2. Conjunto B — determinismo (sempre)

Determinismo é pré-requisito de teste confiável, de cache correto e de diagnóstico reproduzível.

- **Saída canônica**: `HashMap`/`HashSet` nunca cruzam fronteira de saída, log, golden ou igualdade
  de teste. Ordene antes (`BTreeMap`, `sort_by_key`) ou compare como conjunto. `disallowed-types`
  já pega o mapa cru ([01 §4](01-toolchain-e-lints.md)).
- **Nenhum ambiente no núcleo**: relógio, aleatório e variáveis vêm por porta injetada; o caso de
  uso é função pura. Teste congela o tempo e fixa a seed.
- **Empates**: `sort_unstable_by_key` só quando elementos empatados são indistinguíveis; caso
  contrário `sort_by` estável e chave total.
- **Float**: `f32`/`f64` fixado no contrato; nunca `algebraic_*` (relaxa ordem e precisão) nem FMA
  implícito quando o valor é observável; soma em ordem fixa; teste compara com tolerância
  declarada, nunca `==` acidental.
- **Concorrência**: teste não depende de escalonamento; resultados coletados e ordenados; `loom`
  modela o interleaving ([03](03-testes.md)).
- **Endereço não é identidade**: nunca serialize ponteiro, endereço ou ordem de alocação.
- **Feature é projeção**: nenhuma feature muda semântica; golden por conjunto de features, e
  `--no-default-features` também roda ([02](02-verificacao.md)).
- **Build reprodutível**: toolchain pinada, `--locked`, `Cargo.lock` commitado, sem
  `-C target-cpu=native` no release, sem timestamp/hash de git embutido sem `SOURCE_DATE_EPOCH`,
  `--remap-path-prefix` para caminho absoluto não vazar no binário.

```rust
// Saída canônica, independente da ordem de inserção.
let mut rows: Vec<&Row> = index.values().collect();
rows.sort_unstable_by_key(|row| row.id); // id é único: não há empate

// Tempo e aleatório entram por porta, não por chamada global.
let now = clock.now();
let pick = rng.choose(&candidates);
```

## 3. Conjunto C — performance medida (só com baseline)

Otimização sem medição é opinião. Bench é observação, nunca gate ([02 §4](02-verificacao.md)); o
número que vira asserção é um teste determinístico, não tempo de parede.

### 3.1 Instrumento

|O que|Instrumento|Como entra|
|---|---|---|
|Instruções executadas|`iai-callgrind` (Valgrind)|Regressão determinística, sem ruído de máquina|
|Tempo|`criterion`/`divan` com `black_box`|Observação com intervalo de confiança|
|Alocações|`dhat` no allocator de teste|`assert_eq!` em contagem, por binário de teste|
|Tamanho|`cargo bloat --release --crates`|Observação por crate|
|Overhead de telemetria|bench nomeado no `MODULE.md`|Orçamento de [00](00-principios.md) e [05](05-observabilidade.md)|

Baseline é commit, máquina e população; sem eles o número não é evidência.

### 3.2 Código

- **Buffer reutilizado**: `String::clear` + `write!` em vez de `format!` por item; `Vec` reaproveitado
  no laço.
- **Capacidade**: `with_capacity` só de tamanho confiável; entrada não confiável usa `try_reserve`,
  nunca `reserve` que aborta.
- **Empréstimo antes de cópia**: `Cow<'_, str>` para transformação condicional; `&str`/`&[u8]` no
  contrato; `Arc<str>`/`Arc<[T]>` para payload imutável compartilhado entre threads, `Rc` quando é
  uma thread só; `Box<[T]>` para coleção de tamanho fixo.
- **Sem intermediário**: `extend`, `try_fold`, `filter_map`; `collect` só quando a coleção é o
  resultado.
- **Mover, não clonar**: `mem::take`, `mem::replace`, `retain_mut`, `drain`, `truncate`.
- **I/O**: `BufReader`/`BufWriter`, `read_to_end` com limite, `write_all`; nunca flush por registro.
- **HTTP**: `bytes::Bytes` para corpo sem cópia; `HeaderValue` direto, sem `to_string`; corpo em
  streaming com limite, não bufferizado inteiro.
- **`#[inline]`** só em função pequena e quente atravessando crate; `#[cold]` +
  `#[inline(never)]` no construtor de erro.
- **Layout**: `#[repr(transparent)]` no newtype; niche (`Option<&T>`, `Option<NonZeroU32>`);
  `#[repr(packed)]` só em FFI, nunca para "economizar".
- **Trabalho em compilação**: `const fn`, tabela em `const`, `OnceLock` para inicialização cara
  (não `lazy_static`).
- **Async**: sem lock atravessando `.await` (lint), `spawn_blocking` para CPU, canal limitado para
  backpressure, future pequena ([`large_futures`](01-toolchain-e-lints.md)).
- **Coleção especial** (`SmallVec`, `ArrayVec`) e **alocador customizado** só com medição e
  orçamento de stack declarado; `Vec<T, A>`/`Box<T, A>` (1.100) entram com perfil justificado.
- **Perfil**: LTO fat, `codegen-units = 1`, `strip`, `panic = "abort"` já são contrato
  ([01 §8](01-toolchain-e-lints.md)). PGO/BOLT é opcional: só com ganho medido, perfil versionado
  e script reproduzível. `target-cpu=native` não existe no release publicado.
- **Custo de compilação**: monomorphização controlada, `dyn` quando as variantes são muitas,
  `cargo bloat` como observação.

```rust
// Reuso de buffer: zero alocação no caminho quente.
let mut line = String::with_capacity(256);
for item in items {
    line.clear();
    write!(line, "{}\t{}", item.id, item.name)?; // sem format! intermediário
    sink.write_all(line.as_bytes())?;
}

// Payload imutável compartilhado sem copiar a string.
let body: Arc<str> = Arc::from(rendered);
```

Contagem de alocação é asserção, não benchmark: monte a entrada antes do profiler e rode em um
binário de teste próprio (um allocator por binário).

```rust
// tests/no_alloc.rs
#[global_allocator]
static ALLOC: dhat::Alloc = dhat::Alloc;

#[test]
fn hot_path_does_not_allocate() {
    let doc = fixture(); // setup fora da contagem
    let _profiler = dhat::Profiler::builder().testing().build();
    let mut out = Vec::with_capacity(1024);
    render_into(&mut out, &doc);
    assert_eq!(dhat::HeapStats::get().total_blocks, 0);
}
```

## 4. Conjunto D — segurança (sempre)

- `#![forbid(unsafe_code)]`; `unsafe` só onde a plataforma exige, isolado, com `// SAFETY:` e Miri.
- Aritmética checada no caminho público (`checked_*`, `try_from`); `as` é lint negado; overflow é
  erro em todo perfil.
- Nenhum `unwrap`/`expect`/`panic`/indexação no caminho público: erro é valor
  ([06 §4.1](06-superficie-publica.md)).
- **Limite antes de alocar**: tamanho de corpo, profundidade, contagem e tempo vêm do adaptador,
  não do request; `try_reserve` para tamanho não confiável; recuse cedo.
- **Sem recursão em entrada não confiável** sem limite de profundidade: stack overflow aborta.
- **Segredo é tipo**: `Debug` manual que redige, `zeroize` no drop, sem `Clone` desnecessário;
  comparação em tempo constante (`subtle`, `Mac::verify_slice`) só onde há segredo.
- `panic = "abort"` no release ([01 §8](01-toolchain-e-lints.md)): sem unwind, sem estado
  envenenado; serviço que precisa sobreviver a panic declara perfil unwind no binário, com ADR.
- `DropGuard` (1.100) para rollback e liberação em toda saída de escopo; `dismiss` em vez de
  `mem::forget`, que é lint negado.
- `conjure_zst` nunca cria token de invariante (guarda de lock, prova de estado).
- Dependência: `--locked`, `deny`, advisory com ADR e expiração, `min-publish-age`
  ([01 §7](01-toolchain-e-lints.md)).

## 5. Conjunto E — fronteira (adaptador)

- O núcleo não conhece I/O: regra pura recebe dado já limitado e autorizado.
- Serialização: `deny_unknown_fields` onde o contrato é fechado, tamanho limitado, sem
  `serde_json::Value` no caminho quente.
- Timeout e cancelamento seguros; `spawn_blocking` para CPU; canal limitado para backpressure.
- Extração cara (parse, descompressão, hash) acontece uma vez, no adaptador, e o resultado tipado
  desce para o núcleo.

## 6. Evidência

Toda otimização relatada anexa comando, commit, instrumento, população e antes/depois em
`docs/evidence/`. O que não foi medido é nomeado. Gate novo só com sinal, teste de remoção e ADR
([02](02-verificacao.md)).

## 7. Não fazer

- Otimizar antes de medir; tratar benchmark de relógio como prova.
- Desligar `overflow-checks` para ganhar performance sem medição e ADR.
- `-C target-cpu=native` no release publicado.
- `algebraic_*`/fast-math quando o resultado é observável.
- `HashMap` em saída, golden ou asserção de igualdade.
- Relógio, aleatório ou ambiente no núcleo; `Instant` fora de métrica.
- `unwrap`/`expect`/`panic`/indexação no caminho público.
- `clone()` para calar o borrow checker.
- `SmallVec`, `ArrayVec` ou alocador customizado por moda.
- `unsafe` novo; `#[repr(packed)]` fora de FFI.
- PGO/BOLT sem script reproduzível ou sem ganho medido.
- Feature que muda semântica.
- Otimizar o teste ao custo da legibilidade: teste prova comportamento, não compete com o código.
