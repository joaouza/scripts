#!/usr/bin/env bash

if [ "$#" -ne 2 ]; then
    echo "Uso incorreto!"
    echo "Modo de uso: bash $0 <string-a> <string-b>"
    exit 1
fi

STRING_A="$1"
STRING_B="$2"

echo "Você vai substituir todas as ocorrências de:"
echo "  [DE]: '$STRING_A'"
echo "  [PARA]: '$STRING_B'"
echo "No diretório atual e subdiretórios: $(pwd)"
read -rp "Deseja continuar? (s/N) " resposta

case "$resposta" in
    [sS][iI][sS]|[sS])
        echo "Iniciando a substituição..."
        ;;
    *)
        echo "Operação cancelada."
        exit 0
        ;;
esac

find . -type f -not -path '*/.git*' -not -path '*/node_modules*' | while IFS= read -r arquivo; do
    if grep -Iq . "$arquivo"; then
        sed -i "s|${STRING_A}|${STRING_B}|g" "$arquivo"
        echo "Processado: $arquivo"
    fi
done

echo "Substituição concluída com sucesso!"
