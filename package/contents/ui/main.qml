import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import "Util.js" as Util

PlasmoidItem {
    id: root

    // °C; NaN si no se pudo leer
    property real temperature: NaN

    readonly property var currentTheme: Util.pickTheme(scanner.themes, Plasmoid.configuration.theme)
    readonly property string tempScript: Util.localPath(Qt.resolvedUrl("../scripts/cputemp.sh"))

    // Sin fondo (la imagen es transparente), pero el usuario puede activarlo
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    // Mostrar siempre la imagen directamente, también en el panel (no un icono con popup)
    preferredRepresentation: fullRepresentation

    toolTipMainText: i18n("CPU temperature")
    toolTipSubText: isNaN(temperature) ? i18n("Temperature unavailable")
                                       : i18n("%1 °C", Math.round(temperature))

    ThemeScanner { id: scanner }

    // Si el usuario cambia de tema (o acaba de copiar uno nuevo), volver a escanear
    Connections {
        target: Plasmoid.configuration
        function onThemeChanged() { scanner.scan() }
    }

    Plasma5Support.DataSource {
        engine: "executable"
        connectedSources: ["sh " + Util.shQuote(root.tempScript)]
        interval: Math.max(1, Plasmoid.configuration.updateInterval) * 1000
        onNewData: function (sourceName, data) {
            var t = parseFloat(String(data["stdout"]).trim())
            root.temperature = isNaN(t) ? NaN : t
        }
    }

    fullRepresentation: Item {
        id: full

        readonly property bool horizontalPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
        readonly property bool verticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real aspect: view.aspect > 0 ? view.aspect : 0.6

        // En un panel horizontal el alto lo fija el panel y el ancho se ajusta a la
        // proporción de la imagen (y al revés en uno vertical). En el escritorio,
        // tamaño inicial razonable y redimensionable libremente.
        Layout.minimumWidth: horizontalPanel ? Math.round(height * aspect) : Kirigami.Units.gridUnit * 3
        Layout.minimumHeight: verticalPanel ? Math.round(width / aspect) : Kirigami.Units.gridUnit * 4
        Layout.preferredWidth: horizontalPanel ? Math.round(height * aspect) : Kirigami.Units.gridUnit * 10
        Layout.preferredHeight: verticalPanel ? Math.round(width / aspect) : Math.round(Layout.preferredWidth / aspect)

        HotBabeView {
            id: view
            anchors.fill: parent
            images: root.currentTheme ? root.currentTheme.images : []
            temperature: root.temperature
            minTemp: Plasmoid.configuration.minTemp
            maxTemp: Plasmoid.configuration.maxTemp
            imageOpacity: Plasmoid.configuration.opacityPercent / 100
            showTemperature: Plasmoid.configuration.showTemperature
        }

        PlasmaCore.ToolTipArea {
            anchors.fill: parent
            mainText: root.toolTipMainText
            subText: root.toolTipSubText
        }
    }
}
