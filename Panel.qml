import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Commons
import qs.Ui

// Panel half of the app launcher. One search field at the top: in normal mode
// it filters the saved shortcuts; in Manage mode it filters installed apps so
// you can add one with +. Nothing here installs or removes applications.
Panel {
  id: root
  moduleName: "shaun.app-shortcuts"
  manageIpc: false

  // Typed Item: KeyboardPanel's mapToItem() needs a real QQuickItem pointer.
  property Item anchorItem: null
  property var hostWidget: null

  property string query: ""
  property bool manage: false
  property int pendingRemove: -1
  property string pendingLabel: ""

  function askRemove(index, label) {
    root.pendingRemove = index
    root.pendingLabel = String(label || "")
  }
  function cancelRemove() {
    root.pendingRemove = -1
    root.pendingLabel = ""
  }
  function confirmRemove() {
    if (root.pendingRemove >= 0) root.removeApp(root.pendingRemove)
    root.cancelRemove()
  }

  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property color secondary: Qt.rgba(Color.foreground.r, Color.foreground.g, Color.foreground.b, 0.82)

  FontMetrics {
    id: nameMetrics
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
  }

  // Size the card to the longest visible app name, with equal slack each side.
  readonly property real autoWidth: {
    var widest = 0
    var list = root.manage ? root.addableApps : root.shortcuts
    for (var i = 0; i < list.length; i++) {
      var label = String(list[i].label || list[i].name || "")
      widest = Math.max(widest, nameMetrics.advanceWidth(label))
    }
    return Math.max(Style.space(250), Math.min(Style.space(430), widest + Style.space(150)))
  }

  readonly property var apps: root.hostWidget ? root.hostWidget.apps : []
  readonly property var installedApps: root.hostWidget ? root.hostWidget.installedApps : []

  readonly property var shortcuts: {
    var q = root.query.trim().toLowerCase()
    var out = []
    for (var i = 0; i < root.apps.length; i++) {
      var app = root.apps[i]
      var label = String(app.tooltip || app.command || "")
      if (q !== "" && label.toLowerCase().indexOf(q) === -1) continue
      out.push({
        index: i,
        label: label,
        command: String(app.command || ""),
        icon: String(app.icon || ""),
        glyph: String(app.glyph || "")
      })
    }
    return out
  }

  readonly property var addableApps: {
    var q = root.query.trim().toLowerCase()
    var out = []
    for (var i = 0; i < root.installedApps.length; i++) {
      var app = root.installedApps[i]
      if (q !== "" && (app.name.toLowerCase().indexOf(q) === -1
                       && app.command.toLowerCase().indexOf(q) === -1)) continue
      var already = false
      for (var j = 0; j < root.apps.length; j++)
        if (root.apps[j].command === app.command) { already = true; break }
      if (already) continue
      out.push(app)
    }
    return out
  }

  function iconPath(spec) {
    var value = String(spec || "")
    if (value === "") return ""
    if (value.charAt(0) === "/") return "file://" + value
    return Quickshell.iconPath(value, true)
  }

  function addApp(app) { if (root.hostWidget) root.hostWidget.addApp(app) }
  function removeApp(index) { if (root.hostWidget) root.hostWidget.removeApp(index) }
  function launch(command) { if (root.hostWidget) root.hostWidget.launch(command) }
  function toggleManage() { root.manage = !root.manage }

  function open() {
    root.query = ""
    searchField.text = ""
    root.manage = false
    root.cancelRemove()
    controller.show()
    Qt.callLater(function () { catcher.forceActiveFocus() })
  }
  function close() { controller.hide() }
  function toggle() { root.opened ? root.close() : root.open() }

  KeyboardPanel {
    id: popout
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: catcher
    contentWidth: popout.fittedContentWidth(root.autoWidth)
    contentHeight: popout.fittedContentHeight(body.implicitHeight, Style.space(820))

    PanelKeyCatcher {
      id: catcher
      anchors.fill: parent
      onCloseRequested: root.close()

      Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: body.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
          id: body
          width: parent.width
          spacing: Style.spacing.panelGap

          // ------------------------------------------------------------ header
          Row {
            width: parent.width
            spacing: Style.spacing.rowGap

            Text {
              id: headerTitle
              anchors.verticalCenter: parent.verticalCenter
              text: root.manage ? "Add apps" : "Apps"
              color: Color.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.title
              font.bold: true
            }

            Item {
              width: Math.max(0, parent.width - headerTitle.width - manageButton.width
                - parent.spacing * 2)
              height: 1
            }

            Button {
              id: manageButton
              anchors.verticalCenter: parent.verticalCenter
              text: root.manage ? "Done" : "Manage"
              selected: root.manage
              foreground: Color.foreground
              accent: Color.accent
              fontFamily: root.fontFamily
              fontSize: Style.font.bodySmall
              tooltipText: root.manage ? "Back to launching apps" : "Remove shortcuts or add installed apps"
              onClicked: root.toggleManage()
            }
          }

          TextField {
            id: searchField
            width: parent.width
            placeholderText: root.manage ? "Search installed apps…" : "Search your shortcuts…"
            foreground: Color.foreground
            accent: Color.accent
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            horizontalPadding: Style.space(8)
            verticalPadding: Style.space(6)
            onTextChanged: root.query = text
          }

          PanelSeparator { foreground: Color.foreground }

          // ------------------------------------------------------ shortcuts
          Text {
            width: parent.width
            text: "SHORTCUTS  ·  " + root.shortcuts.length
            color: Color.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            font.bold: true
          }

          Flickable {
            width: parent.width
            height: Math.min(280, shortcutList.implicitHeight)
            contentWidth: width
            contentHeight: shortcutList.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
              id: shortcutList
              width: parent.width
              spacing: Style.space(3)

              Repeater {
                model: root.shortcuts

                delegate: Rectangle {
                  required property var modelData

                  width: parent.width
                  height: 44
                  radius: 8
                  color: rowHover.hovered
                    ? Qt.rgba(Color.foreground.r, Color.foreground.g, Color.foreground.b, 0.10)
                    : Qt.rgba(Color.foreground.r, Color.foreground.g, Color.foreground.b, 0.045)
                  border.width: 1
                  border.color: rowHover.hovered ? Color.accent
                    : Qt.rgba(Color.foreground.r, Color.foreground.g, Color.foreground.b, 0.16)

                  readonly property string iconPath: root.iconPath(modelData.icon)

                  Image {
                    id: iconImage
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Style.space(22)
                    height: Style.space(22)
                    source: iconPath
                    sourceSize.width: Math.round(Style.space(22) * (Screen.devicePixelRatio || 1))
                    sourceSize.height: Math.round(Style.space(22) * (Screen.devicePixelRatio || 1))
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: true
                    // Some icon resolutions fall back to the executable itself
                    // (e.g. an AppImage), which QML cannot decode. Hide instead
                    // of spamming "Error decoding" and show the glyph.
                    visible: source !== "" && status !== Image.Error
                  }

                  Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(10)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: iconPath === "" || iconImage.status === Image.Error
                    text: modelData.glyph !== "" ? modelData.glyph : "\uf15c"
                    color: Color.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.body
                  }

                  Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(40)
                    anchors.right: kindLabel.left
                    anchors.rightMargin: Style.space(6)
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.label
                    color: Color.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                    elide: Text.ElideRight
                  }

                  Text {
                    id: kindLabel
                    anchors.right: removeButton.left
                    anchors.rightMargin: Style.space(6)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "shortcut"
                    color: root.secondary
                    opacity: 0.75
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                  }

                  HoverHandler {
                    id: rowHover
                    cursorShape: Qt.PointingHandCursor
                  }

                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.launch(modelData.command)
                  }

                  Button {
                    id: removeButton
                    anchors.right: parent.right
                    anchors.rightMargin: Style.space(4)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u2715"
                    foreground: Color.foreground
                    accent: Color.urgent
                    fontFamily: root.fontFamily
                    fontSize: Style.font.caption
                    tooltipText: "Remove " + modelData.label + " from your shortcuts"
                    onClicked: root.askRemove(modelData.index, modelData.label)
                  }
                }
              }
            }
          }

          Text {
            width: parent.width
            visible: root.shortcuts.length === 0
            text: root.query !== "" ? "No shortcuts match that search" : "No shortcuts yet"
            color: root.secondary
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }

          // ------------------------------------------------------------- add
          Column {
            width: parent.width
            visible: root.manage
            spacing: Style.spacing.panelGap

            PanelSeparator { foreground: Color.foreground }

            Text {
              text: "INSTALLED APPS  ·  " + root.addableApps.length
              color: Color.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
            }

            Flickable {
              width: parent.width
              height: Math.min(280, appList.implicitHeight)
              contentWidth: width
              contentHeight: appList.implicitHeight
              clip: true
              boundsBehavior: Flickable.StopAtBounds
              interactive: contentHeight > height
              ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

              Column {
                id: appList
                width: parent.width
                spacing: Style.space(2)

                Repeater {
                  model: root.addableApps

                  delegate: Row {
                    required property var modelData
                    width: parent.width
                    spacing: Style.spacing.sm

                    Image {
                      id: manageIcon
                      anchors.verticalCenter: parent.verticalCenter
                      source: root.iconPath(modelData.icon)
                      sourceSize.width: Math.round(Style.space(20) * (Screen.devicePixelRatio || 1))
                      sourceSize.height: Math.round(Style.space(20) * (Screen.devicePixelRatio || 1))
                      fillMode: Image.PreserveAspectFit
                      width: Style.space(20)
                      height: Style.space(20)
                      asynchronous: true
                      // Same guard as the shortcut rows: an undecodable icon
                      // (executable fallback) hides instead of logging errors.
                      visible: source !== "" && status !== Image.Error
                    }

                    Text {
                      anchors.verticalCenter: parent.verticalCenter
                      width: parent.width - addButton.width - installedLabel.width - parent.spacing * 3
                      text: modelData.name
                      color: Color.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.bodySmall
                      elide: Text.ElideRight
                    }

                    Text {
                      id: installedLabel
                      anchors.verticalCenter: parent.verticalCenter
                      text: "installed"
                      color: root.secondary
                      opacity: 0.75
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                    }

                    Button {
                      id: addButton
                      anchors.verticalCenter: parent.verticalCenter
                      text: "+"
                      foreground: Color.foreground
                      accent: Color.urgent
                      fontFamily: root.fontFamily
                      fontSize: Style.font.bodySmall
                      tooltipText: "Add " + modelData.name + " to your shortcuts"
                      onClicked: root.addApp(modelData)
                    }
                  }
                }
              }
            }

            Text {
              width: parent.width
              text: "Added apps only change this list — nothing is installed or removed."
              color: root.secondary
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }
          }

          Text {
            width: parent.width
            visible: !root.manage
            text: "Click an app to launch it. Manage to remove shortcuts or add installed apps."
            color: root.secondary
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }
        }
      }
    }

    // Confirmation for ✕. The scrim also dismisses the dialog on outside click.
    Rectangle {
      z: 30
      visible: root.pendingRemove >= 0
      anchors.fill: parent
      color: Qt.rgba(0, 0, 0, 0.5)

      MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRemove()
      }

      Rectangle {
        anchors.centerIn: parent
        width: Math.min(320, parent.width - 32)
        height: 132
        radius: 12
        color: Commons.Color.popups.background
        border.width: 1
        border.color: Commons.Color.accent

        Column {
          anchors.fill: parent
          anchors.margins: 14
          spacing: 10

          Text {
            width: parent.width
            text: "Remove shortcut?"
            color: Color.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            font.bold: true
          }

          Text {
            width: parent.width
            text: "Remove " + root.pendingLabel + " from the launcher? The app stays installed."
            color: root.secondary
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          Row {
            anchors.right: parent.right
            spacing: Style.spacing.rowGap

            Button {
              text: "Cancel"
              foreground: Color.foreground
              accent: Color.accent
              fontFamily: root.fontFamily
              fontSize: Style.font.bodySmall
              onClicked: root.cancelRemove()
            }

            Button {
              text: "Remove"
              foreground: Color.foreground
              accent: Color.urgent
              fontFamily: root.fontFamily
              fontSize: Style.font.bodySmall
              onClicked: root.confirmRemove()
            }
          }
        }
      }
    }
  }
}
