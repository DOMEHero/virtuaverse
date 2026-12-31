import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: control

    required property int side
    readonly property bool selected: side === 0

    Accessible.name: text
    focusPolicy: Qt.NoFocus
    hoverEnabled: true
    font.pixelSize: selected ? 32 : 24
    padding: 0

    contentItem: Canvas {
        readonly property string name: control.text
        readonly property string family: control.font.family
        readonly property real strength: control.hovered ? 1 : 0.78
        onNameChanged: requestPaint()
        onFamilyChanged: requestPaint()
        onStrengthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)
            if (!name || !family)
                return

            const size = control.font.pixelSize
            ctx.font = size + "px " + family
            const naturalWidth = ctx.measureText(name).width
            const fit = Math.min(1, (width - 12) / Math.max(1, naturalWidth))
            const left = Math.round((width - naturalWidth * fit) / 2)

            ctx.translate(left, height / 2)
            ctx.scale(fit, fit)
            ctx.fillStyle = "#ce9aff"
            if (!control.selected) {
                // Fade each neighbor from its inner edge toward the skyline.
                const fade = control.side < 0
                           ? ctx.createLinearGradient(naturalWidth, 0, 0, 0)
                           : ctx.createLinearGradient(0, 0, naturalWidth, 0)
                fade.addColorStop(0, "#ce9aff")
                fade.addColorStop(0.45, "#be91ee")
                fade.addColorStop(1, Qt.rgba(0.68, 0.51, 0.87, 0.2))
                ctx.fillStyle = fade
                ctx.globalAlpha = strength
            }

            ctx.textAlign = "left"
            ctx.textBaseline = "middle"
            ctx.fillText(name, 0, 0)
        }
    }

    background: Item {}
}
