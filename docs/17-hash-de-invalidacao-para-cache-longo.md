# 17 — Hash de invalidação para cache longo

**Fonte única da norma.** Todo crate que declara `immutable` ou `max-age` acima de 86400 s deve exigir um sinal de invalidação na URL do recurso. `README.md`, `checklists/crate-ready.md`, `docs/02`, `docs/07` e o caso do `router-auy` em `docs/15` apontam para cá.

## 1. Norma

```text
immutable OU max-age > 86400  ⇒  AssetVersion canônico  ⇒  URL com ?v=<hash>
```

O valor de `v` é o prefixo de 12 caracteres hexadecimais do SHA-256 do conteúdo servido. Conteúdo novo produz URL nova; conteúdo idêntico produz a mesma URL. Relógio, contador e timestamp não são invalidação.

## 2. Responsabilidade

O **framework** gera o hash: no `router-auy`, `AssetVersion::from_bytes(&bytes)` e `Asset::new` usam o mesmo digest, calculado uma vez no build/boot. O consumidor obtém `Asset::version()` / `Asset::versioned_url()` e referencia a URL; nunca escreve o hash, escolhe algoritmo ou calcula por requisição.

## 3. Falha em tempo de compilação

A regra não é runtime: declarar cache longo sem `AssetVersion` não compila.

- `CachePlan::public` aceita no máximo 86400 s; acima disso, `assert!` em contexto const aborta a compilação.
- `CachePlan::versioned` e `CachePlan::asset` são os únicos construtores de prazo longo e `immutable`, e exigem `AssetVersion`.
- Os campos de `CachePlan` são `pub(crate)`: struct literal de consumidor não compila.
- `#[route(cache = public(...))]` recusa segundos acima de 86400 na expansão da macro.
No `router-auy`, sem hash o teto é 86400 s; com hash, `CachePlan::asset` e `ASSET_CACHE` permitem o preset canônico de 1 ano imutável. A macro só emite prazo curto.

Não existe fallback que troque `immutable` por revalidação em silêncio. No `router-auy`, uma URL de asset sem `?v=` ou com valor diferente do hash calculado recebe `404`.

## 4. Sinal observável e erro acionável

Erro acionável: `compile_error!` com a exigência de `AssetVersion`, erro de campo privado ou `404` na URL divergente. O consumidor corrige a declaração ou referencia a URL devolvida pelo gerador canônico. Nenhuma exceção silenciosa.

## 5. População e linha de base

População: todo asset servido por `Routes::assets`, todo documento HTML com referências a assets e todo `Cache-Control` de longo prazo emitido por handler. No `fire-test` (2026-12-20), o binário `assemble` passou a gerar as URLs versionadas com `AssetVersion::from_bytes`, substituindo o hash escrito à mão; o `preload` do CSS é verificado contra a versão do asset. ADR 0014 registra o before/after.

## 6. Teste de remoção

Remover o `assert!` de `CachePlan::public`, abrir os campos ou aceitar `?v=` arbitrário no adaptador faz os casos `trybuild` e os testes `unversioned_asset_is_not_served` / `preload_uses_the_canonical_asset_version` falharem. A regra vive no contrato do crate, na macro e nesta norma.

## 7. Gatilho de reavaliação

Mudança no algoritmo de digest do `Asset`, necessidade de CDN que descarte query string, ou evidência de que o prefixo de 12 hex colide na população real.
