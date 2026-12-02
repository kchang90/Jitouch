import AppKit
import SwiftUI

struct PracticeLaunch: Identifiable {
    let id = UUID()
    var kind: DeviceKind?
    var application: String?
    var gesture: String?
    var diagnostics = false
}

private struct TestRow: Identifiable {
    struct ID: Hashable { let kind: DeviceKind; let app: String; let gesture: String }
    let kind: DeviceKind
    let binding: Assignment
    var id: ID { ID(kind: kind, app: binding.application, gesture: binding.gesture) }
}

struct PostureRule {
    static func learn(_ accidental: [String: NSNumber], _ normal: [String: NSNumber]) -> [String: Any]? {
        guard accidental["builtin"]?.boolValue == true, normal["builtin"]?.boolValue == true,
              let count = accidental["count"]?.intValue, (3...4).contains(count),
              normal["count"]?.intValue == count else { return nil }
        var best = 1.0
        var rule: [String: Any]?
        for (field, margin) in [("edge", 0.09), ("gap", 0.1), ("delay", 0.12)] {
            guard let a = accidental[field]?.doubleValue, let b = normal[field]?.doubleValue else { continue }
            let separation = abs(a - b) / margin
            if separation > best {
                best = separation
                rule = ["field":field, "limit":(a+b)/2, "below":a<b, "count":count, "enabled":true]
            }
        }
        return rule
    }

    static func blocks(_ rule: [String: Any], _ sample: [String:NSNumber], patterns:[[String:Any]] = [], gesture:String = "") -> Bool {
        var value = JTPosture()
        value.builtin = ObjCBool(sample["builtin"]?.boolValue ?? false)
        value.count = Int32(sample["count"]?.intValue ?? 0)
        value.edge = sample["edge"]?.doubleValue ?? 0
        value.gap = sample["gap"]?.doubleValue ?? 0
        value.delay = sample["delay"]?.doubleValue ?? 0
        return JTPostureBlocked(["TouchRule":rule,"TouchPatterns":patterns], value, gesture)
    }
}

private enum Training { case idle, choose, normal, retryAccidental, retryNormal, confirmed }
private enum Calibration { case idle, samples, right, left, confirmed }

struct PracticePane: View {
    @ObservedObject var model: SettingsModel
    let request: PracticeLaunch
    @Environment(\.dismiss) private var dismiss
    @ViewState private var selected: TestRow.ID?
    @ViewState private var last: TestRow.ID?
    @ViewState private var missed: Set<TestRow.ID> = []
    @ViewState private var passed: Set<TestRow.ID> = []
    @ViewState private var scene = PracticeScene()
    @ViewState private var status = ""
    @ViewState private var contacts: [[Double]] = []
    @ViewState private var path: [CGPoint] = []
    @ViewState private var touched = false
    @ViewState private var matched = false
    @ViewState private var attempt = 0
    @ViewState private var realNext = false
    @ViewState private var realDown = false
    @ViewState private var sample: [String:NSNumber] = [:]
    @ViewState private var originalSample: [String:NSNumber] = [:]
    @ViewState private var candidate: [String:Any] = [:]
    @ViewState private var training = Training.idle
    @ViewState private var calibration = Calibration.idle
    @ViewState private var skipCalibrationResult = false
    @ViewState private var angles: [Double] = []
    @ViewState private var degrees = 0
    @ViewState private var report: [String] = []
    @ViewState private var mouseMonitor: Any?

    private var rows: [TestRow] {
        DeviceKind.allCases.flatMap { kind in model.groups(for: kind).flatMap { group in
            group.assignments.map { TestRow(kind:kind,binding:$0) }
        } }
    }
    private var row: TestRow? { rows.first { $0.id == selected } }
    private var protectedRow: Bool {
        guard let row else { return false }
        if row.kind == .trackpad && row.binding.command["TouchPatterns"] != nil { return true }
        return row.kind == .trackpad && ["Three-Finger Tap","Four-Finger Tap","Three-Finger Click","Four-Finger Click"].contains(row.binding.gesture)
    }
    private func note(_ text: String) {
        status = text
        if request.diagnostics { report = Array((report + [text]).suffix(100)) }
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(jtText(request.diagnostics ? "Help & Diagnostics" : "Try gestures")).font(.title2.bold())
                Spacer()
                if request.diagnostics {
                    Button("Export") {
                        let panel = NSSavePanel(); panel.nameFieldStringValue = "Jitouch-diagnostics.txt"
                        if panel.runModal() == .OK, let url = panel.url {
                            do { try report.joined(separator:"\n").write(to:url, atomically:true, encoding:.utf8) }
                            catch { status = error.localizedDescription }
                        }
                    }.disabled(report.isEmpty)
                }
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            HSplitView {
                List(rows, selection: $selected) { item in
                    HStack {
                        VStack(alignment:.leading) {
                            Text(jtText(item.binding.gesture))
                            Text("\(item.kind.title) · \(applicationTitle(item.binding.application))").font(.caption).foregroundStyle(.secondary)
                            Text(AssignmentRules.describe(command:item.binding.command)).font(.caption)
                        }
                        Spacer()
                        if passed.contains(item.id) { Image(systemName:"checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel(Text("Passed")) }
                        if missed.contains(item.id) { Image(systemName:"arrow.clockwise.circle").foregroundStyle(.orange).accessibilityLabel(Text("Try again")) }
                        if !item.binding.isEnabled { Image(systemName:"pause.circle") }
                    }.padding(3).background(last == item.id ? Color.accentColor.opacity(0.13) : .clear,
                                           in: RoundedRectangle(cornerRadius:5)).tag(item.id)
                }.frame(minWidth:215,idealWidth:255,maxWidth:330)
                ScrollView {
                    VStack(alignment:.leading, spacing:12) {
                        if model.status.title != EngineStatus.active.title {
                            Text(model.status.detail ?? model.status.title).foregroundStyle(.orange)
                        }
                        if let item = row, item.kind.hasPreview(item.binding.gesture) {
                            HStack {
                                GestureDemo(gesture:item.binding.gesture,kind:item.kind,model:model)
                                liveContacts
                            }
                        } else { liveContacts }
                        ScenePreview(scene:$scene)
                        Text(status.isEmpty ? jtText("Try any assigned gesture.") : status)
                            .font(.callout).accessibilityLabel(Text(status))
                        if let item = row, item.binding.command["IsAction"] as? Bool == false {
                            Button(jtText(realNext ? "Cancel live test" : "Send shortcut on next try")) {
                                realNext.toggle()
                            }.disabled(!item.binding.isEnabled || realDown)
                        }
                        if training != .idle || protectedRow || (sample["builtin"]?.boolValue == true && (sample["count"]?.intValue ?? 0) >= 3) { protectionControls }
                        if training == .idle && (calibration != .idle ||
                            (row?.kind == .trackpad && ["One-Fix Left-Tap","One-Fix Right-Tap"].contains(row?.binding.gesture ?? ""))) {
                            calibrationControls
                        }
                    }.padding(10)
                }
            }
        }
        .padding(16).frame(minWidth:735,idealWidth:795,minHeight:490,idealHeight:550)
        .onAppear {
            selected = rows.first { $0.kind == request.kind && $0.binding.application == request.application && $0.binding.gesture == request.gesture }?.id
            JTPracticeOpen(selected?.app ?? allApplicationsName)
            mouseMonitor = NSEvent.addLocalMonitorForEvents(matching:[.mouseMoved,.leftMouseDragged]) { event in
                if scene.action == "Move / Resize", let window = event.window {
                    scene.position = min(0.8,max(0.2,event.locationInWindow.x / max(1,window.frame.width)))
                }
                return event
            }
        }
        .onChange(of:selected) { value in
            JTPracticeKey([:],false); realDown = false; realNext = false
            JTPracticeContext(value?.app ?? allApplicationsName)
            if training != .choose { training = .idle }
            calibration = .idle; JTPracticeAngle(nil); last = nil
        }
        .onReceive(NotificationCenter.default.publisher(for:.init("JTPracticeEvent"))) { receive($0) }
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.didResignActiveNotification)) { _ in
            JTPracticeKey([:],false); realDown = false; realNext = false
            JTPracticeClose()
        }
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)) { _ in
            JTPracticeOpen(selected?.app ?? allApplicationsName)
            if [.right,.left,.confirmed].contains(calibration) { JTPracticeAngle(NSNumber(value:degrees)) }
        }
        .onDisappear {
            if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor) }
            JTPracticeClose()
        }
    }

    private var liveContacts: some View {
        Canvas { ctx,size in
            func point(_ x:Double,_ y:Double) -> CGPoint { CGPoint(x:x*size.width,y:(1-y)*size.height) }
            var line = Path()
            for (i,p) in path.enumerated() {
                if i == 0 { line.move(to:point(p.x,p.y)) } else { line.addLine(to:point(p.x,p.y)) }
            }
            ctx.stroke(line, with:.color(.accentColor.opacity(0.6)),lineWidth:2)
            for xy in contacts where xy.count == 2 {
                let p = point(xy[0],xy[1]); ctx.fill(Path(ellipseIn:CGRect(x:p.x-5,y:p.y-5,width:10,height:10)),with:.color(.accentColor))
            }
        }.frame(minWidth:95,maxWidth:.infinity,minHeight:90,maxHeight:118)
        .background(.quaternary, in:RoundedRectangle(cornerRadius:9)).accessibilityLabel(Text("Live contacts"))
    }

    @ViewBuilder private var protectionControls: some View {
        switch training {
        case .idle:
            if let active = row, let patterns = active.binding.command["TouchPatterns"] as? [[String:Any]] {
                ForEach(patterns.compactMap { $0["id"] as? String },id:\.self) { id in
                    if let pattern = patterns.first(where:{ $0["id"] as? String == id }) {
                        HStack {
                            Toggle(isOn:Binding(get:{pattern["enabled"] as? Bool ?? false},set:{ on in
                                editPattern(id,on)
                            })) {
                                Text("Touch protection")
                                if let date = pattern["date"] as? Date { Text(date,style:.time) }
                            }
                            Button("Remove rule") { editPattern(id,nil) }
                        }
                    }
                }
            }
            if let rule = row?.binding.command["TouchRule"] as? [String:Any] {
                HStack {
                    Toggle("Touch protection",isOn:Binding(get:{rule["enabled"] as? Bool ?? false},set:{ on in
                        var changed = rule; changed["enabled"] = on; saveRule(changed)
                    }))
                    Button("Remove rule") { saveRule(nil) }
                }
            }
            Button("That was accidental") {
                originalSample = sample; training = .choose
                if let last { selected = last }
                note(jtText("Select the affected assignment, then confirm."))
            }.disabled(sample["builtin"]?.boolValue != true || (sample["count"]?.intValue ?? 0) < 3)
        case .choose:
            Button("Protect selected assignment") {
                training = .normal; note(jtText("Now perform the intended gesture normally."))
            }.disabled(!protectedRow)
        case .normal: Text("Try the intended gesture.")
        case .retryAccidental: Text("Repeat the accidental posture.")
        case .retryNormal: Text("Repeat the intended gesture.")
        case .confirmed:
            Button("Save protection") { saveRule(candidate); training = .idle }
        }
        if training != .idle { Button("Cancel") { training = .idle } }
    }

    private func editPattern(_ id:String,_ enabled:Bool?) {
        guard let row, var patterns = row.binding.command["TouchPatterns"] as? [[String:Any]],
              let index = patterns.firstIndex(where:{$0["id"] as? String == id}) else { return }
        if let enabled { patterns[index]["enabled"] = enabled } else { patterns.remove(at:index) }
        var command = row.binding.command; command["TouchPatterns"] = patterns
        _ = model.perform { try model.store.upsertCommand(command,application:row.binding.application,path:row.binding.path,
                             replacingGesture:row.binding.gesture,forKey:row.kind.commandsKey) }
    }

    private func saveRule(_ value: [String:Any]?) {
        guard let row else { return }
        var command = row.binding.command
        command["TouchRule"] = value
        _ = model.perform { try model.store.upsertCommand(command,application:row.binding.application,
            path:row.binding.path,replacingGesture:row.binding.gesture,forKey:row.kind.commandsKey) }
    }

    @ViewBuilder private var calibrationControls: some View {
        switch calibration {
        case .idle: Button("Calibrate my tap") { calibration = .samples; angles = []; note(jtText("Rest one finger and tap to its right three times.")) }
        case .samples: Text("\(jtText("Right taps recorded")) \(angles.count)/3")
        case .right: Text("Try one more right tap.")
        case .left: Text("Now test a left tap.")
        case .confirmed: Button("Use this calibration") {
            model.store.setInteger(degrees,forKey:"ExternalTapAngle"); calibration = .idle; JTPracticeAngle(nil)
            note(jtText("Calibration saved."))
        }
        }
        if calibration != .idle { Button("Cancel") { calibration = .idle; JTPracticeAngle(nil) } }
    }

    private func train(_ s: [String:NSNumber]) {
        guard s["builtin"]?.boolValue == true, s["count"] == originalSample["count"] else { return }
        switch training {
        case .normal:
            guard let learned = PostureRule.learn(originalSample,s) else {
                training = .idle; note(jtText("These postures are too similar. No rule saved.")); return
            }
            candidate = learned; training = .retryAccidental
            note(jtText("Repeat the accidental posture."))
        case .retryAccidental:
            if PostureRule.blocks(candidate,s) { training = .retryNormal; note(jtText("Blocked 1/1. Now repeat the intended gesture.")) }
            else { training = .idle; note(jtText("The new attempt did not match. No rule saved.")) }
        case .retryNormal:
            if !PostureRule.blocks(candidate,s) { training = .confirmed; note(jtText("Blocked 1/1 accidental attempts. Allowed 1/1 intended attempts.")) }
            else { training = .idle; note(jtText("These postures are too similar. No rule saved.")) }
        default: break
        }
    }

    private func receive(_ message: Notification) {
        guard let info = message.userInfo, let phase = info["phase"] as? String,
              let device = info["device"] as? Int, (0...2).contains(device) else { return }
        let s = info["posture"] as? [String:NSNumber] ?? [:]
        let kind = DeviceKind.allCases[device]
        if phase == "angle" {
            if calibration == .samples, let angle = info["amount"] as? Double {
                angles.append(angle)
                if angles.count == 3 {
                    degrees = min(75,max(-75,Int(angles.sorted()[1].rounded())))
                    JTPracticeAngle(NSNumber(value:degrees)); calibration = .right; skipCalibrationResult = true
                    DispatchQueue.main.async { skipCalibrationResult = false }
                    note(jtText("Try one more right tap."))
                }
            }
            return
        }
        if phase == "touch" {
            if !touched { skipCalibrationResult = false; matched = false; touched = true; path = []; attempt += 1 }
            contacts = info["points"] as? [[Double]] ?? []
            if let p = contacts.first, p.count == 2 { path.append(CGPoint(x:p[0],y:p[1])); if path.count > 150 { path.removeFirst() } }
            return
        }
        if phase == "lift" {
            contacts = []; touched = false
            let current = attempt
            let session = JTPracticeGeneration()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.18) {
                guard attempt == current && JTPracticeGeneration() == session && JTPracticeActive() else { return }
                if !matched && kind == .trackpad && training == .retryAccidental {
                    train(s); return
                }
                if !matched && calibration == .idle && training == .idle {
                    note(jtText("Touch detected. No matching gesture."))
                    if let selected { missed.insert(selected); passed.remove(selected) }
                    if kind == .trackpad { sample = s }
                }
            }
            return
        }
        guard let name = info["gesture"] as? String else { return }
        if phase == "release" {
            if realDown { JTPracticeKey([:],false); realDown = false }
            if scene.pressed { scene.pressed = false; note(jtText("Key released")) }
            return
        }
        if skipCalibrationResult && name.hasPrefix("One-Fix") { skipCalibrationResult = false; return }
        if [.right,.left].contains(calibration), info["posture"] != nil, kind == .trackpad,
           s["builtin"]?.boolValue == false {
            if calibration == .right && name == "One-Fix Right-Tap" {
                calibration = .left; note(jtText("Now test a left tap."))
            } else if calibration == .left && name == "One-Fix Left-Tap" {
                calibration = .confirmed; note(jtText("Both directions recognized."))
            }
        }
        let app = selected?.app ?? allApplicationsName
        func find(_ app:String,_ g:String) -> TestRow? {
            rows.first { $0.kind == kind && $0.binding.application == app && $0.binding.gesture == g && $0.binding.isEnabled }
        }
        let exactOnly = phase == "press" || ["Auto Scroll","Move / Resize","Volume Scrub","Quick Tab Switching"]
            .contains(AssignmentRules.requiredAction(for:name,kind:kind) ?? "")
        let specific = rows.first { $0.kind == kind && $0.binding.application == app && $0.binding.gesture == name }
        let hit = exactOnly ? (specific ?? find(allApplicationsName,name)) :
            (find(app,name) ?? find(app,"All Unassigned Gestures") ?? find(allApplicationsName,name))
        guard let hit, hit.binding.isEnabled else {
            matched = true; note("\(jtText(name)) · \(jtText("No active assignment"))"); return
        }
        matched = true; last = hit.id
        if kind == .trackpad { sample = s }
        if training != .idle && training != .choose {
            if hit.id == selected { train(s) }; return
        }
        let patterns = hit.binding.command["TouchPatterns"] as? [[String:Any]] ?? []
        let learned = hit.binding.command["TouchRule"] as? [String:Any] ?? [:]
        if kind == .trackpad && PostureRule.blocks(learned,s,patterns:patterns,gesture:name) {
            note(jtText("Blocked by this assignment’s protection")); return
        }
        let held = phase == "press" && hit.binding.command["HoldShortcut"] as? Bool == true
        scene.apply(hit.binding,amount:info["amount"] as? Double ?? 0,pressed:held)
        missed.remove(hit.id); passed.insert(hit.id)
        if let selected, selected != hit.id && !passed.contains(selected) { missed.insert(selected) }
        let result = "\(jtText(name)) → \(scene.detail)"
        note(selected != nil && hit.id != selected ? "\(jtText("Matched another assignment")) · \(result)" :
                held ? "\(result) · \(jtText("Key held"))" : result)
        if realNext && hit.id == selected && hit.binding.command["IsAction"] as? Bool == false {
            realNext = false; realDown = held
            JTPracticeKey(hit.binding.command,true)
        }
    }
}
