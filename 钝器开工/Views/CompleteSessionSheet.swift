import SwiftUI
import SwiftData

/// 完成归类弹窗：可选标签或跳过，也可「继续开工」直接开始下一任务
struct CompleteSessionSheet: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Tag.sortOrder) private var tags: [Tag]

    let onComplete: (String?) -> Void
    let onContinue: (() -> Void)?

    @State private var selectedTag: String? = nil

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text(lm.localized("这个属于？"))
                    .font(.appFont(.title2, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.textColor)
                    .padding(.top, 24)

                // 标签网格：每行 4 个，点击选中/取消
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(tags) { tag in
                        Button {
                            selectedTag = (selectedTag == tag.name) ? nil : tag.name
                        } label: {
                            VStack(spacing: 8) {
                                Circle()
                                    .fill(Color(hex: tag.color))
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        selectedTag == tag.name
                                            ? Circle().stroke(lm.primaryColor, lineWidth: 3)
                                            : nil
                                    )
                                Text(displayName(for: tag))
                                    .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                                    .foregroundColor(lm.textColor)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(lm.cardBackgroundColor)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
                            .overlay(
                                selectedTag == tag.name
                                    ? RoundedRectangle(cornerRadius: 12)
                                        .stroke(lm.primaryColor, lineWidth: 2)
                                    : nil
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)

                Spacer()

                // 继续开工（在跳过按钮上方）
                if let onContinue = onContinue {
                    Button {
                        onComplete(selectedTag)
                        dismiss()
                        onContinue()
                    } label: {
                        Label(lm.localized("继续开工"), systemImage: "arrow.clockwise")
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.primaryColor)
                    }
                    .padding(.bottom, 4)
                }

                // 跳过按钮
                Button {
                    onComplete(nil)
                    dismiss()
                } label: {
                    Text(lm.localized("跳过，直接完成"))
                        .font(.appFont(.body, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)
                }
                .padding(.bottom, 36)
            }
            .background(lm.backgroundColor)
        }
    }

    /// 根据当前语言返回标签显示名
    private func displayName(for tag: Tag) -> String {
        lm.currentLanguage == "zh" ? tag.name : tag.nameEn
    }
}
