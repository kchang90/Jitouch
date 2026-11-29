import SwiftUI

extension DeviceKind {
    func hasPreview(_ gesture: String) -> Bool {
        gesture != "All Unassigned Gestures" && gestureCatalog.contains(gesture)
    }
}

struct GestureDemo: View {
    let gesture: String
    let kind: DeviceKind
    @ObservedObject var model: SettingsModel

    var body: some View {
        let mouse = kind == .magicMouse
        let hand = kind == .drawing ? 0 : model.integer(mouse ? "MMHanded" : "Handed", default: 0)
        AnimatedContacts(gesture: gesture, mouse: mouse, mirrored: hand != 0 && !gesture.contains("Volume Scrub"))
            .frame(width: mouse ? 78 : 160, height: 118)
            .background(Color(white: 0.94), in: RoundedRectangle(cornerRadius: mouse ? 36 : 8))
            .overlay(RoundedRectangle(cornerRadius: mouse ? 36 : 8).stroke(.gray.opacity(0.5)))
            .accessibilityLabel(Text("Gesture preview"))
    }
}

private struct AnimatedContacts: NSViewRepresentable {
    let gesture: String
    let mouse: Bool
    let mirrored: Bool

    func makeNSView(context: Context) -> GesturePreviewView {
        let view = GesturePreviewView(device: mouse ? 1 : 0)!
        view.startTimer()
        return view
    }

    func updateNSView(_ view: GesturePreviewView, context: Context) {
        view.handed = mirrored ? 1 : 0
        if view.ges != gesture { view.create(gesture, forDevice: mouse ? 1 : 0) }
    }

    static func dismantleNSView(_ view: GesturePreviewView, coordinator: ()) {
        view.stopTimer()
    }
}
