import QtQuick
Item {
    id: item
    property string toolTipMainText
    property string toolTipSubText
    property Component fullRepresentation
    property var preferredRepresentation
    Loader { id: ld; anchors.fill: parent; sourceComponent: item.fullRepresentation }
}
