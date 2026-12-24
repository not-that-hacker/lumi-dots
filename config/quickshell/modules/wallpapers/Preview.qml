import QtQuick
Item {
    id: root
    property string want: ""
    property string shown: ""
    onWantChanged: delay.restart()
    Timer { id: delay; interval: 90; onTriggered: {
        if (root.want === "" || root.want === root.shown) return
        if (front.status === Image.Ready) back.source = front.source
        fadeIn.stop(); front.opacity = 0; front.source = ""
        root.shown = root.want; front.source = root.want
    } }
    Image { id: back; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(root.width, root.height) }
    Image { id: front; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(root.width, root.height); asynchronous: true; opacity: 0
        onStatusChanged: if (status === Image.Ready) fadeIn.restart() }
    NumberAnimation { id: fadeIn; target: front; property: "opacity"; to: 1; duration: 280 }
}
