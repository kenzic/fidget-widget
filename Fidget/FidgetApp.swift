import SwiftUI
import SpriteKit

private let paper = Color(red: 0.957, green: 0.953, blue: 0.933)
private let ink = Color(red: 0.15, green: 0.15, blue: 0.145)
private let accent = Color(red: 1.0, green: 0.345, blue: 0.073)

private extension Image {
    init(toyArt name: String) {
        self.init(uiImage: UIImage(named: name + ".png")!)
    }
}

@main
struct FidgetApp: App {
    var body: some Scene {
        WindowGroup {
            Workbench()
                .preferredColorScheme(.light)
                .tint(accent)
        }
    }
}

private enum Panel: Int, Identifiable {
    case settings, toys
    var id: Int { rawValue }
}

private struct Workbench: View {
    @AppStorage("toy") private var toy = Toy.spin
    @AppStorage("material") private var material = Material.steel
    @AppStorage("sound") private var sound = true
    @AppStorage("strength") private var strength = 0.75
    @AppStorage("motion") private var tilt = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase
    @State private var scene = PlayScene(size: CGSize(width: 390,height: 430))
    @State private var panel: Panel?

    var body: some View {
        GeometryReader { geo in
            let short = geo.size.height < 680
            VStack(spacing: 0) {
                header.padding(.horizontal,22).padding(.top,short ? 5 : 13)
                ZStack {
                    Pegboard().padding(.horizontal,25).padding(.vertical,short ? 12 : 33)
                    Playground(scene: scene, toy: toy, material: material, active: phase == .active && panel == nil,
                               sound: sound, strength: strength, tilt: tilt, reduced: reduced)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(toy.title)
                        .accessibilityIdentifier("play." + toy.rawValue)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { scene.activate() }
                }
                .padding(.top,short ? 2 : 9)
                if toy == .bounce { materials }
                if toy == .pop {
                    Button { scene.refill() } label: {
                        Label("Refill",systemImage: "arrow.clockwise")
                            .font(.subheadline.bold()).padding(.horizontal,16).frame(height: 38)
                            .background(.white.opacity(0.8),in: Capsule())
                            .frame(height: 44)
                    }
                }
                title.padding(.horizontal,24).padding(.top, short ? 5 : 16)
                shelf.padding(.top,short ? 8 : 23).padding(.horizontal,14)
                    .padding(.bottom,short ? 5 : 12)
            }
            .foregroundStyle(ink)
            .buttonStyle(PressStyle())
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .background(paper.ignoresSafeArea())
        .sheet(item: $panel) { which in
            NavigationStack {
                Group {
                    if which == .settings { settings } else { drawer }
                }
                .navigationTitle(which == .settings ? "Settings" : "All toys")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { panel = nil }.foregroundStyle(ink)
                    }
                }
            }
            .presentationDetents([.height(which == .settings ? 480 : 540), .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(paper)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                ZStack {
                    ForEach(0..<6) { i in
                        RoundedRectangle(cornerRadius: 1).fill(accent)
                            .frame(width: 5, height: 32)
                            .rotationEffect(.degrees(Double(i)*30))
                    }
                }
                .frame(width: 32, height: 32)
                Text("Fidget").font(.system(size: 32,weight: .bold)).tracking(-1.55)
            }.accessibilityElement(children: .combine)
            Spacer()
            RoundButton(icon: sound ? "speaker.wave.2.fill" : "speaker.slash.fill",
                        label: sound ? "Mute sounds" : "Enable sounds") { sound.toggle() }
            RoundButton(icon: "slider.horizontal.3",label: "Settings") { panel = .settings }
        }
    }

    private func step(_ offset: Int) {
        let all = Toy.allCases
        let current = all.firstIndex(of: toy) ?? 0
        toy = all[(current + offset + all.count) % all.count]
    }

    private var title: some View {
        HStack(spacing: 4) {
            RoundButton(icon: "chevron.left",label: "Previous toy") { step(-1) }
            VStack(spacing: 5) {
                Text(toy.title)
                    .font(.system(size: 30,weight: .bold,design: .rounded)).tracking(-0.9)
                Text(toy == .bounce && !scene.canTilt ? "Drag and release to throw" : toy.hint)
                    .font(.subheadline.weight(.medium)).foregroundStyle(ink.opacity(0.66))
                    .multilineTextAlignment(.center)
                    .lineLimit(2).fixedSize(horizontal: false,vertical: true)
            }
            .frame(maxWidth: .infinity)
            RoundButton(icon: "chevron.right",label: "Next toy") { step(1) }
        }
    }

    private var materials: some View {
        HStack(spacing: 2) {
            ForEach(Material.allCases,id: \.self) { kind in
                Button {
                    material = kind
                } label: {
                    HStack(spacing: 5) {
                        Image(toyArt: kind.rawValue).resizable().frame(width: 21,height: 21)
                        Text(kind.rawValue).font(.caption.bold())
                    }
                    .padding(.horizontal,10).frame(height: 36)
                    .background(material == kind ? .white : .clear,in: Capsule())
                    .frame(height: 44)
                }
                .accessibilityLabel(kind.rawValue)
                .accessibilityAddTraits(material == kind ? .isSelected : [])
            }
        }
        .padding(.horizontal,4).background(ink.opacity(0.065),in: Capsule())
    }

    private var shelf: some View {
        VStack(spacing: 1) {
            Button { panel = .toys } label: {
                Capsule().fill(ink.opacity(0.21)).frame(width: 40,height: 4)
                    .frame(maxWidth: .infinity).frame(height: 19).contentShape(Rectangle())
            }.accessibilityLabel("All toys")
            HStack(spacing: 3) {
                ForEach(Toy.allCases) { choice in
                    let selected = toy == choice
                    Button { toy = choice } label: {
                        VStack(spacing: 4) {
                            Image(toyArt: choice.rawValue).resizable().scaledToFit()
                                .shadow(color: .black.opacity(0.19),radius: 1.6,y: 2)
                                .padding(.horizontal,5)
                            Circle().fill(selected ? accent : .clear).frame(width: 5,height: 5)
                        }
                        .padding(.top,5).padding(.bottom,6)
                        .frame(maxWidth: .infinity)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 16,style: .continuous)
                                    .fill(Color(red:0.91,green:0.9,blue:0.87)
                                        .shadow(.inner(color: .black.opacity(0.14),radius: 2,y: 1)))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel(choice.title)
                    .accessibilityIdentifier("dock." + choice.rawValue)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .frame(height: 62)
        }
        .padding(.horizontal,10).padding(.bottom,10)
        .background {
            RoundedRectangle(cornerRadius: 28,style: .continuous)
                .fill(LinearGradient(colors: [.white, Color(white: 0.972)],startPoint: .top,endPoint: .bottom))
                .shadow(color: .black.opacity(0.09),radius: 1,y: 2)
                .shadow(color: .brown.opacity(0.13),radius: 9,y: 6)
        }
        .simultaneousGesture(DragGesture(minimumDistance: 10).onEnded { gesture in
            if gesture.translation.height < -22 { panel = .toys }
        })
    }

    private var drawer: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138),spacing: 12)],spacing: 12) {
                ForEach(Toy.allCases) { choice in
                    Button {
                        toy = choice
                        panel = nil
                    } label: {
                        VStack(spacing: 6) {
                            Image(toyArt: choice.rawValue).resizable().frame(width: 89,height: 89)
                                .shadow(color: .black.opacity(0.14),radius: 4,y: 4)
                            Text(choice.title).font(.headline).foregroundStyle(ink)
                        }
                        .padding(.vertical,12).frame(maxWidth: .infinity)
                        .background(.white,in: RoundedRectangle(cornerRadius: 22))
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(choice == toy ? accent : .clear,lineWidth: 2))
                    }
                    .accessibilityIdentifier("choose." + choice.rawValue)
                }
            }.padding(18)
        }
    }

    private var settings: some View {
        Form {
            Section("Feedback") {
                Toggle(isOn: $sound) { Label("Sounds",systemImage: "speaker.wave.2") }
                VStack(spacing: 12) {
                    HStack {
                        Label("Haptic strength", systemImage: "waveform")
                        Spacer()
                        Text(strength == 0 ? "Off" : strength.formatted(.percent)).foregroundStyle(.secondary)
                    }
                    Slider(value: $strength, in: 0...1, step: 0.05)
                        .accessibilityLabel("Haptic strength")
                }.padding(.vertical,6)
            }
            Section {
                Toggle(isOn: $tilt) { Label("Tilt and shake", systemImage: "move.3d") }
            } footer: {
                Text("Move your phone to roll the ball in Bounce. You can always drag and throw it by hand.")
            }
        }
        .scrollContentBackground(.hidden)
    }
}

private struct RoundButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17,weight: .semibold))
                .frame(width: 46,height: 46)
                .background {
                    Circle()
                        .fill(LinearGradient(colors: [.white,Color(white:0.973)],startPoint: .top,endPoint: .bottom))
                        .shadow(color: .black.opacity(0.12),radius: 0.7,y: 1.5)
                        .shadow(color: .brown.opacity(0.12),radius: 3,y: 3)
                }
        }.accessibilityLabel(label)
    }
}

private struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) var reduced
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && !reduced ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

private struct Pegboard: View {
    var body: some View {
        Canvas { ctx,size in
            let midX = size.width/2, midY = size.height/2
            let xs = Int(midX/18), ys = Int(midY/18)
            for col in -xs...xs {
                for row in -ys...ys {
                    let x = midX + CGFloat(col)*18, y = midY + CGFloat(row)*18
                    if abs(col) == xs && abs(row) == ys {
                        var cross = Path()
                        cross.move(to: CGPoint(x:x-4,y:y))
                        cross.addLine(to: CGPoint(x:x+4,y:y))
                        cross.move(to: CGPoint(x:x,y:y-4))
                        cross.addLine(to: CGPoint(x:x,y:y+4))
                        ctx.stroke(cross, with: .color(ink.opacity(0.29)),lineWidth: 1.2)
                    } else {
                        ctx.fill(Path(ellipseIn: CGRect(x:x-0.8,y:y-0.8,width:1.6,height:1.6)),
                                 with: .color(ink.opacity(0.12)))
                    }
                }
            }
        }.allowsHitTesting(false)
    }
}

private struct Playground: UIViewRepresentable {
    let scene: PlayScene
    let toy: Toy
    let material: Material
    let active: Bool
    let sound: Bool
    let strength: Double
    let tilt: Bool
    let reduced: Bool

    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.isOpaque = false
        view.allowsTransparency = true
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        view.delegate = scene
        view.preferredFramesPerSecond = view.window?.windowScene?.screen.maximumFramesPerSecond ?? 120
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ view: SKView, context: Context) {
        scene.configure(toy: toy, material: material, active: active, sound: sound,
                        strength: strength, tilt: tilt, reduced: reduced)
    }
}
