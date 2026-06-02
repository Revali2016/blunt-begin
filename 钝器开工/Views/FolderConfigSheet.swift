import SwiftUI
import SwiftData

/// 任务夹配置弹窗：编辑名称和颜色
struct FolderConfigSheet: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let group: PlanGroup

    // 预设 12 色（不含 #，与 TagFormSheet 保持一致）
    private static let colorOptions: [(hex: String, nameZh: String)] = [
        ("FF6B6B", "红"), ("FF9F43", "橙"), ("FECA57", "黄"), ("48DBFB", "绿"),
        ("0ABDE3", "青"), ("54A0FF", "蓝"), ("5F27CD", "紫"), ("FF9FF3", "粉"),
        ("CA8A4C", "棕"), ("747D8C", "灰"), ("1DD1A1", "翠"), ("EE5A6F", "玫"),
    ]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    @State private var name: String
    @State private var selectedColor: String

    init(group: PlanGroup) {
        self.group = group
        _name = State(initialValue: group.name)
        _selectedColor = State(initialValue: group.color)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // ── 名称 ──
                    VStack(alignment: .leading, spacing: 6) {
                        Text(lm.localized("任务夹名称"))
                            .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)

                        TextField(lm.localized("任务夹名称"), text: $name)
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .textFieldStyle(.plain)
                            .padding()
                            .background(lm.cardBackgroundColor)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .padding(.horizontal, 20)

                    // ── 颜色选择器 ──
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lm.localized("颜色"))
                            .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                            .padding(.horizontal, 20)

                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(Self.colorOptions, id: \.hex) { option in
                                Button {
                                    selectedColor = option.hex
                                } label: {
                                    Circle()
                                        .fill(Color(hex: option.hex))
                                        .frame(width: 44, height: 44)
                                        .overlay(
                                            selectedColor == option.hex
                                                ? Image(systemName: "checkmark")
                                                    .font(.system(size: 16, weight: .bold))
                                                    .foregroundColor(.contrastingText(forHex: option.hex))
                                                : nil
                                        )
                                        .overlay(
                                            Circle()
                                                .stroke(
                                                    selectedColor == option.hex
                                                        ? lm.primaryColor
                                                        : Color.clear,
                                                    lineWidth: 2.5
                                                )
                                                .frame(width: 52, height: 52)
                                        )
                                }
                                .frame(width: 52, height: 52)
                            }
                        }
                        .padding(.horizontal, 20)
                    }

                    // ── 保存按钮 ──
                    Button {
                        save()
                    } label: {
                        Text(lm.localized("保存"))
                            .font(.appFont(.title3, useSerif: lm.useSerifFont))
                            .fontWeight(.semibold)
                            .foregroundColor(lm.buttonTextColor)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(
                                name.trimmingCharacters(in: .whitespaces).isEmpty
                                    ? Color.gray
                                    : lm.primaryColor
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 24)
            }
            .background(lm.backgroundColor)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(lm.localized("编辑"))
                        .font(.appFont(.headline, useSerif: lm.useSerifFont))
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lm.localized("取消")) { dismiss() }
                        .foregroundColor(lm.primaryColor)
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        group.name = trimmedName
        group.color = selectedColor
        try? modelContext.save()
        dismiss()
    }
}
