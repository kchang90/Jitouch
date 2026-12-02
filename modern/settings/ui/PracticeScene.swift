import SwiftUI

/// A local document, browser and desktop. Every change stays in the practice window.
struct PracticeScene {
    enum Surface { case browser, document, desktop, media, display, keys, target, pointer }
    var surface = Surface.browser
    var tabs = [1, 2, 3], current = 1, nextID = 4
    var closed: [Int] = []
    var hoveredTab: Int?
    var refreshed: Date?
    var document = "Jitouch", copied = false, saved = false
    var sampleClipboard = "Jitouch", pointerSelected = false, pointerMenu = false
    var windows = [1, 2], front = 2, position = 0.5, scale = 0.7
    var level = 0.5, brightness = 0.8, track = 1, playing = false
    var scroll = 0.0
    var action = "", detail = "", pressed = false
    var revision = 0

    mutating func apply(_ binding: Assignment, amount: Double, pressed: Bool) {
        action = binding.command["Command"] as? String ?? ""
        detail = AssignmentRules.describe(command: binding.command)
        self.pressed = pressed
        revision += 1
        if binding.command["IsAction"] as? Bool != true { surface = .keys; return }
        if let path = binding.command["OpenFilePath"] as? String { surface = .target; detail = path; return }
        if let url = binding.command["OpenURL"] as? String { surface = .target; detail = url; return }
        switch action {
        case "Refresh", "Next Tab", "Previous Tab", "Quick Tab Switching", "Open Link in New Tab",
             "Select Tab Above Cursor", "New Tab", "Open Recently Closed Tab", "Launch Browser",
             "Close / Close Tab", "Scroll to Top", "Scroll to Bottom", "Auto Scroll":
            surface = .browser
            let i = tabs.firstIndex(of: current) ?? 0
            switch action {
            case "New Tab", "Open Link in New Tab": current = nextID; tabs.append(nextID); nextID += 1
            case "Open Recently Closed Tab":
                if let last = closed.popLast() { current = last } else { current = nextID; nextID += 1 }
                tabs.append(current)
            case "Close / Close Tab":
                if !tabs.isEmpty { closed.append(tabs.remove(at: i)); current = tabs.last ?? 0 }
            case "Refresh": refreshed = Date()
            case "Select Tab Above Cursor": if let hoveredTab, tabs.contains(hoveredTab) { current = hoveredTab }
            case "Next Tab", "Quick Tab Switching":
                if !tabs.isEmpty { current = tabs[(i + 1) % tabs.count] }
            case "Previous Tab": if !tabs.isEmpty { current = tabs[(i + tabs.count - 1) % tabs.count] }
            case "Scroll to Top": scroll = 0
            case "Scroll to Bottom": scroll = 1
            case "Auto Scroll": scroll = min(1, max(0, scroll + amount * 0.04))
            default: break
            }
            if tabs.isEmpty && action != "Close / Close Tab" { tabs = [nextID]; current = nextID; nextID += 1 }
        case "Copy", "Paste", "Open", "New", "Save":
            surface = .document
            switch action {
            case "New": document = ""; saved = false
            case "Open": document = "Jitouch"; saved = false
            case "Copy": sampleClipboard = document; copied = true
            case "Paste": document += " " + sampleClipboard; saved = false
            default: saved = true
            }
        case "Play / Pause", "Next", "Previous", "Volume Up", "Volume Down", "Volume Scrub":
            surface = .media
            if action == "Play / Pause" { playing.toggle() }
            if action == "Next" { track += 1 }
            if action == "Previous" { track = track > 1 ? track - 1 : 3 }
            if action.hasPrefix("Volume") {
                level = min(1, max(0, level + (action == "Volume Up" ? 1 : action == "Volume Down" ? -1 : amount) / 12))
            }
        case "Brightness Up", "Brightness Down":
            surface = .display; brightness = min(1, max(0.15, brightness + (action == "Brightness Up" ? 0.15 : -0.15)))
        case "Left Click", "Middle Click", "Right Click", "-":
            surface = .pointer
            if action == "Left Click" { pointerSelected.toggle() }
            pointerMenu = action == "Right Click"
            if action == "Middle Click" { current = nextID; tabs.append(nextID); nextID += 1; surface = .browser }
        default:
            surface = .desktop
            if windows.isEmpty { windows = [1, 2]; front = 2 }
            switch action {
            case "Hide", "Quit", "Minimize": windows.removeAll { $0 == front }; front = windows.last ?? 0
            case "Show Desktop": windows = []
            case "Launch Finder": windows = [1, 2, 3]; front = 3
            case "Previous Window", "Application Switcher": front = windows.first(where: { $0 != front }) ?? front
            case "Maximize Left": position = 0.22; scale = 0.48
            case "Maximize Right": position = 0.78; scale = 0.48
            case "Maximize", "Full Screen", "Zoom": position = 0.5; scale = scale == 0.94 && action == "Zoom" ? 0.65 : 0.94
            case "Un-Maximize": position = 0.5; scale = 0.65
            case "Move / Resize": position = position > 0.5 ? 0.38 : 0.62; scale = 0.65
            default: break
            }
        }
    }
}

struct ScenePreview: View {
    @Binding var scene: PracticeScene
    private var visibleTabs: [Int] {
        let index = scene.tabs.firstIndex(of:scene.current) ?? 0
        return Array(scene.tabs.dropFirst(max(0,min(index-2,scene.tabs.count-5))).prefix(5))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch scene.surface {
            case .browser:
                HStack { ForEach(visibleTabs, id: \.self) { tab in
                    Text("\(jtText("Tab")) \(tab)").font(.caption).padding(5)
                        .background(tab == scene.current ? Color.accentColor.opacity(0.3) : .clear, in: Capsule())
                        .onHover { inside in
                            if inside { scene.hoveredTab = tab } else if scene.hoveredTab == tab { scene.hoveredTab = nil }
                        }
                } }
                Divider()
                if scene.current != 0 {
                    Text("\(jtText("Sample page")) \(scene.current)").font(.headline)
                    if let date = scene.refreshed { HStack { Text("Refreshed"); Text(date, format: .dateTime.hour().minute().second()) } }
                    ProgressView(value: scene.scroll).accessibilityLabel(Text("Scroll position"))
                }
            case .document:
                Label("Sample document", systemImage: "doc.text")
                Text(scene.document).padding(5).background(scene.copied ? Color.accentColor.opacity(0.2) : .clear)
                if scene.saved { Label("Saved", systemImage: "checkmark") }
                if scene.copied { Label(scene.sampleClipboard, systemImage: "clipboard") }
            case .desktop:
                GeometryReader { proxy in
                    ZStack {
                        if scene.action == "Launchpad" {
                            HStack { ForEach(["safari","calendar","music.note","folder"], id:\.self) { Image(systemName:$0).padding(6) } }
                        } else {
                            ForEach(scene.windows, id:\.self) { id in
                                let overview = ["Application Windows","Mission Control"].contains(scene.action)
                                let active = scene.front == id
                                Text(id == 3 ? "Finder" : "\(jtText("Window")) \(id)")
                                    .frame(width: proxy.size.width * (overview ? 0.35 : active ? scene.scale : 0.36), height: active ? 68 : 46)
                                    .background(active ? Color.accentColor.opacity(0.5) : Color.secondary.opacity(0.2), in: RoundedRectangle(cornerRadius:6))
                                    .position(x: proxy.size.width * (overview ? (id == 1 ? 0.25 : 0.72) : active ? scene.position : 0.28), y: active ? 58 : 31)
                                    .zIndex(active ? 1 : 0)
                            }
                        }
                    }.frame(maxWidth:.infinity,maxHeight:.infinity).background(.blue.opacity(0.08))
                }
            case .media:
                Label("\(jtText("Track")) \(scene.track)", systemImage: scene.playing ? "pause.fill" : "play.fill")
                ProgressView(value: scene.level).accessibilityLabel(Text("Volume"))
            case .display: Image(systemName:"sun.max.fill").font(.largeTitle).frame(maxWidth:.infinity,maxHeight:.infinity).background(.yellow.opacity(scene.brightness))
            case .keys: Label(scene.detail, systemImage: "keyboard").font(.title2)
                Text(scene.pressed ? "Key held" : "Key released")
            case .target: Label(scene.detail, systemImage: "arrow.up.forward.app").lineLimit(3)
            case .pointer:
                Label(scene.detail, systemImage: "cursorarrow.click")
                if scene.action == "Left Click" { Label("Sample document", systemImage:scene.pointerSelected ? "checkmark.square.fill" : "square") }
                if scene.pointerMenu { VStack(alignment:.leading) { Text("Copy"); Divider(); Text("Paste") }.padding(6).background(.regularMaterial) }
            }
        }
        .frame(maxWidth:.infinity,minHeight:105,maxHeight:145,alignment:.topLeading)
        .padding().background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius:10))
        .animation(.easeOut(duration:0.15), value:scene.revision)
    }
}
