import SwiftUI

/// 单个背景主题的配色定义
struct AppThemeColors {
    let backgroundColor: Color
    let primaryColor: Color
    let textColor: Color
    let cardBackgroundColor: Color
    let secondaryTextColor: Color
}

/// 预设主题元数据（标识 + 显示名 + 描述 + 配色）
struct AppThemePreset: Identifiable {
    let key: String
    let nameZh: String
    let nameEn: String
    let descriptionZh: String
    let descriptionEn: String
    let colors: AppThemeColors

    var id: String { key }
}

/// 语言管理器：管理中英文切换、字体偏好、背景主题
@Observable
final class LocalizationManager {
    // ── 持久化属性 ──
    var currentLanguage: String { didSet { save() } }
    var useSerifFont: Bool = true  { didSet { save() } }
    var themeKey: String = "warm_paper"

    /// 切换主题：避免 @Observable didSet 中嵌套 withMutation 导致视图不更新
    func switchTheme(to key: String) {
        guard key != themeKey else { return }
        themeKey = key
        updateColors()
        save()
    }

    // ── 直接存储的颜色值（非 computed），确保 @Observable 追踪 ──
    private(set) var backgroundColor: Color = Color(hex: "F3E9D2")
    private(set) var primaryColor: Color = Color(hex: "8B7355")
    private(set) var textColor: Color = Color(hex: "2C3E50")
    private(set) var cardBackgroundColor: Color = .white
    private(set) var secondaryTextColor: Color = Color(hex: "999999")

    init() {
        // 重要：必须按此顺序初始化，因为 currentLanguage 和 useSerifFont 的 didSet 会触发 save()，
        // save() 会将 themeKey 一起写入 UserDefaults。确保 themeKey 在最后一次 save() 之前已恢复。
        let storedLang = UserDefaults.standard.string(forKey: "appLanguage") ?? "zh"
        let storedSerif = UserDefaults.standard.object(forKey: "useSerifFont") as? Bool ?? true
        let storedKey = UserDefaults.standard.string(forKey: "themeKey") ?? Self.warmPaperKey

        self.currentLanguage = storedLang   // 1. 必须首先设（无默认值），didSet → save（themeKey 此时为默认值）
        self.themeKey = storedKey           // 2. 无 didSet，在下次 save 前恢复正确值
        self.useSerifFont = storedSerif     // 3. didSet → save（此时所有值均正确）
        updateColors()                      // 4. 所有 stored property 就绪，可安全调用
    }

    private func save() {
        let ud = UserDefaults.standard
        ud.set(currentLanguage, forKey: "appLanguage")
        ud.set(useSerifFont, forKey: "useSerifFont")
        ud.set(themeKey, forKey: "themeKey")
    }

    // ── 颜色更新 ──
    private func updateColors() {
        let c = Self.buildColors(for: themeKey)
        backgroundColor = c.backgroundColor
        primaryColor = c.primaryColor
        textColor = c.textColor
        cardBackgroundColor = c.cardBackgroundColor
        secondaryTextColor = c.secondaryTextColor
    }

    private static func buildColors(for key: String) -> AppThemeColors {
        themeMap[key]?.colors ?? defaultColors
    }

    // ── 便捷标记 ──
    /// 所有使用浅色文字的主题（背景较深）
    private static let darkThemeKeys: Set<String> = ["slate_blue", midnightKey, "teal_mist"]
    var isDarkTheme: Bool { Self.darkThemeKeys.contains(themeKey) }

    // ── 主题列表 ──
    static var allThemes: [AppThemePreset] { [warmPaper, slateBlue, sageGreen, mistBlue, midnight, tealMist] }

    func displayName(forThemeKey key: String) -> String {
        guard let t = Self.themeMap[key] else { return key }
        return currentLanguage == "zh" ? t.nameZh : t.nameEn
    }

    // ── 本地文字典 ──
    func localized(_ key: String) -> String {
        Self.dict[key]?[currentLanguage] ?? key
    }

    // ══════════════════════════════════════════
    // MARK: - 中英文字符串
    // ══════════════════════════════════════════
    private static let dict: [String: [String: String]] = [
        "开工":              ["zh": "开工",              "en": "Start"],
        "在做什么？":         ["zh": "在做什么？",         "en": "What are you working on?"],
        "开始":              ["zh": "开始",              "en": "Begin"],
        "完成":              ["zh": "完成",              "en": "Done"],
        "暂停":              ["zh": "暂停",              "en": "Pause"],
        "继续":              ["zh": "继续",              "en": "Resume"],
        "复工":              ["zh": "复工",              "en": "Restart"],
        "今日流水":           ["zh": "今日流水",           "en": "Today's Flow"],
        "这个属于？":         ["zh": "这个属于？",         "en": "What category?"],
        "跳过，直接完成":     ["zh": "跳过，直接完成",     "en": "Skip & Finish"],
        "继续开工":           ["zh": "继续开工",           "en": "Continue Working"],
        "设置":              ["zh": "设置",              "en": "Settings"],
        "历史":              ["zh": "历史",              "en": "History"],
        "语言":              ["zh": "语言",              "en": "Language"],
        "中文":              ["zh": "中文",              "en": "Chinese"],
        "字体":              ["zh": "字体",              "en": "Font"],
        "衬线体":            ["zh": "衬线体",            "en": "Serif"],
        "系统体":            ["zh": "系统体",            "en": "System"],
        "背景主题":           ["zh": "背景主题",           "en": "Background Theme"],
        "标签管理":           ["zh": "标签管理",           "en": "Tag Management"],
        "添加标签":           ["zh": "添加标签",           "en": "Add Tag"],
        "预设":              ["zh": "预设",              "en": "Preset"],
        "今天还没有开工":     ["zh": "今天还没有开工",     "en": "No sessions yet today"],
        "今天":              ["zh": "今天",              "en": "Today"],
        "昨天":              ["zh": "昨天",              "en": "Yesterday"],
        "分钟":              ["zh": "分钟",              "en": "min"],
        "小时":              ["zh": "小时",              "en": "hr"],
        "删除":              ["zh": "删除",              "en": "Delete"],
        "添加":              ["zh": "添加",              "en": "Add"],
        "取消":              ["zh": "取消",              "en": "Cancel"],
        "保存":              ["zh": "保存",              "en": "Save"],
        "请输入标签名称":     ["zh": "请输入标签名称",     "en": "Enter tag name"],
        "总计":              ["zh": "总计",              "en": "Total"],
        "温暖纸色":           ["zh": "温暖纸色",           "en": "Warm Paper"],
        "深蓝灰":             ["zh": "深蓝灰",             "en": "Slate Blue"],
        "鼠尾草绿":           ["zh": "鼠尾草绿",           "en": "Sage Green"],
        "雾蓝":              ["zh": "雾蓝",              "en": "Mist Blue"],
        "午夜蓝":             ["zh": "午夜蓝",             "en": "Midnight Blue"],
        "低饱和蓝绿":         ["zh": "低饱和蓝绿",         "en": "Teal Mist"],
    ]

    // ══════════════════════════════════════════
    // MARK: - 主题预设
    // ══════════════════════════════════════════
    static let warmPaperKey = "warm_paper"
    static let midnightKey = "midnight"

    // 背景色直接使用反馈附录中的精确颜色，不再使用浅色 tint
    private static let warmPaper = AppThemePreset(key: warmPaperKey, nameZh: "温暖纸色", nameEn: "Warm Paper", descriptionZh: "阅读舒适", descriptionEn: "Comfortable reading",
        colors: AppThemeColors(backgroundColor: Color(hex: "F3E9D2"), primaryColor: Color(hex: "8B7355"), textColor: Color(hex: "2C3E50"), cardBackgroundColor: .white, secondaryTextColor: Color(hex: "999999")))
    private static let slateBlue = AppThemePreset(key: "slate_blue", nameZh: "深蓝灰", nameEn: "Slate Blue", descriptionZh: "理性分析", descriptionEn: "Analytical focus",
        colors: AppThemeColors(backgroundColor: Color(hex: "34495E"), primaryColor: Color(hex: "6B8FA3"), textColor: Color(hex: "F0F0F0"), cardBackgroundColor: Color(hex: "3D566E"), secondaryTextColor: Color(hex: "8899AA")))
    private static let sageGreen = AppThemePreset(key: "sage_green", nameZh: "鼠尾草绿", nameEn: "Sage Green", descriptionZh: "抗疲劳", descriptionEn: "Anti-fatigue",
        colors: AppThemeColors(backgroundColor: Color(hex: "A3B18A"), primaryColor: Color(hex: "5C7A4A"), textColor: Color(hex: "2C3E50"), cardBackgroundColor: .white, secondaryTextColor: Color(hex: "999999")))
    private static let mistBlue = AppThemePreset(key: "mist_blue", nameZh: "雾蓝", nameEn: "Mist Blue", descriptionZh: "创作输出", descriptionEn: "Creative output",
        colors: AppThemeColors(backgroundColor: Color(hex: "B7C9D6"), primaryColor: Color(hex: "5A7A9A"), textColor: Color(hex: "2C3E50"), cardBackgroundColor: .white, secondaryTextColor: Color(hex: "999999")))
    private static let midnight = AppThemePreset(key: midnightKey, nameZh: "午夜蓝", nameEn: "Midnight Blue", descriptionZh: "夜间沉浸", descriptionEn: "Night immersion",
        colors: AppThemeColors(backgroundColor: Color(hex: "1E2A38"), primaryColor: Color(hex: "6B8FA3"), textColor: Color(hex: "F0F0F0"), cardBackgroundColor: Color(hex: "2A3A4A"), secondaryTextColor: Color(hex: "8899AA")))
    private static let tealMist = AppThemePreset(key: "teal_mist", nameZh: "低饱和蓝绿", nameEn: "Teal Mist", descriptionZh: "万能心流", descriptionEn: "Universal flow",
        colors: AppThemeColors(backgroundColor: Color(hex: "52796F"), primaryColor: Color(hex: "7BAF9E"), textColor: Color(hex: "F0F0F0"), cardBackgroundColor: Color(hex: "5F8A7D"), secondaryTextColor: Color(hex: "8899AA")))

    private static let themeMap: [String: AppThemePreset] = {
        var m: [String: AppThemePreset] = [:]
        for t in allThemes { m[t.key] = t }
        return m
    }()
    private static let defaultColors = warmPaper.colors
}
