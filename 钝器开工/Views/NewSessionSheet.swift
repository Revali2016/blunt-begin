import SwiftUI
import SwiftData

/// 开工弹窗：输入任务名 → 创建会话 → 进入专注模式
struct NewSessionSheet: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer().frame(height: 20)

                // 输入框
                TextField(lm.localized("在做什么？"), text: $title)
                    .font(.appFont(.title3, useSerif: lm.useSerifFont))
                    .textFieldStyle(.plain)
                    .padding()
                    .background(lm.cardBackgroundColor)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                    .padding(.horizontal, 24)
                    .submitLabel(.done)

                // 开始按钮 — 输入为空时禁用
                Button {
                    let session = WorkSession(title: title.trimmingCharacters(in: .whitespaces))
                    modelContext.insert(session)
                    try? modelContext.save()
                    dismiss()
                } label: {
                    Text(lm.localized("开始"))
                        .font(.appFont(.title3, useSerif: lm.useSerifFont))
                        .fontWeight(.semibold)
                        .foregroundColor(lm.isDarkTheme ? lm.textColor : .white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            title.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.gray
                                : lm.primaryColor
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding(.horizontal, 24)

                Spacer()
            }
            .background(lm.backgroundColor)
            .navigationTitle(lm.localized("开工"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lm.localized("取消")) { dismiss() }
                        .foregroundColor(lm.primaryColor)
                }
            }
        }
    }
}
