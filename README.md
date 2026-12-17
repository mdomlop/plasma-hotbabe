# Hot Babe — Plasma 6 Widget
![Hot-babe icon](https://raw.githubusercontent.com/mdomlop/plasma-hotbabe/master/package/contents/hotbabe.png "Hotbabe icon")

Hot-babe is a small graphical utility which displays the system activity in a very special way.

KDE Plasma 6 port of the classic [*hot-babe*](https://sourceforge.net/projects/hotbabe/): 
displays an image that smoothly transitions as the **CPU temperature** rises. It
works just like any standard Plasma widget and can be placed on the **panel** 
or the **desktop**.

* [Original version](https://sourceforge.net/projects/hotbabe/)

* [Original homepage (down)](http://dindinx.net/hotbabe)

## Installation

Requirements: Plasma 6 (`kpackagetool6` comes included with it).

```sh
./install.sh            # install or update
./install.sh --remove   # uninstall
```

(Terminal-free alternative: `./build-plasmoid.sh` generates `hotbabe.plasmoid`, which
can be installed via *Add Widgets → Get New Widgets → Install Widget From Local File*.)

Afterwards: right-click on the desktop or panel → **Add or Manage Widgets**
→ search for **Hot Babe** and drag it wherever you want. If you just updated and
still see the old version: `systemctl --user restart plasma-plasmashell.service`.

## Configuration (right-click the widget → Configure)

| Option | What it does |
|---|---|
| **Theme** | Image collection to use. |
| **First / last image at** | Temperature range. The first image is shown at the lowest temperature and the last at the highest; in between, they crossfade continuously. |
| **Opacity** | Image transparency. |
| **Update every** | How often (in seconds) the temperature is read. |
| **Temperature over image** | Displays the temperature reading on top of the image. |

Includes a preview with a slider to test how the theme transitions.
The widget does not draw a background (the images are transparent). It is marked
as having a "configurable background", so Plasma should offer an option to enable
it from desktop edit mode (unverified on a real Plasma setup).

## Adding Themes

A theme is simply a **folder containing images**. Copy it to:

```
~/.local/share/hotbabe/themes/
```

(the **Open themes folder** button in the settings takes you straight there). It
will show up as soon as you open the settings, without needing to restart anything.

- Images are ordered from **lowest temperature (first)** to **highest temperature (last)**.
- By default, they are sorted by filename in natural order (`1.png, 2.png, 10.png`).
- Formats: PNG, JPG, WebP, SVG, GIF. PNG with transparency is recommended; keep the dimensions consistent across all images.
- Optional: a `descr` file to enforce a custom order. It uses the **exact same format as hot-babe**
  (the first line specifying the image count is optional, followed by one filename per line):
  ```
  3
  cold.png
  warm.png
  hot.png
  ```
- A user theme sharing the same name as a built-in theme will override it.
- System-wide themes are also searched in `/usr/share/hotbabe/themes`.

Includes the `default` theme (the 5 original drawings).

## Where the Temperature Comes From

`contents/scripts/cputemp.sh` reads `/sys/class/hwmon` (Intel `coretemp`,
AMD `k10temp`/`zenpower`, ARM SoCs, etc.) and falls back to `/sys/class/thermal`. It
requires no special permissions or `lm_sensors`. If no sensor is found, the widget
displays the first image and the tooltip states "Temperature unavailable". To troubleshoot:

```sh
sh package/contents/scripts/cputemp.sh      # should print e.g. 54.0
cat /sys/class/hwmon/hwmon*/name
```

## Testing

```sh
pip install PySide6-Essentials
tests/run_all.sh
```

These tests validate the scripts against a mock `/sys`, render the visual component
offscreen, and run the full `main.qml` against Plasma stubs. **They do not replace
testing on an actual Plasma desktop**: they do not cover native Plasma APIs (see
`tests/stubs`). To preview the widget without installing it: `plasmoidviewer -a package`
(requires the `plasma-sdk` package; translations are not loaded in this mode).

## Project Structure

```
package/
  metadata.json
  contents/
    ui/        main.qml (widget), HotBabeView.qml (image blending),
               ThemeScanner.qml, configGeneral.qml, Util.js
    config/    main.xml (options), config.qml
    scripts/   cputemp.sh, themes.sh
    themes/    default/
    locale/    es/ (compiled translation)
  translate/   es.po, build.sh
```

## License

The new code is under GPL3. (see `LICENSE`).

* package/contents/hotbabe.png: The "Artistic License"
* package/contents/themes/default/1.png: The "Artistic License"
* package/contents/themes/default/2.png: The "Artistic License"
* package/contents/themes/default/3.png: The "Artistic License"
* package/contents/themes/default/4.png: The "Artistic License"


Artistic License (see `LICENSE.original`), same as the original *hot-babe*:
© 2002-2004 David Odin and Cyprien Laplace; artwork © 2002-2004 Bruno Bellamy
(see `copyright` and `CONTRIBUTORS`).

## Read more

* [Debian problem](https://lwn.net/Articles/113644/)