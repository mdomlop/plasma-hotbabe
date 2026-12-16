#!/bin/sh
# Compila translate/<idioma>.po -> contents/locale/<idioma>/LC_MESSAGES/plasma_applet_<Id>.mo
# Requiere gettext (msgfmt). Uso: sh translate/build.sh
DIR=$(cd "$(dirname "$0")" && pwd)
ID=$(sed -n 's/.*"Id": *"\([^"]*\)".*/\1/p' "$DIR/../metadata.json")
for po in "$DIR"/*.po; do
    [ -e "$po" ] || continue
    lang=$(basename "$po" .po)
    out="$DIR/../contents/locale/$lang/LC_MESSAGES"
    mkdir -p "$out"
    msgfmt -o "$out/plasma_applet_$ID.mo" "$po" && echo "OK $lang"
done
