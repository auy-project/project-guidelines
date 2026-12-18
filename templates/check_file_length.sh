#!/usr/bin/env bash
# Gate `size.file_length` (docs/02): arquivo de produção em src/ ≤ 300 linhas.
#
# Migrado de knudge@d837b82 scripts/check_file_length.sh, com duas adaptações:
# - arquivo gerado (@generated nas primeiras linhas) é isento: não é editado à mão;
# - aceita raízes por argumento (workspace multi-crate ou src de um crate só).
#
# Módulo de teste embutido conta: o limite é do arquivo, não do código "de produção"
# dentro dele. Se o teste inflou o arquivo, separe por comportamento.
#
# Uso: tools/check-file-length.sh [raiz...]
set -euo pipefail

limit=300
status=0
roots=("$@")
if ((${#roots[@]} == 0)); then
    if [[ -d crates ]]; then
        roots=(crates)
    else
        roots=(src)
    fi
fi

while IFS= read -r -d '' file; do
    if head -n 5 "$file" | grep -q '@generated'; then
        continue
    fi
    lines=$(wc -l <"$file")
    if ((lines > limit)); then
        printf 'ERRO: %s tem %d linhas (limite %d; separe por responsabilidade)\n' \
            "$file" "$lines" "$limit" >&2
        status=1
    fi
done < <(find "${roots[@]}" -type f -name '*.rs' -path '*/src/*' -print0)

if ((status == 0)); then
    printf 'file-length: ok (limite %d)\n' "$limit"
fi
exit "$status"
