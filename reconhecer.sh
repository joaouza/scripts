#!/usr/bin/env bash
set -u

BASE_DIR="$(pwd)"
encontrados=0

while IFS= read -r -d '' video; do
    pasta="$(dirname "$video")"

    tem_legenda=false
    while IFS= read -r -d '' _; do
        tem_legenda=true
        break
    done < <(find "$pasta" -maxdepth 1 -type f -iname "*.srt" -print0)

    if [ "$tem_legenda" = false ]; then
        printf 'Sem legenda: %s\n' "$video"
        ((encontrados++))
    fi
done < <(find "$BASE_DIR" -type f \( -iname "*.avi" -o -iname "*.mp4" -o -iname "*.mkv" \) -print0 | sort -z)

printf '\nTotal de vídeos sem legenda: %d\n' "$encontrados"
