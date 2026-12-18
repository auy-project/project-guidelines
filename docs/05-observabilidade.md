# 05 — Observabilidade

Instrumentação é parte do contrato, com duas condições: não cria taxonomia paralela e não custa no
runtime quando ninguém está observando.

**Autoridade:** o contrato de telemetria é o módulo `telemetry` (token `span`, dono `auy-log`) do
`commons-auy`: allowlist de campos, pseudonimização HMAC, redação fail-closed, OTLP via Collector,
proibição de subscriber global em biblioteca. Este documento **aplica** esse contrato a cada crate;
não o redefine. Em conflito, `commons-auy/MODULE.md` vence.

## 1. Camadas

```mermaid
flowchart LR
  core["núcleo/caso de uso<br/>tracing macros"] --> surface["superfície<br/>reexporta + feature otel"]
  surface --> adapter["adaptador / composition root<br/>subscriber, sampler, exporter"]
  adapter --> collector["OTel Collector"]
  collector --> backend["backend"]
```

|Camada|Pode|Não pode|
|---|---|---|
|Núcleo e caso de uso|Emitir span/evento via `tracing`|Depender de `opentelemetry`, exporter, subscriber, configurar ambiente|
|Superfície|Reexportar tipos de evento e a feature `otel`|Inicializar subscriber, ler `OTEL_*`|
|Adaptador/root|Instalar subscriber uma vez, sampler, batch, exporter OTLP, ler configuração|Definir semântica de domínio, logar segredo|
|Collector|Roteamento, retry, redaction final, destino|Ser contornado por exporter direto ao backend|

Dependências: `tracing` na biblioteca, sem subscriber global; `telemetry-auy` habilita somente a
feature `std` do `tracing` para a costura `Clock` e para testes com dispatcher local.
`tracing-subscriber`, `opentelemetry`, `opentelemetry-otlp`, `tracing-opentelemetry` **somente** no
crate `*-otel` ou no binário.

Invariante `telemetry.no_global_subscriber_in_libs`: biblioteca emite; binário instala.

## 2. Instrumentação por função (requisito global)

Toda crate AUY instrumenta suas funções com a estrutura canônica `auy_trace`, de propriedade do
módulo `telemetry` do `commons-auy`. Instrumente a **função que possui a operação ou a regra**,
nunca o laço interno e nunca um auxiliar sem decisão. O alvo é controlável em dois níveis, para
não gerar debug desgovernado.

### 2.1 Forma obrigatória

```rust
use telemetry_auy::{auy_trace, auy_trace_result};

pub fn try_new(value: &'static str) -> Result<Code, Error> {
    auy_trace_result!(public, "diagnostic", "diagnostic.code.try_new", {
        build_code(value) // regra da função; o laço interno não é instrumentado
    })
}

fn validate(value: &str, max: usize) -> Result<(), TextReason> {
    auy_trace_result!(internal, "diagnostic", "diagnostic.text.validate", {
        check_len(value, max)
    })
}
```

- `public` emite em `target = "auy-<módulo>"` (toda função pública do crate); `internal` em
  `target = "auy-<módulo>.internal"` (função interna com regra ou I/O). O sufixo é a válvula:
  `RUST_LOG=auy-diagnostic=debug` liga só a superfície; `.internal=debug` acrescenta o interior.
  Nunca crie um target por função.
- Nível é sempre `DEBUG`. A macro cria um `tracing::span!` com `name = op`, `target` e
  `Level::DEBUG`; dentro dele emite um par de eventos com `phase` (`enter`/`exit`). A saída leva
  `elapsed_ns`, `outcome` (`ok`/`err`) e `error.type` quando houver erro. Um par por chamada —
  não um evento por item. O `name = op` é o que o `tracing-opentelemetry` converte em nome de span OTel.
- `elapsed_ns` vem da costura `Clock::now_ns() -> u64`. `StdClock` é o padrão; o composition root
  pode instalar outro com `set_clock` uma única vez, antes de qualquer instrumentação. `u64` é o
  tipo que cruza a fronteira OTel sem conversão perigosa; o adapter deriva `<op>_seconds` (f64) e
  `<op>_total` (i64). A macro **não lê o relógio** quando
  `tracing::enabled!(target: ..., Level::DEBUG)` é falso — provado por teste com relógio que
  faz `panic` se acionado. O crate `telemetry-auy` usa `std` somente para essa costura.
- `skip_all` é implícito: nenhum argumento é capturado por `Debug`. Campos de entrada e saída são
  declarados explicitamente na allowlist do módulo e redigidos antes da primeira projeção.
- Um span curto por operação; não mantenha span aberto em `await` alheio; não instrumente `poll`,
  não segure `Span` em `spawn_blocking`.

### 2.2 A/B estruturado

A/B não é texto livre: é uma dimensão `variant` enumerada no `MODULE.md`, derivada do mesmo
`SemanticNode`/operação que produz o span.

```rust
let _ = auy_trace!(public, "route", "route.mount", variant = "control", {
    mount_inner(/* ... */)
});
```

`variant` entra como token `&'static str` declarado no `MODULE.md` no par `enter`/`exit`
(`tracing::Value` não é implementado automaticamente para enums). A comparação de `elapsed_ns`
entre variantes é métrica derivada **no adapter** (`<op>_seconds`, `<op>_total`), com rótulo
enumerado; nunca string livre, id de usuário ou URL. Sem variante declarada, o campo não existe.
No root, `tracing-opentelemetry` converte o span em OTel e o exporter fala com o Collector —
nunca direto ao backend.

Gates: `obs.instrument.coverage` (toda função pública e toda função interna com regra usa
`auy_trace!`/`auy_trace_result!`), `obs.instrument.skip_all`, `obs.instrument.targets`,
`obs.instrument.elapsed_ns` e `obs.instrument.ab_variant`.

## 3. Nomes e campos

- Nome de span, evento, log e métrica: `<módulo>.<operação>` (`auth.verify_password`,
  `route.mount`, `template.render`). O mesmo nome em todas as projeções.
- `kind` OTel declarado quando houver transporte: `server`, `client`, `producer`, `consumer`,
  `internal`.
- Atributos seguem convenção semântica OTel quando existe (`http.request.method`, `url.path` sem
  query, `db.system`, `error.type`). Campo próprio usa `<módulo>.<noun>`.
- Todo campo pertence à allowlist do módulo, declarada em `MODULE.md` → `invariants` e provada por
  teste de redação.
- Valor de alta cardinalidade (id de usuário, URL crua, mensagem de erro) nunca vira atributo. Use
  pseudônimo, código fechado ou `error.type`.
- `lang` e fuso são campos quando o dado é localizado; nunca inferidos do ambiente dentro do span.

## 4. Níveis

|Nível|Quando|Exemplo|Nunca|
|---|---|---|---|
|`error`|Operação falhou e não há recuperação local; registre **uma vez** na fronteira que possui o erro|`db.query.failed` com `error.type`|Erro esperado de validação; erro já logado abaixo|
|`warn`|Degradou e recuperou, fallback, retry, limite próximo|`cache.miss.fallback`|Ruído por requisição|
|`info`|Ciclo de vida: started, ready, shutdown, migração|`service.ready`|Um por item no núcleo|
|`debug`|Decisão de desenvolvimento: motivo de rejeição, estado, escolha|`credential decision`|Segredo, PII, corpo|
|`trace`|Detalhe por item, wire, gramática; desligado em produção|`parser.token`|Custo alto por item|

Regras: fluxo esperado (rejeição de validação, 404 de operação desconhecida) não é `error`; é
`debug` + métrica. Erro não é logado duas vezes: o adaptador que responde loga, o núcleo apenas
propaga `Result`.

## 5. Redação

Ordem: redigir **antes** da primeira projeção (span, evento, erro, golden, `ctx`, URL, dica).

- Tipo `Redacted<T>` com `Debug`/`Display` manuais: `<redacted:credential>`.
- Nunca `#[derive(Debug)]` em tipo que carrega segredo; implemente manual e teste.
- Lista mínima proibida como campo: senha, token, API key, `Authorization`, cookie, `Set-Cookie`,
  sessão, CPF/CNPJ, e-mail, telefone, endereço, IP cru.
- Correlação usa `Pseudonym`: HMAC-SHA256 com chave secreta do root; valor de baixa entropia nunca
  vai cru.
- `EnvFilter` filtra nível, não redige: não é mecanismo de privacidade.
- Teste de redação roda a operação com segredo falso e afirma ausência do valor na saída capturada.

## 6. Custo mínimo

- Biblioteca não instala subscriber, não lê `OTEL_*`, não abre socket.
- Macro de `tracing` não aloca quando desabilitada; não construa `format!` como valor de campo.
- Evite clonar dado só para logar; prefira referência `%`/`?` ou `Empty` + `record`.
- Amostragem é head, parent-based, no root. Tail sampling é do Collector, nunca da biblioteca.
- Exporter em lote, fila limitada, não bloqueante. Fila cheia descarta e incrementa contador; nunca
  bloqueia o runtime. Desligamento faz flush com timeout.
- Limites de atributo e tamanho de valor respeitados; truncamento conta, não corta em silêncio.
- Um subscriber por processo. Teste usa capture layer; nunca `set_global_default` (uma vez por
  processo, corre risco com teste paralelo).

## 7. Métricas

- Nome com unidade OTel: `_seconds`, `_bytes`, `_total` para contador.
- Rótulo limitado e enumerado; nenhum id, URL ou mensagem livre.
- Histograma declara buckets; mudança de bucket é mudança de contrato (ADR).
- Métrica de domínio deriva do mesmo `SemanticNode`/operação que o span; não crie árvore paralela.
- Núcleo emite evento/span; métrica é derivada no adapter quando possível.

## 8. OTLP/OTEL na configuração

Só no composition root:

```toml
# variáveis lidas pelo binário, nunca pelo crate
OTEL_EXPORTER_OTLP_ENDPOINT=https://collector.example:4317
OTEL_SERVICE_NAME=auy-router
OTEL_RESOURCE_ATTRIBUTES=deployment.environment.name=production
OTEL_TRACES_SAMPLER=parentbased_traceidratio
OTEL_TRACES_SAMPLER_ARG=0.1
```

Regras:

- Endpoint é valor de configuração do root, validado como URI `https` (ou loopback explícito);
  nunca escolhido por request.
- Exporter fala com **Collector**; backend direto não é contrato (`telemetry.otlp_only_via_collector`).
- TLS verificado por padrão; desligar exige ambiente nomeado e ADR.
- Atributos de recurso: `service.name`, `service.version`, `deployment.environment.name`.
- Header de autenticação é segredo: vem do ambiente do root e nunca é logado.
- Config ausente = telemetria desligada, não erro fatal, salvo decisão em contrário no `MODULE.md`.

## 9. `SemanticNode`

`telemetry` é uma projeção do mesmo `SemanticNode` que produz `semantic`, `json`, `summary`,
`trace`, `visual`, `voice`, `cli`. O mapeamento de `status` (`idle`, `saving`, `saved`, `disabled`,
`error`, `locked`, `expiring`, `expired`, `recovery-available`, `logged-out`) para evento de span é
definido uma vez, no módulo de semântica. Não existe projeção `otel.*` paralela nem campo
`security.*`/`a11y.*` na telemetria.

## 10. Teste de telemetria

- Capture layer no teste, span e campos asseridos por nome.
- Teste de ausência: segredo falso não aparece em nenhuma saída.
- Teste de allowlist: campo fora da política é descartado (fail-closed).
- Teste de nome estável: `<módulo>.<operação>` não muda sem ADR.
- Teste de fronteira: biblioteca não importa subscriber/exporter (`boundary.imports`).
- Golden de trace: pequeno, normalizado, sem id/timestamp; entra no sidecar como qualquer golden.

## 11. Orçamento e medição

Overhead é medido no bench do crate, não afirmado:

|Configuração|Teto provisório|Instrumento|
|---|---|---|
|Sem subscriber (desligado)|≤ 1 %|`benches/overhead.rs` nomeado no `MODULE.md`|
|Subscriber + OTLP em lote (ligado)|≤ 3 %|mesmo bench, com Collector local ou exporter nulo|

Número provisório é linha de base a medir. A medição usa `elapsed_ns` do par `enter`/`exit` da
própria instrumentação, agregado no adapter por `op` e por `variant` quando houver A/B; o valor
bruto por chamada nunca vira métrica nem log de produção. Regressão exige baseline, commit e
população; o resultado vai para `docs/evidence/`.

## 12. Runbook

`docs/ops/telemetria.md` documenta: como ligar/desligar, variáveis, sampler, destino, retenção,
contadores de descarte, como pedir pseudônimo, dashboards e alerta. Runbook é operação, não contrato.

## 13. Não fazer

- Não instalar subscriber em biblioteca.
- Não usar `println!`/`eprintln!` para log (lints `print_stdout`/`print_stderr` negam).
- Não usar `log` direto; bridge só no root quando um terceiro exige.
- Não usar `#[instrument]` sem `skip_all`; use `auy_trace!`/`auy_trace_result!`, que não capturam argumentos.
- Não logar request, body, header, URL crua, token, cookie, sessão, e-mail ou mensagem de erro crua.
- Não usar `EnvFilter` como privacidade.
- Não criar árvore `otel.*` paralela a `SemanticNode`.
- Não exportar direto ao backend nem bloquear o runtime no exporter.
- Não criar target por função: só `auy-<módulo>` e `auy-<módulo>.internal`.
- Não instrumentar em `info` para decisão de desenvolvimento; `debug` é o nível obrigatório.
- Não ler relógio, alocar ou construir campo quando `DEBUG` está desligado para o target.
- Não comparar variantes A/B com rótulo livre: `variant` é enum declarado no `MODULE.md`.
- Não prometer latência, custo ou ausência de PII sem medição e teste.
