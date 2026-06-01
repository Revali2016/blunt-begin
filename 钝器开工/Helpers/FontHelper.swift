import SwiftUI

// MARK: - Font 扩展：支持中英文衬线体

extension Font {
    /// 衬线字体查找：中文衬线优先 → 英文衬线兜底 → 系统字体
    /// 使用 UIFont.familyNames 检测（比 UIFont(name:size:) 更可靠适配中文字体名）
    private static let serifFamily: String = {
        let available = Set(UIFont.familyNames)

        // 中文衬线优先
        for family in ["Songti SC", "STSong", "Songti TC"] {
            if available.contains(family),
               let name = UIFont.fontNames(forFamilyName: family).first {
                print("[FontHelper] ✅ 衬线字体: \(family) → \(name)")
                return name
            }
        }

        // 英文衬线兜底
        for family in ["Times New Roman", "Georgia", "Palatino"] {
            if available.contains(family),
               let name = UIFont.fontNames(forFamilyName: family).first {
                print("[FontHelper] ⚠️ 无中文衬线，使用英文衬线: \(family) → \(name)")
                return name
            }
        }

        // 最终兜底：系统字体（中文无衬线效果）
        print("[FontHelper] ❌ 无可用衬线字体，回退系统字体")
        return UIFont.systemFont(ofSize: 17).fontName
    }()

    /// 返回适配当前语言与衬线偏好的字体（Dynamic Type）
    static func appFont(_ style: Font.TextStyle = .body, useSerif: Bool) -> Font {
        if useSerif {
            let baseSize = UIFont.preferredFont(forTextStyle: Self.uiTextStyle(for: style)).pointSize
            return .custom(serifFamily, size: baseSize, relativeTo: style)
        }
        return .system(style, design: .default)
    }

    /// 自定义字号版本（固定字号）
    static func appFont(size: CGFloat, weight: Font.Weight = .regular, useSerif: Bool) -> Font {
        if useSerif {
            return .custom(serifFamily, fixedSize: size)
        }
        return .system(size: size, weight: weight, design: .default)
    }

    /// 将 SwiftUI Font.TextStyle 映射到 UIFont.TextStyle
    private static func uiTextStyle(for style: Font.TextStyle) -> UIFont.TextStyle {
        switch style {
        case .largeTitle:   return .largeTitle
        case .title:        return .title1
        case .title2:       return .title2
        case .title3:       return .title3
        case .headline:     return .headline
        case .subheadline:  return .subheadline
        case .body:         return .body
        case .callout:      return .callout
        case .caption:      return .caption1
        case .caption2:     return .caption2
        case .footnote:     return .footnote
        @unknown default:   return .body
        }
    }
}

// MARK: - View 扩展：便捷衬线体修饰器

extension View {
    var appFont: some View {
        modifier(AppFontModifier())
    }
}

struct AppFontModifier: ViewModifier {
    @Environment(LocalizationManager.self) var lm

    func body(content: Content) -> some View {
        content
            .font(.appFont(.body, useSerif: lm.useSerifFont))
    }
}
