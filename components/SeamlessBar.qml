import QtQuick

Canvas {
    id: root

    property real leftWidth: 240
    property real rightWidth: 240
    property real radius: 14
    property real swoosh: 28
    property color color: "black"

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onLeftWidthChanged: requestPaint()
    onRightWidthChanged: requestPaint()
    onRadiusChanged: requestPaint()
    onSwooshChanged: requestPaint()
    onColorChanged: requestPaint()

    function notch(ctx, l, h) {
        const r = root.radius
        const sw = Math.max(0, Math.min(root.swoosh, l - r, h - r))

        ctx.beginPath()
        ctx.moveTo(0, h)
        ctx.lineTo(l - r, h)
        ctx.arcTo(l, h, l, h - r, r)
        ctx.lineTo(l, sw)
        ctx.quadraticCurveTo(l, 0, l + sw, 0)
        ctx.lineTo(0, 0)
        ctx.lineTo(0, h)
        ctx.closePath()
        ctx.fill()
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()

        const w = width
        const h = height
        const l = Math.min(root.leftWidth, w * 0.42)
        const rightStart = w - Math.min(root.rightWidth, w * 0.42)

        ctx.fillStyle = root.color

        root.notch(ctx, l, h)

        ctx.save()
        ctx.translate(w, 0)
        ctx.scale(-1, 1)
        root.notch(ctx, w - rightStart, h)
        ctx.restore()
    }
}
