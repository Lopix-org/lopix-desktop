// A real text field of Qt: qml6 editor.qml -- TITLE
// Ctrl+C and Ctrl+V are those of Qt. What is in it goes to /tmp/TITLE.
import QtQuick
import QtQuick.Window

Window {
    id: window
    readonly property string name: Qt.application.arguments[Qt.application.arguments.length-1]
    width: 500
    height: 300
    visible: true
    title: name
    TextEdit {
        anchors.fill: parent
        focus: true
        onTextChanged: {
            const file = new XMLHttpRequest()
            file.open("PUT","file:///tmp/"+window.name,true)
            file.send(text)
        }
    }
}
