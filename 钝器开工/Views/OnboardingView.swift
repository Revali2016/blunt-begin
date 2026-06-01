import SwiftUI

// MARK: - 引导页卡片数据

private struct OnboardingPage {
    let emoji: String
    let title: String
    let description: String
}

// MARK: - 引导页视图

/// 首次启动引导：4 张横滑卡片，传达「钝器开工」核心哲学
struct OnboardingView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @State private var currentPage = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(emoji: "🪨", title: "破局启动", description: "允许第一版粗糙，先干了再说"),
        OnboardingPage(emoji: "🎯", title: "最小产出", description: "完成永远优于完美"),
        OnboardingPage(emoji: "🔍", title: "暴露问题", description: "只有行动才能暴露真实问题"),
        OnboardingPage(emoji: "⚔️", title: "按需磨刀", description: "缺什么补什么，错什么改什么"),
    ]

    // 暖纸色主题色值（硬编码，避免首次启动时 lm 未完全初始化）
    private let bgColor = Color(hex: "F3E9D2")
    private let accentColor = Color(hex: "8B7355")
    private let textColor = Color(hex: "1A1A1A")
    private let secondaryColor = Color(hex: "888888")

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                        pageCard(page: page, isLast: index == pages.count - 1)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // 自定义圆点指示器 + 按钮区域
                bottomSection
            }
        }
    }

    // MARK: - 单张卡片

    private func pageCard(page: OnboardingPage, isLast: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer()

            // 大 emoji
            Text(page.emoji)
                .font(.system(size: 80))
                .padding(.bottom, 40)

            // 标题
            Text(page.title)
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(textColor)
                .padding(.bottom, 16)

            // 描述
            Text(page.description)
                .font(.system(size: 17))
                .foregroundColor(secondaryColor)
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            Spacer()

            // 底部装饰：两个小圆点
            HStack(spacing: 8) {
                Circle()
                    .fill(secondaryColor.opacity(0.15))
                    .frame(width: 6, height: 6)
                Circle()
                    .fill(secondaryColor.opacity(0.15))
                    .frame(width: 6, height: 6)
            }
            .padding(.bottom, isLast ? 16 : 60)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 40)
    }

    // MARK: - 底部：圆点指示器 + 按钮

    private var bottomSection: some View {
        VStack(spacing: 20) {
            // 圆点指示器
            HStack(spacing: 8) {
                ForEach(0..<pages.count, id: \.self) { i in
                    Circle()
                        .fill(i == currentPage ? accentColor : accentColor.opacity(0.25))
                        .frame(width: 8, height: 8)
                        .animation(.easeInOut(duration: 0.2), value: currentPage)
                }
            }

            // 末页按钮
            if currentPage == pages.count - 1 {
                Button {
                    hasSeenOnboarding = true
                } label: {
                    Text("开始钝器开工")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(accentColor)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 40)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(.bottom, 48)
        .animation(.easeInOut(duration: 0.3), value: currentPage)
    }
}
