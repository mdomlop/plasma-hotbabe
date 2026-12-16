import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Util.js" as Util

KCM.SimpleKCM {
    id: page

    // Plasma rellena cfg_<clave> al abrir y lee los valores al pulsar Aplicar
    property string cfg_theme
    property int cfg_minTemp
    property int cfg_maxTemp
    property int cfg_updateInterval
    property int cfg_opacityPercent
    property bool cfg_showTemperature
    // (por defecto; declarados para que Plasma no avise de propiedades que faltan)
    property string cfg_themeDefault
    property int cfg_minTempDefault
    property int cfg_maxTempDefault
    property int cfg_updateIntervalDefault
    property int cfg_opacityPercentDefault
    property bool cfg_showTemperatureDefault

    readonly property var selectedTheme: {
        for (let i = 0; i < scanner.themes.length; ++i)
            if (scanner.themes[i].id === cfg_theme) return scanner.themes[i]
        return null
    }

    function syncThemeBox() {
        for (let i = 0; i < scanner.themes.length; ++i) {
            if (scanner.themes[i].id === cfg_theme) { themeBox.currentIndex = i; return }
        }
        themeBox.currentIndex = -1
    }
    onCfg_themeChanged: syncThemeBox()

    ThemeScanner {
        id: scanner
        onThemesChanged: page.syncThemeBox()
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Theme:")
            QQC2.ComboBox {
                id: themeBox
                Layout.minimumWidth: Kirigami.Units.gridUnit * 12
                model: scanner.themes
                textRole: "name"
                onActivated: page.cfg_theme = scanner.themes[currentIndex].id
            }
            QQC2.Button {
                icon.name: "folder-open"
                text: i18n("Open themes folder")
                enabled: scanner.userDir !== ""
                onClicked: Qt.openUrlExternally(Util.fileUrl(scanner.userDir))
            }
        }

        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            opacity: 0.7
            font: Kirigami.Theme.smallFont
            text: i18n("To add a theme, create a folder with your images inside the themes folder. The images go from the coolest (first) to the hottest (last), in alphabetical order or in the order given by an optional \"descr\" file.")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("First image at:")
            from: 0
            to: page.cfg_maxTemp - 1
            value: page.cfg_minTemp
            textFromValue: function (v) { return i18n("%1 °C", v) }
            valueFromText: function (t) { return parseInt(t) }
            onValueModified: page.cfg_minTemp = value
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Last image at:")
            from: page.cfg_minTemp + 1
            to: 150
            value: page.cfg_maxTemp
            textFromValue: function (v) { return i18n("%1 °C", v) }
            valueFromText: function (t) { return parseInt(t) }
            onValueModified: page.cfg_maxTemp = value
        }

        Item { Kirigami.FormData.isSection: true }

        RowLayout {
            Kirigami.FormData.label: i18n("Opacity:")
            QQC2.Slider {
                from: 10; to: 100; stepSize: 5
                value: page.cfg_opacityPercent
                onMoved: page.cfg_opacityPercent = value
            }
            QQC2.Label { text: page.cfg_opacityPercent + " %" }
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Update every:")
            from: 1; to: 60
            value: page.cfg_updateInterval
            textFromValue: function (v) { return i18np("%1 second", "%1 seconds", v) }
            valueFromText: function (t) { return parseInt(t) }
            onValueModified: page.cfg_updateInterval = value
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Temperature over the image")
            checked: page.cfg_showTemperature
            onToggled: page.cfg_showTemperature = checked
        }

        Item { Kirigami.FormData.isSection: true }

        // Vista previa: arrastrar el deslizador simula distintas temperaturas
        HotBabeView {
            id: preview
            Kirigami.FormData.label: i18n("Preview:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 8
            Layout.preferredHeight: Math.round(Layout.preferredWidth / aspect)
            images: page.selectedTheme ? page.selectedTheme.images : []
            temperature: previewSlider.value
            minTemp: page.cfg_minTemp
            maxTemp: page.cfg_maxTemp
            imageOpacity: page.cfg_opacityPercent / 100
            showTemperature: true
            transitionMs: 300
        }
        QQC2.Slider {
            id: previewSlider
            Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            from: page.cfg_minTemp
            to: page.cfg_maxTemp
            value: page.cfg_minTemp
        }
    }
}
