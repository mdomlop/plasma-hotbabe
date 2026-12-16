#!/bin/sh
# cputemp.sh - imprime la temperatura de la CPU en °C (p. ej. "54.0").
# Sale con código 1 si no encuentra ningún sensor válido.
#
# HB_SYSFS_ROOT permite apuntar a un árbol /sys falso (solo para pruebas).

root="${HB_SYSFS_ROOT:-}"

# emit <miligrados>: imprime en °C si el valor es razonable (0..150 °C)
emit() {
    awk -v v="$1" 'BEGIN { t = v / 1000; if (t > 0 && t < 150) { printf "%.1f\n", t; exit 0 } exit 1 }'
}

# pick_hwmon <dir>: elige la mejor lectura de un dispositivo hwmon
pick_hwmon() {
    hw="$1"
    for want in "Package id 0" "Tdie" "Tctl" "CPU"; do
        for lbl in "$hw"/temp*_label; do
            [ -r "$lbl" ] || continue
            if [ "$(cat "$lbl" 2>/dev/null)" = "$want" ]; then
                f="${lbl%_label}_input"
                [ -r "$f" ] && { cat "$f" 2>/dev/null; return 0; }
            fi
        done
    done
    for f in "$hw"/temp*_input; do
        [ -r "$f" ] && { cat "$f" 2>/dev/null; return 0; }
    done
    return 1
}

# 1) hwmon: controladores de temperatura de CPU conocidos
for hw in "$root"/sys/class/hwmon/hwmon*; do
    [ -r "$hw/name" ] || continue
    case "$(cat "$hw/name" 2>/dev/null)" in
        coretemp|k10temp|zenpower|zenpower3|cpu_thermal|cpu-thermal|soc_thermal|bcm2835_thermal|sun8i_thermal|rockchip_thermal|armada_thermal) ;;
        *) continue ;;
    esac
    if v=$(pick_hwmon "$hw") && emit "$v"; then exit 0; fi
done

# 2) thermal_zone: primero las que parecen de CPU, luego cualquiera
for pass in cpu any; do
    for tz in "$root"/sys/class/thermal/thermal_zone*; do
        [ -r "$tz/type" ] && [ -r "$tz/temp" ] || continue
        if [ "$pass" = cpu ]; then
            case "$(cat "$tz/type" 2>/dev/null)" in
                x86_pkg_temp|*cpu*|*CPU*|*soc*) ;;
                *) continue ;;
            esac
        fi
        if v=$(cat "$tz/temp" 2>/dev/null) && emit "$v"; then exit 0; fi
    done
done

exit 1
