# Hot Babe — widget de Plasma 6

Versión para KDE Plasma 6 del clásico *hot-babe*: muestra una imagen que va
cambiando de forma suave según sube la **temperatura de la CPU**. Funciona como
cualquier widget de Plasma: se puede poner en el **panel** o en el **escritorio**.

## Instalación

Requisitos: Plasma 6 (`kpackagetool6` viene con él).

```sh
./install.sh            # instala o actualiza
./install.sh --remove   # desinstala
```

(Alternativa sin terminal: `./build-plasmoid.sh` genera `hotbabe.plasmoid`, que se
instala desde *Añadir elementos gráficos → Obtener nuevos → Instalar desde archivo local*.)

Después: clic derecho en el escritorio o el panel → **Añadir o gestionar widgets**
→ busca **Hot Babe** y arrástralo donde quieras. Si acabas de actualizar y ves
la versión vieja: `systemctl --user restart plasma-plasmashell.service`.

## Configuración (clic derecho sobre el widget → Configurar)

| Opción | Qué hace |
|---|---|
| **Tema** | Colección de imágenes a usar. |
| **Primera / última imagen a** | Rango de temperatura. A la primera temperatura se ve la primera imagen y a la segunda la última; entre medias se mezclan de forma continua. |
| **Opacidad** | Transparencia de la imagen. |
| **Actualizar cada** | Cada cuántos segundos se lee la temperatura. |
| **Temperatura sobre la imagen** | Muestra la cifra encima. |

Hay una vista previa con un deslizador para ver cómo se transforma el tema.
El widget no dibuja fondo (las imágenes son transparentes). Está declarado como
"fondo configurable", así que Plasma debería ofrecer activarlo desde el modo edición
del escritorio (sin verificar en un Plasma real).

## Añadir temas

Un tema es una **carpeta con imágenes**. Cópiala a:

```
~/.local/share/hotbabe/themes/
```

(el botón **Abrir carpeta de temas** de la configuración te lleva ahí). Aparece al
abrir la configuración, sin reiniciar nada.

- Las imágenes van de la de **temperatura más baja (primera)** a la **más alta (última)**.
- Por defecto se ordenan por nombre en orden natural (`1.png, 2.png, 10.png`).
- Formatos: PNG, JPG, WebP, SVG, GIF. Mejor PNG con transparencia; tamaño igual en todas.
- Opcional: un fichero `descr` para fijar el orden. Es el **mismo formato de hot-babe**
  (la primera línea con el número de imágenes es opcional, luego un nombre de fichero por línea):
  ```
  3
  frio.png
  templado.png
  caliente.png
  ```
- Un tema de tu carpeta con el mismo nombre que uno incluido lo sustituye.
- Los temas del sistema se buscan también en `/usr/share/hotbabe/themes`.

Se incluye el tema `default` (los 5 dibujos originales).

## De dónde sale la temperatura

`contents/scripts/cputemp.sh` lee `/sys/class/hwmon` (`coretemp` de Intel,
`k10temp`/`zenpower` de AMD, SoC ARM…) y, si no, `/sys/class/thermal`. No necesita
permisos especiales ni `lm_sensors`. Si no encuentra sensor, el widget muestra la
primera imagen y el tooltip indica "Temperatura no disponible". Para diagnosticar:

```sh
sh package/contents/scripts/cputemp.sh      # debe imprimir p. ej. 54.0
cat /sys/class/hwmon/hwmon*/name
```

## Pruebas

```sh
pip install PySide6-Essentials
tests/run_all.sh
```

Prueban los scripts con un `/sys` falso, el componente visual renderizado
offscreen y `main.qml` completo contra stubs de Plasma. **No sustituyen probarlo en
un Plasma real**: lo que no cubren son las APIs propias de Plasma (ver
`tests/stubs`). Para ver el widget sin instalarlo: `plasmoidviewer -a package`
(paquete `plasma-sdk`; ahí no se cargan las traducciones).

## Estructura

```
package/
  metadata.json
  contents/
    ui/        main.qml (widget), HotBabeView.qml (mezcla de imágenes),
               ThemeScanner.qml, configGeneral.qml, Util.js
    config/    main.xml (opciones), config.qml
    scripts/   cputemp.sh, themes.sh
    themes/    default/
    locale/    es/ (traducción compilada)
  translate/   es.po, build.sh
```

## Licencia

Artistic License (ver `LICENSE`), igual que el *hot-babe* original:
© 2002-2004 David Odin y Cyprien Laplace; imágenes © 2002-2004 Bruno Bellamy
(ver `copyright` y `CONTRIBUTORS`).
