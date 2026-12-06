import Foundation
import SwiftUI

extension Color {
    init(hex: String) {
        let raw = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: raw).scanHexInt64(&value)

        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double

        if raw.count == 8 {
            alpha = Double((value >> 24) & 0xFF) / 255.0
            red = Double((value >> 16) & 0xFF) / 255.0
            green = Double((value >> 8) & 0xFF) / 255.0
            blue = Double(value & 0xFF) / 255.0
        } else {
            alpha = 1
            red = Double((value >> 16) & 0xFF) / 255.0
            green = Double((value >> 8) & 0xFF) / 255.0
            blue = Double(value & 0xFF) / 255.0
        }

        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

struct CatSkin: Identifiable {
    let id: String
    let name: String
    let fur: Color
    let furDark: Color
    let chest: Color
    let earInner: Color
    let eye: Color
    let nose: Color
    let paw: Color

    static let all: [CatSkin] = [
        CatSkin(id: "tuxedo", name: "燕尾服",
                fur: Color(hex: "#26262b"), furDark: Color(hex: "#131316"),
                chest: Color(hex: "#f8f2e7"), earInner: Color(hex: "#3d2c32"),
                eye: Color(hex: "#8fb787"), nose: Color(hex: "#d98c96"),
                paw: Color(hex: "#fffaf1")),
        CatSkin(id: "midnight", name: "午夜黑",
                fur: Color(hex: "#29292e"), furDark: Color(hex: "#141416"),
                chest: Color(hex: "#303035"), earInner: Color(hex: "#3b2c31"),
                eye: Color(hex: "#f6bc45"), nose: Color(hex: "#d98690"),
                paw: Color(hex: "#fff9ee")),
        CatSkin(id: "mochi", name: "麻薯白",
                fur: Color(hex: "#f1e5d3"), furDark: Color(hex: "#dfd0ba"),
                chest: Color(hex: "#fffaf2"), earInner: Color(hex: "#e6b6b4"),
                eye: Color(hex: "#78a7bf"), nose: Color(hex: "#d98f9a"),
                paw: Color(hex: "#fffaf2")),
        CatSkin(id: "tiger", name: "虎斑橘",
                fur: Color(hex: "#da8d4d"), furDark: Color(hex: "#bc6c33"),
                chest: Color(hex: "#f6e6cf"), earInner: Color(hex: "#b96c6b"),
                eye: Color(hex: "#e8ba4e"), nose: Color(hex: "#cf7d7e"),
                paw: Color(hex: "#fff3e2")),
        CatSkin(id: "smoky", name: "雾灰",
                fur: Color(hex: "#79777e"), furDark: Color(hex: "#5a585f"),
                chest: Color(hex: "#bab6ad"), earInner: Color(hex: "#8a6a6e"),
                eye: Color(hex: "#9bc7b1"), nose: Color(hex: "#c48d95"),
                paw: Color(hex: "#ddd8ce")),
        CatSkin(id: "calico", name: "三花",
                fur: Color(hex: "#f2e8d6"), furDark: Color(hex: "#e3d5be"),
                chest: Color(hex: "#fbf4e8"), earInner: Color(hex: "#e6b7b0"),
                eye: Color(hex: "#daa33e"), nose: Color(hex: "#d98f97"),
                paw: Color(hex: "#fffaf0"))
    ]

    static func by(id: String) -> CatSkin {
        all.first { $0.id == id } ?? all[0]
    }
}

struct KeyboardTheme: Identifiable {
    let id: String
    let name: String
    let caseColor: Color
    let caseEdge: Color
    let keyColor: Color
    let keyEdge: Color
    let textColor: Color
    let accent: Color

    static let all: [KeyboardTheme] = [
        KeyboardTheme(id: "matcha", name: "抹茶",
                      caseColor: Color(hex: "#c9d5c1"), caseEdge: Color(hex: "#aebba6"),
                      keyColor: Color(hex: "#f6f9f1"), keyEdge: Color(hex: "#dbe4d3"),
                      textColor: Color(hex: "#53604c"), accent: Color(hex: "#dfa05c")),
        KeyboardTheme(id: "cream", name: "奶油",
                      caseColor: Color(hex: "#e9e2d5"), caseEdge: Color(hex: "#cbbfab"),
                      keyColor: Color(hex: "#fbf7ef"), keyEdge: Color(hex: "#ded4c4"),
                      textColor: Color(hex: "#71685d"), accent: Color(hex: "#e7a24b")),
        KeyboardTheme(id: "midnight", name: "午夜",
                      caseColor: Color(hex: "#29292f"), caseEdge: Color(hex: "#121216"),
                      keyColor: Color(hex: "#3a3a42"), keyEdge: Color(hex: "#1f1f24"),
                      textColor: Color(hex: "#ded8cb"), accent: Color(hex: "#e9a552")),
        KeyboardTheme(id: "sakura", name: "樱花",
                      caseColor: Color(hex: "#efd8dc"), caseEdge: Color(hex: "#d8bbc2"),
                      keyColor: Color(hex: "#fff8f8"), keyEdge: Color(hex: "#ead7d9"),
                      textColor: Color(hex: "#7c5a61"), accent: Color(hex: "#e58e9f")),
        KeyboardTheme(id: "ocean", name: "海盐",
                      caseColor: Color(hex: "#c6d9e1"), caseEdge: Color(hex: "#a5bdc7"),
                      keyColor: Color(hex: "#f4fafb"), keyEdge: Color(hex: "#d7e6ea"),
                      textColor: Color(hex: "#4a626c"), accent: Color(hex: "#67a3ba"))
    ]

    static func by(id: String) -> KeyboardTheme {
        all.first { $0.id == id } ?? all[0]
    }
}

enum EyeState {
    case open, closed, happy, sleepy, focused
}

enum MouthState {
    case neutral, smile, open
}

enum ParticleKind {
    case spark, star, heart
}

struct Particle: Identifiable {
    let id = UUID()
    var position: CGPoint
    var kind: ParticleKind
    var color: Color
    var size: CGFloat
    var offset: CGSize = .zero
    var opacity: Double = 1
    var scale: CGFloat = 1

    init(position: CGPoint, kind: ParticleKind, color: Color, size: CGFloat) {
        self.position = position
        self.kind = kind
        self.color = color
        self.size = size
    }
}

struct KeySpec: Identifiable {
    let id: String
    let label: String
    let width: CGFloat
}

enum KeyboardLayout {
    static let rowHeight: CGFloat = 9
    static let rowGap: CGFloat = 2
    static let board = CGRect(x: 55, y: 195, width: 250, height: 66)

    static let rows: [[KeySpec]] = [
        [KeySpec(id: "space", label: "", width: 112)],
        letters("ZXCVBNM"),
        letters("ASDFGHJKL"),
        letters("QWERTYUIOP"),
        numbers()
    ]

    static func keyPosition(for id: String) -> CGPoint? {
        let padding: CGFloat = 7
        let contentWidth = board.width - padding * 2
        for (rowIndex, row) in rows.enumerated() {
            let total = row.reduce(CGFloat.zero) { $0 + $1.width } + CGFloat(max(0, row.count - 1)) * rowGap
            var x = board.minX + padding + (contentWidth - total) / 2
            let y = board.minY + padding + CGFloat(rowIndex) * (rowHeight + rowGap) + rowHeight / 2
            for key in row {
                if key.id == id {
                    return CGPoint(x: x + key.width / 2, y: y)
                }
                x += key.width + rowGap
            }
        }
        return nil
    }

    private static func letters(_ text: String) -> [KeySpec] {
        text.map { KeySpec(id: String($0), label: String($0), width: 18) }
    }

    private static func numbers() -> [KeySpec] {
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
            .map { KeySpec(id: $0, label: $0, width: 18) }
    }
}

enum MacKeyMap {
    static let ids: [Int: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G",
        6: "Z", 7: "X", 8: "C", 9: "V", 11: "B",
        12: "Q", 13: "W", 14: "E", 15: "R", 16: "Y", 17: "T",
        18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5",
        25: "9", 26: "7", 28: "8", 29: "0",
        31: "O", 32: "U", 34: "I", 35: "P",
        37: "L", 38: "J", 40: "K",
        45: "N", 46: "M",
        49: "space"
    ]

    static func id(for keyCode: Int) -> String? {
        ids[keyCode]
    }
}
