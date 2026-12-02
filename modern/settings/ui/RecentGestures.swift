import SwiftUI
import Combine

private struct RecentEntry: Identifiable {
    let id: String
    let values: [String:Any]

    init?(_ values: [String:Any]) {
        guard let id = values["id"] as? String else { return nil }
        self.id = id
        self.values = values
    }
}

struct RecentGestures: View {
    @ObservedObject var model: SettingsModel
    @Environment(\.dismiss) private var dismiss
    @ViewState private var entries: [RecentEntry] = []
    @ViewState private var notice = ""
    @ViewState private var confirm: String?
    private let timer = Timer.publish(every: 1,on:.main,in:.common).autoconnect()

    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            HStack { Text("Recent gestures").font(.title2.bold()); Spacer(); Button("Done") { dismiss() } }
            Text("Last 3 minutes on this Mac. Select an accidental gesture to protect its assignment.").foregroundStyle(.secondary)
            if entries.isEmpty { Text("No recent gestures.").padding() }
            List {
                ForEach(entries) { item in
                    let entry = item.values
                    HStack {
                        if let date = entry["date"] as? Date { Text(date,format:.dateTime.hour().minute().second()).monospacedDigit() }
                        VStack(alignment:.leading) {
                            Text("\(jtText(entry["gesture"] as? String ?? "")) → \(jtText(entry["action"] as? String ?? ""))")
                            let device = DeviceKind.allCases[entry["device"] as? Int ?? 0]
                            Text("\(device.title) · \(applicationTitle(entry["app"] as? String ?? allApplicationsName))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if entry["blocked"] as? Bool == true { Text("Blocked").font(.caption) }
                        else if let (_,sample) = target(entry), sample["builtin"]?.boolValue == true,
                                (3...4).contains(sample["count"]?.intValue ?? 0) {
                            Button("That was accidental") { confirm = item.id }
                        }
                    }
                }
            }
            if !notice.isEmpty { Text(notice) }
        }.padding().frame(width:710,height:460)
        .onAppear { entries = JTRecentGestures().compactMap(RecentEntry.init) }
        .onReceive(timer) { _ in entries = JTRecentGestures().compactMap(RecentEntry.init) }
        .alert("Block similar touches for this assignment?", isPresented:Binding(get:{confirm != nil},set:{if !$0 { confirm = nil }}),
            presenting:confirm) { id in
            Button("Add protection") { add(id) }; Button("Cancel",role:.cancel) {}
        } message: { _ in Text("Only similar contact positions and timing on the built-in trackpad will be blocked. Manage the rule in Try gestures.") }
    }

    private func target(_ entry:[String:Any]) -> (Assignment,[String:NSNumber])? {
        guard entry["device"] as? Int == 0, let scope = entry["scope"] as? String,
              let gesture = entry["binding"] as? String,
              let matchedGesture = entry["gesture"] as? String, !matchedGesture.isEmpty,
              let s = entry["posture"] as? [String:NSNumber],
              let assignment = model.groups(for:.trackpad).first(where:{$0.application == scope})?.assignments.first(where:{$0.gesture == gesture}),
              let identity = entry["bindingIdentity"] as? NSDictionary,
              identity.isEqual(to: JTBindingIdentity(assignment.command)) else { return nil }
        return (assignment,s)
    }
    private func add(_ id:String) {
        guard let entry = JTRecentGestures().first(where:{ $0["id"] as? String == id }),
              let (assignment,sample) = target(entry) else { notice = jtText("This entry expired or its binding changed."); return }
        var command = assignment.command
        var patterns = command["TouchPatterns"] as? [[String:Any]] ?? []
        guard !patterns.contains(where:{$0["id"] as? String == id}) else { notice = jtText("Rule already added."); return }
        var pattern: [String:Any] = sample
        pattern["gesture"] = entry["gesture"]; pattern["id"] = id; pattern["enabled"] = true; pattern["date"] = entry["date"]
        patterns.append(pattern); command["TouchPatterns"] = patterns
        if model.perform({try model.store.upsertCommand(command,application:assignment.application,path:assignment.path,
                                  replacingGesture:assignment.gesture,forKey:DeviceKind.trackpad.commandsKey)}) {
            notice = "\(jtText("Protection added")) · \(jtText(assignment.gesture))"
        }
    }
}
