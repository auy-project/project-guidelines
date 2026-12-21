# 16 — Limite de 500 linhas por arquivo

**Fonte única da norma.** Este é o documento que define o teto de tamanho de arquivo. README,
[02](02-verificacao.md), [07](07-estrutura.md), [10](10-migracao-knudge.md),
[15](15-caso-router-auy.md), [`SKILL.md`](../SKILL.md), as partes em [`parts/`](../parts/) e o
[checklist](../checklists/crate-ready.md) apontam para cá; não repetem a população nem as isenções.

## 1. Norma

`size.file_length`: nenhum arquivo editável de texto passa de 500 linhas. Contam todas as raízes
passadas ao script — `src/`, `tests/`, `examples/`, `docs/`, `checklists/`, `templates/`,
`.agents/` e qualquer outro diretório sob elas — inclusive testes, documentação, exemplos e
configuração. Extensões varridas: `.rs`, `.md`, `.sh`, `.toml`, `.yml`, `.yaml`, `.txt`. O limite
é do arquivo, não só do código de produção: módulo de teste embutido entra na contagem.

A norma substitui o antigo teto de 300 linhas em `src/`. Não há mudança de API pública, de feature
nem de comportamento de crate.

Isenções: arquivo com marcador de gerado nas 5 primeiras linhas; `Cargo.lock` e `*.lock`;
diretórios `target/`, `.git/`, `_ref/` e `draft/`; dados binários e JSON grandes, fora das
extensões varridas. Gerado é derivado: corrija a fonte e regenere, nunca edite à mão.

Acima do teto, separe por responsabilidade: caso de uso por verbo, teste por comportamento,
documento por tema (um documento fonte; os demais links).

## 2. Sinal observável e erro acionável

Ferramenta: [`templates/check_file_length.sh`](../templates/check_file_length.sh), com raízes por
argumento (padrão `.`). O gate é o número 2 da ordem canônica de [02](02-verificacao.md) e está no
[checklist](../checklists/crate-ready.md).

- Verde: `file-length: ok (limite 500)` e saída 0.
- Vermelho: saída 1 e uma linha por arquivo, no formato
  `ERRO: <caminho> tem <N> linhas (limite 500). Separe por responsabilidade; se for gerado, marque @generated nas 5 primeiras linhas.`

O erro nomeia caminho, contagem, limite e próxima ação; a varredura acumula falhas, sem omitir
arquivo.

## 3. População e linha de base

População: todo arquivo de texto editável sob as raízes, com as extensões e as isenções acima.
Não é amostragem: a varredura é recursiva e alcança `tests/`, `examples/`, `docs/` e `.agents/`.

Linha de base (2026-12-20, repo `project-guidelines` sobre `04854b2` com os diffs de documentação
do dia): 37 arquivos de texto editável; `SKILL.md`, com 589 linhas, era o único acima do teto.
Comando e saída observados antes do corte:

```text
$ bash templates/check_file_length.sh .
ERRO: ./SKILL.md tem 589 linhas (limite 500). Separe por responsabilidade; se for gerado, marque @generated nas 5 primeiras linhas.
```

Depois do corte, `SKILL.md` virou índice e o conteúdo segue em quatro partes em `parts/`, todas
abaixo do teto; `bash templates/check_file_length.sh .` imprime `file-length: ok (limite 500)` e
sai 0. O resultado é verificado de novo a cada diff que toca arquivos de texto.

## 4. Gate e ADR ligados ao diff

A mudança de padrão segue o caminho do README ("Como mudar um padrão"): documento fonte (aqui) →
template (`templates/check_file_length.sh`) → gate na ordem de [02](02-verificacao.md) → checklist
e mapa do README. O id `size.file_length` não mudou; mudaram a população e o número.

Não há ADR de crate para esta troca porque nenhum contrato, feature ou comportamento público
mudou. Exceção de crate ao teto continua em `docs/adr/` do crate, com dono, motivo e gatilho de
reavaliação ([08](08-adocao.md)); a decisão que cria ou altera um gate é ligada ao diff
([00](00-principios.md) §8).

## 5. Teste de remoção

Procedimento: crie um arquivo de 501 linhas numa raiz temporária e rode o script com essa raiz;
depois desligue `size.file_length` do `verify` e confirme que nenhum outro gate acusa o arquivo.

```text
$ bash templates/check_file_length.sh /tmp/<raiz>
ERRO: /tmp/<raiz>/big.md tem 501 linhas (limite 500). Separe por responsabilidade; se for gerado, marque @generated nas 5 primeiras linhas.
```

Observado em 2026-12-20: com o gate ligado, saída 1 e erro acima; desligado, o arquivo permanece
e nenhum erro é emitido. O sinal é só dele, então o gate fica. Se um dia deixar de distinguir 501
de 500, sai da matriz pela regra de [00](00-principios.md) §8.
