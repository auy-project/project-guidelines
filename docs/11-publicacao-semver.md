# 11 — Publicação e SemVer

**Status: contrato.** Base: SemVer 2.0.0 (<https://semver.org>) e Cargo 1.100 (skill `cargo`,
capítulos 03, 04, 12, 13, 14 e 16). Todo crate do produto AUY é público no crates.io.

## 1. A política

- O número da versão é promessa, não rótulo: publicado o `x.y.z`, o conteúdo é imutável para sempre.
  Correção sai como versão nova.
- A API pública é o que o consumidor alcança: todo item visível no docs.rs do crate publicado, mais
  o comportamento observável (saída, códigos de erro, defaults, MSRV). Item `doc(hidden)` não é
  superfície; se o comportamento dele muda para o usuário, ainda é mudança de API.
- O crate publicado depende do registry, nunca do checkout: toda dependência `path`/`git` do grafo
  publicado tem `version` e é publicada antes; o crates.io rejeita o resto.
- `0.y.z` é desenvolvimento inicial: cada `y` é uma fronteira de compatibilidade para o consumidor
  (o caret não cruza `0.y`). Comece em `0.1.0`; quebra sobe `y`, nunca `z`.
- `1.0.0` congela a API pública; depois dela a tabela da §2 vale integralmente.

## 2. Tabela de incremento

|Mudança na API pública|Incremento|
|---|---|
|Remover ou renomear item público; mudar assinatura, tipo de retorno ou bounds|MAJOR|
|Tornar campo público privado; adicionar campo a struct pública sem `#[non_exhaustive]`|MAJOR|
|Remover variante; adicionar variante a enum exhaustive; remover trait impl pública|MAJOR|
|Mudar default observável, semântica de código de erro ou comportamento documentado|MAJOR|
|Remover feature ou tirar feature do `default` quando isso muda comportamento|MAJOR|
|Subir requisito mínimo de dependência cujo tipo aparece na API|MAJOR|
|Adicionar item, trait, impl, método, módulo público ou feature opcional|MINOR|
|Adicionar variante a enum `#[non_exhaustive]`; adicionar código de erro novo|MINOR|
|Depreciar item (`#[deprecated]`); anunciar remoção futura|MINOR|
|Subir a MSRV (`rust-version`): convenção do ecossistema Rust, registre no changelog|MINOR|
|Corrigir bug sem mudar a API; documentação; desempenho interno; exemplo|PATCH|
|Atualizar dependência sem subir o requisito mínimo nem mudar a API|PATCH|
|Pré-release `x.y.z-alpha.N` / `-rc.N` antes do release; nunca é a versão padrão do consumidor|—|

Regras que decorrem da tabela:

- Enum e struct que podem crescer são `#[non_exhaustive]` ([06](06-superficie-publica.md) §4): é o
  que torna extensão MINOR em vez de MAJOR.
- Nova impl que relaxa invariante de tipo de confiança (`From<String>` em `Href`) é bug, não versão.
- Metadados de build (`+sha`) não expressam compatibilidade: a precedência os ignora. Não os use
  para distinguir releases.
- Pré-release ordena abaixo da versão final (`1.0.0-rc.1 < 1.0.0`) e não é resolvida sem pedido
  explícito; o release final é o que o consumidor recebe.

## 3. Ciclo de depreciação

- `#[deprecated(since = "x.y.z", note = "substitua por ...")]` por pelo menos um MINOR; a remoção
  acontece no próximo MAJOR (em `0.y`, no próximo `0.(y+1)`).
- Feature segue a mesma regra; desligá-la do `default` quando muda comportamento é MAJOR.
- O `CHANGELOG.md` registra o anúncio e a remoção; o consumidor não descobre pela falha de build.

## 4. Yank

- Yank não apaga: esconde a versão de novas resoluções; locks existentes continuam funcionando.
- Use só para versão quebrada, insegura ou publicada por engano; nunca para "apagar" segredo
  (rotacione o segredo antes) nem como substituto de correção.
- Documente no changelog e publique a correção imediatamente. A versão yanked nunca é reutilizada.

## 5. Identidade no crates.io

|Campo|Regra|
|---|---|
|`name`|Único, ASCII, ≤ 64 caracteres, sem nome reservado/Windows; o crates.io é first-come, reserve cedo|
|`version`|SemVer obrigatório; igual à do workspace quando herdado|
|`description`|Uma frase, texto simples (sem Markdown)|
|`license`/`license-file`|Expressão SPDX 2.3; no AUY é `MIT OR Apache-2.0`, com `LICENSE-MIT` e `LICENSE-APACHE` versionados; `license-file` só quando não há expressão|
|`repository`|URL do repositório-fonte|
|`readme`|`README.md` empacotado; renderiza no crates.io|
|`keywords`|≤ 5, ASCII, ≤ 20 caracteres|
|`categories`|≤ 5 slugs exatos de `crates.io/category_slugs`|
|`rust-version`|MSRV real, testada em CI|
|`documentation`|Omitido: o crates.io aponta para o docs.rs|
|`homepage`|Só com site próprio; nunca igual a `repository`/`documentation`|
|`publish`|`["crates-io"]` explícito; `false` só fora do grafo publicado|
|`include`|Só o necessário: `/src`, `/README.md`, `/LICENSE-*`, `/CHANGELOG.md`|

- `[package.metadata.docs.rs] all-features = true` e `rustdoc-args = ["--cfg", "docsrs"]` em todo
  crate publicado.
- O README do crate renderiza no crates.io: links absolutos, exemplo mínimo que compila, licença.
- `target/`, segredo, `.env`, dado grande de teste e site gerado nunca entram no `.crate`; o limite
  do crates.io é 10 MB e `cargo package --list` é a revisão.

## 6. Pipeline de release

```bash
# 1. versão e changelog: edite Cargo.toml e CHANGELOG.md no mesmo diff
# 2. prova
cargo test --workspace --all-features --locked
cargo test --workspace --no-default-features --locked
# 3. artefato
cargo package --list
cargo package
# 4. ensaio
cargo publish --dry-run --locked
# 5. publicação folha → raiz (aguarde o índice entre uma e outra)
cargo publish -p <module>-core --locked
cargo publish -p <module>-auy --locked
# 6. tag do commit publicado
git tag -a vX.Y.Z -m "vX.Y.Z" && git push origin vX.Y.Z
```

- Árvore limpa: `--allow-dirty` só com intenção declarada.
- O `Cargo.lock` do workspace é commitado; o pacote recebe um lock minimizado automaticamente.
- O baseline do `semver-checks` é a última versão publicada, não o checkout.
- Workspace publica na ordem de dependência com `-p`; `--workspace` não dispensa a ordem.

## 7. Gates

|Gate|Comando|Prova|
|---|---|---|
|`manifest.identity`|`cargo metadata --no-deps`|`description`, `license`, `repository`, `rust-version`, `readme` presentes|
|`pkg.check`|`cargo package --list` e `cargo package`|Só o necessário; sem segredo nem artefato; tarball extraído compila; < 10 MB|
|`pkg.dry_run`|`cargo publish --dry-run --locked`|Manifesto e pacote publicáveis sem upload|
|`api.semver`|`cargo semver-checks` contra baseline|Nenhuma quebra fora de MAJOR|
|`api.snapshot`|`cargo public-api` → `docs/ref/api.txt`|Diff de exports revisado|

Sem baseline publicado, `api.semver` começa na primeira publicação; a ausência de baseline não
autoriza quebra silenciosa.

## 8. Token e owners

- Token é segredo: `~/.cargo/credentials.toml` ou provider do SO no desktop; secret do runner no CI;
  nunca em `Cargo.toml`, `.cargo/config.toml`, log ou histórico de shell.
- Vazou: revogue e rotacione antes de qualquer outra ação; yank não apaga código.
- Owners de time (`github:org:team`), não conta pessoal: continuidade do crate. Time publica e faz
  yank, mas não gerencia owners.
- `cargo login` interativo; `cargo logout` remove o token local.

## 9. CI de release

- Job de publish só em tag protegida `v*`, em ambiente nomeado, com `permissions: contents: read` e
  o token em secret. PR roda `package` e `--dry-run`; tag publica.
- `--locked` em tudo: o release nunca resolve dependência nova.
- O `.crate` publicado é retido como artefato: prova do que saiu.
- Falha no meio do grafo: corrija e publique a próxima folha; não reescreva a versão.

## 10. Não fazer

- Publicar de árvore suja, sem changelog ou sem `--dry-run`.
- Reutilizar versão ou "corrigir" uma versão publicada.
- Incremento de PATCH para quebra de API.
- Dependência `path`/`git` sem `version` no grafo publicado.
- Token em arquivo versionado, log ou histórico de shell.
- Yank como deleção.
