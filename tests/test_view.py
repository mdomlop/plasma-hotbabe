"""Prueba HotBabeView.qml offscreen con imágenes sintéticas."""
import os, sys, tempfile
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PySide6.QtCore import QUrl, QTimer, Qt
from PySide6.QtGui import QGuiApplication, QImage, QPainter, QColor
from PySide6.QtQuick import QQuickView

here = os.path.dirname(os.path.abspath(__file__))
view_qml = os.path.join(here, "..", "package", "contents", "ui", "HotBabeView.qml")
tmp = tempfile.mkdtemp()

# 5 imágenes 100x160: cuadrado de color distinto, cada vez más grande (hay zonas
# donde una tiene contenido y la siguiente no -> prueba de "saltos").
colors = ["#ff0000", "#ff8000", "#ffff00", "#00ff00", "#0000ff"]
paths = []
for i, c in enumerate(colors):
    img = QImage(100, 160, QImage.Format_ARGB32); img.fill(Qt.transparent)
    p = QPainter(img); p.setBrush(QColor(c)); p.setPen(Qt.NoPen)
    p.drawRect(10 + (4 - i) * 5, 10 + (4 - i) * 5, 40 + i * 10, 40 + i * 10); p.end()
    f = os.path.join(tmp, f"{i}.png"); img.save(f); paths.append(f)
urls = [QUrl.fromLocalFile(p).toString() for p in paths]

app = QGuiApplication(sys.argv)
v = QQuickView()
v.setResizeMode(QQuickView.SizeRootObjectToView)
v.setColor(Qt.transparent)
v.setSource(QUrl.fromLocalFile(view_qml))
root = v.rootObject()
assert root is not None, v.errors()
v.resize(100, 160); v.show()

def pump(ms):
    t = QTimer(); t.setSingleShot(True); t.timeout.connect(app.quit); t.start(ms); app.exec()

def grab():
    pump(50)
    return v.grabWindow().convertToFormat(QImage.Format_ARGB32)

def px(img, x, y):
    c = img.pixelColor(x, y); return (c.red(), c.green(), c.blue(), c.alpha())

fails = 0
def check(name, cond, extra=""):
    global fails
    print(("ok   - " if cond else "FAIL - ") + name + (f"  {extra}" if extra and not cond else ""))
    fails += (not cond)

root.setProperty("transitionMs", 0)       # sin animación para las comprobaciones puntuales
root.setProperty("images", urls)
root.setProperty("minTemp", 40.0); root.setProperty("maxTemp", 80.0)
pump(100)

check("aspect = 100/160", abs(root.property("aspect") - 0.625) < 1e-6, root.property("aspect"))
# centro del cuadrado de cada imagen (todas contienen (50,50))
expect = [(255,0,0,255),(255,128,0,255),(255,255,0,255),(0,255,0,255),(0,0,255,255)]
for i, t in enumerate([40, 50, 60, 70, 80]):
    root.setProperty("temperature", float(t)); g = grab()
    got = px(g, 50, 50)
    check(f"T={t}: imagen {i} pura", all(abs(a-b) <= 1 for a, b in zip(got, expect[i])), got)

root.setProperty("temperature", float("nan")); g = grab()
check("NaN -> primera imagen", px(g,50,50)[:3] == (255,0,0), px(g,50,50))
root.setProperty("temperature", 10.0); g = grab()
check("por debajo del mínimo -> primera", px(g,50,50)[:3] == (255,0,0))
root.setProperty("temperature", 200.0); g = grab()
check("por encima del máximo -> última", px(g,50,50)[:3] == (0,0,255))

# mezcla a mitad entre imagen 1 (naranja) y 2 (amarillo): T=55 -> frac=.5
root.setProperty("temperature", 55.0); g = grab()
r, gg, b, a = px(g, 50, 50)
check("mitad 1->2: color intermedio y opaco", 255 <= r and 128 < gg < 255 and a == 255, (r, gg, b, a))
# zona con contenido en la imagen 1 pero no en la 2: debe seguir visible pero no a opacidad plena al final
# (imagen 1 cuadrado: x 10+15=25.. 25+50=75 ; imagen 2: 20..80). Punto (22,22): solo imagen 2 (x>=20).
root.setProperty("temperature", 52.0); g1 = grab(); a_lo = px(g1, 22, 22)[3]
root.setProperty("temperature", 58.0); g2 = grab(); a_hi = px(g2, 22, 22)[3]
check("zona solo-superior aparece progresivamente", 0 < a_lo < a_hi < 255, (a_lo, a_hi))
# Sin salto al cruzar de un tramo al siguiente (T=59.99 vs 60.01)
root.setProperty("temperature", 59.9); ga = grab()
root.setProperty("temperature", 60.1); gb = grab()
diff = max(abs(x - y) for p in [(50,50),(22,22),(78,78),(30,70)] for x, y in zip(px(ga,*p), px(gb,*p)))
check("continuo al cruzar el limite entre imagenes (dif máx <= 8)", diff <= 8, diff)

# opacidad global con layer: imagen pura al 50% -> alpha ~128
root.setProperty("temperature", 40.0); root.setProperty("imageOpacity", 0.5); g = grab()
check("imageOpacity 0.5", abs(px(g,50,50)[3] - 128) <= 2, px(g,50,50))
root.setProperty("imageOpacity", 1.0)

# animación: con transitionMs>0 la posición no salta
root.setProperty("transitionMs", 1000); root.setProperty("temperature", 40.0); pump(50)
root.setProperty("temperature", 80.0); pump(300)
pos = root.property("position")
check("animación en curso (0 < pos < 4)", 0.05 < pos < 3.95, pos)
pump(1200)
check("animación termina en 4", abs(root.property("position") - 4) < 1e-6, root.property("position"))

# una sola imagen y lista vacía no revientan
root.setProperty("transitionMs", 0)
root.setProperty("images", [urls[0]]); root.setProperty("temperature", 70.0); g = grab()
check("una sola imagen", px(g,50,50)[:3] == (255,0,0), px(g,50,50))
root.setProperty("images", []); g = grab()
check("lista vacía: transparente", px(g,50,50)[3] == 0)

# captura visual con la etiqueta de temperatura
root.setProperty("images", urls); root.setProperty("showTemperature", True); root.setProperty("temperature", 66.0)
v.resize(200, 320); pump(100)
print("tamaño raíz tras resize:", root.property("width"), root.property("height"))
root.setProperty("width", 200); root.setProperty("height", 320); pump(100)
out = os.path.join(here, "view_preview.png"); v.grabWindow().save(out); print("captura:", out)
sys.exit(1 if fails else 0)
