import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick

ShellRoot {
    id: root
    property var wal: null
    readonly property color bg: wal ? wal.special.background : "#11151c"
    readonly property color fg: wal ? wal.special.foreground : "#e6e9ef"
    readonly property color accent: wal ? wal.colors.color4 : "#8fb8c8"
    readonly property string iconFont: "JetBrainsMono Nerd Font"

    property bool wifiOn: false
    property string ssid: ""
    property real bright: 0

    FileView {
        path: Quickshell.env("HOME") + "/.cache/wal/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.wal = JSON.parse(text()) } catch (e) {} }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    Process {
        id: wifiProc
        command: ["sh", "-c", "nmcli radio wifi; nmcli -t -f active,ssid dev wifi | grep '^yes' | cut -d: -f2-"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                root.wifiOn = l[0] === "enabled"
                root.ssid = l[1] || ""
            }
        }
    }
    Process {
        id: brightProc
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: root.bright = (parseInt(text.split(",")[3]) || 0) / 100
        }
    }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { wifiProc.running = true; brightProc.running = true }
    }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    function go(ws) { Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws + " })") }

    component Icon: Text {
        color: root.fg
        font.family: root.iconFont
        font.pixelSize: 13
        horizontalAlignment: Text.AlignHCenter
    }

    component Tile: Rectangle {
        id: tile
        property string icon
        property string label
        property bool on: false
        signal clicked()
        width: 116; height: 46; radius: 14
        color: on ? root.accent : Qt.alpha(root.fg, area.containsMouse ? 0.16 : 0.08)
        Behavior on color { ColorAnimation { duration: 150 } }
        Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; text: tile.icon; color: tile.on ? root.bg : root.fg }
        Text {
            x: 36; width: parent.width - 44
            anchors.verticalCenter: parent.verticalCenter
            text: tile.label
            elide: Text.ElideRight
            color: tile.on ? root.bg : root.fg
            font.family: root.iconFont
            font.pixelSize: 11
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
    }

    component Slide: Rectangle {
        id: slide
        property string icon
        property real value: 0
        signal moved(real v)
        width: 240; height: 30; radius: 15
        color: Qt.alpha(root.fg, 0.08)
        Rectangle {
            height: parent.height; radius: parent.radius
            width: Math.max(height, parent.width * Math.min(1, slide.value))
            color: root.accent
        }
        Icon { x: 9; anchors.verticalCenter: parent.verticalCenter; text: slide.icon; color: root.bg }
        MouseArea {
            anchors.fill: parent
            function set(x) { slide.moved(Math.max(0, Math.min(1, x / width))) }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x) }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { left: true; top: true; bottom: true }
            implicitWidth: 320
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "minibar"
            WlrLayershell.layer: WlrLayer.Top
            mask: Region { item: hit }

            property bool open: false
            property bool panel: false
            property string armed: ""

            Timer { id: closer; interval: 300; onTriggered: { win.open = false; win.panel = false; win.armed = "" } }

            Item {
                id: hit
                anchors.verticalCenter: parent.verticalCenter
                width: win.panel ? card.x + card.width : pill.width + 8
                height: win.panel ? Math.max(pill.height, card.height) : pill.height

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) { closer.stop(); win.open = true }
                        else closer.restart()
                    }
                }

                Rectangle {
                    id: pill
                    x: 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: win.open ? 32 : 6
                    height: col.height + 20
                    radius: width / 2
                    color: Qt.alpha(root.bg, 0.9)
                    clip: true
                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                    Column {
                        id: col
                        y: 10
                        width: parent.width
                        spacing: 6

                        Column {
                            width: parent.width
                            visible: win.open
                            bottomPadding: 6
                            Icon { width: parent.width; text: Qt.formatDateTime(clock.date, "HH"); font.bold: true }
                            Icon { width: parent.width; text: Qt.formatDateTime(clock.date, "mm"); color: root.accent }
                        }

                        Repeater {
                            model: 5
                            delegate: Item {
                                id: ws
                                required property int index
                                readonly property int num: index + 1
                                readonly property bool active: Hyprland.focusedWorkspace?.id === num
                                readonly property bool used: Hyprland.workspaces.values.some(w => w.id === num)
                                width: parent.width
                                height: win.open ? 22 : (active ? 20 : 5)
                                Behavior on height { NumberAnimation { duration: 180 } }
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: win.open ? 22 : 3
                                    height: win.open ? 22 : parent.height
                                    radius: width / 2
                                    color: ws.active ? root.accent : win.open ? "transparent" : Qt.alpha(root.fg, ws.used ? 0.7 : 0.25)
                                }
                                Icon {
                                    anchors.centerIn: parent
                                    visible: win.open
                                    text: ws.num
                                    font.pixelSize: 11
                                    color: ws.active ? root.bg : Qt.alpha(root.fg, ws.used ? 1 : 0.35)
                                }
                                MouseArea { anchors.fill: parent; onClicked: root.go(ws.num) }
                            }
                        }

                        Column {
                            width: parent.width
                            visible: win.open
                            topPadding: 8
                            spacing: 10
                            HoverHandler { onHoveredChanged: if (hovered) win.panel = true }
                            Icon { width: parent.width; text: "\uf1eb"; opacity: root.wifiOn ? 1 : 0.35 }
                            Icon { width: parent.width; text: "\uf293"; opacity: Bluetooth.defaultAdapter?.enabled ? 1 : 0.35 }
                            Icon { width: parent.width; text: "\uf028" }
                            Icon { width: parent.width; text: "\uf011"; color: root.accent }
                        }
                    }
                }

                Rectangle {
                    id: card
                    x: win.panel ? 43 : 30
                    anchors.verticalCenter: parent.verticalCenter
                    width: 264
                    height: body.height + 24
                    radius: 22
                    color: Qt.alpha(root.bg, 0.94)
                    border.width: 1
                    border.color: Qt.alpha(root.fg, 0.08)
                    opacity: win.panel ? 1 : 0
                    visible: opacity > 0
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    Column {
                        id: body
                        x: 12; y: 12
                        spacing: 8

                        Grid {
                            columns: 2
                            spacing: 8
                            Tile {
                                icon: "\uf1eb"; on: root.wifiOn
                                label: root.wifiOn ? (root.ssid || "Wi-Fi") : "Wi-Fi off"
                                onClicked: { root.run("nmcli radio wifi " + (root.wifiOn ? "off" : "on")); root.wifiOn = !root.wifiOn }
                            }
                            Tile {
                                readonly property var bt: Bluetooth.defaultAdapter
                                icon: "\uf293"; label: "Bluetooth"; on: bt?.enabled ?? false
                                onClicked: if (bt) bt.enabled = !bt.enabled
                            }
                            Tile {
                                icon: "\uf0ac"; label: "Networks"
                                onClicked: root.run("kitty -e nmtui")
                            }
                            Tile {
                                icon: "\uf186"; label: "Night light"
                                onClicked: root.run("pkill -x hyprsunset || hyprsunset -t 4000")
                            }
                            Tile {
                                icon: "\uf0e7"
                                label: PowerProfiles.profile === PowerProfile.PowerSaver ? "Saver"
                                     : PowerProfiles.profile === PowerProfile.Performance ? "Performance" : "Balanced"
                                onClicked: PowerProfiles.profile =
                                    PowerProfiles.profile === PowerProfile.PowerSaver ? PowerProfile.Balanced
                                    : PowerProfiles.profile === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile
                                      ? PowerProfile.Performance : PowerProfile.PowerSaver
                            }
                            Tile {
                                icon: "\uf240"
                                label: Math.round(UPower.displayDevice.percentage * 100) + "%"
                            }
                        }

                        Slide {
                            readonly property var audio: Pipewire.defaultAudioSink?.audio
                            icon: audio?.muted ? "\uf026" : "\uf028"
                            value: audio?.volume ?? 0
                            onMoved: v => { if (audio) { audio.muted = false; audio.volume = v } }
                        }
                        Slide {
                            icon: "\uf185"
                            value: root.bright
                            onMoved: v => {
                                root.bright = Math.max(0.05, v)
                                root.run("brightnessctl -c backlight set " + Math.round(root.bright * 100) + "%")
                            }
                        }

                        Row {
                            spacing: 8
                            Repeater {
                                model: [
                                    { name: "Sleep", icon: "\uf04c", cmd: "systemctl suspend" },
                                    { name: "Reboot", icon: "\uf021", cmd: "systemctl reboot" },
                                    { name: "Off", icon: "\uf011", cmd: "systemctl poweroff" }
                                ]
                                delegate: Tile {
                                    required property var modelData
                                    width: 75; height: 34
                                    icon: modelData.icon
                                    on: win.armed === modelData.name
                                    label: on ? "Sure?" : modelData.name
                                    onClicked: {
                                        if (on) root.run(modelData.cmd)
                                        else win.armed = modelData.name
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
