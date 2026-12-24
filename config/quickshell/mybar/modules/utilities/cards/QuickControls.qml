pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    readonly property var monitor: Brightness.getMonitorForScreen(QsWindow.window?.screen)
    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/nightlight"
    property bool night: false
    property int temp: 4500

    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer

    Process {
        running: true
        command: [root.helper, "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ")
                root.night = p[0] === "on"
                root.temp = parseInt(p[1]) || 4500
            }
        }
    }

    // sends at most one temperature change every 40 ms while dragging
    Timer {
        id: apply
        interval: 40
        onTriggered: Quickshell.execDetached([root.helper, "set", String(root.temp)])
    }

    component Control: RowLayout {
        id: ctl

        property alias icon: glyph.text
        property real value
        property int wheelRest: 0
        readonly property real pos: Math.max(0, Math.min(1, value))
        signal changed(real v)

        Layout.fillWidth: true
        spacing: Tokens.spacing.medium
        opacity: enabled ? 1 : 0.4

        MaterialIcon {
            id: glyph
            color: Colours.palette.m3onSurfaceVariant
        }

        Item {
            id: track

            readonly property int dot: area.containsMouse || area.pressed ? 12 : 8
            readonly property real center: 6 + (width - 12) * ctl.pos

            Layout.fillWidth: true
            implicitHeight: 24

            StyledRect {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 4
                radius: 2
                color: Colours.palette.m3secondaryContainer
            }

            StyledRect {
                anchors.verticalCenter: parent.verticalCenter
                width: track.center
                height: 4
                radius: 2
                color: Colours.palette.m3primary
            }

            StyledRect {
                anchors.verticalCenter: parent.verticalCenter
                x: track.center - width / 2
                width: track.dot
                height: width
                radius: width / 2
                color: Colours.palette.m3primary

                Behavior on width {
                    NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: area

                function pick(x: real): void {
                    ctl.changed(Math.max(0, Math.min(1, (x - 6) / (width - 12))));
                }

                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onPressed: e => pick(e.x)
                onPositionChanged: e => {
                    if (pressed)
                        pick(e.x);
                }
                onWheel: e => {
                    ctl.wheelRest += e.angleDelta.y;
                    const steps = Math.trunc(ctl.wheelRest / 24);
                    if (steps !== 0) {
                        ctl.wheelRest -= steps * 24;
                        ctl.changed(Math.max(0, Math.min(1, ctl.pos + steps / 100)));
                    }
                }
            }
        }

        StyledText {
            Layout.preferredWidth: 36
            horizontalAlignment: Text.AlignRight
            text: Math.round(ctl.pos * 100) + "%"
            color: Colours.palette.m3onSurfaceVariant
        }
    }

    ColumnLayout {
        id: layout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        Control {
            icon: "volume_up"
            value: Audio.volume
            onChanged: v => Audio.setVolume(v)
        }
        Control {
            icon: "brightness_6"
            value: root.monitor?.brightness ?? 0
            onChanged: v => root.monitor?.setBrightness(Math.max(0.05, v))
        }
        RowLayout {
            Layout.fillWidth: true
            MaterialIcon { text: "nightlight" }
            StyledText { Layout.fillWidth: true; text: "Night light" }
            StyledSwitch {
                checked: root.night
                onToggled: {
                    root.night = checked
                    Quickshell.execDetached([root.helper, checked ? "on" : "off", String(root.temp)])
                }
            }
        }
        Control {
            enabled: root.night
            icon: "thermostat"
            value: (6000 - root.temp) / 3500
            onChanged: v => {
                root.temp = Math.round(6000 - v * 3500)
                if (!apply.running) apply.start()
            }
        }
    }
}
