for d in */; do
    nome="${d%/}"
    if [[ "$nome" =~ ^(.*),\ (The|A|An)(\ \([0-9]{4}\))?$ ]]; then
        nome="${BASH_REMATCH[2]} ${BASH_REMATCH[1]}"
    else
        nome="${nome% ([0-9][0-9][0-9][0-9])}"
    fi
    mapfile -d '' videos < <(find "$d" -maxdepth 1 -type f \( -iname '*.mkv' -o -iname '*.mp4' -o -iname '*.avi' \) -print0)
    if (( ${#videos[@]} > 1 )); then
        printf 'Ignorado (múltiplos vídeos): %s\n' "$d"
        continue
    elif (( ${#videos[@]} == 0 )); then
        continue
    fi
    ext="${videos[0]##*.}"
    mv -- "${videos[0]}" "${d}${nome}.${ext,,}"
    mapfile -d '' subs < <(find "$d" -maxdepth 1 -type f -iname '*.srt' -print0)
    if (( ${#subs[@]} == 1 )); then
        mv -- "${subs[0]}" "${d}${nome}.en.srt"
    elif (( ${#subs[@]} > 1 )); then
        printf 'Aviso (múltiplas legendas): %s\n' "$d"
    fi

    find "$d" -maxdepth 1 -type f ! \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.avi' -o -iname '*.srt' \) -exec rm -f -- {} +
done
