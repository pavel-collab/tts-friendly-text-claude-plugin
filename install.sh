#!/bin/bash
# Установка скиллов tts и tts-fix в ~/.claude/skills/ через симлинки.
# Правки в этом проекте применяются сразу, переустановка не нужна.
#
#   ./install.sh              — установить
#   ./install.sh --uninstall  — удалить
#   ./install.sh --status     — показать текущее состояние

set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)/skills"
DST="$HOME/.claude/skills"
SKILLS=(tts tts-fix)
SHARED=(rules.md dictionary.md)

red()   { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
dim()   { printf '\033[2m%s\033[0m\n' "$*"; }

link() {
    local target="$1" name="$2"
    if [ -e "$name" ] && [ ! -L "$name" ]; then
        red "  ! $name существует и не является симлинком — пропущен"
        red "    удалите его вручную и запустите установку снова"
        return 1
    fi
    ln -sfn "$target" "$name"
    dim "  → $(basename "$(dirname "$name")")/$(basename "$name")"
}

case "${1:-install}" in
--status)
    for s in "${SKILLS[@]}"; do
        if [ -d "$DST/$s" ]; then
            green "$s установлен"
            for f in SKILL.md "${SHARED[@]}"; do
                if [ -L "$DST/$s/$f" ]; then
                    dim "  $f → $(readlink "$DST/$s/$f")"
                else
                    red "  $f отсутствует или не симлинк"
                fi
            done
        else
            dim "$s не установлен"
        fi
    done
    ;;

--uninstall)
    for s in "${SKILLS[@]}"; do
        if [ -d "$DST/$s" ]; then
            rm -rf "${DST:?}/$s"
            green "Удалён $s"
        fi
    done
    dim "Кэш ~/.cache/tts оставлен, при необходимости удалите вручную."
    ;;

install)
    [ -d "$SRC" ] || { red "Не найден каталог $SRC"; exit 1; }
    mkdir -p "$DST" "$HOME/.cache/tts"

    ok=1
    for s in "${SKILLS[@]}"; do
        mkdir -p "$DST/$s"
        link "$SRC/$s/SKILL.md" "$DST/$s/SKILL.md" || ok=0
        for f in "${SHARED[@]}"; do
            link "$SRC/_shared/$f" "$DST/$s/$f" || ok=0
        done
    done

    echo
    if [ "$ok" = 1 ]; then
        green "Готово. Скиллы установлены в $DST"
        dim "Перезапустите Claude Code, затем проверьте: /tts и /tts-fix"
    else
        red "Установка завершена с ошибками — см. сообщения выше."
        exit 1
    fi
    ;;

*)
    red "Неизвестный аргумент: $1"
    dim "Использование: ./install.sh [--uninstall|--status]"
    exit 1
    ;;
esac
