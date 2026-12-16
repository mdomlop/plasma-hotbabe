#!/bin/sh
# themes.sh <dir-temas-incluidos>
#
# Descubre los temas (carpetas de imágenes) disponibles. Orden de prioridad
# (si hay dos temas con el mismo nombre, gana el primero):
#   1. $XDG_DATA_HOME/hotbabe/themes   (~/.local/share/hotbabe/themes)
#   2. <dir>/hotbabe/themes para cada dir de $XDG_DATA_DIRS
#   3. el directorio de temas incluido con el widget (argumento $1)
#
# Salida (separada por tabuladores):
#   #user <TAB> <carpeta de temas del usuario>
#   <id> <TAB> <carpeta> <TAB> <imagen1> <TAB> <imagen2> ...
#
# Formato de un tema: una carpeta con imágenes. El orden va de "temperatura
# baja" (primera) a "temperatura alta" (última). Si existe un fichero `descr`
# (formato original de hot-babe: opcionalmente el nº de imágenes en la primera
# línea y luego un nombre de fichero por línea) se respeta ese orden; si no, se
# usan todas las imágenes de la carpeta por orden alfanumérico (1, 2, ... 10).

user_dir="${XDG_DATA_HOME:-$HOME/.local/share}/hotbabe/themes"
mkdir -p "$user_dir" 2>/dev/null
printf '#user\t%s\n' "$user_dir"

roots="$user_dir"
oldifs=$IFS; IFS=:
for d in ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
    [ -n "$d" ] && roots="$roots:$d/hotbabe/themes"
done
IFS=$oldifs
[ -n "$1" ] && roots="$roots:$1"

seen="|"
IFS=:
for root in $roots; do   # la lista se expande una sola vez, aquí
    IFS=$oldifs
    [ -d "$root" ] || continue
    for d in "$root"/*/; do
        [ -d "$d" ] || continue
        d="${d%/}"
        id="${d##*/}"
        case "$seen" in *"|$id|"*) continue ;; esac

        imgs=""
        if [ -f "$d/descr" ]; then
            first=$(head -n 1 "$d/descr" | tr -d '\r')
            case "$first" in ''|*[!0-9]*) start=1 ;; *) start=2 ;; esac
            imgs=$(tail -n +"$start" "$d/descr" | tr -d '\r' | while IFS= read -r f; do
                [ -n "$f" ] && [ -f "$d/$f" ] && printf '\t%s' "$f"
            done)
        fi
        if [ -z "$imgs" ]; then
            imgs=$( { ls -v "$d" 2>/dev/null || ls "$d" 2>/dev/null; } | while IFS= read -r f; do
                lower=$(printf '%s' "$f" | tr 'A-Z' 'a-z')
                case "$lower" in
                    *.png|*.jpg|*.jpeg|*.webp|*.svg|*.gif) [ -f "$d/$f" ] && printf '\t%s' "$f" ;;
                esac
            done)
        fi
        [ -n "$imgs" ] || continue

        seen="${seen}${id}|"
        printf '%s\t%s%s\n' "$id" "$d" "$imgs"
    done
done
exit 0
