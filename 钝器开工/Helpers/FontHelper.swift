import SwiftUI

// MARK: - Font 扩展：支持中英文衬线体

extension Font {
    /// 衬线字体名称（宋体-简），iOS 内置
    private static let serifFamily = "Songti SC"

    /// 返回适配当前语言与衬线偏好的字体（Dynamic Type）
    static func appFont(_ style: Font.TextStyle = .body, useSerif: Bool) -> Font {
        if useSerif {
            let textStyle = Self.uiTextStyle(for: style)
            let baseSize = UIFont.preferredFont(forTextStyle: textStyle).pointSize
            // 使用 UIFont 创建宋体，支持 Dynamic Type 缩放
            if let uiFont = UIFont(name: serifFamily, size: baseSize) {
                let scaledFont = UIFontMetrics(forTextStyle: textStyle).scaledFont(for: uiFont)
                return Font(scaledFont)
            }
            // fallback：若 Songti SC 不可用，使用系统衬线设计
            return .system(style, design: .serif)
        }
        return .system(style, design: .default)
    }

    /// 自定义字号版本（固定字号）
    static func appFont(size: CGFloat, weight: Font.Weight = .regular, useSerif: Bool) -> Font {
        if useSerif {
            // 使用 UIFont + 字体描述符添加 weight trait，
            // 避免 .custom().weight() 链式调用在缺少对应 weight 变体时回退到系统字体
            if let uiFont = UIFont(name: serifFamily, size: size) {
                let descriptor = uiFont.fontDescriptor.addingAttributes([
                    .traits: [UIFontDescriptor.TraitKey.weight: weight.uiFontWeight]
                ])
                return Font(UIFont(descriptor: descriptor, size: size))
            }
            return .system(size: size, weight: weight, design: .serif)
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

// MARK: - Font.Weight → UIFont.Weight 映射

private extension Font.Weight {
    var uiFontWeight: UIFont.Weight {
        switch self {
        case .ultraLight: return .ultraLight
        case .thin:       return .thin
        case .light:      return .light
        case .regular:    return .regular
        case .medium:     return .medium
        case .semibold:   return .semibold
        case .bold:       return .bold
        case .heavy:      return .heavy
        case .black:      return .black
        default:          return .regular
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
