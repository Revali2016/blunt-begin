import SwiftUI
import SwiftData

/// 标签表单模式：新建或编辑
enum TagFormMode {
    case create
    case edit(Tag)
}

/// 新建 / 编辑标签的独立 sheet 弹窗
struct TagFormSheet: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let mode: TagFormMode

    // 预设 12 色（不含 #）
    private static let colorOptions: [(hex: String, nameZh: String)] = [
        ("FF6B6B", "红"), ("FF9F43", "橙"), ("FECA57", "黄"), ("48DBFB", "绿"),
        ("0ABDE3", "青"), ("54A0FF", "蓝"), ("5F27CD", "紫"), ("FF9FF3", "粉"),
        ("CA8A4C", "棕"), ("747D8C", "灰"), ("1DD1A1", "翠"), ("EE5A6F", "玫"),
    ]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    @State private var name: String
    @State private var nameEn: String
    @State private var selectedColor: String

    @Query(sort: \Tag.sortOrder) private var allTags: [Tag]

    // MARK: - Init

    init(mode: TagFormMode) {
        self.mode = mode
        switch mode {
        case .create:
            _name = State(initialValue: "")
            _nameEn = State(initialValue: "")
            _selectedColor = State(initialValue: Self.colorOptions.first!.hex)
        case .edit(let tag):
            _name = State(initialValue: tag.name)
            _nameEn = State(initialValue: tag.nameEn)
            _selectedColor = State(initialValue: tag.color)
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // ── 名称（必填）──
                VStack(alignment: .leading, spacing: 6) {
                    Text(lm.localized("标签名称"))
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)

                    TextField(lm.localized("标签名称"), text: $name)
                        .font(.appFont(.body, useSerif: lm.useSerifFont))
                        .textFieldStyle(.plain)
                        .padding()
                        .background(lm.cardBackgroundColor)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding(.horizontal, 20)

                // ── 英文名（可选）──
                VStack(alignment: .leading, spacing: 6) {
                    Text(lm.localized("英文名（可选）"))
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)

                    TextField(lm.localized("英文名（可选）"), text: $nameEn)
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

                Spacer()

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
                .padding(.bottom, 20)
            }
            .background(lm.backgroundColor)
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lm.localized("取消")) { dismiss() }
                        .foregroundColor(lm.primaryColor)
                }
            }
        }
    }

    // MARK: - Helpers

    private var navTitle: String {
        switch mode {
        case .create:
            return lm.localized("新建标签")
        case .edit:
            return lm.localized("编辑标签")
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        let trimmedNameEn = nameEn.trimmingCharacters(in: .whitespaces)

        switch mode {
        case .create:
            let maxOrder = (allTags.map(\.sortOrder).max() ?? 0) + 1
            let tag = Tag(
                name: trimmedName,
                nameEn: trimmedNameEn.isEmpty ? trimmedName : trimmedNameEn,
                color: selectedColor,
                sortOrder: maxOrder,
                isPreset: false
            )
            modelContext.insert(tag)

        case .edit(let tag):
            tag.name = trimmedName
            tag.nameEn = trimmedNameEn.isEmpty ? trimmedName : trimmedNameEn
            tag.color = selectedColor
        }

        try? modelContext.save()
        dismiss()
    }
}
