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
    var currentLanguage: String = "zh" { didSet { save() } }
    var useSerifFont: Bool = true     { didSet { save() } }
    var themeKey: String = "warm_paper" { didSet { save() } }

    /// 切换主题：只需更改 key，颜色自动从 computed 属性推导
    func switchTheme(to key: String) {
        guard key != themeKey else { return }
        themeKey = key  // didSet 自动 save
    }

    // ── 颜色 computed 从 themeKey，任何视图访问时自动追踪 themeKey ──
    var backgroundColor: Color     { Self.buildColors(for: themeKey).backgroundColor }
    var primaryColor: Color        { Self.buildColors(for: themeKey).primaryColor }
    var textColor: Color           { Self.buildColors(for: themeKey).textColor }
    var cardBackgroundColor: Color { Self.buildColors(for: themeKey).cardBackgroundColor }
    var secondaryTextColor: Color  { Self.buildColors(for: themeKey).secondaryTextColor }

    init() {
        // themeKey 必须最先设置，否则 currentLanguage 的 didSet { save() }
        // 会把默认 themeKey 写入 UserDefaults 覆盖用户已保存的主题。
        let storedLang = UserDefaults.standard.string(forKey: "appLanguage") ?? "zh"
        let storedSerif = UserDefaults.standard.object(forKey: "useSerifFont") as? Bool ?? true
        let storedKey = UserDefaults.standard.string(forKey: "themeKey") ?? Self.warmPaperKey

        self.themeKey = storedKey           // 先设 themeKey，无 didSet
        self.currentLanguage = storedLang   // didSet → save（themeKey 正确）
        self.useSerifFont = storedSerif     // didSet → save（全部正确）
    }

    private func save() {
        let ud = UserDefaults.standard
        ud.set(currentLanguage, forKey: "appLanguage")
        ud.set(useSerifFont, forKey: "useSerifFont")
        ud.set(themeKey, forKey: "themeKey")
    }

    private static func buildColors(for key: String) -> AppThemeColors {
        themeMap[key]?.colors ?? defaultColors
    }

    // ── 便捷标记 ──
    /// 所有使用浅色文字的主题（背景较深）
    private static let darkThemeKeys: Set<String> = ["slate_blue", midnightKey, "teal_mist"]
    var isDarkTheme: Bool { Self.darkThemeKeys.contains(themeKey) }

    /// 按钮文字色：始终与 primaryColor 形成良好对比
    var buttonTextColor: Color { .white }

    // ── 主题列表 ──
    static var allThemes: [AppThemePreset] { [warmPaper, sageGreen, mistBlue, slateBlue, midnight, tealMist] }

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
        "开始":              ["zh": "开始",              "en": "Start"],
        "在做什么？":         ["zh": "在做什么？",         "en": "What are you working on?"],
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
        "新建标签":           ["zh": "新建标签",           "en": "New Tag"],
        "编辑标签":           ["zh": "编辑标签",           "en": "Edit Tag"],
        "标签名称":           ["zh": "标签名称",           "en": "Tag Name"],
        "英文名（可选）":     ["zh": "英文名（可选）",     "en": "English Name (optional)"],
        "颜色":              ["zh": "颜色",              "en": "Color"],
        "确定删除标签":       ["zh": "确定删除标签",       "en": "Delete tag"],
        "关联的已完成会话不受影响": ["zh": "关联的已完成会话不受影响", "en": "Completed sessions are unaffected"],
        "回顾":              ["zh": "回顾",              "en": "Review"],
        "计划":              ["zh": "计划",              "en": "Plan"],
        "状态":              ["zh": "状态",              "en": "Status"],
        "结束任务":          ["zh": "结束任务",           "en": "Finish"],
        "所有任务":          ["zh": "所有任务",           "en": "All Tasks"],
        "任务集名称":        ["zh": "任务集名称",         "en": "Group Name"],
        "新建任务集":        ["zh": "新建任务集",         "en": "New Group"],
        "还没有计划":        ["zh": "还没有计划",         "en": "No plans yet"],
        "提前规划任务，开工前查看清单": ["zh": "提前规划任务，开工前查看清单", "en": "Plan ahead, check your list before starting"],
        "置顶":              ["zh": "置顶",              "en": "Pin"],
        "归档":              ["zh": "归档",              "en": "Archive"],
        "输入任务…":         ["zh": "输入任务…",          "en": "Enter a task…"],
        "添加计划":          ["zh": "添加计划",           "en": "Add Plan"],
        "钝器开工":          ["zh": "钝器开工",           "en": "Blunt Forge"],
        "天":                ["zh": "天",                "en": "day"],
        "坚持":              ["zh": "坚持",              "en": "Streak"],
        "默认":              ["zh": "默认",              "en": "Default"],
        "新建任务夹":         ["zh": "新建任务夹",         "en": "New Folder"],
        "任务夹名称":         ["zh": "任务夹名称",         "en": "Folder Name"],
        "任务夹管理":         ["zh": "任务夹管理",         "en": "Folder Management"],
        "项":                ["zh": "项",                "en": "items"],
        "编辑":              ["zh": "编辑",              "en": "Edit"],
        "移动到…":           ["zh": "移动到…",           "en": "Move to…"],
        "移动到任务夹":       ["zh": "移动到任务夹",       "en": "Move to Folder"],
        "移出文件夹":         ["zh": "移出文件夹",         "en": "Remove from Folder"],
        "任务移出所有文件夹，不归属于任何任务夹": ["zh": "任务移出所有文件夹，不归属于任何任务夹", "en": "Task removed from all folders"],
        "记一句复盘…":       ["zh": "记一句复盘…",        "en": "Write a reflection…"],
        "选择标签":          ["zh": "选择标签",           "en": "Select Tag"],
        "无标签":            ["zh": "无标签",             "en": "No Tag"],
    ]

    // ══════════════════════════════════════════
    // MARK: - 主题预设
    // ══════════════════════════════════════════
    static let warmPaperKey = "warm_paper"
    static let midnightKey = "midnight"

    // 背景色直接使用反馈附录中的精确颜色，不再使用浅色 tint
    // 亮色主题
    private static let warmPaper = AppThemePreset(key: warmPaperKey, nameZh: "温暖纸色", nameEn: "Warm Paper", descriptionZh: "阅读舒适", descriptionEn: "Comfortable reading",
        colors: AppThemeColors(backgroundColor: Color(hex: "F3E9D2"), primaryColor: Color(hex: "8B7355"), textColor: Color(hex: "1A1A1A"), cardBackgroundColor: Color(hex: "F8F3E6"), secondaryTextColor: Color(hex: "888888")))
    private static let sageGreen = AppThemePreset(key: "sage_green", nameZh: "鼠尾草绿", nameEn: "Sage Green", descriptionZh: "抗疲劳", descriptionEn: "Anti-fatigue",
        colors: AppThemeColors(backgroundColor: Color(hex: "A3B18A"), primaryColor: Color(hex: "5C7A4A"), textColor: Color(hex: "1A1A1A"), cardBackgroundColor: Color(hex: "F0F3EB"), secondaryTextColor: Color(hex: "888888")))
    private static let mistBlue = AppThemePreset(key: "mist_blue", nameZh: "雾蓝", nameEn: "Mist Blue", descriptionZh: "创作输出", descriptionEn: "Creative output",
        colors: AppThemeColors(backgroundColor: Color(hex: "B7C9D6"), primaryColor: Color(hex: "5A7A9A"), textColor: Color(hex: "1A1A1A"), cardBackgroundColor: Color(hex: "EDF2F5"), secondaryTextColor: Color(hex: "888888")))
    // 深色主题 — 必须用 Color(hex:) 而非 .white，后者在 dark colorScheme 下有 bug
    private static let slateBlue = AppThemePreset(key: "slate_blue", nameZh: "深蓝灰", nameEn: "Slate Blue", descriptionZh: "理性分析", descriptionEn: "Analytical focus",
        colors: AppThemeColors(backgroundColor: Color(hex: "34495E"), primaryColor: Color(hex: "6B8FA3"), textColor: Color(hex: "FFFFFF"), cardBackgroundColor: Color(hex: "3D566E"), secondaryTextColor: Color(hex: "BCC8D4")))
    private static let midnight = AppThemePreset(key: midnightKey, nameZh: "午夜蓝", nameEn: "Midnight Blue", descriptionZh: "夜间沉浸", descriptionEn: "Night immersion",
        colors: AppThemeColors(backgroundColor: Color(hex: "1E2A38"), primaryColor: Color(hex: "6B8FA3"), textColor: Color(hex: "FFFFFF"), cardBackgroundColor: Color(hex: "2A3A4A"), secondaryTextColor: Color(hex: "BCC8D4")))
    private static let tealMist = AppThemePreset(key: "teal_mist", nameZh: "低饱和蓝绿", nameEn: "Teal Mist", descriptionZh: "万能心流", descriptionEn: "Universal flow",
        colors: AppThemeColors(backgroundColor: Color(hex: "52796F"), primaryColor: Color(hex: "7BAF9E"), textColor: Color(hex: "FFFFFF"), cardBackgroundColor: Color(hex: "5F8A7D"), secondaryTextColor: Color(hex: "C4D4CC")))

    private static let themeMap: [String: AppThemePreset] = {
        var m: [String: AppThemePreset] = [:]
        for t in allThemes { m[t.key] = t }
        return m
    }()
    private static let defaultColors = warmPaper.colors
}
