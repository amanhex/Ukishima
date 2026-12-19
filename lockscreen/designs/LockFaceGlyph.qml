import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property color accent: "#ff9a64"
    property color accentBright: "#ffb38a"
    property color danger: "#e0533f"
    property color cream: "#ececec"
    property bool fingerprint: false
    property bool active: false
    property bool success: false
    property bool error: false
    property real check: 0

    function css(c, a) {
        return "rgba(" + Math.round(c.r * 255) + ", " + Math.round(c.g * 255) + ", " + Math.round(c.b * 255) + ", " + a + ")";
    }

    function repaintAll() {
        face.requestPaint();
        ringCanvas.requestPaint();
        arcsCanvas.requestPaint();
    }

    onCheckChanged: face.requestPaint()
    onSuccessChanged: face.requestPaint()
    onErrorChanged: repaintAll()
    onFingerprintChanged: repaintAll()
    onAccentChanged: repaintAll()
    onAccentBrightChanged: repaintAll()
    onDangerChanged: repaintAll()
    onCreamChanged: repaintAll()

    Shape {
        id: fp

        anchors.centerIn: parent
        width: 24
        height: 24
        scale: root.width / 32
        visible: root.fingerprint
        opacity: root.success ? Math.max(0, 1 - root.check * 1.8) : 1
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true

        ShapePath {
            strokeWidth: 0
            fillGradient: LinearGradient {
                x1: 4
                y1: 3
                x2: 21
                y2: 22
                GradientStop {
                    position: 0
                    color: root.error ? root.danger : root.accentBright
                }
                GradientStop {
                    position: 1
                    color: root.error ? root.danger : root.accent
                }
            }
            PathSvg {
                path: "m 10.964844 2.9980469 c -1.5845236 -.0072353 -2.9422744 .2857394 -4.1777346 .9042969 c -.4112899 .2059109 -.4758434 .2776955 -.4492188 .5 c .0543735 .4537067 .2885593 .498883 .9824219 .1875 c 1.2899294 -.578856 1.9178453 -.7033109 3.5449215 -.7050782 c 1.867366 -.00153 2.554482 .1581718 4.085938 .9511719 c .263122 .1360571 1.097292 .7789323 1.408203 .4335937 c .307924 -.3078945 .144513 -.5609142 -.648437 -1.0117187 c -1.563801 -.8890431 -2.930512 -1.2511653 -4.746094 -1.2597656 z m -.046875 1.8320312 c -2.0906577 -.0015904 -4.1807664 .8256559 -5.7128909 2.4804688 c -.5926987 .640169 -1.2832031 1.689795 -1.2832031 1.9492187 c 0 .3024858 .1234451 .46875 .3496094 .46875 c .1772788 0 .3578489 -.190821 .7871094 -.8359375 c .9600458 -1.4427908 2.2051389 -2.4006204 3.8085937 -2.9296875 c 1.2435415 -.4058614 2.7001995 -.3588754 4.0996095 0 c 1.806888 .5938948 3.355915 1.916279 4.205078 3.5898438 c .184782 .3641515 .295572 .4765626 .476563 .4765626 c .311704 0 .495303 -.23344 .410156 -.5214845 c -.137293 -.4645988 -.869271 -1.5904919 -1.423828 -2.1894531 c -1.534258 -1.657146 -3.626141 -2.4866996 -5.716797 -2.4882813 z m .097656 1.8222657 c -.445604 -.00775 -.897825 .0344876 -1.3496094 .1289062 c -2.146845 .4487425 -3.9412221 2.1872289 -4.515625 4.375 c -.3048255 1.160984 -.1650506 3.057421 .3378906 4.574219 c .1503076 .453288 .223992 .547173 .4394532 .572265 c .4953707 .05757 .5425194 -.177958 .2460937 -1.203125 c -.8481973 -2.933423 -.117367 -5.4282751 1.9863281 -6.7890621 c 2.0798818 -1.3453843 4.9406298 -.948559 6.5683598 .9121093 c 1.020005 1.1659848 1.579872 3.1393058 1.134765 3.9999998 c -.294034 .568598 -1.009591 .909304 -1.597656 .761719 c -.429745 -.107851 -.940652 -.635832 -1.005859 -1.041016 c -.230123 -1.429844 -.554761 -1.988299 -1.376954 -2.371093 c -.701353 -.32655 -1.284385 -.317345 -1.9726558 .03125 c -.6413124 .324823 -1.1329202 .979024 -1.2324218 1.642578 c -.035906 .239115 -.0206307 .757671 .0351562 1.15039 c .3469606 2.446271 2.0965544 4.381247 4.5000004 4.976563 c .302262 .07484 .797346 .127554 1.099609 .117187 l .548828 -.017578 c .310632 -.157676 .327632 -.52228 0 -.701172 l -.777344 -.117187 c -.978866 -.149158 -1.383803 -.279437 -2.05664 -.658203 c -1.46318 -.823674 -2.511719 -2.609239 -2.511719 -4.277344 c 0 -.735113 .2787884 -1.164663 .927734 -1.433594 c .468905 -.194333 .474455 -.194333 .94336 0 c .593428 .24593 .879612 .658428 .953125 1.371094 c .134996 1.307917 1.042601 2.167969 2.287109 2.167969 c .998776 0 1.840549 -.647171 2.138672 -1.646485 c .291784 -.977992 -.101062 -2.621655 -.923828 -3.8710934 c -1.090395 -1.6558477 -2.895221 -2.6207549 -4.826172 -2.6542968 z m -.064453 1.8945312 c -.621891 .0078591 -1.2610341 .1220648 -1.7851564 .3261719 c -.8081421 .3957774 -1.5782434 1.1864461 -1.9765625 2.0273441 c -.3030937 .639832 -.3205007 .739905 -.3203125 1.826171 c .0002242 1.336431 .1608293 2.045939 .7363282 3.246094 c .4958946 1.034132 1.1835844 1.936783 1.9472656 2.554688 c .6619406 .535587 .7322516 .560867 1.0078126 .359375 c .282107 -.20626 .124685 -.56108 -.445313 -.998047 c -.6180212 -.473788 -1.2857839 -1.329765 -1.7363278 -2.228516 c -.7400486 -1.476217 -.9257648 -3.301198 -.4433593 -4.345703 c .3501094 -.758061 .8837753 -1.3239492 1.5644531 -1.658203 c .817809 -.4015966 2.012269 -.4015966 2.830078 0 c .976109 .479324 1.599333 1.353519 1.820313 2.550781 c .1319 .714664 .332068 .952234 .636718 .75586 c .141164 -.09099 .171337 -.242829 .158203 -.78711 c -.031914 -1.323089 -.957834 -2.6511972 -2.3125 -3.316406 c -.454743 -.2212609 -1.059749 -.3203662 -1.68164 -.3125 z m -.003906 3.615234 c -.072134 -.001465 -.153033 .023509 -.244141 .072266 c -.191281 .102402 -.208829 .174075 -.162109 .726563 c .147755 1.748088 1.464452 3.25256 3.171875 3.625 c .757301 .165124 .960616 .162423 1.142578 -.019532 c .363429 -.363416 .119519 -.652706 -.634766 -.755859 c -1.541693 -.21083 -2.687806 -1.387877 -2.871094 -2.947266 c -.054671 -.465046 -.185943 -.696776 -.402343 -.701172 z"
            }
        }
    }

    Canvas {
        id: face

        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.reset();
            ctx.scale(w / 120, h / 120);
            const main = root.error ? root.danger : root.accent;
            const glow = root.css(main, 0.9);
            const aura = ctx.createRadialGradient(60, 60, 6, 60, 60, 58);
            aura.addColorStop(0, root.css(main, 0.16));
            aura.addColorStop(0.55, root.css(main, 0.05));
            aura.addColorStop(1, "rgba(0, 0, 0, 0)");
            ctx.fillStyle = aura;
            ctx.beginPath();
            ctx.arc(60, 60, 58, 0, Math.PI * 2);
            ctx.fill();

            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.shadowColor = glow;
            ctx.shadowBlur = 9;

            const iconAlpha = root.success ? Math.max(0, 1 - root.check * 1.8) : 1;
            if (iconAlpha > 0.001 && !root.fingerprint) {
                ctx.globalAlpha = iconAlpha;
                ctx.strokeStyle = main;
                ctx.lineWidth = 3.6;
                ctx.beginPath();
                ctx.moveTo(46, 30);
                ctx.lineTo(43, 30);
                ctx.quadraticCurveTo(30, 30, 30, 43);
                ctx.lineTo(30, 48);
                ctx.moveTo(74, 30);
                ctx.lineTo(77, 30);
                ctx.quadraticCurveTo(90, 30, 90, 43);
                ctx.lineTo(90, 48);
                ctx.moveTo(30, 72);
                ctx.lineTo(30, 77);
                ctx.quadraticCurveTo(30, 90, 43, 90);
                ctx.lineTo(46, 90);
                ctx.moveTo(74, 90);
                ctx.lineTo(77, 90);
                ctx.quadraticCurveTo(90, 90, 90, 77);
                ctx.lineTo(90, 72);
                ctx.stroke();

                ctx.lineWidth = 4.4;
                ctx.beginPath();
                ctx.moveTo(47.5, 46);
                ctx.lineTo(47.5, 54);
                ctx.moveTo(72.5, 46);
                ctx.lineTo(72.5, 54);
                ctx.moveTo(60, 45);
                ctx.lineTo(60, 62);
                ctx.quadraticCurveTo(60, 66, 55, 66);
                ctx.stroke();

                ctx.beginPath();
                ctx.moveTo(48, 70);
                ctx.quadraticCurveTo(60, 81, 72, 70);
                ctx.stroke();
                ctx.globalAlpha = 1;
            }

            if (root.success && root.check > 0.001) {
                const p0 = [41, 61];
                const p1 = [53, 72.5];
                const p2 = [80, 46];
                const l1 = Math.hypot(p1[0] - p0[0], p1[1] - p0[1]);
                const l2 = Math.hypot(p2[0] - p1[0], p2[1] - p1[1]);
                const t = Math.max(0, Math.min(1, root.check));
                ctx.strokeStyle = root.accentBright;
                ctx.shadowColor = root.css(root.accent, 0.95);
                ctx.shadowBlur = 11;
                ctx.lineWidth = 5.2;
                ctx.beginPath();
                ctx.moveTo(p0[0], p0[1]);
                if (t <= l1 / (l1 + l2)) {
                    const u = t * (l1 + l2) / l1;
                    ctx.lineTo(p0[0] + (p1[0] - p0[0]) * u, p0[1] + (p1[1] - p0[1]) * u);
                } else {
                    const u = (t * (l1 + l2) - l1) / l2;
                    ctx.lineTo(p1[0], p1[1]);
                    ctx.lineTo(p1[0] + (p2[0] - p1[0]) * u, p1[1] + (p2[1] - p1[1]) * u);
                }
                ctx.stroke();
            }
        }
    }

    Item {
        id: ring

        anchors.fill: parent
        opacity: root.success ? 0 : (root.error ? 0.28 : 0.82)

        Behavior on opacity {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        Canvas {
            id: ringCanvas

            anchors.fill: parent

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.scale(width / 120, height / 120);
                ctx.translate(60, 60);
                ctx.lineCap = "round";
                ctx.strokeStyle = root.css(root.error ? root.danger : root.cream, 0.09);
                ctx.lineWidth = 0.8;
                ctx.beginPath();
                ctx.arc(0, 0, 45.5, 0, Math.PI * 2);
                ctx.stroke();
                for (let i = 0; i < 64; ++i) {
                    const a = i / 64 * Math.PI * 2 - Math.PI / 2;
                    const bump = Math.max(0, 1 - Math.abs(i / 64 - 0.12) / 0.15);
                    const r1 = 49.2 - bump * 1.1 + (i % 2 ? 0.5 : 0);
                    const r2 = 54.6;
                    const alpha = 0.24 + bump * 0.62;
                    ctx.strokeStyle = root.css(root.error ? root.danger : root.cream, alpha);
                    ctx.lineWidth = 1.25 + bump * 0.35;
                    ctx.beginPath();
                    ctx.moveTo(Math.cos(a) * r1, Math.sin(a) * r1);
                    ctx.lineTo(Math.cos(a) * r2, Math.sin(a) * r2);
                    ctx.stroke();
                }
            }
        }

        SequentialAnimation on rotation {
            running: root.active && !root.success && !root.error
            loops: Animation.Infinite
            NumberAnimation {
                from: 0
                to: 360
                duration: 16000
                easing.type: Easing.Linear
            }
        }
    }

    Item {
        id: arcs

        anchors.fill: parent
        opacity: root.success ? 0 : (root.error ? 0.2 : 0.9)

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        Canvas {
            id: arcsCanvas

            anchors.fill: parent

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.scale(width / 120, height / 120);
                ctx.translate(60, 60);
                ctx.lineCap = "round";
                ctx.strokeStyle = root.error ? root.danger : root.accentBright;
                ctx.shadowColor = root.css(root.error ? root.danger : root.accent, 0.85);
                ctx.shadowBlur = 5;
                ctx.lineWidth = 2;
                ctx.globalAlpha = 0.8;
                ctx.beginPath();
                ctx.arc(0, 0, 45.5, 0.18, 1.32);
                ctx.stroke();
                ctx.globalAlpha = 0.45;
                ctx.lineWidth = 1.4;
                ctx.beginPath();
                ctx.arc(0, 0, 45.5, 3.35, 4.05);
                ctx.stroke();
            }
        }

        SequentialAnimation on rotation {
            running: root.active && !root.success && !root.error
            loops: Animation.Infinite
            NumberAnimation {
                from: 360
                to: 0
                duration: 11500
                easing.type: Easing.Linear
            }
        }
    }
}
