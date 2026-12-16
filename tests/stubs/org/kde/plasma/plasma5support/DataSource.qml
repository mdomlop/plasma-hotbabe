import QtQuick
Item {
    id: ds
    property string engine
    property var connectedSources: []
    property int interval: 0
    signal newData(string sourceName, var data)
    function connectSource(s) { run(s) }
    function disconnectSource(s) { }
    function run(s) { var out = Runner.run(s); ds.newData(s, { "stdout": out, "stderr": "", "exit code": 0 }) }
    Timer {
        running: ds.interval > 0 && ds.connectedSources.length > 0
        interval: ds.interval; repeat: true
        onTriggered: { for (var i = 0; i < ds.connectedSources.length; ++i) ds.run(ds.connectedSources[i]) }
    }
    onConnectedSourcesChanged: { for (var i = 0; i < connectedSources.length; ++i) run(connectedSources[i]) }
    Component.onCompleted: { for (var i = 0; i < connectedSources.length; ++i) run(connectedSources[i]) }
}
