#!/bin/bash

# ===========================================
# Розширена версія скрипта підрахунку файлів
#
# Реалізує завдання для самостійної роботи (п. 2.4):
#   1. підрахунок файлів із заданим розширенням  (-e)
#   2. директорія передається параметром          (-d)
#   3. рекурсивний обхід піддиректорій            (-r)
#   4. підрахунок загального розміру              (завжди)
#
# Лабораторна робота №2
# ===========================================

set -u

TARGET_DIR="/etc"
EXTENSION=""
RECURSIVE=0
MAXDEPTH=1

usage() {
    cat <<EOF
Використання: $(basename "$0") [опції]

Опції:
  -d, --dir <шлях>     директорія для аналізу (типово: /etc)
  -e, --ext <розш.>    враховувати лише файли з розширенням (напр. conf)
  -r, --recursive      рекурсивний обхід піддиректорій
  -h, --help           показати цю довідку

Приклади:
  $(basename "$0")
  $(basename "$0") -d /var/log -e log
  $(basename "$0") -d /etc -r -e conf
EOF
}

# Розмір у людяному вигляді
human_size() {
    local bytes=$1
    if command -v numfmt >/dev/null 2>&1; then
        numfmt --to=iec --suffix=B "$bytes"
    else
        echo "${bytes}B"
    fi
}

# --- Розбір аргументів ---
while [ $# -gt 0 ]; do
    case "$1" in
        -d|--dir)
            [ $# -ge 2 ] || { echo "Помилка: --dir потребує значення" >&2; exit 2; }
            TARGET_DIR="$2"; shift 2 ;;
        -e|--ext)
            [ $# -ge 2 ] || { echo "Помилка: --ext потребує значення" >&2; exit 2; }
            EXTENSION="$2"; shift 2 ;;
        -r|--recursive)
            RECURSIVE=1; MAXDEPTH=; shift ;;
        -h|--help)
            usage; exit 0 ;;
        *)
            echo "Помилка: невідомий параметр '$1'" >&2
            usage >&2
            exit 2 ;;
    esac
done

# --- Перевірки ---
if [ ! -d "$TARGET_DIR" ]; then
    echo "Помилка: директорія '$TARGET_DIR' не існує" >&2
    exit 1
fi

if [ ! -r "$TARGET_DIR" ]; then
    echo "Помилка: немає прав на читання '$TARGET_DIR'" >&2
    exit 1
fi

# --- Формування параметрів find ---
# DIR_ARGS — спільні для всіх типів об'єктів;
# NAME_ARGS — фільтр за розширенням, застосовується лише до звичайних файлів
# (інакше статистика директорій і посилань рахувала б об'єкти з тим самим
# розширенням у назві, що неправильно).
DIR_ARGS=("$TARGET_DIR")
[ -n "$MAXDEPTH" ] && DIR_ARGS+=(-maxdepth "$MAXDEPTH")
NAME_ARGS=()
[ -n "$EXTENSION" ] && NAME_ARGS+=(-name "*.${EXTENSION#.}")

# --- Підрахунок ---
files=$(find "${DIR_ARGS[@]}" "${NAME_ARGS[@]}" -type f 2>/dev/null | wc -l)
dirs=$(find "${DIR_ARGS[@]}" -mindepth 1 -type d 2>/dev/null | wc -l)
links=$(find "${DIR_ARGS[@]}" -type l 2>/dev/null | wc -l)

total_bytes=$(find "${DIR_ARGS[@]}" "${NAME_ARGS[@]}" -type f -printf '%s\n' 2>/dev/null |
              awk '{sum += $1} END {print sum + 0}')

# --- Виведення ---
echo "=================================================="
echo " Статистика директорії: $TARGET_DIR"
echo " Режим: $([ "$RECURSIVE" -eq 1 ] && echo 'рекурсивний' || echo 'без рекурсії')"
[ -n "$EXTENSION" ] && echo " Фільтр за розширенням: *.$EXTENSION"
echo "=================================================="
printf "  Звичайні файли:      %s\n" "$files"
printf "  Директорії:          %s\n" "$dirs"
printf "  Символічні посилання:%s\n" " $links"
printf "  Загальний розмір:    %s (%s байт)\n" "$(human_size "$total_bytes")" "$total_bytes"
echo "--------------------------------------------------"
exit 0
