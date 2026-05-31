import SwiftUI

// MARK: - Font 扩展：支持中英文衬线体

extension Font {
    /// 返回适配当前语言与衬线偏好的字体
    static func appFont(_ style: Font.TextStyle = .body, useSerif: Bool) -> Font {
        if useSerif {
            let baseSize = UIFont.preferredFont(forTextStyle: Self.uiTextStyle(for: style)).pointSize
            return .custom("Songti SC", size: baseSize, relativeTo: style)
        }
        return .system(style, design: .default)
    }

    /// 自定义字号版本
    static func appFont(size: CGFloat, weight: Font.Weight = .regular, useSerif: Bool) -> Font {
        if useSerif {
            return .custom("Songti SC", fixedSize: size).weight(weight)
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
// 注意：.fontDesign(.serif) 只影响拉丁字符，中文衬线需显式指定 Songti SC。
// 所有视图应优先使用 Font.appFont(style:useSerif:) 或 Font.appFont(size:weight:useSerif:)，
// 该便捷修饰器仅作为 body 层级后备。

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
