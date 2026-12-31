import CoreGraphics
import Foundation

enum KeyboardActivity {
    static func isRecent(keyboard: Double, pointer: Double) -> Bool {
        keyboard < 30 && keyboard < pointer
    }

    static func shouldMove(keyboard: Double, pointer: Double, sinceMove: Double) -> Bool {
        isRecent(keyboard: keyboard, pointer: pointer) && keyboard >= 2 && pointer >= 480 && sinceMove >= 480
    }
}

enum PointerSafety {
    static func passive(role: String, actions: [String]) -> Bool {
        guard !actions.contains("AXPress"), !actions.contains("AXPick"), !actions.contains("AXConfirm") else { return false }
        switch role {
        case "AXStaticText", "AXGroup", "AXScrollArea", "AXWebArea", "AXSplitGroup", "AXLayoutArea", "AXWindow":
            return true
        default:
            return false
        }
    }

    static func destination(candidate: () -> CGPoint, isSafe: (CGPoint) -> Bool) -> CGPoint? {
        for _ in 0..<12 {
            let point = candidate()
            if isSafe(point) { return point }
        }
        return nil
    }
}
