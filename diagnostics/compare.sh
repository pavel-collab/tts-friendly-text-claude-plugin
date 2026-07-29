#!/bin/bash
# Сравнение базового прогона (results.tsv) с контрольным (results-v2.tsv).
# Показывает долю удачных фраз по категориям и разбор оставшихся проблем.

set -u
cd "$(dirname "$0")"

A="results.tsv"
B="results-v2.tsv"

for f in "$A" "$B"; do
    [ -f "$f" ] || { printf 'Не найден %s — сначала прогоните соответствующий набор.\n' "$f" >&2; exit 1; }
done

awk -F'\t' '
function isok(v) { return (v == "ok") }
FNR == 1 { next }
NR == FNR {
    a[$1] = isok($3) ? "ok" : "bad"
    acat[$1] = $2
    if (!($2 in seen)) { seen[$2] = 1; order[++nc] = $2 }
    next
}
{
    b[$1] = isok($3) ? "ok" : "bad"
    ids[$1] = 1
}
END {
    for (id in ids) {
        c = acat[id]
        tot[c]++
        if (a[id] == "ok") { oka[c]++; oa++ }
        if (b[id] == "ok") { okb[c]++; ob++ }
        ta++
        if (a[id] == "bad" && b[id] == "ok")  fixed = fixed " " id
        if (a[id] == "ok"  && b[id] == "bad") broke = broke " " id
        if (a[id] == "bad" && b[id] == "bad") still = still " " id
    }

    printf "\n%-12s %8s %8s\n", "category", "before", "after"
    printf "----------------------------------------\n"
    for (i = 1; i <= nc; i++) {
        c = order[i]
        if (!(c in tot)) continue
        mark = (okb[c] > oka[c]) ? "  +" : ((okb[c] < oka[c]) ? "  -" : "")
        printf "%-12s %4d/%-3d %4d/%-3d%s\n", c, oka[c], tot[c], okb[c], tot[c], mark
    }
    printf "----------------------------------------\n"
    printf "%-12s %4d/%-3d %4d/%-3d\n", "TOTAL", oa, ta, ob, ta
    printf "%-12s %7.0f%% %7.0f%%\n\n", "", oa * 100 / ta, ob * 100 / ta

    if (fixed) printf "Исправлено:%s\n", fixed
    if (still) printf "Осталось плохо:%s\n", still
    if (broke) printf "Стало хуже:%s\n", broke
    printf "\n"
}
' "$A" "$B"

if awk -F'\t' 'FNR>1 && $3 != "ok" { n++ } END { exit !(n > 0) }' "$B"; then
    printf 'Фразы, оставшиеся проблемными:\n\n'
    awk -F'\t' '
    FNR == 1 { next }
    NR == FNR { a[$1] = $3; next }
    $3 != "ok" {
        printf "  [%s] %s\n", $1, $4
        printf "        базовый прогон: %s\n", a[$1]
        printf "        после правил:   %s\n\n", $3
    }
    ' "$A" "$B"
fi
