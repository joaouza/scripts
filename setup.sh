#!/usr/bin/env bash

set -euo pipefail

pacotes_remover=(
    gnome-contacts
    gnome-clocks
    gnome-console
    gnome-maps
    gnome-music
    gnome-snapshot
    gnome-sound-recorder
    gnome-tour
    gnome-tweaks
    gnome-weather
    malcontent
    shotwell
    simple-scan
    totem
    ufw
)

pacotes_instalar=(
    apostrophe
    curl
    exiftool
    ffmpeg
    foliate
    gcolor3
    git
    gnome-terminal
    imagemagick
    mkvtoolnix
    mpv
    papers
    rsync
    thunderbird
    transmission
    wget
    xmlstarlet
    zip
)

repositorios=(
    "git@github.com:joaouza/epub-cleaner.git|/home/joao/Projetos/EPUB Cleaner"
    "git@github.com:joaouza/joaomsouza.github.io.git|/home/joao/Projetos/Página Pessoal"
    "git@github.com:joaouza/scripts.git|/home/joao/Projetos/Scripts"
)

backup_itens=(
    # Arquivos
    "/media/joao/Backup/.bash_aliases|/home/joao/.bash_aliases|arquivo"
    "/media/joao/Backup/.gitconfig|/home/joao/.gitconfig|arquivo"
    "/media/joao/Backup/.mbsyncrc|/home/joao/.mbsyncrc|arquivo"
    "/media/joao/Backup/.ssh|/home/joao|pasta"

    # Pastas
    "/media/joao/Backup/Backup manual/.mozilla|/home/joao|pasta"
    "/media/joao/Backup/Backup manual/.thunderbird|/home/joao|pasta"
    "/media/joao/Backup/Área de trabalho|/home/joao|pasta"
    "/media/joao/Backup/Documentos|/home/joao/Documentos|conteudo"
    "/media/joao/Backup/Imagens|/home/joao/Imagens|conteudo"
    "/media/joao/Backup/Modelos|/home/joao/Modelos|conteudo"
    "/media/joao/Backup/Backup manual/libreoffice|/home/joao/.config|pasta"
    "/media/joao/Backup/Backup manual/mozilla|/home/joao/.config|pasta"
    "/media/joao/Backup/Backup manual/qBittorrent|/home/joao/.config|pasta"
    "/media/joao/Backup/Backup manual/vlc|/home/joao/.config|pasta"
)

comandos_avulsos=(
    "ufw enable"
)

log() {
    printf "[%s] %s\n" "$(date +%H:%M:%S)" "$*"
}

checar_root() {
    if [[ $EUID -ne 0 ]]; then
        echo "Este script precisa ser executado como root."
        echo "Use: sudo $0"
        exit 1
    fi
}

remover_pacotes() {
    log "Removendo pacotes desnecessários..."
    apt purge -y "${pacotes_remover[@]}"

    log "Limpando dependências não utilizadas..."
    apt autoremove -y
}

instalar_pacotes() {
    log "Atualizando lista de pacotes..."
    apt update

    log "Instalando pacotes..."
    apt install -y "${pacotes_instalar[@]}"
}

clonar_repositorios() {
    log "Ajustando permissões da chave SSH..."
    chmod 700 /home/joao/.ssh
    chmod 600 /home/joao/.ssh/id_ed25519
    chown -R joao:joao /home/joao/.ssh

    log "Clonando repositórios..."
    for repo in "${repositorios[@]}"; do
        IFS="|" read -r url destino <<< "$repo"

        log "→ $url → $destino"

        mkdir -p "$destino"
        chown -R joao:joao "$(dirname "$destino")"

        if [[ -d "$destino/.git" ]]; then
            log "Atualizando repositório existente..."
            su - joao -c "git -C '$destino' pull"
        else
            log "Clonando repositório..."
            su - joao -c "git clone '$url' '$destino'"
        fi
    done
}

restaurar_backup() {
    log "Restaurando backup..."

    for item in "${backup_itens[@]}"; do
        IFS="|" read -r origem destino modo <<< "$item"

        log "→ $origem → $destino ($modo)"

        if [[ ! -e "$origem" ]]; then
            log "Aviso: $origem não existe, pulando..."
            continue
        fi

        case "$modo" in
            conteudo)
                mkdir -p "$destino"
                rsync -a "$origem"/ "$destino"/
                ;;
            pasta)
                rsync -a "$origem" "$destino"
                ;;
            arquivo)
                mkdir -p "$(dirname "$destino")"
                rsync -a "$origem" "$destino"
                ;;
            *)
                log "Modo desconhecido: $modo"
                ;;
        esac
    done
}

corrigir_permissoes() {
    log "Corrigindo permissões de /home/joao..."
    chown -R joao:joao /home/joao
}

configurar_sudo() {
    local user_file="/etc/sudoers.d/joao"
    local defaults_file="/etc/sudoers.d/00-custom"

    echo "joao ALL=(ALL:ALL) ALL" > "$user_file"
    chmod 440 "$user_file"

    touch "$defaults_file"

    grep -qE '^\s*Defaults\s+pwfeedback\b' "$defaults_file" || \
        echo "Defaults pwfeedback" >> "$defaults_file"

    grep -qE '^\s*Defaults\s+insults\b' "$defaults_file" || \
        echo "Defaults insults" >> "$defaults_file"

    chmod 440 "$defaults_file"
}

customizar_grub() {
    local arquivo="/etc/default/grub"
    local grub="/boot/grub/custom.cfg"

    grep -qxF "GRUB_BACKGROUND=''" "$arquivo" || echo "GRUB_BACKGROUND=''" >> "$arquivo"
    cp /home/joao/Documentos/custom.cfg "$grub"

    update-grub
}

instalar_extensoes() {
    log "Instalando extensões do GNOME..."

    local zip_file="/home/joao/Documentos/clipboard-indicator_48.zip"

    if [[ ! -f "$zip_file" ]]; then
        log "Aviso: Arquivo $zip_file não encontrado, pulando instalação da extensão."
        return
    fi

    local uuid
    uuid=$(unzip -p "$zip_file" metadata.json | grep -oP '"uuid"\s*:\s*"\K[^"]+')

    if [[ -z "${uuid:-}" ]]; then
        log "Erro: Não foi possível determinar o UUID da extensão no arquivo ZIP."
        return
    fi

    local target_dir="/home/joao/.local/share/gnome-shell/extensions/$uuid"

    su - joao -c "mkdir -p '$target_dir'"
    su - joao -c "unzip -o '$zip_file' -d '$target_dir'"

    log "Extensão $uuid instalada com sucesso em $target_dir"
}

configurar_gnome() {
    log "Aplicando configurações do GNOME (gsettings)..."

    su - joao -c '
        export DISPLAY=:0
        export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus

        gsettings set org.gnome.desktop.wm.preferences action-right-click-titlebar '\''toggle-maximize'\''
        gsettings set org.gnome.desktop.interface clock-show-weekday true
        gsettings set org.gnome.mutter center-new-windows true
    '
}

executar_comandos_avulsos() {
    if [[ ${#comandos_avulsos[@]} -eq 0 ]]; then
        log "Nenhum comando avulso configurado, pulando..."
        return
    fi

    log "Executando comandos avulsos..."

    for entrada in "${comandos_avulsos[@]}"; do
        local usuario="root"
        local cmd="$entrada"

        if [[ "$entrada" == "root|"* ]]; then
            usuario="root"
            cmd="${entrada#root|}"
        elif [[ "$entrada" == "joao|"* ]]; then
            usuario="joao"
            cmd="${entrada#joao|}"
        fi

        log "→ [$usuario] $cmd"

        if [[ "$usuario" == "joao" ]]; then
            su - joao -c "$cmd"
        else
            bash -c "$cmd"
        fi
    done
}

main() {
    checar_root

    instalar_pacotes
    remover_pacotes
    restaurar_backup
    corrigir_permissoes
    clonar_repositorios
    configurar_sudo
    customizar_grub
    instalar_extensoes
    configurar_gnome
    executar_comandos_avulsos

    ufw enable
    log "Processo concluído."
}

main "$@"
