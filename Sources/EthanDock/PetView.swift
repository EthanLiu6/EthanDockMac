import SwiftUI

@MainActor
struct PetRootView: View {
    @ObservedObject var controller: PetController

    var body: some View {
        PetScene(controller: controller)
            .frame(width: 360, height: 280)
            .scaleEffect(CGFloat(controller.scale), anchor: .topLeading)
            .frame(
                width: 360 * CGFloat(controller.scale),
                height: 280 * CGFloat(controller.scale),
                alignment: .topLeading
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 2, coordinateSpace: .global)
                    .onChanged { controller.dragChanged($0.translation) }
                    .onEnded { _ in controller.endDrag() }
            )
            .background(Color.clear)
    }
}

@MainActor
struct PetScene: View {
    @ObservedObject var controller: PetController

    var body: some View {
        let skin = controller.skin
        let theme = controller.theme

        ZStack(alignment: .topLeading) {
            DeskMat()

            PlantView()
                .position(x: 313, y: 226)

            ClockView()
                .position(x: 331, y: 98)

            MousePropView()
                .position(
                    x: 48 + controller.mousePropOffset.width,
                    y: 226 + controller.mousePropOffset.height
                )

            TailView(skin: skin, angle: controller.tailAngle)
                .position(x: 270, y: 174)

            CatBodyView(skin: skin)
                .position(x: 180, y: 165 + controller.bodyBob)
                .rotationEffect(.degrees(controller.bodyLean), anchor: .bottom)

            KeyboardView(theme: theme, highlighted: controller.highlightedKey)
                .frame(width: 250, height: 66)
                .position(x: 180, y: 228)

            ArmShape(start: CGPoint(x: 151, y: 174), end: controller.leftPaw)
                .stroke(skin.fur, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .frame(width: 360, height: 280)
                .allowsHitTesting(false)

            ArmShape(start: CGPoint(x: 209, y: 174), end: controller.rightPaw)
                .stroke(skin.fur, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .frame(width: 360, height: 280)
                .allowsHitTesting(false)

            PawView(skin: skin)
                .position(controller.leftPaw)

            PawView(skin: skin)
                .position(controller.rightPaw)

            CatHeadView(
                skin: skin,
                eyes: controller.eyes,
                mouth: controller.mouth,
                gaze: controller.gaze
            )
            .position(
                x: 180 + controller.headOffset.width,
                y: 92 + controller.headOffset.height
            )
            .rotationEffect(.degrees(controller.headAngle))

            ForEach(controller.particles) { particle in
                ParticleView(particle: particle)
                    .position(
                        x: particle.position.x + particle.offset.width,
                        y: particle.position.y + particle.offset.height
                    )
                    .scaleEffect(particle.scale)
                    .opacity(particle.opacity)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: 360, height: 280)
        .background(Color.clear)
    }
}

struct DeskMat: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .fill(Color(hex: "#f5efe4").opacity(0.92))
                .frame(width: 292, height: 66)
                .shadow(color: .black.opacity(0.10), radius: 8, y: 3)
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.white.opacity(0.55), lineWidth: 1)
                .frame(width: 292, height: 66)
        }
        .position(x: 180, y: 246)
    }
}

struct CatBodyView: View {
    let skin: CatSkin

    var body: some View {
        ZStack {
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [skin.fur, skin.furDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 92, height: 88)
                .shadow(color: .black.opacity(0.14), radius: 6, y: 3)

            Ellipse()
                .fill(skin.chest)
                .frame(width: 48, height: 58)
                .offset(y: 7)
        }
        .frame(width: 100, height: 100)
    }
}

struct CatHeadView: View {
    let skin: CatSkin
    let eyes: EyeState
    let mouth: MouthState
    let gaze: CGSize

    var body: some View {
        ZStack {
            EarView(skin: skin)
                .rotationEffect(.degrees(-16))
                .offset(x: -31, y: -35)
            EarView(skin: skin)
                .rotationEffect(.degrees(16))
                .scaleEffect(x: -1, y: 1)
                .offset(x: 31, y: -35)

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [skin.fur, skin.furDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 94, height: 84)
                .shadow(color: .black.opacity(0.12), radius: 5, y: 2)

            EyeView(state: eyes, skin: skin, gaze: gaze)
                .offset(x: -19, y: -5)
            EyeView(state: eyes, skin: skin, gaze: gaze)
                .offset(x: 19, y: -5)

            NoseView(skin: skin)
                .offset(y: 10)
            MouthView(state: mouth, skin: skin)
                .offset(y: 20)

            WhiskerView(skin: skin)
                .offset(y: 12)
        }
        .frame(width: 120, height: 112)
    }
}

struct EarView: View {
    let skin: CatSkin

    var body: some View {
        ZStack {
            EarShape()
                .fill(skin.fur)
            EarShape()
                .fill(skin.earInner.opacity(0.9))
                .scaleEffect(0.62)
                .offset(y: 2)
        }
        .frame(width: 26, height: 30)
    }
}

struct EarShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 1, y: rect.maxY - 2))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX + 2, y: rect.minY + 1),
            control: CGPoint(x: rect.minX + 2, y: rect.minY + 6)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - 1, y: rect.maxY - 2),
            control: CGPoint(x: rect.maxX - 2, y: rect.minY + 7)
        )
        path.closeSubpath()
        return path
    }
}

struct EyeView: View {
    let state: EyeState
    let skin: CatSkin
    let gaze: CGSize

    var body: some View {
        Group {
            switch state {
            case .open:
                ZStack {
                    Ellipse().fill(skin.eye)
                    Circle()
                        .fill(Color(hex: "#17120d"))
                        .frame(width: 8, height: 12)
                        .offset(x: gaze.width * 4.5, y: gaze.height * 4.5)
                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 2.4, height: 2.4)
                        .offset(x: -2 + gaze.width * 4.5, y: -4 + gaze.height * 4.5)
                }
                .frame(width: 20, height: 25)
            case .closed:
                Capsule()
                    .fill(skin.furDark)
                    .frame(width: 18, height: 2.4)
            case .happy:
                HappyEyeShape()
                    .stroke(skin.eye, style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                    .frame(width: 20, height: 11)
            case .sleepy:
                ZStack {
                    Ellipse().fill(skin.eye)
                    Capsule()
                        .fill(skin.fur)
                        .frame(width: 24, height: 9)
                        .offset(y: -9)
                }
                .frame(width: 20, height: 18)
                .clipped()
            case .focused:
                ZStack {
                    Ellipse()
                        .fill(skin.eye)
                        .frame(width: 20, height: 11)
                    Circle()
                        .fill(Color(hex: "#17120d"))
                        .frame(width: 7.5, height: 7.5)
                        .offset(x: gaze.width * 2)
                    Capsule()
                        .fill(skin.furDark.opacity(0.75))
                        .frame(width: 21, height: 2.4)
                        .rotationEffect(.degrees(-9))
                        .offset(y: -9)
                }
                .frame(width: 21, height: 20)
            }
        }
    }
}

struct HappyEyeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control: CGPoint(x: rect.midX, y: rect.minY - 2)
        )
        return path
    }
}

struct NoseView: View {
    let skin: CatSkin

    var body: some View {
        ZStack {
            Ellipse()
                .fill(skin.nose)
                .frame(width: 13, height: 8)
            Ellipse()
                .fill(Color.white.opacity(0.28))
                .frame(width: 5, height: 2)
                .offset(x: -2, y: -2)
        }
        .frame(width: 16, height: 10)
    }
}

struct MouthView: View {
    let state: MouthState
    let skin: CatSkin

    var body: some View {
        Group {
            switch state {
            case .neutral:
                ZStack {
                    Capsule().fill(skin.nose.opacity(0.9)).frame(width: 1.2, height: 5)
                        .offset(y: -3)
                    Capsule().fill(skin.nose.opacity(0.9)).frame(width: 7, height: 1.2)
                        .offset(x: 3, y: 1)
                }
                .frame(width: 20, height: 12)
            case .smile:
                SmileShape()
                    .stroke(skin.nose, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 18, height: 9)
            case .open:
                ZStack {
                    Ellipse().fill(Color(hex: "#3d2026")).frame(width: 14, height: 10)
                    Ellipse().fill(Color(hex: "#e8899b")).frame(width: 7, height: 3).offset(y: 2)
                }
                .frame(width: 16, height: 11)
            }
        }
    }
}

struct SmileShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + 1))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + 1),
            control: CGPoint(x: rect.midX, y: rect.maxY + 2)
        )
        return path
    }
}

struct WhiskerView: View {
    let skin: CatSkin

    var body: some View {
        ZStack {
            WhiskerShape(direction: -1)
                .stroke(skin.furDark.opacity(0.35), lineWidth: 0.8)
            WhiskerShape(direction: 1)
                .stroke(skin.furDark.opacity(0.35), lineWidth: 0.8)
        }
        .frame(width: 86, height: 28)
    }
}

struct WhiskerShape: Shape {
    let direction: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let startX = rect.midX + direction * 18
        let endX = rect.midX + direction * 42
        for index in 0..<3 {
            let y = rect.minY + 6 + CGFloat(index) * 6
            path.move(to: CGPoint(x: startX, y: y))
            path.addQuadCurve(
                to: CGPoint(x: endX, y: y + direction * CGFloat(index - 1) * 2),
                control: CGPoint(x: rect.midX + direction * 30, y: y - 2)
            )
        }
        return path
    }
}

struct TailView: View {
    let skin: CatSkin
    let angle: Double

    var body: some View {
        TailShape()
            .stroke(
                skin.fur,
                style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round)
            )
            .frame(width: 86, height: 86)
            .overlay(
                TailShape()
                    .stroke(skin.furDark.opacity(0.25), lineWidth: 1)
                    .frame(width: 86, height: 86)
            )
            .rotationEffect(.degrees(angle), anchor: .bottomLeading)
    }
}

struct TailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 8, y: rect.maxY - 18))
        path.addCurve(
            to: CGPoint(x: rect.maxX - 8, y: rect.minY + 12),
            control1: CGPoint(x: rect.maxX - 4, y: rect.maxY - 6),
            control2: CGPoint(x: rect.maxX + 2, y: rect.minY + 28)
        )
        return path
    }
}

struct ArmShape: Shape {
    let start: CGPoint
    let end: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: start)
        let dx = end.x - start.x
        let dy = end.y - start.y
        path.addCurve(
            to: end,
            control1: CGPoint(x: start.x + dx * 0.18, y: start.y + dy * 0.5 - 12),
            control2: CGPoint(x: start.x + dx * 0.78, y: start.y + dy * 0.9 - 6)
        )
        return path
    }
}

struct PawView: View {
    let skin: CatSkin

    var body: some View {
        ZStack {
            Ellipse()
                .fill(skin.paw)
                .frame(width: 25, height: 18)
                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
            Capsule()
                .fill(skin.furDark.opacity(0.3))
                .frame(width: 1, height: 5)
                .offset(x: -5, y: 2)
            Capsule()
                .fill(skin.furDark.opacity(0.3))
                .frame(width: 1, height: 5)
                .offset(x: 5, y: 2)
        }
        .frame(width: 28, height: 22)
    }
}

struct KeyboardView: View {
    let theme: KeyboardTheme
    let highlighted: String?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(theme.caseColor)
                .shadow(color: .black.opacity(0.18), radius: 5, y: 3)
            RoundedRectangle(cornerRadius: 7)
                .stroke(theme.caseEdge, lineWidth: 1)

            VStack(spacing: KeyboardLayout.rowGap) {
                ForEach(KeyboardLayout.rows.indices, id: \.self) { rowIndex in
                    HStack(spacing: KeyboardLayout.rowGap) {
                        ForEach(KeyboardLayout.rows[rowIndex]) { key in
                            KeyCapView(
                                key: key,
                                theme: theme,
                                highlighted: highlighted == key.id
                            )
                        }
                    }
                }
            }
            .padding(7)
        }
    }
}

struct KeyCapView: View {
    let key: KeySpec
    let theme: KeyboardTheme
    let highlighted: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 1.8)
            .fill(highlighted ? theme.accent : theme.keyColor)
            .overlay(
                RoundedRectangle(cornerRadius: 1.8)
                    .stroke(theme.keyEdge, lineWidth: 0.35)
            )
            .overlay(
                Text(key.label)
                    .font(.system(size: 4.4, weight: .semibold, design: .rounded))
                    .foregroundStyle(highlighted ? Color.white : theme.textColor)
            )
            .frame(width: key.width, height: KeyboardLayout.rowHeight)
    }
}

struct MousePropView: View {
    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color(hex: "#fdfaf3"))
                .frame(width: 30, height: 22)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
            Ellipse()
                .fill(Color(hex: "#f3e6d4"))
                .frame(width: 23, height: 7)
                .offset(y: -8)
            Circle()
                .fill(Color(hex: "#2a2420"))
                .frame(width: 1.8, height: 1.8)
                .offset(x: -4, y: -7)
            Circle()
                .fill(Color(hex: "#2a2420"))
                .frame(width: 1.8, height: 1.8)
                .offset(x: 4, y: -7)
            Capsule()
                .fill(Color(hex: "#d9c8b3"))
                .frame(width: 2, height: 7)
                .offset(x: 14, y: 2)
                .rotationEffect(.degrees(25))
        }
        .frame(width: 34, height: 26)
    }
}

struct PlantView: View {
    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.12))
                .frame(width: 24, height: 6)
                .offset(y: 22)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: "#d69a76"))
                .frame(width: 18, height: 17)
                .offset(y: 13)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: "#b37758"))
                .frame(width: 20, height: 4)
                .offset(y: 7)
            LeafShape()
                .fill(Color(hex: "#7d9d73"))
                .frame(width: 12, height: 22)
                .rotationEffect(.degrees(-28))
                .offset(x: -6, y: -2)
            LeafShape()
                .fill(Color(hex: "#8eaf83"))
                .frame(width: 11, height: 20)
                .rotationEffect(.degrees(20))
                .offset(x: 6, y: -4)
            LeafShape()
                .fill(Color(hex: "#6c8e67"))
                .frame(width: 10, height: 19)
                .offset(y: -8)
        }
        .frame(width: 42, height: 52)
    }
}

struct LeafShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control: CGPoint(x: rect.maxX + 2, y: rect.midY)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control: CGPoint(x: rect.minX - 2, y: rect.midY)
        )
        path.closeSubpath()
        return path
    }
}

struct ClockView: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 20)) { context in
            ClockFace(date: context.date)
        }
    }
}

struct ClockFace: View {
    let date: Date

    var body: some View {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minuteAngle = Double(components.minute ?? 0) * 6
        let hourAngle = (Double(components.hour ?? 0) % 12 + Double(components.minute ?? 0) / 60) * 30

        ZStack {
            Circle()
                .fill(Color(hex: "#fbf7ef"))
                .frame(width: 26, height: 26)
                .shadow(color: .black.opacity(0.10), radius: 3, y: 2)
            Circle()
                .stroke(Color(hex: "#cbbfab"), lineWidth: 1)
                .frame(width: 26, height: 26)
            ClockHand(width: 1.4, length: 7, color: Color(hex: "#3b342c"), angle: hourAngle)
            ClockHand(width: 1, length: 9, color: Color(hex: "#766a5c"), angle: minuteAngle)
            Circle()
                .fill(Color(hex: "#e7a24b"))
                .frame(width: 2.5, height: 2.5)
        }
    }
}

struct ClockHand: View {
    let width: CGFloat
    let length: CGFloat
    let color: Color
    let angle: Double

    var body: some View {
        Capsule()
            .fill(color)
            .frame(width: width, height: length)
            .offset(y: -length / 2)
            .rotationEffect(.degrees(angle))
    }
}

struct ParticleView: View {
    let particle: Particle

    var body: some View {
        Group {
            switch particle.kind {
            case .spark:
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .shadow(color: particle.color.opacity(0.55), radius: 3)
            case .star:
                Image(systemName: "sparkle")
                    .font(.system(size: particle.size, weight: .bold))
                    .foregroundStyle(particle.color)
            case .heart:
                Image(systemName: "heart.fill")
                    .font(.system(size: particle.size, weight: .bold))
                    .foregroundStyle(particle.color)
            }
        }
    }
}
