pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "Accents.js" as Accents

// Accent Hold service. Loads hypr/accent-hold.lua into Hyprland, opens the
// popup when the Lua side reports a held letter, and types the outcome back
// into the application.
Item {
  id: root

  readonly property string configPath: Quickshell.env("HOME") + "/.config/omarchy/accent-hold.json"
  readonly property string luaPath: decodeURIComponent(Qt.resolvedUrl("hypr/accent-hold.lua").toString().replace(/^file:\/\//, ""))
  property var config: Accents.parseConfig("")
  property var hold: null
  property bool capsReady: false
  property bool commitOnCapsReady: false

  function applyConfig(text) {
    root.config = Accents.parseConfig(text)
    root.inject()
  }

  // Loading the Lua twice is safe: it tears down its previous instance.
  function inject() {
    injectProc.running = false
    injectProc.command = ["hyprctl", "eval", "__accent_hold_config = " + Accents.luaConfig(root.config)
      + "\ndofile(" + Accents.luaString(root.luaPath) + ")"]
    injectProc.running = true
  }

  function screenFor(name) {
    var screens = Array.from(Quickshell.screens)
    var focused = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    return screens.find(function(s) { return s.name === name })
      || screens.find(function(s) { return s.name === focused })
      || screens[0] || null
  }

  function showVariants(upper) {
    popup.variants = Accents.variantsFor(root.config.accents, root.hold.letter, upper)
    if (popup.highlighted >= popup.variants.length) popup.highlighted = -1
  }

  function closePopup() {
    root.hold = null
    root.capsReady = false
    root.commitOnCapsReady = false
    popup.autoCommit = false
    popup.close()
  }

  function show(hold) {
    if (!hold || popup.shown) return
    root.hold = hold
    root.capsReady = false
    root.commitOnCapsReady = false
    root.showVariants(hold.shift)
    if (popup.variants.length === 0) {
      root.hold = null
      return
    }
    popup.autoCommit = root.config.autoCommitSingle && popup.variants.length === 1
    popup.screen = root.screenFor(hold.monitor)
    popup.anchorPoint = Qt.point(hold.x, hold.y)
    popup.placement = root.config.position
    popup.highlighted = -1
    popup.open()
    // After the popup is up: starting a process must not delay its first frame.
    capsTimer.restart()
  }

  function onRelease(release) {
    if (!release || !popup.shown || !popup.autoCommit || !root.hold) return
    if (root.hold.keycode > 0 && release.keycode !== root.hold.keycode) return
    if (popup.variants.length === 0) return
    if (!root.capsReady) {
      root.commitOnCapsReady = true
      return
    }
    root.typeAfterClose(Accents.commitCommand(popup.variants[0]))
  }

  // Close first so the application has the keyboard back before typing.
  function typeAfterClose(command) {
    root.closePopup()
    typeTimer.command = command
    typeTimer.restart()
  }

  function apply(decision) {
    switch (decision.action) {
    case "commit":
      root.typeAfterClose(Accents.commitCommand(popup.variants[decision.index]))
      break
    case "pass":
      root.typeAfterClose(Accents.passCommand(decision))
      break
    case "highlight":
      popup.highlighted = decision.index
      break
    case "cancel":
      root.closePopup()
      break
    }
  }

  Component.onCompleted: root.inject()

  Component.onDestruction: {
    Quickshell.execDetached(["hyprctl", "eval",
      "local s = rawget(_G, '__accent_hold'); if s then s.stop() end"])
  }

  FileView {
    path: root.configPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.applyConfig(text())
    onLoadFailed: root.applyConfig("")
  }

  Process {
    id: injectProc
    stdout: StdioCollector {
      onStreamFinished: if (text.trim() !== "ok") console.warn("accent-hold: hyprctl eval:", text.trim())
    }
  }

  // Caps Lock flips the case shown for this hold.
  Process {
    id: capsProc
    command: ["hyprctl", "devices", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (popup.shown && root.hold) {
          try {
            var keyboards = JSON.parse(text).keyboards || []
            if (keyboards.some(function(k) { return k.main && k.capsLock }))
              root.showVariants(!root.hold.shift)
          } catch (e) {}
        }
        root.capsReady = true
        if (root.commitOnCapsReady) {
          root.commitOnCapsReady = false
          if (popup.shown && popup.autoCommit && popup.variants.length > 0)
            root.typeAfterClose(Accents.commitCommand(popup.variants[0]))
        }
      }
    }
  }

  Timer {
    id: capsTimer
    interval: 15
    onTriggered: {
      if (popup.shown) capsProc.running = true
      else root.capsReady = true
    }
  }

  Timer {
    id: typeTimer
    property var command: null
    interval: 40
    onTriggered: if (command) Quickshell.execDetached(command)
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      switch (event.name) {
      case "custom":
        var hold = Accents.parseEvent(event.data)
        if (hold) root.show(hold)
        else root.onRelease(Accents.parseReleaseEvent(event.data))
        break
      case "configreloaded":
        root.inject()
        break
      case "fullscreen":
        popup.parked = event.data === "1"
        break
      // Switching window, workspace or monitor closes the popup.
      case "activewindowv2":
      case "workspace":
      case "focusedmon":
        root.closePopup()
        break
      }
    }
  }

  AccentPopup {
    id: popup
    onDecided: function(decision) { root.apply(decision) }
  }
}
