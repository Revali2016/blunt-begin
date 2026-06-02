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

    /// 语言选项：显示名 → 代码
    static let languageOptions: [(label: String, code: String)] = [
        ("中文", "zh"),
        ("English", "en"),
        ("日本語", "ja"),
        ("한국어", "ko"),
    ]

    // ══════════════════════════════════════════
    // MARK: - 多语言字符串
    // ══════════════════════════════════════════
    private static let dict: [String: [String: String]] = [
        "开始":              ["zh": "开始",              "en": "Start",              "ja": "スタート",          "ko": "시작"],
        "在做什么？":         ["zh": "在做什么？",         "en": "What are you working on?", "ja": "何をしていますか？", "ko": "무엇을 하고 계신가요?"],
        "完成":              ["zh": "完成",              "en": "Done",               "ja": "完了",              "ko": "완료"],
        "暂停":              ["zh": "暂停",              "en": "Pause",              "ja": "一時停止",          "ko": "일시정지"],
        "继续":              ["zh": "继续",              "en": "Resume",             "ja": "再開",              "ko": "재개"],
        "复工":              ["zh": "复工",              "en": "Restart",            "ja": "再開する",          "ko": "재시작"],
        "今日流水":           ["zh": "今日流水",           "en": "Today's Flow",       "ja": "今日の流れ",        "ko": "오늘의 작업"],
        "这个属于？":         ["zh": "这个属于？",         "en": "What category?",     "ja": "カテゴリーは？",    "ko": "어떤 카테고리인가요?"],
        "跳过，直接完成":     ["zh": "跳过，直接完成",     "en": "Skip & Finish",      "ja": "スキップして完了",  "ko": "건너뛰고 완료"],
        "继续开工":           ["zh": "继续开工",           "en": "Continue Working",   "ja": "続けて作業",        "ko": "계속 작업하기"],
        "设置":              ["zh": "设置",              "en": "Settings",           "ja": "設定",              "ko": "설정"],
        "历史":              ["zh": "历史",              "en": "History",            "ja": "履歴",              "ko": "기록"],
        "语言":              ["zh": "语言",              "en": "Language",           "ja": "言語",              "ko": "언어"],
        "中文":              ["zh": "中文",              "en": "Chinese",            "ja": "中国語",            "ko": "중국어"],
        "字体":              ["zh": "字体",              "en": "Font",               "ja": "フォント",          "ko": "글꼴"],
        "衬线体":            ["zh": "衬线体",            "en": "Serif",              "ja": "セリフ体",          "ko": "세리프"],
        "系统体":            ["zh": "系统体",            "en": "System",             "ja": "システム体",        "ko": "시스템"],
        "背景主题":           ["zh": "背景主题",           "en": "Background Theme",   "ja": "背景テーマ",        "ko": "배경 테마"],
        "标签管理":           ["zh": "标签管理",           "en": "Tag Management",     "ja": "タグ管理",          "ko": "태그 관리"],
        "添加标签":           ["zh": "添加标签",           "en": "Add Tag",            "ja": "タグを追加",        "ko": "태그 추가"],
        "预设":              ["zh": "预设",              "en": "Preset",             "ja": "プリセット",        "ko": "프리셋"],
        "今天还没有开工":     ["zh": "今天还没有开工",     "en": "No sessions yet today", "ja": "今日はまだ作業していません", "ko": "오늘 아직 작업하지 않았습니다"],
        "今天":              ["zh": "今天",              "en": "Today",              "ja": "今日",              "ko": "오늘"],
        "昨天":              ["zh": "昨天",              "en": "Yesterday",          "ja": "昨日",              "ko": "어제"],
        "分钟":              ["zh": "分钟",              "en": "min",                "ja": "分",                "ko": "분"],
        "小时":              ["zh": "小时",              "en": "hr",                 "ja": "時間",              "ko": "시간"],
        "删除":              ["zh": "删除",              "en": "Delete",             "ja": "削除",              "ko": "삭제"],
        "添加":              ["zh": "添加",              "en": "Add",                "ja": "追加",              "ko": "추가"],
        "取消":              ["zh": "取消",              "en": "Cancel",             "ja": "キャンセル",        "ko": "취소"],
        "保存":              ["zh": "保存",              "en": "Save",               "ja": "保存",              "ko": "저장"],
        "请输入标签名称":     ["zh": "请输入标签名称",     "en": "Enter tag name",     "ja": "タグ名を入力",      "ko": "태그 이름 입력"],
        "总计":              ["zh": "总计",              "en": "Total",              "ja": "合計",              "ko": "합계"],
        "温暖纸色":           ["zh": "温暖纸色",           "en": "Warm Paper",         "ja": "暖かい紙色",        "ko": "따뜻한 종이"],
        "深蓝灰":             ["zh": "深蓝灰",             "en": "Slate Blue",         "ja": "スレートブルー",    "ko": "슬레이트 블루"],
        "鼠尾草绿":           ["zh": "鼠尾草绿",           "en": "Sage Green",         "ja": "セージグリーン",    "ko": "세이지 그린"],
        "雾蓝":              ["zh": "雾蓝",              "en": "Mist Blue",          "ja": "ミストブルー",      "ko": "미스트 블루"],
        "午夜蓝":             ["zh": "午夜蓝",             "en": "Midnight Blue",      "ja": "ミッドナイトブルー","ko": "미드나잇 블루"],
        "低饱和蓝绿":         ["zh": "低饱和蓝绿",         "en": "Teal Mist",          "ja": "ティールミスト",    "ko": "틸 미스트"],
        "新建标签":           ["zh": "新建标签",           "en": "New Tag",            "ja": "新規タグ",          "ko": "새 태그"],
        "编辑标签":           ["zh": "编辑标签",           "en": "Edit Tag",           "ja": "タグを編集",        "ko": "태그 편집"],
        "标签名称":           ["zh": "标签名称",           "en": "Tag Name",           "ja": "タグ名",            "ko": "태그 이름"],
        "英文名（可选）":     ["zh": "英文名（可选）",     "en": "English Name (optional)", "ja": "英語名（任意）", "ko": "영문 이름 (선택)"],
        "颜色":              ["zh": "颜色",              "en": "Color",              "ja": "色",                "ko": "색상"],
        "确定删除标签":       ["zh": "确定删除标签",       "en": "Delete tag",         "ja": "タグを削除しますか？", "ko": "태그를 삭제하시겠습니까?"],
        "关联的已完成会话不受影响": ["zh": "关联的已完成会话不受影响", "en": "Completed sessions are unaffected", "ja": "完了済みセッションには影響しません", "ko": "완료된 세션에는 영향이 없습니다"],
        "回顾":              ["zh": "回顾",              "en": "Review",             "ja": "振り返り",          "ko": "회고"],
        "计划":              ["zh": "计划",              "en": "Plan",               "ja": "計画",              "ko": "계획"],
        "状态":              ["zh": "状态",              "en": "Status",             "ja": "状態",              "ko": "상태"],
        "结束任务":          ["zh": "结束任务",           "en": "Finish",             "ja": "終了",              "ko": "종료"],
        "所有任务":          ["zh": "所有任务",           "en": "All Tasks",          "ja": "すべてのタスク",    "ko": "모든 작업"],
        "任务集名称":        ["zh": "任务集名称",         "en": "Group Name",         "ja": "グループ名",        "ko": "그룹 이름"],
        "新建任务集":        ["zh": "新建任务集",         "en": "New Group",          "ja": "新規グループ",      "ko": "새 그룹"],
        "还没有计划":        ["zh": "还没有计划",         "en": "No plans yet",       "ja": "計画はまだありません", "ko": "아직 계획이 없습니다"],
        "提前规划任务，开工前查看清单": ["zh": "提前规划任务，开工前查看清单", "en": "Plan ahead, check your list before starting", "ja": "事前に計画し、開始前にリストを確認", "ko": "미리 계획하고, 시작 전에 목록을 확인하세요"],
        "置顶":              ["zh": "置顶",              "en": "Pin",                "ja": "ピン留め",          "ko": "고정"],
        "归档":              ["zh": "归档",              "en": "Archive",            "ja": "アーカイブ",        "ko": "보관"],
        "输入任务…":         ["zh": "输入任务…",          "en": "Enter a task…",      "ja": "タスクを入力…",     "ko": "작업 입력…"],
        "添加计划":          ["zh": "添加计划",           "en": "Add Plan",           "ja": "計画を追加",        "ko": "계획 추가"],
        "钝器开工":          ["zh": "钝器开工",           "en": "Blunt Forge",        "ja": "鈍器開始",          "ko": "钝器 시작"],
        "天":                ["zh": "天",                "en": "day",                "ja": "日",                "ko": "일"],
        "坚持":              ["zh": "坚持",              "en": "Streak",             "ja": "連続記録",          "ko": "연속"],
        "默认":              ["zh": "默认",              "en": "Default",            "ja": "デフォルト",        "ko": "기본"],
        "新建任务夹":         ["zh": "新建任务夹",         "en": "New Folder",         "ja": "新規フォルダ",      "ko": "새 폴더"],
        "任务夹名称":         ["zh": "任务夹名称",         "en": "Folder Name",        "ja": "フォルダ名",        "ko": "폴더 이름"],
        "任务夹管理":         ["zh": "任务夹管理",         "en": "Folder Management",  "ja": "フォルダ管理",      "ko": "폴더 관리"],
        "项":                ["zh": "项",                "en": "items",              "ja": "件",                "ko": "개"],
        "编辑":              ["zh": "编辑",              "en": "Edit",               "ja": "編集",              "ko": "편집"],
        "移动到…":           ["zh": "移动到…",           "en": "Move to…",           "ja": "移動…",             "ko": "이동…"],
        "移动到任务夹":       ["zh": "移动到任务夹",       "en": "Move to Folder",     "ja": "フォルダに移動",    "ko": "폴더로 이동"],
        "移出文件夹":         ["zh": "移出文件夹",         "en": "Remove from Folder", "ja": "フォルダから外す",  "ko": "폴더에서 제거"],
        "任务移出所有文件夹，不归属于任何任务夹": ["zh": "任务移出所有文件夹，不归属于任何任务夹", "en": "Task removed from all folders", "ja": "すべてのフォルダから外しました", "ko": "모든 폴더에서 제거됨"],
        "记一句复盘…":       ["zh": "记一句复盘…",        "en": "Write a reflection…",  "ja": "振り返りを記入…", "ko": "회고 작성…"],
        "选择标签":          ["zh": "选择标签",           "en": "Select Tag",         "ja": "タグを選択",        "ko": "태그 선택"],
        "无标签":            ["zh": "无标签",             "en": "No Tag",             "ja": "タグなし",          "ko": "태그 없음"],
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
