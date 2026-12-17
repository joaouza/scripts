#!/bin/bash

set -uo pipefail

DESTINO="/media/joao/Backup"

ORIGENS=(
    # Arquivos
    "/home/joao/.bash_aliases"
    "/home/joao/.gitconfig"

    # Pastas
    "/home/joao/.config/StardewValley/Saves/TwelveOaks_453669105"
    "/home/joao/.ssh"
    "/home/joao/Área de trabalho"
    "/home/joao/Documentos"
    "/home/joao/Imagens"
    "/home/joao/Modelos"
    "/home/joao/Projetos/Scripts/setup.sh"
)

if [ ! -d "$DESTINO" ]; then
    echo "Erro: O destino $DESTINO não está acessível ou montado." >&2
    exit 1
fi

for ORIGEM in "${ORIGENS[@]}"; do
    if [ -e "$ORIGEM" ]; then
        NOME="$(basename "$ORIGEM")"
        echo "Processando: $ORIGEM -> $DESTINO/$NOME"

        if [ -d "$ORIGEM" ]; then
            rsync -a -u --delete \
                -i \
                --exclude="Capturas de tela" \
                "$ORIGEM/" "$DESTINO/$NOME/" || echo "Aviso: rsync reportou erros em $ORIGEM"

        elif [ -f "$ORIGEM" ]; then
            rsync -a -u \
                -i \
                "$ORIGEM" "$DESTINO/" || echo "Aviso: rsync reportou erros no arquivo $ORIGEM"
        fi
    else
        echo "Aviso: origem não encontrada, ignorando: $ORIGEM" >&2
    fi
done

echo "Backup concluído com sucesso!"
