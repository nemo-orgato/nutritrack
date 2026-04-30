import SwiftUI
import UIKit

enum AppColor {
    static let bg = Color(red: 13/255, green: 15/255, blue: 20/255)
    static let card = Color(red: 22/255, green: 25/255, blue: 32/255)
    static let card2 = Color(red: 29/255, green: 32/255, blue: 40/255)
    static let border = Color(red: 42/255, green: 45/255, blue: 56/255)
    static let accent = Color(red: 249/255, green: 115/255, blue: 22/255)
    static let accent2 = Color(red: 251/255, green: 146/255, blue: 60/255)
    static let green = Color(red: 34/255, green: 197/255, blue: 94/255)
    static let red = Color(red: 239/255, green: 68/255, blue: 68/255)
    static let blue = Color(red: 96/255, green: 165/255, blue: 250/255)
    static let purple = Color(red: 167/255, green: 139/255, blue: 250/255)
    static let text = Color(red: 241/255, green: 245/255, blue: 249/255)
    static let muted = Color(red: 100/255, green: 116/255, blue: 139/255)
    static let muted2 = Color(red: 148/255, green: 163/255, blue: 184/255)
    static let fatMacro = Color(red: 251/255, green: 146/255, blue: 60/255)
}

enum AppFont {
    private static let sora = "Sora"
    private static let dm = "DM Mono"

    static func sora(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let name: String = {
            switch weight {
            case .bold, .heavy: return "Sora-Bold"
            case .semibold, .medium: return "Sora-SemiBold"
            default: return "Sora-Regular"
            }
        }()
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: weight, design: .rounded)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let name: String = {
            switch weight {
            case .semibold, .bold, .heavy: return "DMMono-Medium"
            default: return "DMMono-Regular"
            }
        }()
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: weight, design: .monospaced)
    }
}
