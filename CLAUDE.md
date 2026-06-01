# CLAUDE.md — 钝器开工

> 先开工 → 组织自然浮现。
> 纯 SwiftUI + SwiftData 的 iOS 专注计时 App。
> iOS 17+ 最低版本，纯本地，无后端。

---

## 项目结构

```
钝器开工/
├── 钝器开工App.swift        # @main 入口：引导页判断 + SwiftData 容器
├── ContentView.swift         # 根路由：进行中会话 ↔ 主页自动切换
├── Models/
│   ├── WorkSession.swift     # 工作时段模型（SwiftData）
│   └── Tag.swift             # 标签模型（SwiftData）
├── Managers/
│   └── LocalizationManager.swift  # 语言/字体/主题/对比色 四合一管理器
├── Helpers/
│   ├── FontHelper.swift      # 衬线体自动检测链 + View 修饰器
│   ├── Extensions.swift      # Color(hex:) + W3C 对比色工具
│   └── SeedData.swift        # 预设标签首次启动 seed
└── Views/
    ├── HomeView.swift        # 主页：大开工按钮 + 今日总览卡片 + 钝器值
    ├── NewSessionSheet.swift  # 开工弹窗：输入任务名
    ├── ActiveSessionView.swift # 专注模式：全屏计时器 + 暂停/完成 + 钝器值增长
    ├── CompleteSessionSheet.swift # 完成弹窗：归类 + 备注 + 心法
    ├── HistoryView.swift     # 历史记录：按日分组 + 备注展开
    ├── SettingsView.swift    # 设置页：语言/字体/主题/标签管理（卡片式背景）
    ├── TagManageView.swift   # 标签管理：列表 + 增删改（sheet 表单）
    ├── TagFormSheet.swift    # 标签表单：12 色选择器 + 名称/英文名
    └── OnboardingView.swift  # 首次启动引导（4 张哲学卡片）
```

---

## 架构约定

### MVVM（SwiftUI 原生）
- **Model**: SwiftData `@Model` class（WorkSession, Tag）
- **View**: 所有 View 文件，用 `@Query` + `@Environment` 获取数据
- **ViewModel**: 无显式 VM 层，逻辑分散在 View 和 Manager 中
- **Manager**: 唯一全局状态管理器 `LocalizationManager`（`@Observable`，通过 `@Environment` 注入）

### 数据流
```
用户操作 → View → modelContext.save() → @Query 自动刷新 → UI 更新
```

### 主题/语言/字体 — 管理器
- `LocalizationManager` 用 `@Observable` 宏，统一管理 `currentLanguage`、`useSerifFont`、`themeKey`
- `buttonTextColor` 计算属性统一控制按钮文字色
- 所有 view 通过 `@Environment(LocalizationManager.self)` 获取
- 颜色值从 `themeKey` 的 computed property 推导，不存 UserDefaults
- `didSet` 统一写 `save()` 到 UserDefaults

### 字体规则
- 所有自定义字体必须通过 `Font.appFont(...)` 方法创建
- `Font.appFont(style:useSerif:)` 用于 Dynamic Type
- `Font.appFont(size:weight:useSerif:)` 用于固定字号
- 衬线字体自动检测链：`Songti SC` → `STSong` → `Songti TC` → `Times New Roman` → `Georgia` → `Palatino`
- 检测使用 `UIFont.familyNames.contains()` + `UIFont.fontNames(forFamilyName:)` 获取精确 postscript 名

### 颜色工具
- `Color(hex:)` 支持 6 位/8 位 hex 字符串（可带 #）
- `Color.contrastingText(forHex:)` 根据 W3C 相对亮度公式自动返回黑/白，用于颜色选择器等需要自适应文字的场景
- 深色主题（slate_blue, midnight, teal_mist）通过 LocalizationManager.isDarkTheme 判断
- 按钮文字统一使用 `lm.buttonTextColor`（始终 .white，与 primaryColor 对比良好）

---

## 核心数据模型

### WorkSession
```
id: UUID
title: String          ← 用户输入的任务名
startTime: Date        ← 开工时间
endTime: Date?         ← nil 表示进行中
tagName: String?       ← 归类标签名（nil = 未归类）
note: String?          ← 完成时备注
createdAt: Date
```
- `duration` 是 computed property：已结束 = endTime - startTime，进行中 = now - startTime

### Tag
```
id: UUID
name: String           ← 中文名
nameEn: String         ← 英文名
color: String          ← 6位 hex（不含 #）
sortOrder: Int         ← 排序权重
isPreset: Bool         ← 预设不可删
```
种子数据在 `SeedData.swift`：学习、写作、运动、阅读、编程、练字、其他（7 个预设）

---

## 关键交互流程

```
HomeView（大「开工」按钮 + 今日总览卡片 + 钝器值）
  ↓ 点击「开工」
NewSessionSheet（输入任务名 →「开始」）
  ↓ 创建 WorkSession（endTime=nil）
ActiveSessionView（全屏计时器 + 钝器值增长）
  ├──「暂停」→ 记录暂停开始时间
  ├──「继续」→ 累加暂停时长
  └──「完成」→ CompleteSessionSheet（归类+备注+心法弹窗）
       ├── 选标签（可选）
       ├── 写备注（可选）
       ├── 底部随机心法
       ├──「继续开工」→ 关闭弹窗 + 立即弹出 NewSessionSheet
       └──「跳过，直接完成」→ 结束会话 + 更新钝器值，回到 HomeView
```

---

## 钝器值（Streak）机制

- `@AppStorage("bluntStreak")` 存储连续天数
- `@AppStorage("lastCompletionDate")` 记录上次完成日期（TimeIntervalSinceReferenceDate）
- 每天完成第一次任务时，判断上次完成日期：
  - 昨天 → streak + 1
  - 今天已有 → 不重复加
  - 更早 → streak 重置为 1
- 阈值成就与 emoji：
  - 7 天+ → 🔥 钝器学徒
  - 21 天+ → 🛡️ 钝器高手
  - 30 天+ → ⚔️ 钝器大师
  - 100 天+ → 💎 钝器宗师

---

## 设置页布局规范

- `SettingsView` 使用 `NavigationStack` + `List`，每项自带 `cardStyle` 卡片背景
- `cardStyle`：`RoundedRectangle(cornerRadius: 12).fill(lm.cardBackgroundColor).shadow(...)`
- 4 个独立 Section：语言、字体、背景主题、标签管理
- 所有 section 使用 `.listRowBackground(cardStyle)` 确保主题切换时背景同步
- 列表整体 `.scrollContentBackground(.hidden)` + `.background(lm.backgroundColor)`

---

## 命名规范

- **文件**：Swift 文件使用 `PascalCase.swift`
- **View 结构体**：与文件名一致（如 `HomeView` → `HomeView.swift`）
- **函数/变量**：camelCase
- **Localization keys**：中文 key（如 `"开工"`），对应 `dict[key]["zh"/"en"]`
- **SwiftUI modifiers**：每个 modifier 单独一行

---

## 常见陷阱

1. **themeKey 初始化顺序**：`LocalizationManager.init()` 必须先设 `themeKey`，再设 `currentLanguage` 和 `useSerifFont`，否则 `didSet { save() }` 会把默认 themeKey 覆盖用户已保存的主题。
2. **深色主题卡背景色**：在 `preferredColorScheme` 设置为深色后，`Color.white` 会被动态转成深色值。所有深色主题必须用 `Color(hex:)` 硬编码色值！
3. **中文衬线体**：必须通过 `Font.appFont()` 使用，字体检测链中的 postscript 名通过 `UIFont.fontNames(forFamilyName:)` 获取而非硬编码，确保 Cross-version 兼容。
4. **定向越野标签**：SeedData 中的清除逻辑必须 `try? modelContext.save()` 后才能生效，否则在标签表非空时不持久化。
5. **暂停计时精度**：暂停期间 `elapsedSeconds` 定时器不更新，恢复计算 `totalPausedDuration` 补偿，保证累计时长准确。
6. **复工逻辑**：`SessionRow` 中的复工按钮通过 `session.startTime = now - completedDuration` 实现，保留已完成时长，不清零。
7. **List 背景穿透**：`SettingsView` 的 List 使用 `.scrollContentBackground(.hidden)` + `.background(lm.backgroundColor)`。但每个 Section 行默认有白色背景，必须用 `.listRowBackground(Color.clear)`（曾用方案）或 `.listRowBackground(cardStyle)`（当前方案，用卡片背景替代）来保证主题切换时背景颜色正确显示。
8. **LazyVGrid 刷新**：当主题切换时，`LazyVGrid` 中读取 `lm.textColor`、`lm.primaryColor` 等 computed property 的 cell 会自动因 `@Observable` 机制重绘。不需要加 `.id(lm.themeKey)` 强制刷新。
9. **标签编辑传值**：`TagFormMode.edit(Tag)` 传入的是 SwiftData `@Model` 对象的引用，直接修改属性后 `modelContext.save()` 即可持久化，不需要手动 insert。
