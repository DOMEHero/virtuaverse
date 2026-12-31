import QtQuick
import QtQuick.Controls.Basic

TextField {
    id: field

    height: 42
    leftPadding: 36
    rightPadding: 36
    topPadding: 0
    bottomPadding: 4
    horizontalAlignment: TextInput.AlignHCenter
    verticalAlignment: TextInput.AlignVCenter
    echoMode: TextInput.Password
    passwordCharacter: "■"
    passwordMaskDelay: 0
    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
    Accessible.name: qsTr("Password")
    font.pixelSize: 12
    color: "#0af5f8"
    cursorDelegate: Rectangle {
        width: 3
        height: 18
        color: field.length ? "#fb02b4" : "transparent"
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -2
        visible: !field.length
        text: field.Accessible.name
        font.family: field.font.family
        font.pixelSize: 24
        color: field.activeFocus ? "#f6dafa" : "#ac97c0"
    }

    // Each cell is one pixel of the background art.
    component Glyph: Canvas {
        required property var rows
        required property color ink
        width: 21
        height: 21
        onInkChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.fillStyle = ink
            for (let y = 0; y < rows.length; y++) {
                for (let x = 0; x < rows[y].length; x++) {
                    if (rows[y][x] === "#")
                        ctx.fillRect(x * 3, y * 3, 3, 3)
                }
            }
        }
    }

    Glyph {
        x: 6
        y: 9
        ink: field.activeFocus ? "#0af5f8" : "#88799d"
        rows: [
            "..###..",
            ".#...#.",
            ".#...#.",
            "#######",
            "###.###",
            "###.###",
            "#######"
        ]
    }

    AbstractButton {
        id: submit
        focusPolicy: Qt.NoFocus
        anchors.right: parent.right
        width: 36
        height: parent.height
        hoverEnabled: true
        Accessible.name: qsTr("Sign in")
        onClicked: field.accepted()
        contentItem: Item {
            Glyph {
                x: 9
                y: 9
                ink: submit.hovered ? "#0af5f8" : "#fb02b4"
                rows: [
                    "......#",
                    "......#",
                    "..#...#",
                    ".#....#",
                    "#######",
                    ".#.....",
                    "..#...."
                ]
            }
        }
    }

    background: Item {
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 3
            color: field.activeFocus ? "#fb02b4" : "#694775"
        }
        Rectangle {
            x: 12
            y: parent.height
            width: 60
            height: 3
            color: "#0af5f8"
        }
        Rectangle {
            x: parent.width - 39
            y: parent.height
            width: 24
            height: 3
            color: "#8645ad"
        }
    }
}
