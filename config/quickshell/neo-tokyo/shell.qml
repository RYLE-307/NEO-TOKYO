//@ pragma UseQApplication
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Services.SystemTray

ShellRoot {
    id: shell
    readonly property string neoctl: Quickshell.env("HOME") + "/.config/neo-tokyo/bin/neoctl"
    property var desktop: ({ workspace: 1, windows: [] })
    property var status: ({ wifi: "—", vpn: "—", volume: "—", battery: "—", brightness: "—" })
    property var mediaInfo: ({ available: false, status: "", title: "", artist: "" })
    property var resources: ({ load: [0, 0, 0], memoryUsedMiB: 0, memoryTotalMiB: 0, diskFreeGiB: 0, temperaturesC: [], topProcesses: [], profile: "Balanced", gpu: {card: null, busyPercent: null, vramUsedMiB: null, vramTotalMiB: null}, network: [] })
    property var connections: []
    property var connectionHistory: []
    property var pins: []
    property var guardianData: ({ failedSystemUnits: [], failedUserUnits: [], updates: [], backups: [], diskFreeGiB: 0 })
    property string restoreCandidate: ""
    property var dashboardTasks: []
    property string taskError: ""
    property int calendarYear: new Date().getFullYear()
    property int calendarMonth: new Date().getMonth()
    property var history: []
    property var popupNotification: null
    property bool doNotDisturb: false
    property bool launcherOpen: false
    property bool radialOpen: false
    property bool controlsOpen: false
    property bool notificationsOpen: false
    property bool widgetsOpen: false
    property bool overviewOpen: false
    property bool editMode: false
    property bool autoHideDock: false
    property bool dockRevealed: true
    property var dockMenuWindow: null
    readonly property var dockMenuEntry: dockMenuWindow ? DesktopEntries.heuristicLookup(dockMenuWindow.app) : null
    property string page: "Connection Hub"

    function run(args) { action.exec([neoctl].concat(args)) }
    function refresh() {
        if (!windowQuery.running) windowQuery.exec([neoctl, "windows"])
        if (!statusQuery.running) statusQuery.exec([neoctl, "status"])
        if (!connectionQuery.running) connectionQuery.exec([neoctl, "connections"])
        if (!connectionHistoryQuery.running) connectionHistoryQuery.exec([neoctl, "connection-history"])
        if (!pinQuery.running) pinQuery.exec([neoctl, "pins"])
        if (!taskQuery.running) taskQuery.exec([neoctl, "tasks"])
    }
    function refreshResources() { if (!resourceQuery.running) resourceQuery.exec([neoctl, "resources"]) }
    function refreshMedia() { if (!mediaQuery.running) mediaQuery.exec([neoctl, "media"]) }
    function refreshGuardian() { if (!guardianQuery.running) guardianQuery.exec([neoctl, "guardian"]) }
    function toggleLauncher() { launcherOpen = !launcherOpen; radialOpen = false }
    function toggleRadial() { radialOpen = !radialOpen; launcherOpen = false }
    function showPage(name) { page = name; controlsOpen = true }
    function shiftCalendar(offset) {
        const month = new Date(calendarYear, calendarMonth + offset, 1)
        calendarYear = month.getFullYear()
        calendarMonth = month.getMonth()
    }
    function calendarDay(index) {
        const first = new Date(calendarYear, calendarMonth, 1)
        return new Date(calendarYear, calendarMonth, index - (first.getDay() + 6) % 7 + 1)
    }
    function toggleDockAutoHide() {
        autoHideDock = !autoHideDock
        dockRevealed = true
        dockFile.setText(JSON.stringify({autoHide: autoHideDock}))
        if (autoHideDock) hideDock.restart()
        else hideDock.stop()
    }

    Process { id: action; onExited: { shell.refresh(); shell.refreshGuardian(); shell.refreshResources(); shell.refreshMedia() } }
    Process {
        id: windowQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.desktop = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: statusQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.status = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: mediaQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.mediaInfo = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: resourceQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.resources = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: connectionQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.connections = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: connectionHistoryQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.connectionHistory = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: pinQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.pins = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: taskQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.dashboardTasks = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Process {
        id: guardianQuery
        stdout: StdioCollector { onStreamFinished: { try { shell.guardianData = JSON.parse(text) } catch (e) { console.warn(e) } } }
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: shell.refresh() }
    Timer { interval: shell.resources.profile === "Performance" ? 7000 : shell.resources.profile === "Beauty" ? 2000 : 4000; running: true; repeat: true; onTriggered: shell.refreshResources() }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: shell.refreshGuardian() }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: shell.refreshMedia() }
    Component.onCompleted: { refresh(); refreshResources(); refreshGuardian(); refreshMedia(); notificationFile.reload(); noticeSettings.reload(); dockFile.reload() }

    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: 0
        color: "#1a1b26"
        WlrLayershell.namespace: "neo-tokyo:wallpaper"
        WlrLayershell.layer: WlrLayer.Background
        Image {
            anchors.fill: parent
            source: Quickshell.shellPath("assets/tokyo-night.svg")
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    NotificationServer {
        actionsSupported: true
        bodySupported: true
        persistenceSupported: true
        onNotification: notification => {
            notification.tracked = true
            shell.history = [{summary: notification.summary, body: notification.body,
                              app: notification.appName, at: new Date().toLocaleTimeString()}]
                            .concat(shell.history).slice(0, 100)
            notificationFile.setText(JSON.stringify(shell.history))
            if (!shell.doNotDisturb) {
                shell.popupNotification = shell.history[0]
                notificationDismiss.restart()
            }
        }
    }
    Timer { id: notificationDismiss; interval: 5000; onTriggered: shell.popupNotification = null }
    FileView {
        id: noticeSettings
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/neo-tokyo/notification-settings.json"
        onLoaded: {
            try { shell.doNotDisturb = JSON.parse(noticeSettings.text()).doNotDisturb === true }
            catch (e) { console.warn("Invalid notification settings:", e) }
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) noticeSettings.setText("{}")
            else console.warn("Notification settings unavailable:", error)
        }
    }
    FileView {
        id: notificationFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/neo-tokyo/notifications.json"
        onLoaded: {
            try {
                const saved = JSON.parse(notificationFile.text())
                if (Array.isArray(saved)) shell.history = saved.slice(0, 100)
            } catch (e) { console.warn("Invalid notification history:", e) }
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) notificationFile.setText("[]")
            else console.warn("Notification history unavailable:", error)
        }
    }
    FileView {
        id: dockFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/neo-tokyo/dock.json"
        onLoaded: {
            try { shell.autoHideDock = JSON.parse(dockFile.text()).autoHide === true }
            catch (e) { console.warn("Invalid dock settings:", e) }
            if (shell.autoHideDock) hideDock.restart()
        }
    }
    Timer {
        id: hideDock
        interval: 900
        onTriggered: { if (shell.autoHideDock && !dockHover.hovered) shell.dockRevealed = false }
    }
    IpcHandler {
        target: "neo"
        function launcher(): void { shell.toggleLauncher() }
        function radial(): void { shell.toggleRadial() }
        function controls(): void { shell.controlsOpen = !shell.controlsOpen }
        function notifications(): void { shell.notificationsOpen = !shell.notificationsOpen }
        function widgets(): void { shell.widgetsOpen = !shell.widgetsOpen }
        function overview(): void { shell.overviewOpen = !shell.overviewOpen }
        function vpn(): void { shell.showPage("Connection Hub") }
        function theme(): void { shell.showPage("Theme Studio") }
        function power(): void { shell.showPage("Power") }
    }

    // Three separate top layer surfaces; the empty area never intercepts input.
    PanelWindow {
        id: leftIsland
        anchors { top: true; left: true }
        margins { top: 12; left: 16 }
        implicitWidth: leftRow.implicitWidth + 20
        implicitHeight: 52
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:left"
        mask: Region { item: leftCard }
        Rectangle {
            id: leftCard
            anchors.fill: parent
            color: "#e624283b"
            border.color: "#7aa2f7"
            border.width: 1
            radius: 17
            Row {
                id: leftRow
                anchors.centerIn: parent
                spacing: 5
                Pill { label: "NEO//TOKYO"; accent: "#bb9af7"; onActivated: shell.toggleLauncher() }
                Repeater {
                    model: 10
                    Pill {
                        required property int index
                        label: String(index + 1)
                        color: shell.desktop.workspace === index + 1 ? "#414868" : "#24283b"
                        onActivated: Hyprland.dispatch(`hl.dsp.focus({workspace = ${index + 1}})`)
                    }
                }
            }
        }
    }
    PanelWindow {
        id: clockIsland
        anchors { top: true; left: true }
        margins { top: 12; left: (clockIsland.screen.width - clockIsland.implicitWidth) / 2 }
        implicitWidth: 180
        implicitHeight: 52
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:clock"
        mask: Region { item: clockCard }
        Rectangle {
            id: clockCard
            anchors.fill: parent
            radius: 17
            color: "#e624283b"
            border.color: "#7dcfff"
            Text {
                id: clockText
                anchors.centerIn: parent
                color: "#c0caf5"
                font.pixelSize: 17
                font.family: "JetBrainsMono Nerd Font"
                text: Qt.formatDateTime(new Date(), "ddd hh:mm")
                Timer { interval: 1000; running: true; repeat: true; onTriggered: clockText.text = Qt.formatDateTime(new Date(), "ddd hh:mm") }
            }
            MouseArea { anchors.fill: parent; onClicked: shell.showPage("Personal Dashboard") }
        }
    }
    PanelWindow {
        id: rightIsland
        anchors { top: true; right: true }
        margins { top: 12; right: 16 }
        implicitWidth: rightRow.implicitWidth + 20
        implicitHeight: 52
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:status"
        mask: Region { item: rightCard }
        Rectangle {
            id: rightCard
            anchors.fill: parent
            radius: 17
            color: "#e624283b"
            border.color: "#bb9af7"
            Row {
                id: rightRow
                anchors.centerIn: parent
                spacing: 5
                Repeater {
                    model: SystemTray.items.values
                    Pill {
                        required property var modelData
                        label: modelData.title ? modelData.title.slice(0, 8) : "●"
                        onActivated: modelData.activate()
                    }
                }
                Pill { label: "NET " + shell.status.wifi; onActivated: shell.showPage("Connection Hub") }
                Pill { label: "VPN " + shell.status.vpn; onActivated: shell.showPage("Connection Hub") }
                Pill { label: "VOL " + shell.status.volume; onActivated: shell.showPage("Connection Hub") }
                Pill { label: "◉ " + shell.history.length; onActivated: shell.notificationsOpen = !shell.notificationsOpen }
            }
        }
    }

    PanelWindow {
        id: dock
        visible: !shell.autoHideDock || shell.dockRevealed
        anchors { bottom: true; left: true }
        margins { bottom: 14; left: (dock.screen.width - dock.implicitWidth) / 2 }
        implicitWidth: Math.max(300, dockRow.implicitWidth + 24)
        implicitHeight: 64
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:dock"
        mask: Region { item: dockCard }
        Rectangle {
            id: dockCard
            anchors.fill: parent
            radius: 20
            color: "#e624283b"
            border.color: "#7aa2f7"
            HoverHandler {
                id: dockHover
                onHoveredChanged: {
                    if (hovered) { shell.dockRevealed = true; hideDock.stop() }
                    else if (shell.autoHideDock) hideDock.restart()
                }
            }
            Row {
                id: dockRow
                anchors.centerIn: parent
                spacing: 6
                Pill { label: "⌕"; onActivated: shell.toggleLauncher() }
                Pill { label: "◉"; onActivated: shell.toggleRadial() }
                Pill { label: "✎"; onActivated: shell.widgetsOpen = !shell.widgetsOpen }
                Pill { label: shell.autoHideDock ? "Keep visible" : "Auto-hide"; onActivated: shell.toggleDockAutoHide() }
                Repeater {
                    model: shell.pins
                    Pill {
                        id: pinnedApp
                        required property string modelData
                        readonly property var entry: DesktopEntries.byId(modelData)
                        label: "★ " + (entry ? entry.name : modelData)
                        accent: "#bb9af7"
                        onActivated: { if (entry) entry.execute() }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton
                            onClicked: shell.run(["pin-toggle", pinnedApp.modelData])
                        }
                    }
                }
                Repeater {
                    model: shell.desktop.windows
                    Pill {
                        id: windowButton
                        required property var modelData
                        label: (modelData.minimized ? "▢ " : "● ") + modelData.app.slice(0, 15)
                        accent: modelData.minimized ? "#565f89" : "#7dcfff"
                        onActivated: shell.run(["window", modelData.minimized ? "restore" : "focus", modelData.address])
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton | Qt.MiddleButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.MiddleButton)
                                    shell.run(["window", "minimize", windowButton.modelData.address])
                                else shell.dockMenuWindow = windowButton.modelData
                            }
                        }
                    }
                }
            }
        }
    }
    PanelWindow {
        visible: shell.autoHideDock
        anchors { bottom: true; left: true }
        margins { left: (screen.width - implicitWidth) / 2 }
        implicitWidth: 240
        implicitHeight: 4
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:dock-reveal"
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: { shell.dockRevealed = true; hideDock.stop() }
            onExited: { if (shell.autoHideDock) hideDock.restart() }
        }
    }
    PanelWindow {
        id: dockMenu
        visible: shell.dockMenuWindow !== null
        anchors { bottom: true; left: true }
        margins { bottom: 88; left: (dockMenu.screen.width - dockMenu.implicitWidth) / 2 }
        implicitWidth: 350
        implicitHeight: 140
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:dock-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        Rectangle {
            anchors.fill: parent
            focus: shell.dockMenuWindow !== null
            Keys.onEscapePressed: shell.dockMenuWindow = null
            radius: 16
            color: "#f024283b"
            border.color: "#7aa2f7"
            Column {
                anchors.centerIn: parent
                spacing: 7
                Text {
                    width: 320
                    text: shell.dockMenuWindow ? shell.dockMenuWindow.title : ""
                    color: "#c0caf5"
                    elide: Text.ElideRight
                }
                Row { spacing: 5
                    Pill { label: "Focus"; onActivated: { shell.run(["window", "focus", shell.dockMenuWindow.address]); shell.dockMenuWindow = null } }
                    Pill { label: shell.dockMenuWindow && shell.dockMenuWindow.minimized ? "Restore" : "Minimize"; onActivated: { shell.run(["window", shell.dockMenuWindow.minimized ? "restore" : "minimize", shell.dockMenuWindow.address]); shell.dockMenuWindow = null } }
                    Pill { label: "Close"; onActivated: { shell.run(["window", "close", shell.dockMenuWindow.address]); shell.dockMenuWindow = null } }
                }
                Row { spacing: 5
                    Pill {
                        visible: shell.dockMenuEntry !== null
                        label: shell.dockMenuEntry && shell.pins.includes(shell.dockMenuEntry.id) ? "Unpin app" : "Pin app"
                        onActivated: { if (shell.dockMenuEntry) shell.run(["pin-toggle", shell.dockMenuEntry.id]); shell.dockMenuWindow = null }
                    }
                    Pill { label: "Dismiss"; onActivated: shell.dockMenuWindow = null }
                }
            }
        }
    }

    PanelWindow {
        visible: shell.launcherOpen
        anchors { top: true; left: true }
        margins { top: 76; left: 16 }
        implicitWidth: 480
        implicitHeight: 590
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:launcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        Rectangle {
            anchors.fill: parent
            radius: 22
            color: "#f01a1b26"
            border.color: "#7aa2f7"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10
                Text { text: "APPLICATION GALLERY"; color: "#7dcfff"; font.pixelSize: 18 }
                TextField {
                    id: search
                    Layout.fillWidth: true
                    focus: shell.launcherOpen
                    placeholderText: "Search applications"
                    onTextChanged: appGrid.currentIndex = 0
                    onAccepted: {
                        if (appGrid.count > 0) {
                            appGrid.model[appGrid.currentIndex].execute()
                            shell.launcherOpen = false
                        }
                    }
                    Keys.onEscapePressed: shell.launcherOpen = false
                    Keys.onDownPressed: appGrid.currentIndex = Math.min(appGrid.count - 1, appGrid.currentIndex + 1)
                    Keys.onUpPressed: appGrid.currentIndex = Math.max(0, appGrid.currentIndex - 1)
                }
                ComboBox { id: category; Layout.fillWidth: true; model: ["All", "Favorites", "AudioVideo", "Development", "Education", "Game", "Graphics", "Network", "Office", "Settings", "System", "Utility"]; onCurrentTextChanged: appGrid.currentIndex = 0 }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    GridView {
                        id: appGrid
                        cellWidth: 140
                        cellHeight: 82
                        currentIndex: 0
                        model: DesktopEntries.applications.values.filter(a =>
                            a.name.toLowerCase().includes(search.text.toLowerCase()) &&
                            (category.currentText === "All" ||
                             (category.currentText === "Favorites" ? shell.pins.includes(a.id) : a.categories.some(cat => cat === category.currentText))))
                        delegate: Column {
                            id: appTile
                            required property var modelData
                            spacing: 3
                            Pill {
                                width: 130
                                label: appTile.modelData.name
                                selected: appTile.GridView.isCurrentItem
                                onActivated: { appTile.modelData.execute(); shell.launcherOpen = false }
                            }
                            Pill {
                                width: 130
                                label: shell.pins.includes(appTile.modelData.id) ? "★ Unpin" : "☆ Pin to dock"
                                onActivated: shell.run(["pin-toggle", appTile.modelData.id])
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        visible: shell.radialOpen
        anchors { bottom: true; left: true }
        margins { bottom: 88; left: (radial.screen.width - radial.implicitWidth) / 2 }
        id: radial
        implicitWidth: 390
        implicitHeight: 210
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:radial"
        Rectangle {
            anchors.fill: parent
            radius: 100
            color: "#ef1a1b26"
            border.color: "#bb9af7"
            Column {
                anchors.centerIn: parent
                spacing: 10
                Row { spacing: 8
                    Pill { label: "Terminal"; onActivated: { DesktopEntries.heuristicLookup("kitty")?.execute(); shell.radialOpen = false } }
                    Pill { label: "Files"; onActivated: { DesktopEntries.heuristicLookup("dolphin")?.execute(); shell.radialOpen = false } }
                }
                Row { spacing: 8
                    Pill { label: "Browser"; onActivated: { DesktopEntries.heuristicLookup("firefox")?.execute(); shell.radialOpen = false } }
                    Pill { label: "Controls"; onActivated: { shell.showPage("Connection Hub"); shell.radialOpen = false } }
                }
            }
        }
    }

    PanelWindow {
        id: controlWindow
        visible: shell.controlsOpen
        anchors { top: true; right: true }
        margins { top: 76; right: 16 }
        implicitWidth: 400
        implicitHeight: 580
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:controls"
        Rectangle {
            anchors.fill: parent
            radius: 22
            color: "#f01a1b26"
            border.color: "#bb9af7"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 8
                Text { text: "CONTROL CENTER / " + shell.page; color: "#7dcfff"; font.pixelSize: 16 }
                Flow { width: 360; spacing: 4
                    Repeater {
                        model: ["Connection Hub", "Theme Studio", "Resource Manager", "System Guardian", "Personal Dashboard", "Power"]
                        Pill { required property var modelData; label: modelData.split(" ")[0]; onActivated: shell.page = modelData }
                    }
                }
                ScrollView {
                    visible: shell.page === "Connection Hub"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    Column {
                        width: 350
                        spacing: 6
                    Text { text: "Wi-Fi: " + shell.status.wifi + "\nVPN: " + shell.status.vpn + "\nAudio: " + shell.status.volume + "\nBrightness: " + shell.status.brightness + "\nBattery: " + shell.status.battery; color: "#c0caf5" }
                    Row { spacing: 8
                        Pill { label: "Wi-Fi on"; onActivated: networkAction.exec(["nmcli", "radio", "wifi", "on"]) }
                        Pill { label: "Wi-Fi off"; onActivated: networkAction.exec(["nmcli", "radio", "wifi", "off"]) }
                    }
                    Row { spacing: 8
                        Pill { label: "Vol −"; onActivated: networkAction.exec(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"]) }
                        Pill { label: "Vol +"; onActivated: networkAction.exec(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%+"]) }
                    }
                    Row { spacing: 8
                        Pill { label: "Brightness −"; onActivated: networkAction.exec(["brightnessctl", "set", "5%-"]) }
                        Pill { label: "Brightness +"; onActivated: networkAction.exec(["brightnessctl", "set", "5%+"]) }
                    }
                    Pill { label: shell.doNotDisturb ? "Do Not Disturb: on" : "Do Not Disturb: off"; onActivated: { shell.doNotDisturb = !shell.doNotDisturb; noticeSettings.setText(JSON.stringify({doNotDisturb: shell.doNotDisturb})); if (shell.doNotDisturb) shell.popupNotification = null } }
                    TextField { id: connectionSearch; width: 350; placeholderText: "Find saved connections" }
                    ListView {
                        width: 350
                        height: 120
                        clip: true
                        model: shell.connections.filter(c => c.name.toLowerCase().includes(connectionSearch.text.toLowerCase()) || c.group.toLowerCase().includes(connectionSearch.text.toLowerCase()))
                        delegate: Row {
                            required property var modelData
                            spacing: 4
                            Pill { label: (modelData.favorite ? "★ " : "") + modelData.name.slice(0, 12) + " · " + modelData.kind; onActivated: shell.run(["connection", "open", modelData.id]) }
                            Pill { visible: modelData.kind === "vpn"; label: "Disconnect"; onActivated: shell.run(["connection", "disconnect", modelData.id]) }
                            Pill { label: "☆"; onActivated: shell.run(["connection", "favorite", modelData.id]) }
                            Pill { label: "×"; onActivated: shell.run(["connection", "remove", modelData.id]) }
                        }
                    }
                    Row { spacing: 4
                        ComboBox { id: connectionKind; width: 100; model: ["ssh", "rdp", "sftp", "vpn", "winbox"] }
                        TextField { id: connectionName; width: 110; placeholderText: "Name" }
                        TextField { id: connectionTarget; width: 140; placeholderText: "Host or VPN ID" }
                    }
                    Row { spacing: 4
                        TextField { id: connectionGroup; width: 160; placeholderText: "Group"; text: "General" }
                        Pill { label: "Save connection"; onActivated: {
                            shell.run(["connection-save", connectionKind.currentText, connectionName.text, connectionTarget.text, connectionGroup.text]);
                            connectionName.text = ""; connectionTarget.text = ""
                        } }
                    }
                    Text { text: "RECENT CONNECTIONS"; color: "#7dcfff" }
                    ListView {
                        width: 350
                        height: 65
                        clip: true
                        model: shell.connectionHistory
                        delegate: Text {
                            required property var modelData
                            width: 350
                            color: "#c0caf5"
                            text: modelData.action + " · " + modelData.name + " · " + modelData.at.slice(0, 16)
                            elide: Text.ElideRight
                        }
                    }
                    }
                }
                Column {
                    visible: shell.page === "Theme Studio"
                    spacing: 8
                    Text { text: "Tokyo Night / Midnight Sakura"; color: "#c0caf5" }
                    Repeater { model: ["Beauty", "Balanced", "Performance"]
                        Pill { required property var modelData; label: modelData; onActivated: shell.run(["profile", modelData]) }
                    }
                }
                ScrollView {
                    visible: shell.page === "Resource Manager"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    Column {
                        width: 350
                        spacing: 8
                    Text { text: "Load: " + shell.resources.load.join(" / ") + "\nMemory: " + shell.resources.memoryUsedMiB + " / " + shell.resources.memoryTotalMiB + " MiB"; color: "#c0caf5" }
                    Text { text: "Disk free: " + shell.resources.diskFreeGiB + " GiB\nTemperature: " + (shell.resources.temperaturesC.length ? shell.resources.temperaturesC.join(" / ") + " °C" : "unavailable"); color: "#c0caf5" }
                    Text { text: "Profile: " + shell.resources.profile; color: "#9ece6a" }
                    Text { text: "GPU: " + (shell.resources.gpu.card || "unavailable") + " · " + (shell.resources.gpu.busyPercent === null ? "usage unavailable" : shell.resources.gpu.busyPercent + "% busy"); color: "#c0caf5" }
                    Text { text: "VRAM: " + (shell.resources.gpu.vramUsedMiB === null ? "unavailable" : shell.resources.gpu.vramUsedMiB + " / " + shell.resources.gpu.vramTotalMiB + " MiB"); color: "#c0caf5" }
                    Repeater { model: shell.resources.network
                        Text { required property var modelData; text: modelData.name + " received " + modelData.rxMiB + " MiB · sent " + modelData.txMiB + " MiB"; color: "#c0caf5" }
                    }
                    Repeater { model: shell.resources.topProcesses
                        Text { required property var modelData; text: modelData.name + "  CPU " + modelData.cpu + "%  RAM " + modelData.memory + "%"; color: "#c0caf5" }
                    }
                    }
                }
                ScrollView {
                    visible: shell.page === "System Guardian"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    Column { width: 350; spacing: 8
                    Text { text: "Disk free: " + shell.guardianData.diskFreeGiB + " GiB\nAvailable updates: " + shell.guardianData.updates.length + "\nFailed system units: " + shell.guardianData.failedSystemUnits.length + "\nFailed user units: " + shell.guardianData.failedUserUnits.length + "\nLocal backups: " + shell.guardianData.backups.length; color: "#c0caf5" }
                    Pill { label: "Back up desktop configs"; onActivated: shell.run(["guardian-backup"]) }
                    Text { text: "Restore replaces desktop configs. A copy of the current configs is saved first."; width: 340; wrapMode: Text.Wrap; color: "#c0caf5" }
                    ComboBox { id: guardianBackup; width: 340; model: shell.guardianData.backups; onCurrentTextChanged: shell.restoreCandidate = "" }
                    Pill {
                        visible: guardianBackup.currentText.length > 0
                        label: shell.restoreCandidate === guardianBackup.currentText ? "Confirm restore" : "Choose backup to restore"
                        onActivated: {
                            if (shell.restoreCandidate === guardianBackup.currentText) {
                                shell.run(["guardian-restore", shell.restoreCandidate])
                                shell.restoreCandidate = ""
                            } else shell.restoreCandidate = guardianBackup.currentText
                        }
                    }
                    Pill { label: "Lock session"; onActivated: networkAction.exec(["loginctl", "lock-session"]) }
                    Pill { label: "Open system monitor"; onActivated: DesktopEntries.heuristicLookup("org.kde.plasma-systemmonitor")?.execute() }
                    }
                }
                ScrollView {
                    visible: shell.page === "Personal Dashboard"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    Column {
                        width: 350
                        spacing: 8
                        Text { text: Qt.formatDateTime(new Date(), "dddd, d MMMM yyyy") + "\nWorkspace " + shell.desktop.workspace + "  ·  " + shell.desktop.windows.length + " windows"; color: "#c0caf5" }
                        Row { spacing: 12
                            Pill { label: "‹"; onActivated: shell.shiftCalendar(-1) }
                            Text { width: 240; horizontalAlignment: Text.AlignHCenter; text: Qt.formatDate(new Date(shell.calendarYear, shell.calendarMonth, 1), "MMMM yyyy"); color: "#c0caf5"; anchors.verticalCenter: parent.verticalCenter }
                            Pill { label: "›"; onActivated: shell.shiftCalendar(1) }
                        }
                        Grid { columns: 7; spacing: 2
                            Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]
                                Text { required property var modelData; width: 46; text: modelData; color: "#7dcfff"; horizontalAlignment: Text.AlignHCenter }
                            }
                            Repeater { model: 42
                                Text {
                                    required property int index
                                    readonly property date dayDate: shell.calendarDay(index)
                                    readonly property string dayKey: Qt.formatDate(dayDate, "yyyy-MM-dd")
                                    readonly property bool hasTask: shell.dashboardTasks.some(task => task.due === dayKey && !task.done)
                                    width: 46
                                    text: dayDate.getDate() + (hasTask ? " •" : "")
                                    color: dayDate.getMonth() === shell.calendarMonth ? (hasTask ? "#9ece6a" : "#c0caf5") : "#565f89"
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                        }
                        Text { text: "TASKS / " + shell.dashboardTasks.filter(t => !t.done).length + " OPEN"; color: "#7dcfff" }
                        TextField { id: taskSearch; width: 340; placeholderText: "Search tasks" }
                        ListView {
                            width: 340
                            height: 190
                            clip: true
                            model: shell.dashboardTasks.filter(t => t.title.toLowerCase().includes(taskSearch.text.toLowerCase()))
                            delegate: Row {
                                id: taskRow
                                required property var modelData
                                spacing: 4
                                Pill { label: taskRow.modelData.done ? "↺" : "✓"; onActivated: shell.run(["task", "toggle", taskRow.modelData.id]) }
                                Text { width: 225; text: taskRow.modelData.title + (taskRow.modelData.due ? " · " + taskRow.modelData.due : ""); color: taskRow.modelData.done ? "#565f89" : "#c0caf5"; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter }
                                Pill { label: "×"; onActivated: shell.run(["task", "remove", taskRow.modelData.id]) }
                            }
                        }
                        TextField { id: taskTitle; width: 340; placeholderText: "New task" }
                        Row { spacing: 5
                            TextField { id: taskDue; width: 150; placeholderText: "YYYY-MM-DD (optional)" }
                            Pill { label: "Add task"; onActivated: {
                                const due = taskDue.text.trim()
                                const parts = /^(\d{4})-(\d{2})-(\d{2})$/.exec(due)
                                const parsed = parts ? new Date(Number(parts[1]), Number(parts[2]) - 1, Number(parts[3])) : null
                                if (!taskTitle.text.trim()) shell.taskError = "Enter a task title"
                                else if (due && (!parts || parsed.getFullYear() !== Number(parts[1]) || parsed.getMonth() + 1 !== Number(parts[2]) || parsed.getDate() !== Number(parts[3]))) shell.taskError = "Use a valid YYYY-MM-DD date"
                                else {
                                    shell.taskError = ""
                                    shell.run(["task-add", taskTitle.text, due || "-"])
                                    taskTitle.text = ""; taskDue.text = ""
                                }
                            } }
                        }
                        Text { visible: shell.taskError.length > 0; text: shell.taskError; color: "#f7768e" }
                        Pill { label: "Open Sakura Journal"; onActivated: shell.widgetsOpen = true }
                    }
                }
                Column {
                    visible: shell.page === "Power"
                    spacing: 8
                    Text { text: "Choose a session action"; color: "#c0caf5" }
                    Pill { label: "Lock"; onActivated: networkAction.exec(["loginctl", "lock-session"]) }
                    Pill { label: "Log out"; onActivated: Hyprland.dispatch('hl.dsp.exit()') }
                    Pill { label: "Restart"; accent: "#f7768e"; onActivated: networkAction.exec(["systemctl", "reboot"]) }
                    Pill { label: "Power off"; accent: "#f7768e"; onActivated: networkAction.exec(["systemctl", "poweroff"]) }
                }
                Item { Layout.fillHeight: true }
                Pill { label: "Close"; onActivated: shell.controlsOpen = false }
            }
        }
        Process { id: networkAction; onExited: shell.refresh() }
    }

    PanelWindow {
        visible: shell.popupNotification !== null
        anchors { top: true; right: true }
        margins { top: 76; right: shell.controlsOpen ? 430 : 16 }
        implicitWidth: 350
        implicitHeight: 116
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:notification-popup"
        Rectangle {
            anchors.fill: parent
            radius: 16
            color: "#f01a1b26"
            border.color: "#7aa2f7"
            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 5
                Text { text: shell.popupNotification ? shell.popupNotification.app : ""; color: "#7dcfff" }
                Text { width: 326; text: shell.popupNotification ? shell.popupNotification.summary : ""; color: "#c0caf5"; elide: Text.ElideRight }
                Text { width: 326; text: shell.popupNotification ? shell.popupNotification.body : ""; color: "#c0caf5"; elide: Text.ElideRight }
            }
            MouseArea { anchors.fill: parent; onClicked: shell.popupNotification = null }
        }
    }

    PanelWindow {
        visible: shell.notificationsOpen
        anchors { top: true; right: true }
        margins { top: 76; right: 430 }
        implicitWidth: 340
        implicitHeight: 440
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:notifications"
        Rectangle {
            anchors.fill: parent
            radius: 22
            color: "#f01a1b26"
            border.color: "#f7768e"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                Text { text: "NOTIFICATION HISTORY"; color: "#f7768e"; font.pixelSize: 16 }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: shell.history
                    delegate: Text {
                        required property var modelData
                        width: parent.width
                        text: modelData.at + "  " + modelData.app + "\n" + modelData.summary + "\n" + modelData.body
                        color: "#c0caf5"
                        wrapMode: Text.Wrap
                    }
                }
                Row { spacing: 8
                    Pill { label: "Clear history"; onActivated: { shell.history = []; notificationFile.setText("[]") } }
                    Pill { label: "Close"; onActivated: shell.notificationsOpen = false }
                }
            }
        }
    }

    PanelWindow {
        id: overview
        visible: shell.overviewOpen
        anchors { top: true; left: true }
        margins { top: (overview.screen.height - overview.implicitHeight) / 2; left: (overview.screen.width - overview.implicitWidth) / 2 }
        implicitWidth: 560
        implicitHeight: 420
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:overview"
        Rectangle {
            anchors.fill: parent
            radius: 22
            color: "#f01a1b26"
            border.color: "#7aa2f7"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                Text { text: "WINDOWS / WORKSPACE " + shell.desktop.workspace; color: "#7dcfff"; font.pixelSize: 18 }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: shell.desktop.windows
                    delegate: Pill {
                        required property var modelData
                        width: 520
                        label: (modelData.minimized ? "▢ " : "● ") + modelData.title
                        onActivated: { shell.run(["window", "focus", modelData.address]); shell.overviewOpen = false }
                    }
                }
                Pill { label: "Close"; onActivated: shell.overviewOpen = false }
            }
        }
    }

    PanelWindow {
        visible: shell.widgetsOpen
        anchors { bottom: true; right: true }
        margins { bottom: 90; right: 16 }
        implicitWidth: 360
        implicitHeight: 430
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "neo-tokyo:widgets"
        Rectangle {
            anchors.fill: parent
            radius: 22
            color: "#f01a1b26"
            border.color: "#f7768e"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                Text { text: "SAKURA JOURNAL"; color: "#f7768e"; font.pixelSize: 16 }
                TextArea { id: journalText; Layout.fillWidth: true; Layout.preferredHeight: 110; placeholderText: "Write a thought…"; wrapMode: TextEdit.Wrap }
                Pill { label: "Save entry"; onActivated: { shell.run(["journal", journalText.text]); journalText.text = "" } }
                Text { text: "NEO TOKYO BENTO"; color: "#7dcfff"; font.pixelSize: 16 }
                Text { text: "Workspace " + shell.desktop.workspace + "   ·   " + shell.resources.memoryUsedMiB + " MiB used"; color: "#c0caf5" }
                Text { text: "MEDIA"; color: "#7dcfff"; font.pixelSize: 16 }
                Text { Layout.fillWidth: true; text: shell.mediaInfo.available ? (shell.mediaInfo.title || "Untitled") + (shell.mediaInfo.artist ? " · " + shell.mediaInfo.artist : "") : "No active player"; color: "#c0caf5"; elide: Text.ElideRight }
                Row { spacing: 8; enabled: shell.mediaInfo.available
                    Pill { label: "◀◀"; onActivated: shell.run(["media", "previous"]) }
                    Pill { label: shell.mediaInfo.status === "Playing" ? "Pause" : "Play"; onActivated: shell.run(["media", "play-pause"]) }
                    Pill { label: "▶▶"; onActivated: shell.run(["media", "next"]) }
                }
                Row { spacing: 8
                    Pill { label: shell.editMode ? "Done" : "Edit mode"; onActivated: shell.editMode = !shell.editMode }
                    Pill { label: "Close"; onActivated: shell.widgetsOpen = false }
                }
            }
        }
    }
}
