#!/bin/sh
# Instala (o actualiza) el widget para el usuario actual.
#   ./install.sh            instala / actualiza
#   ./install.sh --remove   desinstala
cd "$(dirname "$0")" || exit 1
ID=org.hotbabe.widget
if [ "$1" = "--remove" ]; then
    exec kpackagetool6 -t Plasma/Applet -r "$ID"
fi
kpackagetool6 -t Plasma/Applet -u package 2>/dev/null || kpackagetool6 -t Plasma/Applet -i package || exit 1
echo
echo "Listo. Si ya lo tenías en el escritorio/panel y no ves los cambios, reinicia Plasma:"
echo "  systemctl --user restart plasma-plasmashell.service"
