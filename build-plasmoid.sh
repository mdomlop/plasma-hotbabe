#!/bin/sh
# Genera hotbabe.plasmoid (zip instalable desde "Añadir elementos gráficos > Obtener nuevos > Instalar desde archivo local")
cd "$(dirname "$0")/package" || exit 1
rm -f ../hotbabe.plasmoid
zip -qr ../hotbabe.plasmoid metadata.json contents translate LICENSE copyright && echo "creado hotbabe.plasmoid"
