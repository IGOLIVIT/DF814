import SwiftUI

struct HomeView: View {
    @ObservedObject private var gameManager = GameManager.shared
    @State private var showLevelSelection = false
    @State private var showAchievements = false
    @State private var showSettings = false
    @State private var showOnboarding = false
    @State private var buttonsVisible = false
    @State private var iconScale: CGFloat = 0.5
    @State private var iconRotation: Double = -30
    
    var body: some View {
        NavigationView {
            ZStack {
                AnimatedBackground()
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    // Game Icon
                    ZStack {
                        // Outer glow
                        RoundedRectangle(cornerRadius: 30)
                            .fill(AppTheme.goldenYellow.opacity(0.3))
                            .frame(width: 140, height: 140)
                            .blur(radius: 20)
                        
                        // Main icon container
                        RoundedRectangle(cornerRadius: 30)
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.goldenYellow, AppTheme.orangeRed],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 120, height: 120)
                            .overlay(
                                Image(systemName: "arrow.up.forward.circle.fill")
                                    .font(.system(size: 60, weight: .bold))
                                    .foregroundColor(.white)
                            )
                            .shadow(color: AppTheme.orangeRed.opacity(0.5), radius: 20, x: 0, y: 10)
                    }
                    .scaleEffect(iconScale)
                    .rotationEffect(.degrees(iconRotation))
                    .padding(.bottom, 50)
                    
                    // Tagline
                    Text("Cross. React. Conquer.")
                        .font(.system(size: 18, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .opacity(buttonsVisible ? 1 : 0)
                        .offset(y: buttonsVisible ? 0 : 20)
                    
                    Spacer()
                    
                    // Menu Buttons
                    VStack(spacing: 16) {
                        NavigationLink(destination: LevelSelectionView(), isActive: $showLevelSelection) {
                            HStack {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 20, weight: .bold))
                                Text("Play")
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .opacity(buttonsVisible ? 1 : 0)
                        .offset(y: buttonsVisible ? 0 : 30)
                        
                        NavigationLink(destination: AchievementsView(), isActive: $showAchievements) {
                            HStack {
                                Image(systemName: "trophy.fill")
                                    .font(.system(size: 18))
                                Text("Achievements")
                                
                                Spacer()
                                
                                // Achievement count badge
                                Text("\(gameManager.unlockedAchievementsCount)/\(gameManager.achievements.count)")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppTheme.goldenYellow)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule()
                                            .fill(AppTheme.goldenYellow.opacity(0.2))
                                    )
                            }
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        .opacity(buttonsVisible ? 1 : 0)
                        .offset(y: buttonsVisible ? 0 : 30)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1), value: buttonsVisible)
                        
                        NavigationLink(destination: SettingsView(), isActive: $showSettings) {
                            HStack {
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 18))
                                Text("Settings")
                            }
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        .opacity(buttonsVisible ? 1 : 0)
                        .offset(y: buttonsVisible ? 0 : 30)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2), value: buttonsVisible)
                    }
                    .padding(.horizontal, 30)
                    .padding(.bottom, 60)
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                checkOnboarding()
                animateIn()
            }
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingView(isPresented: $showOnboarding)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    private func checkOnboarding() {
        if !gameManager.hasCompletedOnboarding {
            showOnboarding = true
        }
    }
    
    private func animateIn() {
        withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) {
            iconScale = 1.0
            iconRotation = 0
        }
        
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.3)) {
            buttonsVisible = true
        }
    }
}

#Preview {
    HomeView()
}

