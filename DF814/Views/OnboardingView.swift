import SwiftUI

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var currentPage = 0
    
    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "arrow.left.and.right.circle.fill",
            title: "Cross Dynamic Paths",
            description: "Navigate through challenging lanes filled with moving obstacles. Time your moves carefully.",
            backgroundColor: Color("DeepTeal")
        ),
        OnboardingPage(
            icon: "hand.tap.fill",
            title: "React & Decide",
            description: "Tap to move forward, swipe to change lanes. Quick decisions lead to victory.",
            backgroundColor: Color("DeepTeal")
        ),
        OnboardingPage(
            icon: "trophy.fill",
            title: "Earn Unique Trophies",
            description: "Progress through levels and unlock exclusive badges, trophies, and achievement cards.",
            backgroundColor: Color("DeepTeal")
        )
    ]
    
    var body: some View {
        ZStack {
            // Animated Background
            AnimatedOnboardingBackground(pageIndex: currentPage)
            
            VStack(spacing: 0) {
                Spacer()
                
                // Content
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(page: pages[index], isActive: currentPage == index)
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: currentPage)
                
                Spacer()
                
                // Page Indicators
                HStack(spacing: 10) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Circle()
                            .fill(currentPage == index ? AppTheme.goldenYellow : Color.white.opacity(0.3))
                            .frame(width: currentPage == index ? 10 : 8, height: currentPage == index ? 10 : 8)
                            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                    }
                }
                .padding(.bottom, 40)
                
                // Buttons
                VStack(spacing: 14) {
                    if currentPage < pages.count - 1 {
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                currentPage += 1
                            }
                        } label: {
                            Text("Next")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        
                        Button {
                            completeOnboarding()
                        } label: {
                            Text("Skip")
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.6))
                        }
                    } else {
                        Button {
                            completeOnboarding()
                        } label: {
                            HStack {
                                Text("Start Playing")
                                Image(systemName: "arrow.right")
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 50)
            }
        }
    }
    
    private func completeOnboarding() {
        GameManager.shared.completeOnboarding()
        isPresented = false
    }
}

// MARK: - Onboarding Page Model
struct OnboardingPage {
    let icon: String
    let title: String
    let description: String
    let backgroundColor: Color
}

// MARK: - Onboarding Page View
struct OnboardingPageView: View {
    let page: OnboardingPage
    let isActive: Bool
    @State private var iconScale: CGFloat = 0.5
    @State private var iconRotation: Double = -30
    @State private var textOpacity: Double = 0
    @State private var textOffset: CGFloat = 30
    
    var body: some View {
        VStack(spacing: 40) {
            // Icon
            ZStack {
                // Glow
                Circle()
                    .fill(AppTheme.goldenYellow.opacity(0.2))
                    .frame(width: 160, height: 160)
                    .blur(radius: 30)
                
                // Icon container
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.goldenYellow, AppTheme.orangeRed],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)
                    .overlay(
                        Image(systemName: page.icon)
                            .font(.system(size: 50, weight: .semibold))
                            .foregroundColor(.white)
                    )
                    .shadow(color: AppTheme.orangeRed.opacity(0.4), radius: 20, x: 0, y: 10)
            }
            .scaleEffect(iconScale)
            .rotationEffect(.degrees(iconRotation))
            
            // Text content
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text(page.description)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 30)
            }
            .opacity(textOpacity)
            .offset(y: textOffset)
        }
        .onChange(of: isActive) { active in
            if active {
                animateIn()
            } else {
                resetAnimation()
            }
        }
        .onAppear {
            if isActive {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    animateIn()
                }
            }
        }
    }
    
    private func animateIn() {
        withAnimation(.spring(response: 0.7, dampingFraction: 0.6)) {
            iconScale = 1.0
            iconRotation = 0
        }
        
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.2)) {
            textOpacity = 1
            textOffset = 0
        }
    }
    
    private func resetAnimation() {
        iconScale = 0.5
        iconRotation = -30
        textOpacity = 0
        textOffset = 30
    }
}

// MARK: - Animated Onboarding Background
struct AnimatedOnboardingBackground: View {
    let pageIndex: Int
    @State private var animateShapes = false
    @State private var phase: CGFloat = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Base gradient
                LinearGradient(
                    colors: [AppTheme.darkTeal, AppTheme.deepTeal],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                // Animated circles based on page
                ForEach(0..<12, id: \.self) { index in
                    Circle()
                        .fill(circleColor(for: index))
                        .frame(width: CGFloat(40 + index * 15), height: CGFloat(40 + index * 15))
                        .offset(
                            x: cos(phase + CGFloat(index) * 0.5) * CGFloat(50 + index * 10),
                            y: sin(phase + CGFloat(index) * 0.5) * CGFloat(30 + index * 15) + CGFloat(index * 30 - 150)
                        )
                        .blur(radius: 20)
                }
                
                // Floating particles
                ForEach(0..<20, id: \.self) { index in
                    Circle()
                        .fill(AppTheme.goldenYellow.opacity(0.3))
                        .frame(width: CGFloat.random(in: 3...8), height: CGFloat.random(in: 3...8))
                        .offset(
                            x: CGFloat.random(in: -geometry.size.width/2...geometry.size.width/2),
                            y: sin(phase * 0.5 + CGFloat(index)) * 20 + CGFloat.random(in: -geometry.size.height/2...geometry.size.height/2)
                        )
                }
                
                // Bottom wave
                Wave(phase: phase)
                    .fill(AppTheme.deepTeal.opacity(0.5))
                    .frame(height: 120)
                    .offset(y: geometry.size.height / 2 - 60)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
                phase = .pi * 2
            }
            animateShapes = true
        }
    }
    
    private func circleColor(for index: Int) -> Color {
        switch pageIndex {
        case 0:
            return index % 2 == 0 ? AppTheme.goldenYellow.opacity(0.1) : AppTheme.orangeRed.opacity(0.08)
        case 1:
            return index % 2 == 0 ? AppTheme.orangeRed.opacity(0.12) : AppTheme.goldenYellow.opacity(0.08)
        default:
            return index % 2 == 0 ? AppTheme.goldenYellow.opacity(0.15) : Color.purple.opacity(0.08)
        }
    }
}

#Preview {
    OnboardingView(isPresented: .constant(true))
}

