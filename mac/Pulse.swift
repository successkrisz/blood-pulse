import SwiftUI
import AppKit

struct Session: Decodable {
    var phase = 0, completed = 0, remaining = 1_500_000, deadline = 0
    var focus = 25, short = 5, long = 15, bells = 0
    var minutes: [Int] { [focus, short, long] }
    var total: Int { minutes[phase] * 60_000 }
    var running: Bool { deadline != 0 }
    var paused: Bool { !running && remaining < total }
    var time: String {
        let s = (remaining + 999) / 1000
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

@MainActor final class Model: ObservableObject {
    @Published var state = Session()
    @Published var error: String?
    @Published var loaded = false
    @Published var settings = false
    @Published var draft = [25, 5, 15]
    @Published var sound = UserDefaults.standard.object(forKey: "sound") as? Bool ?? true {
        didSet { UserDefaults.standard.set(sound, forKey: "sound") }
    }
    private var stream: Process?
    private let queue = DispatchQueue(label: "Pulse.commands")
    private let executable = Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/pulse-cli")

    func start() {
        error = nil
        let child = Process(), pipe = Pipe()
        child.executableURL = executable
        child.arguments = ["stream"]
        child.standardOutput = pipe
        stream = child
        do { try child.run() } catch { self.error = error.localizedDescription; return }
        Task {
            do {
                for try await line in pipe.fileHandleForReading.bytes.lines {
                    let next = try JSONDecoder().decode(Session.self, from: Data(line.utf8))
                    if loaded && next.bells != state.bells {
                        if sound { NSSound(named: "Glass")?.play() }
                        NSApp.requestUserAttention(.informationalRequest)
                    }
                    loaded = true
                    if state.remaining != next.remaining || state.deadline != next.deadline ||
                        state.minutes != next.minutes || state.phase != next.phase || state.bells != next.bells {
                        state = next
                    }
                }
            } catch { if child.isRunning { child.terminate() } }
            if stream === child {
                self.error = "Timer unavailable. Check timer.json and write access in the PulsePomodoro data folder."
            }
        }
    }

    func stop() {
        if let stream, stream.isRunning { stream.terminate() }
        stream = nil
    }

    func send(_ args: String...) {
        queue.async { [executable] in
            let child = Process()
            child.executableURL = executable
            child.arguments = args
            child.standardOutput = FileHandle.nullDevice
            do {
                try child.run()
                child.waitUntilExit()
                if child.terminationStatus == 0 { return }
            } catch {}
            DispatchQueue.main.async { self.error = "Could not update the timer. Check write access to the data folder." }
        }
    }
}

extension Color {
    init(_ hex: Int) {
        self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}
let ruby = Color(0xff3d53), rose = Color(0xff8290), muted = Color(0xc8a9b0)
let names = ["Focus", "Short break", "Long break"]
let actions = ["focus", "short", "long"]

struct Liquid: Shape {
    var level: Double
    var offset: Double
    var animatableData: AnimatablePair<Double, Double> {
        get { .init(level, offset) }
        set { level = newValue.first; offset = newValue.second }
    }
    func path(in r: CGRect) -> Path {
        var p = Path()
        let y = r.height * (1 - level)
        p.move(to: CGPoint(x: 0, y: r.height))
        for x in stride(from: 0.0, through: r.width, by: 2) {
            let a = x / r.width * 2 * Double.pi
            p.addLine(to: CGPoint(x: x, y: y + 6 * sin(a + offset) + 2 * sin(2 * a - offset)))
        }
        p.addLine(to: CGPoint(x: r.width, y: r.height))
        p.closeSubpath()
        return p
    }
}

struct Reservoir: View {
    let state: Session
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var body: some View {
        let fraction = Double(state.remaining) / Double(state.total)
        let level = fraction * 0.86
        ZStack {
            Circle().fill(Color(0x220910))
                .shadow(color: Color(0xd00030).opacity(0.26), radius: 32, y: 12)
            TimelineView(.animation(minimumInterval: 1/24, paused: !state.running || reduceMotion)) { tick in
                let angle = state.running && !reduceMotion ? tick.date.timeIntervalSinceReferenceDate * 1.4 : 0.4
                ZStack {
                    Liquid(level: level + 0.008, offset: angle + 2.4).fill(Color(0xaa072d))
                    Liquid(level: level, offset: angle)
                        .fill(LinearGradient(colors: [Color(0xff4254),Color(0xd40632),Color(0x85001e),Color(0x460817)], startPoint: .top, endPoint: .bottom))
                    Liquid(level: level, offset: angle).stroke(Color(0xff8994).opacity(0.68), lineWidth: 1.6)
                    Canvas { ctx, size in
                        for i in 1...31 {
                            let radius = Double(i % 5 + 2)
                            let x = Double(i * 83 % 267), y = Double(i * 47 % 258)
                            let rect = CGRect(x: x, y: y, width: radius, height: radius)
                            ctx.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.16)), lineWidth: 0.8)
                        }
                    }.mask(Liquid(level: level, offset: angle))
                }
            }
            .clipShape(Circle())
            Circle().fill(RadialGradient(colors: [.clear, .black.opacity(0.22)], center: .center, startRadius: 86, endRadius: 138))
            Circle().strokeBorder(LinearGradient(colors: [Color(0xff9aab).opacity(0.65), Color(0x670724), ruby], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2)
            Circle().trim(from: 0.59, to: 0.69).stroke(.white.opacity(0.24), style: StrokeStyle(lineWidth: 5, lineCap: .round)).padding(8)
            VStack(spacing: 5) {
                Image(systemName: "waveform.path.ecg").font(.system(size: 24, weight: .medium))
                Text(state.time).font(.system(size: state.time.count == 5 ? 74 : 62, weight: .medium, design: .rounded))
                    .monospacedDigit().tracking(-3)
                Text(state.running ? "Running" : state.paused ? "Paused" : "Ready")
                    .font(.system(size: 15, weight: .medium))
            }.shadow(color: .black.opacity(0.45), radius: 6, y: 2)
        }
        .frame(width: 274, height: 274)
        .overlay {
            Canvas { ctx, size in
                ctx.translateBy(x: size.width / 2, y: size.height / 2)
                for i in 0..<60 {
                    let major = i % 5 == 0
                    let mark = CGRect(x: -1, y: 143, width: 2, height: major ? 10 : 5)
                    ctx.fill(Path(roundedRect: mark, cornerRadius: 1), with: .color(Double(i) < fraction * 60 ? (major ? rose : ruby) : Color(0x502231)))
                    ctx.rotate(by: .degrees(6))
                }
            }.frame(width: 310, height: 310).rotationEffect(.degrees(180))
        }.padding(18)
    }
}

struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle()).opacity(configuration.isPressed ? 0.68 : 1)
    }
}

struct SettingsView: View {
    @ObservedObject var model: Model
    var minutes: [Int] { model.draft }
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Session lengths").font(.title2.bold())
            ForEach(0..<3) { i in
                Stepper(value: $model.draft[i], in: 1...120) {
                    HStack { Text(names[i]); Spacer(); Text("\(minutes[i]) min").monospacedDigit().foregroundStyle(rose) }
                }
            }
            Text("Saving resets the current interval.").foregroundStyle(muted)
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") {
                    model.send("set", String(minutes[0]), String(minutes[1]), String(minutes[2]))
                    dismiss()
                }.keyboardShortcut(.defaultAction).tint(ruby)
            }
        }.padding(24).frame(width: 304).background(Color(0x210c14)).preferredColorScheme(.dark)
    }
}

struct Panel: View {
    @ObservedObject var model: Model
    var state: Session { model.state }

    func icon(_ symbol: String, _ label: String, size: CGFloat = 38, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size * 0.41, weight: .medium))
                .foregroundStyle(Color(0xffdae0)).frame(width: size, height: size)
                .background(.white.opacity(0.055), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.09)))
        }.help(label).accessibilityLabel(label)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                Image(systemName: "drop.fill").font(.system(size: 27)).foregroundStyle(LinearGradient(colors: [rose, ruby, Color(0xb90025)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Text("Pulse").font(.system(size: 32, weight: .semibold, design: .serif))
                Spacer()
                icon(model.sound ? "speaker.wave.2.fill" : "speaker.slash.fill", model.sound ? "Mute bell" : "Enable bell") { model.sound.toggle() }
                icon("gearshape", "Session lengths") { model.draft = state.minutes; model.settings = true }
            }
            HStack(spacing: 0) {
                ForEach(0..<3) { i in
                    Button {
                        if state.phase != i { model.send(actions[i]) }
                    } label: {
                        Text(names[i]).font(.system(size: 14, weight: .semibold))
                            .frame(maxWidth: .infinity).frame(height: 37)
                            .foregroundStyle(i == state.phase ? .white : muted)
                            .background(i == state.phase ? Color(0x932039) : .clear, in: Capsule())
                    }.help("Select \(names[i]) and reset the interval")
                }
            }.padding(4).background(.black.opacity(0.28), in: Capsule()).overlay(Capsule().stroke(.white.opacity(0.08))).padding(.top, 24)
            Reservoir(state: state).padding(.vertical, 28)
            HStack(spacing: 18) {
                icon("arrow.counterclockwise", "Reset interval", size: 52) { model.send("reset") }
                Button {
                    model.send(state.running ? "pause" : "start")
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: state.running ? "pause.fill" : "play.fill").font(.system(size: 16))
                        Text(state.running ? "Pause" : state.paused ? "Resume" : "Start").font(.system(size: 19, weight: .semibold))
                    }.frame(width: 174, height: 54)
                        .background(LinearGradient(colors: [Color(0xff4056),Color(0xca002e)], startPoint: .top, endPoint: .bottom), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.22)))
                        .shadow(color: ruby.opacity(0.23), radius: 16, y: 6)
                }.keyboardShortcut(.space, modifiers: [])
                icon("forward.end.fill", "Skip interval", size: 52) { model.send("skip") }
            }
            HStack(spacing: 8) {
                let count = state.completed % 4
                let full = state.phase == 2 && state.completed > 0 && count == 0
                ForEach(0..<4) { i in
                    Image(systemName: full || i < count ? "drop.fill" : "drop")
                        .foregroundStyle(full || i < count ? ruby : muted)
                }
                Text("\(state.completed) focus \(state.completed == 1 ? "session" : "sessions") complete").foregroundStyle(muted).padding(.leading, 5)
            }.font(.system(size: 13, weight: .medium)).padding(.top, 29)
                .help("Every four completed focus sessions earn a long break.")
        }
        .buttonStyle(Press()).foregroundStyle(.white).padding(.horizontal, 32)
        .frame(width: 430, height: 666)
        .background(RadialGradient(colors: [Color(0x400916),Color(0x1d0b12),Color(0x12090f)], center: .center, startRadius: 60, endRadius: 385).ignoresSafeArea())
        .disabled(!model.loaded)
        .sheet(isPresented: $model.settings) { SettingsView(model: model) }
        .overlay {
            if let error = model.error {
                VStack { Text(error); Button("Retry") { model.stop(); model.start() } }
                    .padding(22).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18)).padding()
            }
        }.preferredColorScheme(.dark)
    }
}

@MainActor final class Delegate: NSObject, NSApplicationDelegate {
    let model = Model()
    var window: NSWindow!
    func applicationDidFinishLaunching(_ notification: Notification) {
        let view = Panel(model: model)
        #if DEBUG
        if let file = ProcessInfo.processInfo.environment["PULSE_PREVIEW"] {
            model.loaded = true
            model.state.remaining = Int(CommandLine.arguments.last ?? "") ?? 1500000
            let renderer = ImageRenderer(content: view)
            if let image = renderer.nsImage {
                try! NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: file))
            }
            NSApp.terminate(nil)
            return
        }
        #endif
        model.start()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 430, height: 666), styleMask: [.titled,.closable,.miniaturizable,.fullSizeContentView], backing: .buffered, defer: false)
        window.title = "Pulse"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        let host = NSHostingView(rootView: view.ignoresSafeArea())
        host.sizingOptions = []
        window.backgroundColor = NSColor(srgbRed: 0.071, green: 0.035, blue: 0.059, alpha: 1)
        window.contentView = host
        window.setContentSize(NSSize(width: 430, height: 666))
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { model.stop() }
}

@main struct Pulse {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = Delegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        let menu = NSMenu(), appMenu = NSMenu()
        let item = NSMenuItem()
        menu.addItem(item)
        item.submenu = appMenu
        appMenu.addItem(withTitle: "Hide Pulse", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appMenu.addItem(withTitle: "Quit Pulse", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        app.mainMenu = menu
        withExtendedLifetime(delegate) { app.run() }
    }
}
