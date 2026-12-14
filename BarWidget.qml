import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

// A neon sign hung in the gap between the workspaces and the notch.
//
// The sign is not drawn in the bar: it is its own surface on the desktop's
// bottom layer, under every window like the wallpaper, so it reads as part of
// the street. It hangs in front of the scene from something out of frame:
// two conduits run out of its left end and bend up off the top of the screen,
// a rod hangs its right end, and it is turned a little in perspective (the
// left end recedes toward the wall the conduits come from), seen from below
// (its underside shows), hazier at the far end, and casts a soft shadow on
// the buildings behind. Each numeral is bent tubing, not a font.
//
// The bar widget keeps only an invisible strip over the sign that takes the
// clicks and hovers, since the bar sits above the desktop layer. Its cells
// are mapped through the same perspective as the tubes.
BarWidget {
  id: root
  moduleName: "kyledahl201.izakyle"

  readonly property string helper: Qt.resolvedUrl("bin/billboard").toString().replace("file://", "")
  readonly property string statePath: Quickshell.env("HOME") + "/.local/state/izakyle/state.json"

  readonly property color green: "#39ff88"
  readonly property color red: "#e8101e"

  readonly property int lead: 30         // gap after the workspaces (the conduits live here)
  readonly property int cell: 34         // one numeral
  readonly property int endCap: 13       // steel end plates
  readonly property int signWidth: endCap * 2 + cell * 10
  readonly property int signTop: 4
  readonly property int faceHeight: 26
  readonly property int depth: 4         // underside seen from below
  readonly property int pipeRoom: 40     // room left of the sign for the conduits
  readonly property int spill: 14        // room around the sign for its light and shadow
  readonly property int nigiriGap: 4     // coupling between the sign and the nigiri box
  readonly property int nigiriWidth: 42  // the sushi sign's width
  readonly property real turn: 15         // degrees the sign is turned

  // Strokes of 一..十 in a 20x20 box, as a sign maker would bend them.
  readonly property var strokes: [
    [[[3, 10], [17, 10]]],
    [[[5, 6], [15, 6]], [[3, 15], [17, 15]]],
    [[[5, 4], [15, 4]], [[6, 10], [14, 10]], [[3, 16], [17, 16]]],
    [[[3, 4], [3, 17], [17, 17], [17, 4], [3, 4]], [[8, 4], [8, 9], [6, 13]], [[12, 4], [12, 12], [14, 12]]],
    [[[4, 3], [16, 3]], [[9, 3], [7, 16]], [[5, 9], [14, 9], [13, 16]], [[3, 16], [17, 16]]],
    [[[10, 2], [11, 5]], [[3, 7], [17, 7]], [[8, 10], [5, 16]], [[12, 10], [15, 16]]],
    [[[3, 9], [17, 6]], [[8, 2], [8, 14], [10, 16], [17, 16], [17, 13]]],
    [[[8, 4], [7, 11], [3, 17]], [[12, 4], [13, 11], [17, 17]]],
    [[[3, 7], [13, 7], [13, 15], [15, 16], [17, 16], [17, 13]], [[9, 2], [8, 10], [3, 17]]],
    [[[3, 10], [17, 10]], [[10, 2], [10, 18]]]
  ]

  property var slots: ({})
  readonly property bool anyLit: Object.keys(slots).length > 0

  // Where this widget sits on screen; the bar's surface spans it from x 0.
  readonly property real screenX: {
    var x = 0
    for (var it = root; it; it = it.parent) x += it.x
    return x
  }
  // The sign surface's left edge on screen, and the rig's place inside it.
  readonly property int windowX: Math.max(0, Math.round(screenX + lead - pipeRoom))
  readonly property int rigX: pipeRoom + spill

  // Each numeral's span in this widget, after perspective: [x, width].
  property var hitCells: []
  property var nigiriHit: [0, 0]
  property bool nigiriBarHover: false
  property bool nigiriLowHover: false
  readonly property bool nigiriHover: nigiriBarHover || nigiriLowHover

  // The lit numeral under the pointer, for the hover card; -1 for none.
  property int hoverIndex: -1
  readonly property var hoverEntry: hoverIndex >= 0 ? lampEntry(hoverIndex) : null
  property real now: Date.now() / 1000
  Timer {
    interval: 1000
    repeat: true
    running: root.hoverEntry !== null
    triggeredOnStart: true
    onTriggered: root.now = Date.now() / 1000
  }
  function clock(seconds) {
    seconds = Math.max(0, Math.floor(seconds))
    var h = Math.floor(seconds / 3600), m = Math.floor(seconds % 3600 / 60), sec = seconds % 60
    function two(n) { return n < 10 ? "0" + n : String(n) }
    return h > 0 ? h + ":" + two(m) + ":" + two(sec) : two(m) + ":" + two(sec)
  }

  implicitWidth: vertical ? 0 : lead + signWidth + nigiriGap + nigiriWidth + spill
  implicitHeight: barSize
  visible: !vertical

  function lampEntry(i) { return root.slots[String(i + 1)] || null }
  function lampStatus(i) { var e = lampEntry(i); return e ? String(e.status || "") : "" }
  function toneOf(status) { return status === "working" ? root.green : root.red }
  function glyphPaths(i, size) {
    var k = size / 20
    return root.strokes[i].map(function (line) {
      return line.map(function (p) { return Qt.point(p[0] * k, p[1] * k) })
    })
  }
  function refreshHits() {
    var cells = []
    var offset = root.windowX - root.screenX
    for (var i = 0; i < lamps.count; i++) {
      var lamp = lamps.itemAt(i)
      if (!lamp) return
      var a = lamp.mapToItem(art, 0, lamp.height / 2)
      var b = lamp.mapToItem(art, lamp.width, lamp.height / 2)
      cells.push([a.x + offset, b.x - a.x])
    }
    root.hitCells = cells
    if (nigiri) {
      var na = nigiri.mapToItem(art, 0, nigiri.height / 2)
      var nb = nigiri.mapToItem(art, nigiri.width, nigiri.height / 2)
      root.nigiriHit = [na.x + offset, nb.x - na.x]
    }
  }
  onScreenXChanged: Qt.callLater(refreshHits)

  // The nigiri button: each agent's window goes to the workspace with its
  // number (一 to 1, 二 to 2 ...), without taking focus along. Straight
  // through Hyprland's socket when every lit agent's window is known; the
  // helper looks up any that aren't.
  function arrange() {
    nigiri.strike()
    var moves = [], taken = ({}), unknown = false
    for (var n = 1; n <= 10; n++) {
      var e = root.slots[String(n)]
      if (!e) continue
      var address = String(e.address || "")
      if (!/^0x[0-9a-f]+$/.test(address)) { unknown = true; continue }
      if (taken[address]) continue
      taken[address] = true
      moves.push('hl.dsp.window.move({ workspace = "' + n + '", follow = false, window = "address:' + address + '" })')
    }
    if (unknown) {
      Util.execArgv(["python3", root.helper, "arrange"])
      return
    }
    for (var i = 0; i < moves.length; i++) Hyprland.dispatch(moves[i])
  }

  // A press on numeral i: strike its tube, then jump to its agent's window and
  // put the pointer back where it was pressed. A plain window goes straight
  // through Hyprland's socket from here (no process to start); a tmux agent,
  // or one whose window isn't known yet, goes through the helper.
  function jump(i, px, py) {
    var lamp = lamps.itemAt(i)
    if (lamp) lamp.strike()
    var e = lampEntry(i)
    if (!e) return
    var monitor = root.QsWindow.window && root.QsWindow.window.screen ? root.QsWindow.window.screen : null
    var x = Math.round(px + (monitor ? monitor.x : 0))
    var y = Math.round(py + (monitor ? monitor.y : 0))
    var address = String(e.address || "")
    if (/^0x[0-9a-f]+$/.test(address) && !e.tmux) {
      Hyprland.dispatch('hl.dsp.focus({ window = "address:' + address + '" })')
      Hyprland.dispatch("hl.dsp.cursor.move({ x = " + x + ", y = " + y + " })")
    } else {
      Util.execArgv(["python3", root.helper, "focus", String(i + 1), String(x), String(y)])
    }
  }

  // Lights left from before a reboot or a crash go out as the shell starts.
  Component.onCompleted: Util.execArgv(["python3", root.helper, "sweep"])

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    path: root.statePath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        root.slots = parsed && typeof parsed.slots === "object" && parsed.slots ? parsed.slots : ({})
      } catch (e) {
        // A half-written file: keep the sign as it is until the next write.
      }
    }
    onLoadFailed: root.slots = ({})
  }

  // While anything is lit, drop sessions whose terminal was killed without a
  // goodbye. Nothing runs while the sign is dark.
  Timer {
    interval: 20000
    repeat: true
    running: root.anyLit
    onTriggered: Util.execArgv(["python3", root.helper, "sweep"])
  }

  // ---- Click zone for the nigiri button, in the bar ----
  MouseArea {
    id: nigiriHitArea
    x: root.nigiriHit[0]
    width: root.nigiriHit[1]
    height: root.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onContainsMouseChanged: root.nigiriBarHover = containsMouse
    function triggerPress(button) {
      if (button !== undefined && button !== Qt.LeftButton) return
      root.arrange()
    }
    onDoubleClicked: function(mouse) { mouse.accepted = true; triggerPress(Qt.LeftButton) }
    // The bar is handed to the widget after this is made, so register when
    // it arrives (and again if it's ever swapped).
    property var registeredWith: null
    function register() {
      if (registeredWith === root.bar) return
      if (registeredWith && registeredWith.unregisterClickTarget) registeredWith.unregisterClickTarget(nigiriHitArea)
      registeredWith = root.bar
      if (root.bar && root.bar.registerClickTarget) root.bar.registerClickTarget(nigiriHitArea)
    }
    Component.onCompleted: register()
    Connections { target: root; function onBarChanged() { nigiriHitArea.register() } }
    Component.onDestruction: if (registeredWith && registeredWith.unregisterClickTarget) registeredWith.unregisterClickTarget(nigiriHitArea)
  }

  // ---- Click and hover strip, in the bar, over the sign ----
  Repeater {
    model: root.hitCells.length
    MouseArea {
      id: hit
      required property int index
      readonly property string status: root.lampStatus(index)
      readonly property var entry: root.lampEntry(index)
      x: root.hitCells[index][0]
      width: root.hitCells[index][1]
      height: root.height
      hoverEnabled: true
      cursorShape: status !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor

      // The bar lays its own press catcher over every widget (for dragging
      // them around) and passes a click on to the registered target under
      // it by calling triggerPress, so each numeral registers itself.
      function triggerPress(button) {
        if (button !== undefined && button !== Qt.LeftButton) return
        root.jump(index, root.screenX + hit.x + hit.mouseX, hit.mouseY)
      }
      // The bar's click layer hands a double-click down to whatever is under
      // it, and an unclaimed one cycles the bar's background. A quick second
      // press on a numeral is another press, and stops here.
      onDoubleClicked: function(mouse) {
        mouse.accepted = true
        triggerPress(Qt.LeftButton)
      }
      Component.onCompleted: if (root.bar && root.bar.registerClickTarget) root.bar.registerClickTarget(hit)
      Component.onDestruction: if (root.bar && root.bar.unregisterClickTarget) root.bar.unregisterClickTarget(hit)

      onContainsMouseChanged: {
        if (containsMouse) root.hoverIndex = index
        else if (root.hoverIndex === index) root.hoverIndex = -1
      }
    }
  }

  // ---- Hover card: a readout panel bolted under the sign ----
  readonly property var cardWords: ({
    "working": { jp: "稼働中", en: "ONLINE" },
    "gate": { jp: "承認待ち", en: "AT THE GATE" },
    "done": { jp: "入力待ち", en: "YOUR MOVE" }
  })
  readonly property string monoFont: "JetBrainsMono Nerd Font"

  PanelWindow {
    id: cardWindow
    readonly property var entry: root.hoverEntry
    readonly property string status: entry ? String(entry.status || "") : ""
    readonly property color tone: root.toneOf(status)
    readonly property var words: root.cardWords[status] || root.cardWords.done
    readonly property real cellCenter: root.hoverIndex >= 0 && root.hitCells[root.hoverIndex]
      ? root.screenX + root.hitCells[root.hoverIndex][0] + root.hitCells[root.hoverIndex][1] / 2 : 0
    property bool shown: entry !== null

    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    visible: shown || cardBody.opacity > 0
    color: "transparent"
    anchors { top: true; left: true }
    margins { left: Math.max(4, Math.round(cellCenter - width / 2)); top: 30 }
    implicitWidth: 214
    implicitHeight: cardBody.implicitHeight + 22
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "izakyle-card"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    // Keep the last thing shown while the card fades out.
    property var held: ({ entry: null, index: 0 })
    onEntryChanged: if (entry) held = { entry: entry, index: root.hoverIndex }
    readonly property var e: held.entry || ({})
    readonly property string st: String(e.status || "")
    readonly property color hue: root.toneOf(st)
    readonly property var w: root.cardWords[st] || root.cardWords.done
    readonly property string project: e.cwd ? String(e.cwd).split("/").pop() : "—"

    Item {
      id: cardBody
      x: 8; y: 8
      width: parent.width - 16
      implicitHeight: col.implicitHeight + 18
      height: implicitHeight
      opacity: cardWindow.shown ? 1 : 0
      scale: cardWindow.shown ? 1 : 0.96
      transformOrigin: Item.Top
      Behavior on opacity { NumberAnimation { duration: Style.duration(cardWindow.shown ? 180 : 120); easing.type: Easing.OutCubic } }
      Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: true; shadowColor: "#02040c"; shadowOpacity: 0.8
        shadowBlur: 0.6; shadowVerticalOffset: 4; shadowHorizontalOffset: 3; blurMax: 20
      }

      // Pointer up to the numeral it reads out.
      Shape {
        x: Math.round(cardWindow.cellCenter - cardWindow.margins.left - cardBody.x - 6)
        y: -6; width: 12; height: 7
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeColor: "#060a16"; strokeWidth: 1
          fillColor: "#26355f"
          startX: 0; startY: 7
          PathLine { x: 6; y: 0 }
          PathLine { x: 12; y: 7 }
        }
      }

      // Steel, ink, rim light: the sign's own build.
      Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 3; color: "#060a16" }
      Rectangle {
        anchors.fill: parent; radius: 2
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#22305a" }
          GradientStop { position: 0.08; color: "#141e3d" }
          GradientStop { position: 1.0; color: "#0a1024" }
        }
      }
      Column {
        anchors.fill: parent; anchors.margins: 2
        clip: true; spacing: 2
        Repeater { model: 60; Rectangle { width: parent.width; height: 1; color: "#000000"; opacity: 0.14 } }
      }
      Rectangle { x: 1; y: 0; width: parent.width - 2; height: 1; color: "#9a8fd0"; opacity: 0.75 }
      Rectangle { x: 0; y: 1; width: 1; height: parent.height - 2; color: "#45c8f0"; opacity: 0.6 }
      Repeater {
        model: [[4, 4], [1, 4], [4, 1], [1, 1]]
        Rectangle {
          required property var modelData
          x: modelData[0] === 4 ? 4 : cardBody.width - 7
          y: modelData[1] === 4 ? 4 : cardBody.height - 7
          width: 3; height: 3; radius: 1.5
          color: "#3a4a7a"; border.width: 0.5; border.color: "#070b18"
        }
      }

      Column {
        id: col
        x: 11; y: 9
        width: parent.width - 22
        spacing: 4

        // Numeral and status, in neon.
        Item {
          width: parent.width
          height: 24
          Item {
            id: bigGlyph
            width: 22; height: 22
            anchors.verticalCenter: parent.verticalCenter
            layer.enabled: true
            layer.effect: MultiEffect {
              shadowEnabled: true; shadowColor: cardWindow.hue; shadowBlur: 1.0
              shadowOpacity: cardWindow.st === "working" ? 0.85 : 1
              shadowHorizontalOffset: 0; shadowVerticalOffset: 0; blurMax: 20
            }
            Shape {
              x: 3; y: 3; width: 16; height: 16
              preferredRendererType: Shape.CurveRenderer
              ShapePath {
                strokeColor: cardWindow.hue; strokeWidth: 2.4
                fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathMultiline { paths: root.glyphPaths(cardWindow.held.index, 16) }
              }
              ShapePath {
                strokeColor: Qt.tint(cardWindow.hue, Qt.rgba(1, 1, 1, cardWindow.st === "working" ? 0.45 : 0.12))
                strokeWidth: 1.1
                fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathMultiline { paths: root.glyphPaths(cardWindow.held.index, 16) }
              }
            }
          }
          Column {
            anchors.left: bigGlyph.right; anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Text {
              textFormat: Text.PlainText
              text: cardWindow.w.en
              color: Qt.tint(cardWindow.hue, Qt.rgba(1, 1, 1, 0.15))
              font.family: root.monoFont; font.pixelSize: 11; font.weight: Font.Bold
              font.letterSpacing: 1.8
            }
            Text {
              textFormat: Text.PlainText
              text: cardWindow.w.jp
              color: "#8d9cc4"
              font.family: "Noto Sans CJK JP"; font.pixelSize: 9
              font.letterSpacing: 2.5
            }
          }
        }

        // A neon tube rule in the status color.
        Rectangle {
          width: parent.width; height: 2; radius: 1
          color: cardWindow.hue
          opacity: 0.9
          layer.enabled: true
          layer.effect: MultiEffect { shadowEnabled: true; shadowColor: cardWindow.hue; shadowBlur: 0.8; shadowHorizontalOffset: 0; shadowVerticalOffset: 0; blurMax: 12 }
        }

        // Readout lines.
        Repeater {
          model: [
            ["\u{F018D}", String(cardWindow.e.detail || "").toUpperCase()],
            ["\u{F024B}", cardWindow.project],
            ["\u{F0150}", cardWindow.e.since ? root.clock(root.now - Number(cardWindow.e.since)) : "--:--"]
          ]
          Row {
            required property var modelData
            spacing: 7
            visible: modelData[1] !== ""
            Text {
              width: 11
              textFormat: Text.PlainText
              text: modelData[0]
              color: cardWindow.hue
              font.family: root.monoFont; font.pixelSize: 10
            }
            Text {
              width: col.width - 18
              elide: Text.ElideRight
              textFormat: Text.PlainText
              text: modelData[1]
              color: "#d6def5"
              font.family: root.monoFont; font.pixelSize: 10
              font.letterSpacing: 0.3
            }
          }
        }

      }
    }
  }

  // One layer of a conduit's paint, along its path.
  component Run: ShapePath {
    property Item pipe
    property real dx: 0
    property real dy: 0
    fillColor: "transparent"
    capStyle: ShapePath.FlatCap
    joinStyle: ShapePath.RoundJoin
    startX: 2 + dx; startY: pipe.y0 + dy
    PathLine { x: pipe.turnX + pipe.r + dx; y: pipe.y0 + dy }
    PathArc {
      x: pipe.turnX + dx; y: pipe.y0 - pipe.r + dy
      radiusX: pipe.r; radiusY: pipe.r
      direction: PathArc.Clockwise
    }
    PathLine { x: pipe.turnX + dx; y: pipe.rise + dy }
  }


  // The same perspective for everything that belongs to the sign: turned
  // about its right end, so the left end goes back toward the wall.
  component Perspective: Rotation {
    origin.x: root.signWidth
    origin.y: root.faceHeight / 2
    axis { x: 0; y: 1; z: 0 }
    angle: -root.turn
  }


  // A conduit: ink outline, painted body, shade and highlight, run from the
  // sign's left plate left to `turnX`, bent up through radius `r`, and on up
  // past the top of the screen.
  component Conduit: Shape {
    id: pipe
    property real y0: 0
    property real turnX: -12
    property real r: 5
    property real rise: -60
    property real bore: 4
    preferredRendererType: Shape.CurveRenderer

    Run { pipe: pipe; strokeColor: "#05080f"; strokeWidth: pipe.bore + 1.6 }
    Run { pipe: pipe; strokeColor: "#24315a"; strokeWidth: pipe.bore }
    Run { pipe: pipe; strokeColor: "#111a35"; strokeWidth: pipe.bore * 0.45; dx: 0.9; dy: 0.9 }
    Run { pipe: pipe; strokeColor: "#9fb2e8"; strokeWidth: 0.8; dx: -0.9; dy: -0.9 }
  }

  // ---- The sign, on the desktop layer ----
  PanelWindow {
    id: signWindow
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    visible: !root.vertical
    color: "transparent"
    anchors { top: true; left: true }
    margins { left: root.windowX; top: 0 }
    implicitWidth: root.pipeRoom + root.signWidth + root.nigiriGap + root.nigiriWidth + root.spill * 2
    // Tall enough for the sushi sign's lower half, which hangs on down
    // behind the windows (they start at 40).
    implicitHeight: Math.max(40, root.signTop + nigiri.height + 10)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "izakyle"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // The bar takes the pointer down to its bottom edge; below that, in the
    // strip before the windows (and on an empty workspace, further down),
    // the sign takes it itself.
    mask: Region { item: lowerStrip }

    Item {
      id: art
      anchors.fill: parent
      Component.onCompleted: Qt.callLater(root.refreshHits)

      // Hover and click for the parts of the sign below the bar.
      Item {
        id: lowerStrip
        readonly property real offset: root.screenX - root.windowX
        x: root.hitCells.length ? root.hitCells[0][0] + offset : 0
        y: root.barSize
        width: root.nigiriHit[0] + root.nigiriHit[1] + offset - x
        height: Math.max(0, signWindow.height - root.barSize)
        z: 100

        Repeater {
          model: root.hitCells.length
          MouseArea {
            id: lowHit
            required property int index
            readonly property string status: root.lampStatus(index)
            x: root.hitCells[index][0] + lowerStrip.offset - lowerStrip.x
            width: root.hitCells[index][1]
            height: lowerStrip.height
            hoverEnabled: true
            cursorShape: status !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onContainsMouseChanged: {
              if (containsMouse) root.hoverIndex = index
              else if (root.hoverIndex === index) root.hoverIndex = -1
            }
            onPressed: function(mouse) {
              var p = lowHit.mapToItem(art, mouse.x, mouse.y)
              root.jump(index, root.windowX + p.x, p.y)
            }
          }
        }

        MouseArea {
          x: root.nigiriHit[0] + lowerStrip.offset - lowerStrip.x
          width: root.nigiriHit[1]
          height: lowerStrip.height
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onContainsMouseChanged: root.nigiriLowHover = containsMouse
          onPressed: root.arrange()
        }
      }

      // Light the lit tubes throw on the buildings behind the sign.
      Item {
        x: root.rigX; y: root.signTop
        width: root.signWidth; height: root.faceHeight
        transform: Perspective {}
        layer.enabled: root.anyLit
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 32 }
        Repeater {
          model: 10
          Rectangle {
            required property int index
            readonly property string status: root.lampStatus(index)
            x: root.endCap + index * root.cell - 6
            y: -root.signTop
            width: root.cell + 12
            height: art.height
            radius: width / 2
            color: root.toneOf(status)
            opacity: status === "" ? 0 : status === "working" ? 0.425 : 0.5
            Behavior on opacity { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
          }
        }
      }

      // Everything solid, casting one shadow on the scene behind.
      Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
          shadowEnabled: true
          shadowColor: "#02040c"
          shadowOpacity: 0.75
          shadowBlur: 0.55
          shadowHorizontalOffset: 6
          shadowVerticalOffset: 4
          blurMax: 16
        }

        Item {
          id: rig
          x: root.rigX
          y: root.signTop
          width: root.signWidth
          height: root.faceHeight
          transform: Perspective {}

          // Conduits out of the left end, up into the dark above the frame.
          Conduit { y0: 8; turnX: -13; r: 5; bore: 4 }
          Conduit { y0: 18; turnX: -25; r: 7; bore: 4.4 }
          // Their glands where they enter the end plate.
          Repeater {
            model: [8, 18]
            Rectangle {
              required property var modelData
              x: -3; y: modelData - 4
              width: 4; height: 8; radius: 1
              color: "#2c3a66"
              border.width: 0.8; border.color: "#05080f"
            }
          }
          // A coupling on the outer conduit's rise.
          Rectangle {
            x: -25 - 4; y: -root.signTop + 2
            width: 8; height: 3; radius: 1
            color: "#33437a"
            border.width: 0.8; border.color: "#05080f"
          }

          // Hanger rod for the right end, from somewhere above the frame.
          Item {
            x: root.signWidth - 34
            y: -60
            width: 3
            height: 60
            Rectangle { anchors.fill: parent; color: "#0a0f1e" }
            Rectangle { width: 1; height: parent.height; color: "#7b93d0"; opacity: 0.7 }
          }
          Rectangle {
            x: root.signWidth - 37; y: -3
            width: 9; height: 4; radius: 1
            color: "#2c3a66"
            border.width: 0.8; border.color: "#05080f"
          }

          // Underside, seen from below: lit by the street's bounce light.
          Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
              strokeColor: "#05080f"
              strokeWidth: 1
              fillGradient: LinearGradient {
                x1: 0; y1: root.faceHeight; x2: 0; y2: root.faceHeight + root.depth
                GradientStop { position: 0; color: "#0a1026" }
                GradientStop { position: 1; color: "#1f4a6e" }
              }
              startX: 0; startY: root.faceHeight
              PathLine { x: root.signWidth; y: root.faceHeight }
              PathLine { x: root.signWidth - 2; y: root.faceHeight + root.depth }
              PathLine { x: 3; y: root.faceHeight + root.depth }
              PathLine { x: 0; y: root.faceHeight }
            }
          }

          // The box: painted steel in the wallpaper's own inks.
          Item {
            id: box
            width: root.signWidth
            height: root.faceHeight

            // Ink outline, like the line art around everything in the scene.
            Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 2; color: "#060a16" }

            Rectangle {
              anchors.fill: parent
              radius: 1
              gradient: Gradient {
                GradientStop { position: 0.0; color: "#26355f" }
                GradientStop { position: 0.12; color: "#1a2648" }
                GradientStop { position: 0.85; color: "#121b36" }
                GradientStop { position: 1.0; color: "#0b1124" }
              }
            }

            // Recessed face the tubes are mounted on.
            Rectangle {
              x: root.endCap - 2
              y: 3
              width: parent.width - (root.endCap - 2) * 2
              height: parent.height - 6
              color: "#0c1329"
              border.width: 1
              border.color: "#070b18"
              Repeater {
                model: [0.07, 0.21, 0.38, 0.52, 0.69, 0.83, 0.94]
                Rectangle {
                  required property var modelData
                  required property int index
                  x: Math.round(parent.width * modelData)
                  y: 1
                  width: 1
                  height: parent.height * (0.35 + (index % 3) * 0.2)
                  gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0.55, 0.62, 0.85, 0.10) }
                    GradientStop { position: 1.0; color: Qt.rgba(0.55, 0.62, 0.85, 0.0) }
                  }
                }
              }
            }

            // Rim light: lavender from the street signs above, cyan off the left.
            Rectangle { x: 1; y: 0; width: parent.width - 2; height: 1; color: "#9a8fd0"; opacity: 0.75 }
            Rectangle { x: 0; y: 1; width: 1; height: parent.height - 2; color: "#45c8f0"; opacity: 0.6 }
            Rectangle { x: parent.width - 1; y: 1; width: 1; height: parent.height - 2; color: "#2a3a6a"; opacity: 0.8 }

            // End plates and their bolts.
            Repeater {
              model: 2
              Item {
                id: plate
                required property int index
                x: index === 0 ? 0 : box.width - root.endCap
                width: root.endCap
                height: box.height
                Rectangle {
                  x: plate.index === 0 ? root.endCap - 3 : 1
                  y: 3
                  width: 2
                  height: parent.height - 6
                  color: "#070b18"
                  opacity: 0.8
                }
                Repeater {
                  model: [6, 18]
                  Rectangle {
                    required property var modelData
                    x: plate.index === 0 ? 4 : root.endCap - 7
                    y: modelData
                    width: 3; height: 3; radius: 1.5
                    color: "#3a4a7a"
                    border.width: 0.5
                    border.color: "#070b18"
                  }
                }
              }
            }

            // The tubes.
            Repeater {
              id: lamps
              model: 10
              Item {
                id: lamp
                required property int index
                readonly property string status: root.lampStatus(index)
                readonly property bool lit: status !== ""
                readonly property color tone: root.toneOf(status)
                readonly property int glyphSize: 17
                readonly property var paths: root.glyphPaths(index, glyphSize)
                readonly property real gx: Math.round((width - glyphSize) / 2)
                readonly property real gy: Math.round((height - glyphSize) / 2)
                property real flicker: 1
                property real flare: 0
                function strike() { strikeAnim.restart() }
                SequentialAnimation {
                  id: strikeAnim
                  NumberAnimation { target: lamp; property: "flare"; to: 1; duration: Style.duration(35); easing.type: Easing.OutCubic }
                  NumberAnimation { target: lamp; property: "flare"; to: 0; duration: Style.duration(240); easing.type: Easing.OutCubic }
                }

                x: root.endCap + index * root.cell
                width: root.cell
                height: box.height

                // The face behind a lit tube catches its light.
                Item {
                  anchors.centerIn: parent
                  width: parent.width + 16
                  height: parent.height + 12
                  opacity: lamp.lit ? Math.min(1, lamp.flicker + lamp.flare) : 0
                  scale: 1 + lamp.flare * 0.35
                  visible: lamp.lit
                  layer.enabled: lamp.lit
                  layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 28 }
                  Rectangle {
                    anchors.centerIn: parent
                    width: 22
                    height: 15
                    radius: 7
                    color: lamp.tone
                    opacity: lamp.status === "working" ? 0.61 : 0.8
                  }
                }
                // ...and so does the steel lip above it.
                Rectangle {
                  x: 4; y: 0
                  width: parent.width - 8; height: 1
                  color: Qt.tint(lamp.tone, Qt.rgba(1, 1, 1, 0.3))
                  opacity: lamp.lit ? 0.8 * lamp.flicker : 0
                }

                // The tube's shadow on the face behind it.
                Shape {
                  x: lamp.gx + 1.2; y: lamp.gy + 1.4
                  width: lamp.glyphSize; height: lamp.glyphSize
                  preferredRendererType: Shape.CurveRenderer
                  opacity: lamp.flicker
                  ShapePath {
                    strokeColor: Qt.rgba(0, 0, 0, 0.55)
                    strokeWidth: 1.8
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathMultiline { paths: lamp.paths }
                  }
                }

                // Glass and gas: tinted tube with a glow when lit.
                Item {
                  anchors.fill: parent
                  opacity: Math.min(1, (lamp.lit ? 1 : 0.42 + lamp.flare * 0.4) * Math.max(lamp.flicker, lamp.flare))
                  scale: 1 - lamp.flare * 0.08
                  layer.enabled: lamp.lit
                  layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: lamp.tone
                    shadowBlur: 1.0
                    shadowOpacity: lamp.status === "working" ? 0.85 : 1
                    shadowScale: 1.06
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                    blurMax: 20
                  }

                  Shape {
                    x: lamp.gx; y: lamp.gy
                    width: lamp.glyphSize; height: lamp.glyphSize
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                      strokeColor: lamp.lit ? lamp.tone : Qt.rgba(0.70, 0.75, 0.90, 0.55)
                      strokeWidth: 2.1
                      fillColor: "transparent"
                      capStyle: ShapePath.RoundCap
                      joinStyle: ShapePath.RoundJoin
                      PathMultiline { paths: lamp.paths }
                    }
                    ShapePath {
                      strokeColor: lamp.lit ? Qt.tint(lamp.tone, Qt.rgba(1, 1, 1, (lamp.status === "working" ? 0.45 : 0.12) + lamp.flare * 0.5)) : Qt.rgba(1, 1, 1, 0.22 + lamp.flare * 0.4)
                      strokeWidth: lamp.lit ? 1.0 : 0.5
                      fillColor: "transparent"
                      capStyle: ShapePath.RoundCap
                      joinStyle: ShapePath.RoundJoin
                      PathMultiline { paths: lamp.paths }
                    }
                  }
                }

                SequentialAnimation {
                  id: ignite
                  NumberAnimation { target: lamp; property: "flicker"; to: 0.3; duration: Style.duration(40) }
                  NumberAnimation { target: lamp; property: "flicker"; to: 1; duration: Style.duration(40) }
                  NumberAnimation { target: lamp; property: "flicker"; to: 0.5; duration: Style.duration(50) }
                  NumberAnimation { target: lamp; property: "flicker"; to: 1; duration: Style.duration(90); easing.type: Easing.OutCubic }
                }
                onLitChanged: if (lit) ignite.restart()

                SequentialAnimation {
                  running: lamp.status === "gate" && Style.duration(1000) > 0
                  loops: Animation.Infinite
                  onStopped: lamp.flicker = 1
                  NumberAnimation { target: lamp; property: "flicker"; to: 0.65; duration: 700; easing.type: Easing.InOutSine }
                  NumberAnimation { target: lamp; property: "flicker"; to: 1; duration: 700; easing.type: Easing.InOutSine }
                }
              }
            }

            // The nigiri button: its own little box coupled to the sign's
            // end, two pieces in neon, salmon and tuna on rice.
            Item {
              id: nigiri
              x: root.signWidth + root.nigiriGap
              y: 0
              width: root.nigiriWidth
              // As tall as the lettering, with room for the frame under the last one.
              height: Math.ceil(letters.y + letters.implicitHeight + 9)
              property real flare: 0
              readonly property real glow: Math.min(1, 0.72 + (root.nigiriHover ? 0.28 : 0) + flare)
              function strike() { nigiriStrike.restart() }
              SequentialAnimation {
                id: nigiriStrike
                NumberAnimation { target: nigiri; property: "flare"; to: 1; duration: Style.duration(35); easing.type: Easing.OutCubic }
                NumberAnimation { target: nigiri; property: "flare"; to: 0; duration: Style.duration(260); easing.type: Easing.OutCubic }
              }

              // Coupling back to the sign.
              Rectangle {
                x: -root.nigiriGap - 1; y: root.faceHeight / 2 - 3
                width: root.nigiriGap + 2; height: 6
                color: "#24315a"; border.width: 0.8; border.color: "#05080f"
              }
              Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 2; color: "#060a16" }
              Rectangle {
                anchors.fill: parent; radius: 1
                gradient: Gradient {
                  GradientStop { position: 0.0; color: "#26355f" }
                  GradientStop { position: 0.12; color: "#1a2648" }
                  GradientStop { position: 0.85; color: "#121b36" }
                  GradientStop { position: 1.0; color: "#0b1124" }
                }
              }
              Rectangle {
                x: 3; y: 3; width: parent.width - 6; height: parent.height - 6
                color: "#0c1329"; border.width: 1; border.color: "#070b18"
              }
              Rectangle { x: 1; y: 0; width: parent.width - 2; height: 1; color: "#9a8fd0"; opacity: 0.75 }
              Rectangle { x: parent.width - 1; y: 1; width: 1; height: parent.height - 2; color: "#2a3a6a"; opacity: 0.8 }

              // Warm light the sign throws on its own face.
              Item {
                x: -8; y: -6
                width: parent.width + 16; height: 46
                opacity: nigiri.glow * 0.85
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 24 }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 12; width: 20; height: 14; radius: 7; color: "#2fe0b0"; opacity: 0.3 }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 26; width: 14; height: 18; radius: 7; color: "#ff4f9a"; opacity: 0.4 }
              }

              // A shop sign: a pink tube frame, a maki roll with chopsticks,
              // and 寿司 running down it.
              Item {
                id: shopSign
                anchors.fill: parent
                opacity: nigiri.glow
                scale: 1 - nigiri.flare * 0.06
                transformOrigin: Item.Top

                // Now and then a tube stutters, like an old sign on the street.
                property real frameFlicker: 1
                property real textFlicker: 1
                Timer {
                  interval: 7000 + Math.random() * 9000
                  running: Style.duration(1000) > 0
                  repeat: true
                  onTriggered: {
                    interval = 7000 + Math.random() * 9000
                    if (Math.random() < 0.5) frameStutter.restart(); else textStutter.restart()
                  }
                }
                SequentialAnimation {
                  id: frameStutter
                  NumberAnimation { target: shopSign; property: "frameFlicker"; to: 0.25; duration: 45 }
                  NumberAnimation { target: shopSign; property: "frameFlicker"; to: 1; duration: 60 }
                  NumberAnimation { target: shopSign; property: "frameFlicker"; to: 0.4; duration: 35 }
                  NumberAnimation { target: shopSign; property: "frameFlicker"; to: 1; duration: 120 }
                }
                SequentialAnimation {
                  id: textStutter
                  NumberAnimation { target: shopSign; property: "textFlicker"; to: 0.3; duration: 50 }
                  NumberAnimation { target: shopSign; property: "textFlicker"; to: 1; duration: 140 }
                }

                // Pink frame tube, running down out of sight with the sign.
                Item {
                  anchors.fill: parent
                  opacity: shopSign.frameFlicker
                  layer.enabled: true
                  layer.effect: MultiEffect {
                    shadowEnabled: true; shadowColor: "#ff3d8f"; shadowBlur: 1.0
                    shadowOpacity: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 0; blurMax: 14
                  }
                  Rectangle {
                    x: 3.5; y: 3.5; width: parent.width - 7; height: parent.height - 7
                    radius: 3.5
                    color: "transparent"
                    border.width: 1.2
                    border.color: Qt.tint("#ff4f9a", Qt.rgba(1, 1, 1, 0.2 + nigiri.flare * 0.5))
                  }
                }

                // Backlit panel behind the roll, like the lightbox signs in
                // the street.
                Rectangle {
                  x: 5; y: 5
                  width: parent.width - 10; height: 17
                  radius: 2
                  gradient: Gradient {
                    GradientStop { position: 0.0; color: "#3a2348" }
                    GradientStop { position: 1.0; color: "#1a1430" }
                  }
                  opacity: 0.9
                }

                // A maki roll lying on its side, three-quarter view: the cut
                // end toward us (nori, rice, salmon and cucumber), the wrapped
                // body running back to its rounded far end. Painted like the
                // wallpaper: ink lines, cel shading, a cyan rim from the street.
                Item {
                  id: roll
                  x: Math.round((parent.width - 32) / 2); y: 6
                  width: 32; height: 16
                  // Pitched down to the left.
                  rotation: -11
                  layer.enabled: true
                  layer.effect: MultiEffect {
                    shadowEnabled: true; shadowColor: "#ff7a50"; shadowBlur: 0.7
                    shadowOpacity: 0.35 + nigiri.flare * 0.5
                    shadowHorizontalOffset: 0; shadowVerticalOffset: 0; blurMax: 12
                    brightness: nigiri.flare * 0.25
                  }

                  Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    // Body, wrapped in nori.
                    ShapePath {
                      strokeColor: "#03070a"; strokeWidth: 0.9
                      fillGradient: LinearGradient {
                        x1: 0; y1: 2.5; x2: 0; y2: 14
                        GradientStop { position: 0.0; color: "#3f7a60" }
                        GradientStop { position: 0.25; color: "#1d3d31" }
                        GradientStop { position: 1.0; color: "#08140f" }
                      }
                      startX: 8; startY: 2.5
                      PathLine { x: 26.5; y: 2.5 }
                      PathArc { x: 26.5; y: 13.7; radiusX: 3; radiusY: 5.6; direction: PathArc.Clockwise }
                      PathLine { x: 8; y: 13.7 }
                      PathLine { x: 8; y: 2.5 }
                    }
                    // Rim light along the top, from the street's cyan.
                    ShapePath {
                      strokeColor: Qt.rgba(0.45, 0.95, 0.9, 0.75); strokeWidth: 0.8
                      fillColor: "transparent"; capStyle: ShapePath.RoundCap
                      startX: 10; startY: 3.6
                      PathLine { x: 26; y: 3.6 }
                      PathArc { x: 28.6; y: 6; radiusX: 2.6; radiusY: 4; direction: PathArc.Clockwise }
                    }
                    // Nori seam.
                    ShapePath {
                      strokeColor: Qt.rgba(0, 0, 0, 0.55); strokeWidth: 0.6
                      fillColor: "transparent"
                      startX: 17; startY: 2.8
                      PathLine { x: 16; y: 13.4 }
                    }

                    // Cut end: nori ring...
                    ShapePath {
                      strokeColor: "#03070a"; strokeWidth: 0.9
                      fillColor: "#173528"
                      startX: 3.6; startY: 8.1
                      PathArc { x: 12.4; y: 8.1; radiusX: 4.4; radiusY: 5.6; useLargeArc: true }
                      PathArc { x: 3.6; y: 8.1; radiusX: 4.4; radiusY: 5.6; useLargeArc: true }
                    }
                    // ...rice...
                    ShapePath {
                      strokeColor: Qt.rgba(0.55, 0.5, 0.45, 0.8); strokeWidth: 0.4
                      fillGradient: LinearGradient {
                        x1: 4.6; y1: 3.5; x2: 11.4; y2: 12.7
                        GradientStop { position: 0.0; color: "#ffffff" }
                        GradientStop { position: 1.0; color: "#d9ccb4" }
                      }
                      startX: 4.6; startY: 8.1
                      PathArc { x: 11.4; y: 8.1; radiusX: 3.4; radiusY: 4.5; useLargeArc: true }
                      PathArc { x: 4.6; y: 8.1; radiusX: 3.4; radiusY: 4.5; useLargeArc: true }
                    }
                    // ...salmon...
                    ShapePath {
                      strokeColor: "#a8401c"; strokeWidth: 0.4
                      fillColor: "#ff8a4a"
                      startX: 6.4; startY: 8.6
                      PathArc { x: 9.6; y: 8.6; radiusX: 1.6; radiusY: 2.1; useLargeArc: true }
                      PathArc { x: 6.4; y: 8.6; radiusX: 1.6; radiusY: 2.1; useLargeArc: true }
                    }
                    // ...and cucumber.
                    ShapePath {
                      strokeColor: "#1d6b35"; strokeWidth: 0.3
                      fillColor: "#5fe08a"
                      startX: 7.2; startY: 5.9
                      PathArc { x: 9; y: 5.9; radiusX: 0.9; radiusY: 0.9; useLargeArc: true }
                      PathArc { x: 7.2; y: 5.9; radiusX: 0.9; radiusY: 0.9; useLargeArc: true }
                    }
                    // Cyan rim on the cut edge.
                    ShapePath {
                      strokeColor: Qt.rgba(0.45, 0.95, 0.9, 0.7); strokeWidth: 0.6
                      fillColor: "transparent"; capStyle: ShapePath.RoundCap
                      startX: 4.2; startY: 6
                      PathArc { x: 7.4; y: 2.7; radiusX: 4; radiusY: 5; direction: PathArc.Clockwise }
                    }

                    // Chopsticks, lacquered red, resting across the roll.
                    ShapePath {
                      strokeColor: "#03070a"; strokeWidth: 0.7
                      fillColor: "#c8323a"
                      startX: 31.5; startY: 0.6
                      PathLine { x: 13; y: 7.2 }
                      PathLine { x: 13.4; y: 8.2 }
                      PathLine { x: 31.9; y: 1.8 }
                      PathLine { x: 31.5; y: 0.6 }
                    }
                    ShapePath {
                      strokeColor: "#03070a"; strokeWidth: 0.7
                      fillColor: "#a82830"
                      startX: 31.8; startY: 3.4
                      PathLine { x: 15.2; y: 9.6 }
                      PathLine { x: 15.6; y: 10.6 }
                      PathLine { x: 32; y: 4.6 }
                      PathLine { x: 31.8; y: 3.4 }
                    }
                    // Their lacquer shine.
                    ShapePath {
                      strokeColor: Qt.rgba(1, 0.75, 0.7, 0.85); strokeWidth: 0.4
                      fillColor: "transparent"; capStyle: ShapePath.RoundCap
                      PathMultiline { paths: [[Qt.point(30.5, 1.1), Qt.point(18, 5.6)], [Qt.point(30.8, 3.9), Qt.point(20, 7.9)]] }
                    }
                  }
                }

                // 寿司屋 (sushi shop), running down the sign and on under the
                // windows. The sign is as tall as the lettering needs.
                Column {
                  id: letters
                  anchors.horizontalCenter: parent.horizontalCenter
                  y: 23
                  spacing: -1
                  opacity: shopSign.textFlicker
                  layer.enabled: true
                  layer.effect: MultiEffect {
                    shadowEnabled: true; shadowColor: "#ffb070"; shadowBlur: 0.9
                    shadowOpacity: 1; shadowHorizontalOffset: 0; shadowVerticalOffset: 0; blurMax: 10
                  }
                  Repeater {
                    model: ["寿", "司", "屋"]
                    Text {
                      required property var modelData
                      anchors.horizontalCenter: parent.horizontalCenter
                      textFormat: Text.PlainText
                      text: modelData
                      color: Qt.tint("#fff0de", Qt.rgba(1, 1, 1, nigiri.flare * 0.6))
                      font.family: "Noto Sans CJK JP"
                      font.weight: Font.Bold
                      font.pixelSize: 11
                    }
                  }
                }
              }
            }

            // Distance haze: the far end sinks a little into the street's air.
            Rectangle {
              anchors.fill: parent
              gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(0.19, 0.27, 0.49, 0.28) }
                GradientStop { position: 0.45; color: Qt.rgba(0.19, 0.27, 0.49, 0.0) }
              }
            }
          }
        }
      }
    }
  }
}
