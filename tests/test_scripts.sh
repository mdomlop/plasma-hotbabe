#!/bin/sh
# Pruebas de cputemp.sh y themes.sh con árboles falsos. Uso: sh tests/test_scripts.sh
here=$(cd "$(dirname "$0")/.." && pwd)
S="$here/package/contents/scripts"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0
check() { # nombre esperado obtenido
    if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1: esperado [$2] obtenido [$3]"; fail=1; fi
}
mk() { mkdir -p "$(dirname "$T/$1/$2")"; printf '%s\n' "$3" > "$T/$1/$2"; }

# --- cputemp.sh ---
# AMD: Tctl 71 / Tdie 61 -> debe preferir Tdie
mk amd sys/class/hwmon/hwmon0/name nvme
mk amd sys/class/hwmon/hwmon0/temp1_input 30000
mk amd sys/class/hwmon/hwmon1/name k10temp
mk amd sys/class/hwmon/hwmon1/temp1_label Tctl;  mk amd sys/class/hwmon/hwmon1/temp1_input 71000
mk amd sys/class/hwmon/hwmon1/temp2_label Tdie;  mk amd sys/class/hwmon/hwmon1/temp2_input 61250
check "AMD prefiere Tdie y salta nvme" 61.2 "$(HB_SYSFS_ROOT=$T/amd sh $S/cputemp.sh)"
# Intel: Package id 0 sobre los cores
mk intel sys/class/hwmon/hwmon3/name coretemp
mk intel sys/class/hwmon/hwmon3/temp1_label "Package id 0"; mk intel sys/class/hwmon/hwmon3/temp1_input 48000
mk intel sys/class/hwmon/hwmon3/temp2_label "Core 0";       mk intel sys/class/hwmon/hwmon3/temp2_input 52000
check "Intel usa Package id 0" 48.0 "$(HB_SYSFS_ROOT=$T/intel sh $S/cputemp.sh)"
# Sin etiquetas: primer temp*_input
mk nolabel sys/class/hwmon/hwmon0/name cpu_thermal; mk nolabel sys/class/hwmon/hwmon0/temp1_input 55500
check "ARM sin etiquetas" 55.5 "$(HB_SYSFS_ROOT=$T/nolabel sh $S/cputemp.sh)"
# Solo thermal_zone: prefiere x86_pkg_temp sobre acpitz
mk tz sys/class/thermal/thermal_zone0/type acpitz;         mk tz sys/class/thermal/thermal_zone0/temp 27800
mk tz sys/class/thermal/thermal_zone1/type x86_pkg_temp;   mk tz sys/class/thermal/thermal_zone1/temp 66000
check "thermal_zone prefiere x86_pkg_temp" 66.0 "$(HB_SYSFS_ROOT=$T/tz sh $S/cputemp.sh)"
# Solo acpitz: último recurso
mk acpi sys/class/thermal/thermal_zone0/type acpitz; mk acpi sys/class/thermal/thermal_zone0/temp 41000
check "ultimo recurso acpitz" 41.0 "$(HB_SYSFS_ROOT=$T/acpi sh $S/cputemp.sh)"
# Valor absurdo en hwmon -> cae a thermal_zone
mk bad sys/class/hwmon/hwmon0/name k10temp; mk bad sys/class/hwmon/hwmon0/temp1_input -1000
mk bad sys/class/thermal/thermal_zone0/type x86_pkg_temp; mk bad sys/class/thermal/thermal_zone0/temp 50000
check "valor invalido cae a thermal_zone" 50.0 "$(HB_SYSFS_ROOT=$T/bad sh $S/cputemp.sh)"
# Nada
mkdir -p "$T/empty"
out=$(HB_SYSFS_ROOT=$T/empty sh $S/cputemp.sh); rc=$?
check "sin sensores: salida vacia" "" "$out"; check "sin sensores: exit 1" 1 "$rc"

# --- themes.sh ---
bundled="$T/bundled"; user="$T/xdg/hotbabe/themes"
mkdir -p "$bundled/default" "$bundled/orden" "$user/Mi tema" "$user/default" "$user/vacio" "$user/descr texto"
for i in 0 1 2; do : > "$bundled/default/$i.png"; done
printf '3\n0.png\n1.png\n2.png\n' > "$bundled/default/descr"
# 'orden': sin descr, debe ordenar 2 antes que 10
for n in 1 2 10; do : > "$bundled/orden/$n.png"; done; : > "$bundled/orden/notas.txt"
# tema de usuario con espacios y mayúsculas
: > "$user/Mi tema/a b.PNG"; : > "$user/Mi tema/c.jpg"
# tema de usuario que sombrea al incluido 'default'
: > "$user/default/solo.png"
# 'vacio' sin imágenes -> se ignora
: > "$user/vacio/readme.txt"
# descr en CRLF, sin contador, orden invertido, y una entrada inexistente
: > "$user/descr texto/z.png"; : > "$user/descr texto/y.png"
printf 'z.png\r\nfantasma.png\r\ny.png\r\n' > "$user/descr texto/descr"

out=$(XDG_DATA_HOME="$T/xdg" XDG_DATA_DIRS="$T/nonexistent" sh $S/themes.sh "$bundled")
tab=$(printf '\t')
check "linea #user" "#user${tab}$user" "$(printf '%s\n' "$out" | sed -n 1p)"
check "tema con espacios" "Mi tema${tab}$user/Mi tema${tab}a b.PNG${tab}c.jpg" "$(printf '%s\n' "$out" | grep '^Mi tema')"
check "usuario sombrea al incluido" "default${tab}$user/default${tab}solo.png" "$(printf '%s\n' "$out" | grep '^default')"
check "orden natural (2 antes de 10)" "orden${tab}$bundled/orden${tab}1.png${tab}2.png${tab}10.png" "$(printf '%s\n' "$out" | grep '^orden')"
check "descr CRLF respeta orden e ignora inexistentes" "descr texto${tab}$user/descr texto${tab}z.png${tab}y.png" "$(printf '%s\n' "$out" | grep '^descr texto')"
check "carpeta sin imagenes ignorada" "0" "$(printf '%s\n' "$out" | grep -c '^vacio')"
check "total de temas" "4" "$(printf '%s\n' "$out" | grep -vc '^#')"
# con el tema 'default' incluido real (descr original de hot-babe)
out2=$(XDG_DATA_HOME="$T/xdg2" XDG_DATA_DIRS="" sh $S/themes.sh "$here/package/contents/themes")
check "tema default real (descr original)" "default${tab}$here/package/contents/themes/default${tab}0.png${tab}1.png${tab}2.png${tab}3.png${tab}4.png" "$(printf '%s\n' "$out2" | grep '^default')"
check "crea carpeta de usuario" "yes" "$([ -d "$T/xdg2/hotbabe/themes" ] && echo yes || echo no)"
exit $fail
