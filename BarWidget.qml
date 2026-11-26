import QtQuick
import Quickshell
import qs.Ui
import qs.Commons

// One bar button that opens a panel of app shortcuts. The list itself is the
// plugin's `apps` setting in shell.json, so adding/removing is just a settings
// write — no apps are installed or uninstalled.
BarWidget {
  id: root
  moduleName: "shaun.app-shortcuts"

  readonly property var apps: {
    var value = setting("apps", [])
    return Array.isArray(value) ? value : []
  }

  property var installedApps: []

  readonly property string tooltipText: "Apps — " + root.apps.length + " shortcuts"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function toggle() { if (panelLoader.item) panelLoader.item.toggle() }

  function injectPanel() {
    if (!panelLoader.item) return
    panelLoader.item.bar = root.bar
    panelLoader.item.anchorItem = button
    panelLoader.item.hostWidget = root
  }
  onBarChanged: injectPanel()

  // Strip desktop-entry field codes (%U, %F, …) so the command can be run
  // through the bar's plain command runner.
  function cleanExec(value) {
    return String(value || "").replace(/%[a-zA-Z]/g, "").replace(/\s+/g, " ").trim()
  }

  function refreshInstalled() {
    var values = DesktopEntries.applications.values || []
    var out = []
    for (var i = 0; i < values.length; i++) {
      var entry = values[i]
      if (!entry || entry.noDisplay) continue
      var command = root.cleanExec(entry.execString)
      if (command === "") continue
      var icon = String(entry.icon || "")
      // A few .desktop files point Icon= at an AppImage or binary, which
      // Image cannot decode. Fall back to a themed executable icon.
      if (icon !== "" && !/^file:/.test(icon) && icon.charAt(0) !== "/") {
        // themed name — leave as-is
      } else if (icon !== "" && /\.(png|jpe?g|svg|webp|gif|bmp|xpm)$/i.test(icon)) {
        // absolute image path — leave as-is
      } else {
        icon = "application-x-executable"
      }
      out.push({
        sourceId: String(entry.id || ""),
        name: String(entry.name || entry.id || ""),
        command: command,
        icon: icon
      })
    }
    out.sort(function (a, b) { return a.name.localeCompare(b.name) })
    root.installedApps = out
  }

  function persist(list) {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    entry.apps = list
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function addApp(candidate) {
    if (!candidate || !candidate.command) return
    var next = root.apps.slice()
    for (var i = 0; i < next.length; i++)
      if (next[i].command === candidate.command) return
    next.push({
      command: candidate.command,
      glyph: String(candidate.glyph || ""),
      icon: String(candidate.icon || ""),
      tooltip: String(candidate.tooltip || candidate.name || "")
    })
    root.persist(next)
  }

  function removeApp(index) {
    var next = root.apps.slice()
    if (index < 0 || index >= next.length) return
    next.splice(index, 1)
    root.persist(next)
  }

  function launch(command) {
    if (command !== "" && root.bar) root.bar.run(command)
    root.close()
  }

  Component.onCompleted: root.refreshInstalled()

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { root.refreshInstalled() }
  }

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\uf00a"
    slotSize: Style.bar.iconSlot
    fontSize: Style.font.caption
    active: panelLoader.item ? panelLoader.item.opened : false
    tooltipText: root.tooltipText
    onPressed: function (mouse) {
      if (mouse === Qt.LeftButton) root.toggle()
    }
  }
}
