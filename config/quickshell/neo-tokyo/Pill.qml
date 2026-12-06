import QtQuick

Rectangle {
    id: root
    property string label: ""
    property color accent: "#7aa2f7"
    signal activated()
    implicitWidth: caption.implicitWidth + 26
    implicitHeight: 36
    radius: 12
    color: mouse.containsMouse ? "#414868" : "#24283b"
    border.color: mouse.containsMouse ? accent : "#565f89"
    border.width: 1
    Text {
        id: caption
        anchors.centerIn: parent
        text: root.label
        color: "#c0caf5"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 12
        elide: Text.ElideRight
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.activated()
    }
}
