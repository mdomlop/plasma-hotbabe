"""Ejecuta main.qml de verdad con stubs de Plasma: temperatura real vía cputemp.sh
(sobre un /sys falso), descubrimiento de temas con themes.sh y cambio de tema."""
import os, re, shutil, subprocess, sys, tempfile
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PySide6.QtCore import QObject, Slot, QUrl, QTimer, Qt
from PySide6.QtGui import QGuiApplication, QImage, QPainter, QColor
from PySide6.QtQuick import QQuickView

here = os.path.dirname(os.path.abspath(__file__))
pkg = os.path.join(here, "..", "package", "contents")
tmp = tempfile.mkdtemp()

# --- árbol /sys falso y XDG con un tema de usuario "Mi tema" (con espacio)
sysroot = os.path.join(tmp, "root"); hw = os.path.join(sysroot, "sys/class/hwmon/hwmon0")
os.makedirs(hw)
open(os.path.join(hw, "name"), "w").write("k10temp\n")
open(os.path.join(hw, "temp1_label"), "w").write("Tctl\n")
tempfile_ = os.path.join(hw, "temp1_input")
def set_temp(c): open(tempfile_, "w").write(f"{int(c*1000)}\n")
set_temp(40)
xdg = os.path.join(tmp, "xdg"); udir = os.path.join(xdg, "hotbabe", "themes", "Mi tema")
os.makedirs(udir)
for i, col in enumerate(["#ff0000", "#0000ff"]):
    img = QImage(194, 320, QImage.Format_ARGB32); img.fill(Qt.transparent)
    p = QPainter(img); p.setBrush(QColor(col)); p.setPen(Qt.NoPen); p.drawRect(20, 20, 150, 150); p.end()
    img.save(os.path.join(udir, f"{i}.png"))

# --- copia de la UI adaptada: sin i18n (stub JS) y sin el adjunto Plasmoid.backgroundHints
ui = os.path.join(tmp, "contents", "ui")
shutil.copytree(os.path.join(pkg, "ui"), ui)
shutil.copytree(os.path.join(pkg, "scripts"), os.path.join(tmp, "contents", "scripts"))
shutil.copytree(os.path.join(pkg, "themes"), os.path.join(tmp, "contents", "themes"))
open(os.path.join(ui, "T.js"), "w").write('''.pragma library
function i18n(f) { var a = Array.prototype.slice.call(arguments, 1); return f.replace(/%(\\d)/g, function(m, n) { return a[n-1]; }); }
''')
m = open(os.path.join(ui, "main.qml")).read()
m = re.sub(r"^\s*Plasmoid\.backgroundHints:.*\n", "", m, flags=re.M)
m = m.replace("i18n(", "T.i18n(").replace('import "Util.js" as Util', 'import "Util.js" as Util\nimport "T.js" as T')
open(os.path.join(ui, "main.qml"), "w").write(m)
open(os.path.join(ui, "Wrap.qml"), "w").write('''import QtQuick
import org.kde.plasma.plasmoid
Item {
    id: wrap; width: 194; height: 320
    property alias main: ld.item
    function setTheme(id) { Plasmoid.configuration.theme = id }
    function setCfg(k, v) { Plasmoid.configuration[k] = v }
    Loader { id: ld; anchors.fill: parent; source: "main.qml" }
}''')

class Runner(QObject):
    @Slot(str, result=str)
    def run(self, cmd):
        env = dict(os.environ, HB_SYSFS_ROOT=sysroot, XDG_DATA_HOME=xdg, XDG_DATA_DIRS="")
        return subprocess.run(["sh", "-c", cmd], capture_output=True, text=True, env=env).stdout

app = QGuiApplication(sys.argv)
runner = Runner()
v = QQuickView(); v.setColor(Qt.transparent)
v.engine().addImportPath(os.path.join(here, "stubs"))
v.rootContext().setContextProperty("Runner", runner)
v.setResizeMode(QQuickView.SizeRootObjectToView)
v.setSource(QUrl.fromLocalFile(os.path.join(ui, "Wrap.qml")))
if v.status() != QQuickView.Ready:
    print("ERRORES QML:", v.errors()); sys.exit(2)
root = v.rootObject(); v.resize(194, 320); v.show()

def pump(ms):
    t = QTimer(); t.setSingleShot(True); t.timeout.connect(app.quit); t.start(ms); app.exec()
def grab():
    pump(60); return v.grabWindow().convertToFormat(QImage.Format_ARGB32_Premultiplied)
def ref(path):
    return QImage(path).convertToFormat(QImage.Format_ARGB32_Premultiplied)
def mad(a, b):
    if a.size() != b.size(): return 999
    tot = 0; n = a.width() * a.height() * 4
    ba, bb = a.constBits(), b.constBits()
    return sum(abs(x - y) for x, y in zip(bytes(ba), bytes(bb))) / n

fails = 0
def check(name, cond, extra=""):
    global fails; print(("ok   - " if cond else "FAIL - ") + name + (f"  {extra}" if extra and not cond else "")); fails += (not cond)

def jsv(x):
    return x.toVariant() if hasattr(x, "toVariant") else x
main = root.property("main")
pump(600)
themes = jsv(main.property("currentTheme"))
check("temperatura inicial leída del sysfs falso = 40", abs(main.property("temperature") - 40.0) < 0.05, main.property("temperature"))
check("tema 'default' resuelto", themes is not None and "0.png" in themes["images"][0], themes)
check("tooltip con temperatura", main.property("toolTipSubText") == "40 °C", main.property("toolTipSubText"))

d = os.path.join(pkg, "themes", "default")
check("T=40 -> imagen 0 del tema real", mad(grab(), ref(os.path.join(d, "0.png"))) < 1.0)

# subir temperatura: el intervalo del stub es 1 s; max=85 -> última imagen tras la animación
set_temp(85); pump(1200 + 1800)
check("temperatura actualizada = 85", abs(main.property("temperature") - 85.0) < 0.05, main.property("temperature"))
check("T=85 -> imagen 4 del tema real", mad(grab(), ref(os.path.join(d, "4.png"))) < 1.0)

# punto medio del rango (62.5 -> posición 2.0 -> imagen 2)
set_temp(62.5); pump(1200 + 1800)
check("T=62.5 -> imagen 2 del tema real", mad(grab(), ref(os.path.join(d, "2.png"))) < 1.0)

# cambio de tema a uno del usuario con espacios en el nombre -> se re-escanea y se usa
root.setProperty("width", 194)
root.metaObject()  # noqa
from PySide6.QtCore import QMetaObject, Q_ARG
QMetaObject.invokeMethod(root, "setTheme", Q_ARG("QVariant", "Mi tema"))
pump(600)
ct = jsv(main.property("currentTheme"))
check("cambio a tema de usuario con espacio", ct is not None and ct["id"] == "Mi tema" and len(ct["images"]) == 2, ct)
check("URLs de imagen codificadas (%20)", ct is not None and "Mi%20tema" in ct["images"][0], ct and ct["images"][0])
set_temp(85); pump(3200)
g = grab(); c = g.pixelColor(90, 90)
check("T=85 -> última imagen del tema de usuario (azul)", (c.red(), c.green(), c.blue()) == (0, 0, 255), (c.red(), c.green(), c.blue()))

# tema inexistente -> vuelve a 'default'
QMetaObject.invokeMethod(root, "setTheme", Q_ARG("QVariant", "borrado")); pump(500)
check("tema inexistente -> 'default'", jsv(main.property("currentTheme"))["id"] == "default", jsv(main.property("currentTheme")))

# sin sensor: temperatura NaN -> tooltip y primera imagen
os.remove(tempfile_); pump(1500)
t = main.property("temperature")
check("sin sensor: NaN y tooltip 'unavailable'", t != t and "unavailable" in main.property("toolTipSubText"), (t, main.property("toolTipSubText")))
sys.exit(1 if fails else 0)
