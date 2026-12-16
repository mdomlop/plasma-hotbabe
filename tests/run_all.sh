#!/bin/sh
# Ejecuta todas las pruebas. Necesita: sh, python3 y PySide6 (pip install PySide6-Essentials).
cd "$(dirname "$0")/.." || exit 1
rc=0
filter() { grep -v "^qt\.qpa\|propagateSizeHints"; }
run() { # título comando...
    echo "== $1"; shift
    out=$("$@" 2>&1); r=$?
    printf '%s\n' "$out" | filter
    [ $r -eq 0 ] || rc=1
}
run "scripts (cputemp.sh, themes.sh)"            sh tests/test_scripts.sh
run "componente visual (HotBabeView.qml)"        python3 tests/test_view.py
run "integración (main.qml con stubs de Plasma)" python3 tests/test_integration.py
[ $rc -eq 0 ] && echo "TODO OK" || echo "HAY FALLOS"
exit $rc
