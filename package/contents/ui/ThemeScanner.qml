import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support
import "Util.js" as Util

// Ejecuta scripts/themes.sh y expone los temas encontrados.
Item {
    id: scanner

    // [{ id, name, dir, images: [url, ...] }]
    property var themes: []
    // carpeta donde el usuario puede dejar sus propios temas
    property string userDir: ""
    property bool ready: false

    function scan() {
        var script = Util.localPath(Qt.resolvedUrl("../scripts/themes.sh"))
        var bundled = Util.localPath(Qt.resolvedUrl("../themes"))
        source.connectSource("sh " + Util.shQuote(script) + " " + Util.shQuote(bundled))
    }

    Plasma5Support.DataSource {
        id: source
        engine: "executable"
        onNewData: function (sourceName, data) {
            disconnectSource(sourceName)   // consulta puntual, no periódica
            var parsed = Util.parseThemes(data["stdout"])
            scanner.userDir = parsed.userDir
            scanner.themes = parsed.themes
            scanner.ready = true
        }
    }

    Component.onCompleted: scan()
}
