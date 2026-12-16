pragma Singleton
import QtQuick
QtObject {
    property int formFactor: 0
    property var backgroundHints
    property QtObject configuration: QtObject {
        id: cfg
        property string theme: "default"
        property int minTemp: 40
        property int maxTemp: 85
        property int updateInterval: 1
        property int opacityPercent: 100
        property bool showTemperature: false
    }
}
