import SwiftUI
import SwiftData

/// 回顾页：顶部两个子标签「状态」「历史」
struct ReviewView: View {
    @Environment(LocalizationManager.self) var lm
    var onSessionResumed: (() -> Void)?

    @State private var selectedTab = 0
    @Namespace private var subTabAnimation

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 子标签栏（匹配底部标签栏玻璃风格）
                subTabBar

                // 子标签内容
                Group {
                    switch selectedTab {
                    case 0:
                        DailyReviewView()
                    case 1:
                        HistoryView(onSessionResumed: onSessionResumed)
                    default:
                        DailyReviewView()
                    }
                }
            }
            .background(lm.backgroundColor)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(lm.localized("回顾"))
                        .font(.appFont(.headline, useSerif: lm.useSerifFont))
                }
            }
        }
    }

    // MARK: - 子标签栏（玻璃风格）

    private var subTabBar: some View {
        HStack(spacing: 0) {
            ForEach(0..<2, id: \.self) { index in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        selectedTab = index
                    }
                } label: {
                    Text(lm.localized(index == 0 ? "状态" : "历史"))
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                        .fontWeight(selectedTab == index ? .semibold : .regular)
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            Group {
                                if selectedTab == index {
                                    Capsule()
                                        .fill(.regularMaterial)
                                        .shadow(color: .black.opacity(0.1), radius: 3, x: 0, y: 1)
                                        .matchedGeometryEffect(id: "sub_tab_bg", in: subTabAnimation)
                                }
                            }
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
