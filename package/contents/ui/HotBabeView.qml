pragma ComponentBehavior: Bound
import QtQuick

// Muestra una colección de imágenes y mezcla de forma continua entre dos
// vecinas según la temperatura: minTemp -> primera imagen, maxTemp -> última.
// No depende de Plasma, solo de QtQuick.
Item {
    id: view

    property var images: []              // lista de URLs, de "frío" a "calor"
    property real temperature: NaN       // NaN = desconocida (se muestra la primera)
    property real minTemp: 40
    property real maxTemp: 85
    property real imageOpacity: 1.0
    property bool showTemperature: false
    property int transitionMs: 1200      // suavizado al cambiar de temperatura

    // proporción ancho/alto de la primera imagen (para dimensionar el widget)
    property real aspect: 0.6

    readonly property int count: images.length

    // 0..1 según la temperatura dentro del rango
    readonly property real level: {
        if (isNaN(temperature) || maxTemp <= minTemp)
            return 0
        return Math.max(0, Math.min(1, (temperature - minTemp) / (maxTemp - minTemp)))
    }

    // posición continua entre imágenes: 0 .. count-1 (animada)
    property real position: level * Math.max(0, count - 1)
    Behavior on position {
        enabled: view.transitionMs > 0
        NumberAnimation { duration: view.transitionMs; easing.type: Easing.InOutQuad }
    }

    readonly property int lowerIndex: Math.max(0, Math.min(Math.floor(position), count - 1))
    readonly property int upperIndex: Math.min(lowerIndex + 1, count - 1)
    readonly property real frac: position - lowerIndex

    // La imagen superior entra con opacidad `frac`; la inferior se mantiene
    // opaca hasta la mitad y luego se desvanece. Así no hay "saltos" donde solo
    // una de las dos tiene contenido, y el hueco de transparencia es mínimo.
    readonly property real lowerOpacity: frac > 0.5 ? 2 - 2 * frac : 1

    Item {
        id: stage
        anchors.fill: parent
        opacity: view.imageOpacity
        layer.enabled: view.imageOpacity < 1   // compone el grupo y luego aplica la opacidad

        Repeater {
            id: repeater
            model: view.images
            delegate: Image {
                required property int index
                required property var modelData
                anchors.fill: parent
                source: modelData
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                asynchronous: false
                cache: true
                opacity: index === view.lowerIndex ? view.lowerOpacity
                       : index === view.upperIndex ? view.frac : 0
                visible: opacity > 0
                onStatusChanged: {
                    if (index === 0 && status === Image.Ready && implicitHeight > 0)
                        view.aspect = implicitWidth / implicitHeight
                }
            }
        }
    }

    Text {
        visible: view.showTemperature && !isNaN(view.temperature)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.02
        text: Math.round(view.temperature) + " °C"
        font.pixelSize: Math.max(9, view.height * 0.09)
        font.bold: true
        color: "white"
        style: Text.Outline
        styleColor: "#cc000000"
    }
}
