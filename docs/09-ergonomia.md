# 09 — Ergonomia

**Status: contrato de forma. Peso máximo entre os padrões deste corpus.**

Ergonomia é o custo de chegar à ação correta: quantas linhas, quantos conceitos, quantas decisões e
quantas tentativas o usuário gasta para fazer a coisa certa. A meta é uma superfície simples,
intuitiva, em que **o caminho correto é o mais curto de aplicar** — a forma que o `router-auy`
consolidou, inspirada no modelo do Hono (`app.use`, `app.route`, um contexto por request).

## 1. Peso e precedência

Há um piso que nenhuma regra de ergonomia derruba: correção, confiança (linguagem é dado, destino
autoriza), acessibilidade, determinismo e ausência de ferramenta aberta.

Sujeito ao piso, a ergonomia **decide o empate**: entre duas formas corretas, escolhe-se a que exige
menos para acertar. Um padrão de estilo, documentação ou estrutura que torne o caminho correto mais
longo deve se justificar pelo piso ou ser revisto. Este documento vence os demais em caso de tensão,
depois do piso.

Ergonomia não é minimalismo nem mágica:

- minimalismo esconde poder; ergonomia revela o poder no momento em que ele é necessário;
- mágica adivinha; ergonomia faz o default ser seguro e o desvio ser explícito;
- simplicidade de superfície não é ambiguidade de semântica: `simples` nunca significa `implícito`
  para autoridade, CSRF, efeito ou confiança.

## 2. A forma canônica

O `router-auy` 0.2.0 é a referência de superfície. O mapeamento completo está em
[`15-caso-router-auy`](15-caso-router-auy.md).

```rust
#[route(GET, "/busca", "site.search", auth = public)]
#[derive(Deserialize)]
struct Search;

async fn search(_: Ctx<Search>) -> RouteResult {
    Ok(axum::response::Response::new(axum::body::Body::empty()))
}

#[app]
fn app() -> Result<App, RouteError> {
    scope! { state: (), with: [], routes: [Search] }
}

app()?.serve(listener).await?; // única entrega nomeada
```

Elementos que todo crate deve reconhecer:

|Elemento|Forma|Regra|
|---|---|---|
|Entrada|`#[app]` sobre uma construtora + `scope!`|uma porta, um registry; sem segundo inicializador|
|Declaração|`#[route(METHOD, PATH, OP, ...)]`|um atributo por operação; sem macro paralela|
|Sintaxe|`:id`/`{id}` e literais|o que não é suportado falha em compile time com opções válidas|
|Configuração|`with: [...]` em `scope!`|antes de qualquer `mount`; depois é `UnsafeManifest`|
|Contexto|`Ctx<R>`|um extractor; leitura tipada de params, query, corpo e extensões|
|Fechamento|`finish()` chamado por `#[app]`|única validação cruzada, uma vez|
|Entrega|`App: Service<Request>` e `App::serve`|fuga nomeada, documentada, uma só|
|Erro|`RouteError` / envelope HTTP|código estável, sem `reproduce` no envelope comum|

Regra de ouro: **um crate, uma entrada; uma operação, um contexto; um erro, uma saída.**

## 3. Regras

- **E1. Uma porta de entrada.** O usuário não escolhe entre `new`, `default`, `builder` e `from_*`
  para começar. Os demais são privados ou `doc(hidden)` para macro.
- **E2. Uma forma de fazer.** Sem alias, sem construtor alternativo, sem "modo legado". Crate
  interno: API nova remove a antiga no mesmo diff. API publicada: a nova deprecia a antiga com
  remoção agendada ([11 §3](11-publicacao-semver.md)); alias sem prazo é dívida.
- **E3. Default seguro; perigo mais longo.** O que é comum é curto e seguro; o que é consequente
  exige mais palavras (autorização, efeito, confirmação, `unsafe`). Nunca o contrário.
- **E4. Progressão sem segunda API.** Três linhas resolvem o hello world; o caso completo cresce por
  composição do mesmo tipo, não por um "advanced" paralelo.
- **E5. Erro cedo.** Prefira erro de compilação (tipo, newtype, sealed, `#[diagnostic]`). Em runtime,
  erro com `code`, `message`, `reproduce`, `hint` com opções válidas, `retryable?`; nunca eco de
  valor sensível e nunca ação padrão.
- **E6. Configuração antes de montar; validação no fim.** O que foi declarado depois do `mount` é
  rejeitado, não descartado. `finish` é o único ponto que valida o manifesto inteiro.
- **E7. Um contexto, não N extractors.** O handler recebe um `Ctx<R>` tipado como único argumento e
  tira dele o que precisa. Extractor paralelo é segunda convenção.
- **E8. Composição declarativa.** Rotas, configuração, middleware e arquivos especiais compõem no
  mesmo atributo/`scope!`, sem sair do caminho tipado. Se o caso comum exige `merge`, `nest`,
  `layer` ou `mount` manual, isso é lacuna de ergonomia registrada, não resposta padrão.
- **E9. Uma entrega explícita.** `serve`/`Service` (ou equivalente) é único, nomeado e documentado;
  avisa que camadas depois dele não passam pela política do contrato. Não crie `_raw`, `_inner`,
  `_unchecked` como hábito.
- **E10. Nomes simétricos.** `with_*` configura, verbo nomeia ação, substantivo nomeia dado. Sem
  `build`/`finalize`/`init`/`setup` como sinônimos de `finish`/`new`.
- **E11. O tipo faz o trabalho.** Newtype, sealed, `#[must_use]`, `#[non_exhaustive]`, `From` só
  quando não relaxa invariante. O caso comum não exige turbofish nem anotação de tipo.
- **E12. Exemplo mínimo é teste.** Todo exemplo de doc compila; `examples/` tem o menor programa
  por fluxo e roda no gate. Exemplo com `unwrap` é bug de ergonomia.
- **E13. Descoberta sem manual.** O nome diz o efeito; o erro lista opções válidas; o prelude, se
  existir, remove import sem criar ambiguidade. O usuário não precisa saber o nome do crate interno.
- **E14. Sem vazamento de framework.** A superfície não expõe tipo do framework em parâmetro,
  extractor ou construtor do caso comum. Quando o contrato é declaradamente sobre um adaptador, o
  tipo aparece só na borda nomeada de entrega (`RouteResult`, `Project`, `serve`); feature projeta
  capacidade, não reescreve a API.
- **E15. Simples não esconde autoridade.** O atalho não decide permissão, não infere origem, não
  pula CSRF, não confia em entrada. O que o atalho faz é declarar, de forma curta, o que já é seguro.
- **E16. Custo de manter.** Cada atalho tem um dono e um teste. Atalho que ninguém usa sai; atalho
  que dois jeitos fazem a mesma coisa vira dívida.

## 4. Métricas

Ergonomia se mede, não se afirma. A contagem antiga baseada em `route!`/`params!` no `fire-test`
ficou obsoleta com a superfície 0.2.0. O baseline atual está em
[`15-caso-router-auy`](15-caso-router-auy.md) §4: 11 linhas e 1 import no menor exemplo, 1 decisão
obrigatória, 1 forma de declarar e 0 turbofish. A direção continua: reduzir cerimônia manual até o
caso comum ser atributo + `Ctx`.

Toda superfície nomeia o ator (agente, desenvolvedor, operador, pessoa usuária), a tarefa e os
meios, e mede passos, ambiguidade, recuperação e adaptação imposta.

|Métrica|Teto|Como|
|---|---|---|
|Linhas do menor programa correto|≤ 12|`examples/minimal.rs`|
|Imports do menor programa|≤ 2|mesmo arquivo|
|Conceitos antes do primeiro request|≤ 3|entrada, operação, contexto|
|Decisões obrigatórias antes de funcionar|≤ 1|estado do app|
|Formas de fazer a mesma coisa|1|revisão de API|
|Turbofish obrigatório no caso comum|0|exemplo|
|Passos para corrigir um erro|≤ 2|mensagem + `hint`|
|Handlers sem contexto tipado|0|`Ctx` em toda operação|
|Escapes manuais no caso comum|0|sem `_raw`, `into_*` ou `layer` manual|
Contagem de linha/import é revisão declarada, não gate frágil. O que vira gate: exemplo compila,
doctest passa, fixture de erro falha pelo motivo certo, `examples/` builda.

### 4.1 Unidade de ergonomia

`Ergonomia = (Ator, Tarefa, Superfície, Meios, Custo, Resultado)`. Atores não são intercambiáveis:
o agente paga contexto por decisão correta; o integrador, descoberta da fronteira; o operador,
diagnóstico e recuperação; a pessoa usuária, a tarefa com os meios que tem. População e quem paga o
custo são declarados.

Não é ergonomia: estética; "intuitivo" sem tarefa e número; média (use mediana, variância e
estratos); só caminho feliz; só ponteiro; checklist de acessibilidade (contraste e alvo são piso,
não tarefa concluída); gate isolado; culpa do usuário.

### 4.2 O que medir

|Dimensão|Pergunta|Sinal|
|---|---|---|
|Passos|Ações extras até a ação correta|`steps_added`|
|Tempo|Tempo até a primeira ação correta|`time_ms`, com baseline|
|Erros|Tentativas erradas e tipo|`errors`, `barrier_codes`|
|Assistência|Ajuda humana necessária|`assistance_needed`|
|Recuperação|Custo de voltar depois do erro|passos; `recovery-available`|
|Ambiguidade|Duas leituras competentes divergem|casos de aceite/recusa|
|Adaptação imposta|Quem mudou: sistema ou pessoa|contrato × esforço do ator|
|Carga de memória|O ator lembra o que o sistema poderia mostrar|`turns`, `files_opened`, `ctx_bytes`|
|Abandono|Desistiu|`success: false`, `logged-out`|

Medição vem de execução real, no mesmo `git_sha`, com baseline declarado.

### 4.3 Forma declarada e nível E

Toda superfície pública declara ator, tarefa, superfície, meios, custo, baseline, nível E, teto,
evidência e revalidação, no contrato ou no registro de evidência. Sem evidência o estado é
`not_verified`, com dono e próximo comando, nunca verde. Referência a pessoa é opaca, sem PII
(MAIA 28 §7; `specs/exclusion-evidence.schema.json`).

O nível E0–E4 é o de [03](03-testes.md) §6.1: E1 é automação; E2, especialista em AT; E3, pessoas
afetadas com baseline e variância; E4, longitudinal. Chamar E1 de universal é a falha que o nível
existe para impedir.

### 4.4 Meios e ônus da adaptação

A mesma operação é percebida, operada e provada por mais de um meio, com o mesmo `id`, efeito
declarado e resultado observável; handler paralelo que reimplementa a regra é segunda verdade.
Preferências de idioma, contraste, escala, movimento e meio são dados resolvidos no composition
root antes da primeira pintura, e `--brief` nunca remove informação necessária a um meio.
Meios considerados: teclado, ponteiro, toque, voz, leitor de tela, ampliador, Braille, switch,
controle por olhar quando declarado, CLI e saída textual.

O ônus da adaptação é do sistema: a mudança para a pessoa participar é visível, inspecionável e
reversível; ela não justifica a adaptação nem paga a manutenção. Acomodação razoável é direito
individual com limite de ônus demonstrável. Modo acessível separado, formulário de exceção e
configuração que a pessoa sustenta sozinha são rejeitados.

Não existe gate `ergonomics.*`: os gates existentes olham ângulos (semântica, projeções,
evidência, `ctx`, erro, comando, waiver). Gate prova a forma declarada; experiência humana fica em
amostragem ([03](03-testes.md) §6.1).

### 4.5 Critério de saúde

Ator, tarefa, superfície e meios nomeados; custo com baseline, mediana e variância; nível E
correspondente ao executado; nenhuma adaptação imposta; erro e recuperação operáveis sem
assistência não declarada; falha não exclui (há alternativa ou recuperação); teto e `not_verified`
impressos com dono e próximo comando; achado ligado ao diff que muda contrato ou gerador.
Isso não prova conforto nem equidade entre corpos: amostra não generaliza e especialista não
substitui as pessoas afetadas.

## 5. Teste de ergonomia

- **Caminho curto** é doctest e `examples/minimal.rs`: compila e roda.
- **Caminho errado** é `tests/ui`: configurar depois do fechamento, path com `?` ou captura órfã,
  bearer forjado como autoridade, dois contextos, operação fora do registry, feature incompatível.
  A fixture falha pelo motivo declarado, com mensagem que ensina.
- **Recuperação** é asserção: o erro lista opções válidas e não ecoa valor sensível.
- **Descoberta** é exercício de revisão: alguém sem contexto escreve o hello world olhando só o
  rustdoc.
- **Adoção** é contagem no `fire-test`/`examples`: quantas specs manuais ainda existem.
- Ergonomia não se prova por screenshot nem por opinião; se não há exemplo, contagem ou fixture,
  é alegação.

## 6. Revisão de API

Perguntas obrigatórias antes de aprovar uma superfície nova:

1. Qual é a primeira linha que o usuário escreve?
2. Qual é o menor programa correto, e ele cabe em 12 linhas e 2 imports?
3. O que acontece quando o usuário erra: compila? se compila, o erro é acionável?
4. Quantas formas existem de fazer a mesma coisa? (a resposta certa é uma)
5. O caminho inseguro é mais longo que o seguro?
6. O usuário precisa saber qual framework está embaixo?
7. O que está configurado depois do ponto de validação? (a resposta certa é nada)
8. O erro lista as opções válidas?
9. O nome diz o efeito, ou o efeito está escondido?
10. A feature muda a forma da API? (não pode)
11. O padrão novo remove o antigo, ou convive com ele?
12. Qual teste prova cada resposta acima?

## 7. Anti-padrões

- Sopa de extractors: cada necessidade é um parâmetro novo do handler.
- Type tetris: para usar o caso comum o usuário precisa nomear 4 genéricos.
- Turbofish obrigatório, `where` ilegível, trait pública sem `#[diagnostic::on_unimplemented]`.
- Segundo construtor, segundo builder, segundo runtime "por compatibilidade".
- Configuração aceita e ignorada em silêncio.
- Default inseguro e opção segura escondida atrás de feature.
- `unwrap` em exemplo, `todo!()` em doc, `#[doc(hidden)]` no caminho normal.
- Macros que escondem a operação a ponto de o registry não ser auditável.
- Fuga manual (`into_*`, `_raw`, `merge`, `layer`) como caminho comum.
- Expor tipo do framework, do backend ou do crate interno na assinatura pública.
- Feature que muda semântica em vez de só habilitar capacidade.
- Alias mantido "para não quebrar" sem ciclo de depreciação.
- Docs que começam pela implementação em vez do menor exemplo.

## 8. Aplicação aos crates

|Crate|Entrada|Contexto|Caminho curto|
|---|---|---|---|
|`router-auy`|`#[app]` + `scope!`|`Ctx<R>`|`#[route]` → `with:` → `finish` → `serve`|
|`html-auy`|`html!`/`Page`|valores tipados (`Text`, `Href`, `Class`)|tag literal + tipo que escolhe o escape|
|`template-auy`|`view!`|props tipadas|descrição declarativa → AST → `Markup`|
|`css-auy`|folha/`TwClass`|`CssIdent`|token tipado, sem string livre|
|`auth-auy`|verificação única|`Principal`/sessão|uma cadeia de autenticação, autorização no destino|
|`commons-auy`|`Telemetry`|política de campos|emitir, nunca instalar subscriber|
|`db-auy`|repositório/porta|registro tipado|uma transação explícita|
|`vector-auy`|namespace|vetor tipado|uma operação por verbo|

Cada crate declara no `MODULE.md` sua entrada, seu contexto e sua fuga explícita (se houver).

## 9. Não fazer

- Não crie segunda convenção "por um tempo".
- Não esconda autoridade, CSRF, origem ou confiança atrás de atalho.
- Não aceite configuração que não será usada.
- Não exija o framework para usar o contrato.
- Não use ergonomia como argumento para relaxar lint, pular teste ou reduzir acessibilidade.
- Não declare ergonomia boa sem exemplo, contagem ou fixture.
- Não use `Routes::new`, `mount`, `into_axum` ou `params!` como referência de API: são formas retiradas em `router-auy` 0.2.0.
