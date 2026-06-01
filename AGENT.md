# AGENT.md — 钝器开工 代理指南

> 给 AI 代理（Claude Code）的协作指南。记录对话中建立的工作方式、偏好和常见修复模式。

---

## 工作方式

### 当面对模糊需求时
- 优先检查代码库中的已有实现和模式，不要凭空设计新方案
- 如果需求有多个合理解释，选择一个最贴合现有架构的实现，并执行
- 用户说"自行确定"时，自己做决定、直接实现，不需要请示

### 变更原则
- **最小化 call site 破坏**：优先在核心辅助方法（如 `FontHelper`、`Extensions`）中做改动，而不是逐个修改 50+ 个调用点
- **一个功能最多 4 个文件**：如果改动涉及更多文件，先考虑是否有更集中的改法
- **不要多余的 abstract/DI 层**：这个项目没有 ViewModel、Repository、Service 层。直接改 View 或 Manager 就行
- **SwiftData 操作直接发生在 View 中**：`@Query` 读、`modelContext.insert/delete/save` 写，都在 View 里

### 国际化
- 新增 UI 文案时先在 `LocalizationManager.dict` 中添加中英 key-value
- key 用中文字面量（双层 duty：key + 中文显示名）
- 调用方式：`lm.localized("你的key")`

---

## 常见修复模式

### 主题切换不同步问题
```
症状：切换主题后文字颜色或背景不立即更新
根因：List Section 白色默认背景遮挡 / LazyVGrid 缓存
修复：.listRowBackground(Color.clear/) + 确认使用的是 lm.* computed property
不要加 .id(lm.themeKey) 暴力重建
```

### 字体不可用问题
```
症状：选「衬线体」后中文仍显示系统字体
根因：字体名不对（UIFont(name:size:) 和 Font.custom() 所需格式不一致）
修复：用 UIFont.familyNames 检测 → UIFont.fontNames(forFamilyName:) 取 postscript 名
      缓存到 static let，一次检测
```

### 颜色对比度问题
```
症状：按钮文字/图标在某些主题下看不清
根因：hardcode .white 或错误的 isDarkTheme 判断
修复：统一用 lm.buttonTextColor（白色，与 primaryColor 始终对比良好）
      颜色选择器上用 .contrastingText(forHex:) 自动适配
```

### 钝器值不更新
```
症状：完成会话后 streak 数值不变
根因：@AppStorage 在 View 中以不同默认值初始化
修复：确认 ActiveSessionView 和 HomeView 中的 @AppStorage("bluntStreak") 默认值一致（都是 0）
      updateStreak() 中比较 lastCompletionDate 使用带 storage 的 Calendar 运算
```

---

## 不要做的事情

- ❌ 不要引入第三方字体依赖（所有字必须是系统自带或用户安装的）
- ❌ 不要添加 `import` 到未使用的框架
- ❌ 不要创建 ViewModel / Repository / Service 类（项目没这个约定）
- ❌ 不要用 `.animation(nil)` 或 `withTransaction` 来尝试修复 List 刷新问题
- ❌ 不要在 `onAppear` 中做重型操作（seed 已经在 ContentView 和 HomeView 中做了）
- ❌ 不要删除旧用户的 UserDefaults key 除非在新旧版本之间做了向前兼容映射
- ❌ 不要修改 `SwiftData @Model` 的属性类型（会引起破坏性迁移）

---

## 已知的不顺手处（未来可能改进）

- `LocalizationManager.dict` 中的所有 key 都是中文字面量，不适合跨语言协作，但目前工作良好
- `WorkSession.tagName` 是 String? 而非 `@Relationship`，查询时需要字符串匹配而不是 SwiftData 关系查询
- 暂停逻辑没有持久化（重启 App 后暂停状态丢失），但这是设计选择——专注期间不会强制关 App
- 没有测试文件，验证全靠 `xcodebuild` 编译检查 + 模拟器手感验证
