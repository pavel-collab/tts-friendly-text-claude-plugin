#!/bin/bash
# Диагностический прогон тест-фраз через встроенный TTS macOS.
# Использование:
#   ./run.sh                  — все фразы базового набора
#   ./run.sh numbers abbrev   — только указанные категории
#   SET=v2 ./run.sh           — набор phrases-v2.tsv → results-v2.tsv
#   VOICE="Yuri" ./run.sh     — другой голос
#
# Клавиши: o — читается нормально, x — плохо, r — повторить, s — пропустить, q — выход.

set -u
cd "$(dirname "$0")"

VOICE="${VOICE:-Milena (Enhanced)}"
RATE="${RATE:-180}"
SUFFIX="${SET:+-$SET}"
PHRASES="phrases${SUFFIX}.tsv"
RESULTS="results${SUFFIX}.tsv"

[ -f "$PHRASES" ] || { printf 'Не найден набор фраз: %s\n' "$PHRASES" >&2; exit 1; }

[ -f "$RESULTS" ] || printf 'id\tcategory\tverdict\ttext\n' > "$RESULTS"

# Уже оценённые id, чтобы прогон можно было прервать и продолжить.
done_ids=" $(tail -n +2 "$RESULTS" | cut -f1 | tr '\n' ' ') "

want=" $* "
total=0
graded=0

while IFS=$'\t' read -r id category text <&3; do
    [ "$id" = "id" ] && continue
    [ -z "${id:-}" ] && continue
    [ $# -gt 0 ] && [[ "$want" != *" $category "* ]] && continue
    [[ "$done_ids" == *" $id "* ]] && continue
    total=$((total + 1))

    printf '\n\033[1m[%s]\033[0m \033[2m%s\033[0m\n' "$id" "$category"
    printf '  %s\n' "$text"

    while true; do
        printf '%s' "$text" | say -v "$VOICE" -r "$RATE"
        printf '  \033[2m[o] ок  [x] плохо  [r] повтор  [s] пропустить  [q] выход\033[0m '
        read -rsn1 key < /dev/tty
        case "$key" in
            o|O|о|О) printf '\033[2K\r  \033[32m✓ ок\033[0m\n'
                     printf '%s\t%s\tok\t%s\n' "$id" "$category" "$text" >> "$RESULTS"
                     graded=$((graded + 1)); break ;;
            x|X|ч|Ч) printf '\033[2K\r  \033[31m✗ плохо\033[0m — что именно не так (Enter — пропустить описание): '
                     read -r note < /dev/tty
                     printf '%s\t%s\tbad: %s\t%s\n' "$id" "$category" "$note" "$text" >> "$RESULTS"
                     graded=$((graded + 1)); break ;;
            r|R|к|К) printf '\033[2K\r' ;;
            s|S|ы|Ы) printf '\033[2K\r  \033[2m— пропущено\033[0m\n'; break ;;
            q|Q|й|Й) printf '\033[2K\r\n\033[1mОстановлено.\033[0m Оценено в этом прогоне: %s\n' "$graded"
                     printf 'Результаты: %s\n' "$PWD/$RESULTS"; exit 0 ;;
        esac
    done
done 3< "$PHRASES"

printf '\n\033[1mГотово.\033[0m Оценено: %s из %s\n' "$graded" "$total"
printf 'Результаты: %s\n' "$PWD/$RESULTS"
