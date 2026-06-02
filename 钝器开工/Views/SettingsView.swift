import SwiftUI
import SwiftData

/// 设置页：语言切换 + 字体选择 + 背景主题 + 标签管理入口
struct SettingsView: View {
    @Environment(LocalizationManager.self) var lm

    @State private var selectedKey: String = ""
    private let themeColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        NavigationStack {
            List {
                // ── 语言切换 ──
                Section {
                    HStack {
                        Text(lm.localized("语言"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.textColor)
                        Spacer()
                        Picker("", selection: Bindable(lm).currentLanguage) {
                            Text(lm.localized("中文")).tag("zh")
                            Text("English").tag("en")
                            Text("日本語").tag("ja")
                            Text("한국어").tag("ko")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 280)
                    }
                    .listRowBackground(cardStyle)
                }

                // ── 字体选择 ──
                Section {
                    HStack {
                        Text(lm.localized("字体"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.textColor)
                        Spacer()
                        Picker("", selection: Bindable(lm).useSerifFont) {
                            Text(lm.localized("衬线体")).tag(true)
                            Text(lm.localized("系统体")).tag(false)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 140)
                    }
                    .listRowBackground(cardStyle)
                }

                // ── 背景主题 ──
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(lm.localized("背景主题"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.textColor)

                        LazyVGrid(columns: themeColumns, spacing: 10) {
                            ForEach(LocalizationManager.allThemes) { theme in
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(theme.colors.backgroundColor)
                                        .frame(height: 48)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(theme.colors.primaryColor)
                                                .frame(width: 20, height: 4)
                                                .padding(.horizontal, 6),
                                            alignment: .bottom
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(
                                                    selectedKey == theme.key
                                                        ? lm.primaryColor
                                                        : Color.clear,
                                                    lineWidth: 2.5
                                                )
                                        )
                                        .overlay(
                                            selectedKey == theme.key
                                                ? Image(systemName: "checkmark.circle.fill")
                                                    .font(.caption)
                                                    .foregroundColor(lm.primaryColor)
                                                    .padding(4)
                                                : nil,
                                            alignment: .topTrailing
                                        )

                                    Text(lm.displayName(forThemeKey: theme.key))
                                        .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                                        .foregroundColor(lm.textColor)
                                        .lineLimit(1)
                                }
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedKey = theme.key
                                    lm.switchTheme(to: theme.key)
                                }
                            }
                        }
                    }
                    .listRowBackground(cardStyle)
                }

                // ── 标签管理入口 ──
                Section {
                    NavigationLink {
                        TagManageView()
                    } label: {
                        Text(lm.localized("标签管理"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.textColor)
                    }
                    .listRowBackground(cardStyle)
                }

                // ── 任务夹管理入口 ──
                Section {
                    NavigationLink {
                        PlanFolderManageView()
                    } label: {
                        Text(lm.localized("任务夹管理"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.textColor)
                    }
                    .listRowBackground(cardStyle)
                }
            }
            .scrollContentBackground(.hidden)
            .background(lm.backgroundColor)
            .onAppear { selectedKey = lm.themeKey }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(lm.localized("设置"))
                        .font(.appFont(.headline, useSerif: lm.useSerifFont))
                }
            }
        }
    }

    // MARK: - 列表行卡片背景样式

    private var cardStyle: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(lm.cardBackgroundColor)
            .shadow(color: .black.opacity(0.06), radius: 3, y: 1)
    }
}
