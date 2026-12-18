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

Dependências: `tracing` na biblioteca (no-op sem subscriber, `default-features = false`);
`tracing-subscriber`, `opentelemetry`, `opentelemetry-otlp`, `tracing-opentelemetry` **somente** no
crate `*-otel` ou no binário.

Invariante `telemetry.no_global_subscriber_in_libs`: biblioteca emite; binário instala.

## 2. Instrumentação por função

Instrumente **fronteiras de papel**, não cada auxiliar:

- entrada de contrato público;
- entrada de caso de uso;
- chamada de mundo (I/O, relógio, persistência, rede).

Forma obrigatória:

```rust
#[instrument(
    name = "auth.verify_password",
    skip_all,
    fields(user = %pseudonym, outcome = tracing::field::Empty, reason = tracing::field::Empty),
)]
pub fn verify_password(...) -> Result<Verdict, AuthError> {
    // ...
    tracing::Span::current().record("outcome", "rejected");
    tracing::debug!(reason = "expired", "credential decision");
    // ...
}
```

Regras:

- `skip_all` é obrigatório. Sem ele, `#[instrument]` captura todos os argumentos via `Debug` e um
  `LoginRequest` inteiro entra no span. Gate mecânico `obs.instrument.skip_all` reprova
  `#[instrument]` sem `skip_all`.
- Campo é declarado explicitamente e, se caro, nasce `Empty` e é gravado depois.
- Nunca grave `Debug` de request, body, header, URL, token, cookie, sessão ou mensagem de erro crua.
- Instrumente a função que possui a operação, não o laço interno. Auxiliar recebe evento, não span.
- Um span por operação de negócio; spans de I/O são filhos.
- Não mantenha span aberto atravessando `await` alheio ao trabalho; `in_scope` curto.
- Não instrumente `poll`, não segure `Span` em `spawn_blocking`, não bloqueie dentro de span assíncrono.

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

Número provisório é linha de base a medir. Regressão exige baseline, commit e população; o resultado
vai para `docs/evidence/`.

## 12. Runbook

`docs/ops/telemetria.md` documenta: como ligar/desligar, variáveis, sampler, destino, retenção,
contadores de descarte, como pedir pseudônimo, dashboards e alerta. Runbook é operação, não contrato.

## 13. Não fazer

- Não instalar subscriber em biblioteca.
- Não usar `println!`/`eprintln!` para log (lints `print_stdout`/`print_stderr` negam).
- Não usar `log` direto; bridge só no root quando um terceiro exige.
- Não usar `#[instrument]` sem `skip_all`.
- Não logar request, body, header, URL crua, token, cookie, sessão, e-mail ou mensagem de erro crua.
- Não usar `EnvFilter` como privacidade.
- Não criar árvore `otel.*` paralela a `SemanticNode`.
- Não exportar direto ao backend nem bloquear o runtime no exporter.
- Não prometer latência, custo ou ausência de PII sem medição e teste.
