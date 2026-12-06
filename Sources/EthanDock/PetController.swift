import AppKit
import ApplicationServices
import Combine
import CoreFoundation
import CoreGraphics
import ServiceManagement
import SwiftUI

@MainActor
final class PetController: ObservableObject {
    static let sceneSize = CGSize(width: 360, height: 280)
    static let restLeft = CGPoint(x: 160, y: 204)
    static let restRight = CGPoint(x: 200, y: 204)
    static let mouseSpot = CGPoint(x: 48, y: 224)

    private let defaults = UserDefaults.standard

    @Published var skinID: String {
        didSet { defaults.set(skinID, forKey: "skin") }
    }
    @Published var themeID: String {
        didSet { defaults.set(themeID, forKey: "theme") }
    }
    @Published var scale: Double {
        didSet {
            defaults.set(scale, forKey: "scale")
            applyScale()
        }
    }
    @Published var isPaused: Bool {
        didSet {
            defaults.set(isPaused, forKey: "paused")
            if isPaused {
                resetExpression()
                restPose()
            }
        }
    }
    @Published var idleActionsEnabled: Bool {
        didSet { defaults.set(idleActionsEnabled, forKey: "idleActions") }
    }
    @Published var particlesEnabled: Bool {
        didSet {
            defaults.set(particlesEnabled, forKey: "particles")
            if !particlesEnabled { particles.removeAll() }
        }
    }
    @Published var launchAtLogin: Bool

    @Published var eyes: EyeState = .open
    @Published var mouth: MouthState = .neutral
    @Published var gaze = CGSize.zero
    @Published var headOffset = CGSize.zero
    @Published var headAngle: Double = 0
    @Published var bodyLean: Double = 0
    @Published var bodyBob: CGFloat = 0
    @Published var tailAngle: Double = 0
    @Published var clockHour: Double = 0
    @Published var clockMinute: Double = 0
    @Published var leftPaw = PetController.restLeft
    @Published var rightPaw = PetController.restRight
    @Published var highlightedKey: String?
    @Published var particles: [Particle] = []
    @Published var mousePropOffset = CGSize.zero
    @Published var isIdle = false
    @Published var needsAccessibility = false
    @Published var hasInputMonitoring = false

    var showSettingsAction: (() -> Void)?
    private(set) weak var panel: NSPanel?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var idleTimer: Timer?
    private var lastInput = Date()
    private var idleSince = Date()
    private var lastBlink = Date()
    private var lastLife = Date()
    private var lastMouse = Date.distantPast
    private var lastKey = Date.distantPast
    private var lastExpression = Date.distantPast
    private var lastFx = Date.distantPast
    private var typingStreak = 0
    private var blinkToken = 0
    private var highlightToken = 0
    private var typingToken = 0
    private var mouseToken = 0
    private var expressionSerial = 0
    private var dragOrigin: NSPoint?
    private var isDragging = false

    var skin: CatSkin { CatSkin.by(id: skinID) }
    var theme: KeyboardTheme { KeyboardTheme.by(id: themeID) }
    var windowSize: CGSize {
        CGSize(width: Self.sceneSize.width * CGFloat(scale), height: Self.sceneSize.height * CGFloat(scale))
    }

    init() {
        let store = UserDefaults.standard
        skinID = store.string(forKey: "skin") ?? "tuxedo"
        themeID = store.string(forKey: "theme") ?? "matcha"
        scale = store.object(forKey: "scale") as? Double ?? 0.65
        isPaused = store.bool(forKey: "paused")
        idleActionsEnabled = store.object(forKey: "idleActions") as? Bool ?? true
        particlesEnabled = store.object(forKey: "particles") as? Bool ?? true
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func attach(panel: NSPanel) {
        self.panel = panel
        applyScale()
        if let x = defaults.object(forKey: "windowX") as? Double,
           let y = defaults.object(forKey: "windowY") as? Double {
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        } else if let visible = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(
                x: visible.maxX - windowSize.width - 42,
                y: visible.minY + 54
            ))
        }
        panel.ignoresMouseEvents = false
    }

    func start() {
        requestPermissions()
        refreshPermissions()
        startEventTap()
        startTimers()
    }

    func stop() {
        idleTimer?.invalidate()
        idleTimer = nil
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        eventTap = nil
        runLoopSource = nil
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // The UI reflects the real registration state below.
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func refreshPermissions() {
        needsAccessibility = !Permissions.accessibilityGranted()
        hasInputMonitoring = Permissions.inputMonitoringGranted()
        if !needsAccessibility && hasInputMonitoring && eventTap == nil {
            startEventTap()
        }
    }

    func applyScale() {
        panel?.setContentSize(NSSize(width: windowSize.width, height: windowSize.height))
    }

    func beginDragIfNeeded() {
        if dragOrigin == nil {
            dragOrigin = panel?.frame.origin
        }
        isDragging = true
        panel?.ignoresMouseEvents = false
    }

    func dragChanged(_ translation: CGSize) {
        beginDragIfNeeded()
        guard let panel, let origin = dragOrigin else { return }
        panel.setFrameOrigin(NSPoint(
            x: origin.x + translation.width,
            y: origin.y - translation.height
        ))
    }

    func endDrag() {
        isDragging = false
        dragOrigin = nil
        if let frame = panel?.frame {
            defaults.set(Double(frame.origin.x), forKey: "windowX")
            defaults.set(Double(frame.origin.y), forKey: "windowY")
        }
    }

    private func startTimers() {
        updateClock()
        lastInput = Date()
        lastBlink = Date()
        lastLife = Date()
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        if let timer = idleTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func requestPermissions() {
        if !Permissions.accessibilityGranted() {
            Permissions.requestAccessibility()
        }
        if !Permissions.inputMonitoringGranted() {
            Permissions.requestInputMonitoring()
        }
    }

    private func startEventTap() {
        guard eventTap == nil else { return }
        guard Permissions.accessibilityGranted() else {
            needsAccessibility = true
            return
        }
        guard Permissions.inputMonitoringGranted() else {
            needsAccessibility = false
            hasInputMonitoring = false
            return
        }

        let mask: CGEventMask =
            (CGEventMask(1) << CGEventType.keyDown.rawValue) |
            (CGEventMask(1) << CGEventType.mouseMoved.rawValue) |
            (CGEventMask(1) << CGEventType.leftMouseDown.rawValue) |
            (CGEventMask(1) << CGEventType.leftMouseUp.rawValue)

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            if let refcon {
                let controller = Unmanaged<PetController>.fromOpaque(refcon).takeUnretainedValue()
                Task { @MainActor in
                    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                        controller.reenableTap()
                    } else {
                        controller.handle(type: type, event: event)
                    }
                }
            }
            return Unmanaged.passUnretained(event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            needsAccessibility = true
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        if let source = runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
        needsAccessibility = false
    }

    private func reenableTap() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    private func handle(type: CGEventType, event: CGEvent) {
        if type == .keyDown {
            let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
            let flags = event.flags
            if flags.contains(.maskCommand), flags.contains(.maskAlternate), code == 1 {
                showSettingsAction?()
                return
            }
            handleKey(code)
        } else if type == .mouseMoved {
            updateMouse(NSEvent.mouseLocation)
        }
    }

    private func handleKey(_ code: Int) {
        guard !isPaused else { return }
        let now = Date()
        typingStreak = now.timeIntervalSince(lastKey) < 0.26 ? typingStreak + 1 : 1
        lastKey = now
        lastInput = now
        wake()

        if eyes == .closed || eyes == .sleepy {
            eyes = .open
        }

        if let id = MacKeyMap.id(for: code) {
            highlightedKey = id
            highlightToken += 1
            let token = highlightToken
            after(0.14) { [weak self] in
                guard let self, token == self.highlightToken else { return }
                self.highlightedKey = nil
            }

            let point = KeyboardLayout.keyPosition(for: id) ?? CGPoint(x: 180, y: 210)
            pressPaw(at: point)
            gaze = CGSize(
                width: clamp((point.x - 180) / 60, -1, 1),
                height: 0.55
            )
            headAngle = Double(gaze.width) * 2.2

            if now.timeIntervalSince(lastFx) > 0.07 {
                lastFx = now
                spawnBurst(count: 1, center: CGPoint(x: point.x, y: point.y - 8),
                           kind: .spark, spread: 10, life: 0.5)
            }
        }

        maybeTypeExpression()
        typingToken += 1
        let token = typingToken
        after(1.35) { [weak self] in
            guard let self, token == self.typingToken, !self.isPaused else { return }
            self.restPose()
        }
    }

    private func pressPaw(at point: CGPoint) {
        let left = point.x < 180
        let target = CGPoint(
            x: clamp(point.x, 118, 242),
            y: clamp(point.y, 196, 242)
        )
        withAnimation(.easeOut(duration: 0.1)) {
            if left {
                leftPaw = target
                rightPaw = Self.restRight
            } else {
                rightPaw = target
                leftPaw = Self.restLeft
            }
            bodyLean = left ? -4 : 4
        }
        after(0.22) { [weak self] in
            guard let self, !self.isDragging else { return }
            withAnimation(.easeOut(duration: 0.12)) {
                self.leftPaw = Self.restLeft
                self.rightPaw = Self.restRight
                self.bodyLean = 0
            }
        }
    }

    private func restPose() {
        withAnimation(.easeOut(duration: 0.16)) {
            leftPaw = Self.restLeft
            rightPaw = Self.restRight
            bodyLean = 0
        }
    }

    private func updateMouse(_ location: NSPoint) {
        guard !isPaused, !isDragging, let panel else { return }
        let frame = panel.frame
        let localX = location.x - frame.minX
        let localY = frame.maxY - location.y
        let scene = CGPoint(x: localX / CGFloat(scale), y: localY / CGFloat(scale))

        lastInput = Date()
        lastMouse = Date()
        isIdle = false
        eyes = .open
        mouth = .neutral

        gaze = CGSize(
            width: clamp((scene.x - 180) / 55, -1, 1),
            height: clamp((scene.y - 92) / 46, -1, 1)
        )
        headOffset = CGSize(width: gaze.width * 3.4, height: gaze.height * 2.4)
        headAngle = Double(gaze.width) * 2.4
        bodyLean = -3 + Double(gaze.width) * 1.5
        mousePropOffset = CGSize(
            width: clamp((scene.x - 180) / 40, -1, 1) * 6,
            height: clamp((scene.y - 224) / 30, -1, 1) * 4
        )
        leftPaw = CGPoint(
            x: Self.mouseSpot.x + mousePropOffset.width,
            y: Self.mouseSpot.y + mousePropOffset.height
        )
        rightPaw = Self.restRight

        updateClickThrough(scene: scene)

        mouseToken += 1
        let token = mouseToken
        after(0.5) { [weak self] in
            guard let self, token == self.mouseToken, !self.isDragging else { return }
            self.restFromMouse()
        }
    }

    private func restFromMouse() {
        withAnimation(.easeOut(duration: 0.18)) {
            leftPaw = Self.restLeft
            rightPaw = Self.restRight
            bodyLean = 0
            mousePropOffset = .zero
            headOffset = .zero
            headAngle = 0
        }
    }

    private func updateClickThrough(scene: CGPoint) {
        guard let panel else { return }
        if eventTap == nil {
            panel.ignoresMouseEvents = false
            return
        }
        let overPet =
            CGRect(x: 128, y: 42, width: 104, height: 96).contains(scene) ||
            CGRect(x: 136, y: 112, width: 88, height: 100).contains(scene) ||
            KeyboardLayout.board.contains(scene) ||
            CGRect(x: 28, y: 202, width: 52, height: 42).contains(scene)
        panel.ignoresMouseEvents = !overPet && !isDragging
    }

    private func wake() {
        guard isIdle else { return }
        isIdle = false
        eyes = .open
        mouth = .neutral
        headAngle = 0
        headOffset = .zero
        spawnBurst(count: 4, center: CGPoint(x: 180, y: 112),
                   kind: .star, spread: 34, life: 0.8)
    }

    private func tick() {
        refreshPermissions()
        updateClock()
        guard !isPaused else { return }
        let now = Date()

        if isIdle {
            if now.timeIntervalSince(idleSince) > 12 {
                wake()
            }
            return
        }

        if now.timeIntervalSince(lastInput) > 50 {
            isIdle = true
            idleSince = now
            eyes = .sleepy
            mouth = .neutral
            headAngle = 6
            headOffset = .zero
            return
        }

        if now.timeIntervalSince(lastBlink) > Double.random(in: 3.0...7.0) {
            lastBlink = now
            blink()
        }

        let typingRecently = now.timeIntervalSince(lastKey) < 2.0
        let mouseRecently = now.timeIntervalSince(lastMouse) < 1.0
        if idleActionsEnabled, !typingRecently, !mouseRecently,
           now.timeIntervalSince(lastLife) > Double.random(in: 6.0...10.0) {
            lastLife = now
            performLifeAction()
        }
    }

    private func blink() {
        guard eyes == .open else { return }
        blinkToken += 1
        let token = blinkToken
        eyes = .closed
        after(0.13) { [weak self] in
            guard let self, token == self.blinkToken, self.eyes == .closed else { return }
            self.eyes = .open
        }
    }

    private func performLifeAction() {
        switch Int.random(in: 0..<6) {
        case 0:
            withAnimation(.easeInOut(duration: 0.3)) { tailAngle = 8 }
            resetTail(after: 0.6)
            spawnBurst(count: 1, center: CGPoint(x: 300, y: 220),
                       kind: .spark, spread: 14, life: 0.6)
        case 1:
            let direction: CGFloat = Bool.random() ? -1 : 1
            withAnimation(.easeInOut(duration: 0.38)) {
                headAngle = Double(direction) * 5.5
                headOffset = CGSize(width: direction * 4, height: 0)
            }
            after(0.8) { [weak self] in
                guard let self else { return }
                withAnimation(.easeInOut(duration: 0.3)) {
                    self.headAngle = 0
                    self.headOffset = .zero
                }
            }
        case 2:
            withAnimation(.easeInOut(duration: 0.5)) { bodyBob = 2 }
            after(1.0) { [weak self] in
                withAnimation(.easeInOut(duration: 0.5)) { self?.bodyBob = 0 }
            }
        case 3:
            spawnBurst(count: 3, center: CGPoint(x: 180, y: 168),
                       kind: .spark, spread: 70, life: 1.7)
        case 4:
            yawn()
        default:
            smile()
        }
    }

    private func resetTail(after delay: TimeInterval) {
        after(delay) { [weak self] in
            withAnimation(.easeInOut(duration: 0.35)) { self?.tailAngle = 0 }
        }
    }

    private func yawn() {
        expressionSerial += 1
        eyes = .closed
        mouth = .open
        withAnimation(.easeInOut(duration: 0.4)) { headAngle = 7 }
        spawnBurst(count: 3, center: CGPoint(x: 180, y: 116),
                   kind: .star, spread: 30, life: 0.9)
        after(0.9) { [weak self] in
            guard let self, !self.isIdle, !self.isPaused else { return }
            self.eyes = .open
            self.mouth = .neutral
            withAnimation(.easeInOut(duration: 0.3)) { self.headAngle = 0 }
        }
    }

    private func smile() {
        expressionSerial += 1
        eyes = .happy
        mouth = .smile
        spawnBurst(count: 2, center: CGPoint(x: 180, y: 118),
                   kind: .heart, spread: 26, life: 0.8)
        after(0.9) { [weak self] in
            guard let self, !self.isIdle, !self.isPaused else { return }
            self.eyes = .open
            self.mouth = .neutral
        }
    }

    private func maybeTypeExpression() {
        let now = Date()
        guard !isIdle, !isPaused, now.timeIntervalSince(lastExpression) >= 0.9 else { return }
        let fast = typingStreak >= 6
        let chance = fast ? 0.12 : 0.04
        guard Double.random(in: 0..<1) < chance else { return }

        lastExpression = now
        expressionSerial += 1
        let serial = expressionSerial
        let pick = fast ? Int.random(in: 0..<4) : Int.random(in: 0..<2)

        let chosenEyes: EyeState
        let chosenMouth: MouthState
        let duration: TimeInterval
        switch pick {
        case 0:
            chosenEyes = .happy
            chosenMouth = .smile
            duration = 0.7
        case 1:
            chosenEyes = .focused
            chosenMouth = .neutral
            duration = 0.65
        case 2:
            chosenEyes = .open
            chosenMouth = .open
            duration = 0.34
        default:
            chosenEyes = .happy
            chosenMouth = .open
            duration = 0.5
        }

        eyes = chosenEyes
        mouth = chosenMouth
        if chosenEyes == .happy {
            spawnBurst(count: 1, center: CGPoint(x: 180, y: 120),
                       kind: .spark, spread: 16, life: 0.5)
        }

        after(duration) { [weak self] in
            guard let self,
                  serial == self.expressionSerial,
                  !self.isIdle,
                  !self.isPaused else { return }
            self.eyes = .open
            self.mouth = .neutral
        }
    }

    private func resetExpression() {
        expressionSerial += 1
        eyes = .open
        mouth = .neutral
    }

    private func spawnBurst(count: Int, center: CGPoint, kind: ParticleKind,
                            spread: CGFloat, life: TimeInterval) {
        guard particlesEnabled else { return }
        for _ in 0..<count {
            while particles.count > 44 {
                particles.removeFirst()
            }
            let angle = Double.random(in: 0..<(Double.pi * 2))
            let radius = spread * CGFloat(Double.random(in: 0.25...1.0))
            let x = center.x + CGFloat(cos(angle)) * radius
            let y = center.y + CGFloat(sin(angle)) * radius * 0.62
            let dx = CGFloat(cos(angle)) * CGFloat(Double.random(in: 10...32))
            let dy = -8 - CGFloat(Double.random(in: 0...24))
            let color: Color
            let size: CGFloat
            switch kind {
            case .spark:
                color = Color(hex: "#ffe3a6")
                size = CGFloat(Double.random(in: 3.5...6.5))
            case .star:
                color = Color(hex: "#fff3bf")
                size = 8
            case .heart:
                color = Color(hex: "#ff9fb4")
                size = 9
            }
            let particle = Particle(
                position: CGPoint(x: x, y: y),
                kind: kind,
                color: color,
                size: size
            )
            particles.append(particle)
            let id = particle.id
            Task { @MainActor in
                withAnimation(.easeOut(duration: life)) {
                    if let index = self.particles.firstIndex(where: { $0.id == id }) {
                        self.particles[index].offset = CGSize(width: dx, height: dy)
                        self.particles[index].opacity = 0
                        self.particles[index].scale = 0.28
                    }
                }
            }
            after(life + 0.1) { [weak self] in
                self?.particles.removeAll { $0.id == id }
            }
        }
    }

    private func updateClock() {
        let components = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let minute = Double(components.minute ?? 0) * 6
        let hour = (Double(components.hour ?? 0) % 12 + Double(components.minute ?? 0) / 60) * 30
        if clockMinute != minute { clockMinute = minute }
        if clockHour != hour { clockHour = hour }
    }

    private func clamp(_ value: CGFloat, _ lower: CGFloat, _ upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }

    private func after(_ delay: TimeInterval, _ action: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: UInt64(max(0, delay) * 1_000_000_000))
                action()
            } catch {
            }
        }
    }
}
