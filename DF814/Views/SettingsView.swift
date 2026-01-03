import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var gameManager = GameManager.shared
    @State private var showResetConfirmation = false
    @State private var appearAnimation = false
    @State private var resetComplete = false
    
    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Statistics Section
                        statisticsSection
                        
                        // Progress Section
                        progressSection
                        
                        // Reset Section
                        resetSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                }
            }
            
            // Reset Confirmation Dialog
            if showResetConfirmation {
                resetConfirmationOverlay
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                appearAnimation = true
            }
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.1))
                    )
            }
            
            Spacer()
            
            Text("Settings")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Spacer()
            
            Color.clear
                .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }
    
    // MARK: - Statistics Section
    private var statisticsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Statistics", icon: "chart.bar.fill")
            
            VStack(spacing: 0) {
                StatRow(
                    icon: "checkmark.circle.fill",
                    title: "Total Levels Completed",
                    value: "\(gameManager.statistics.totalLevelsCompleted)",
                    color: AppTheme.goldenYellow
                )
                
                Divider()
                    .background(Color.white.opacity(0.1))
                
                StatRow(
                    icon: "trophy.fill",
                    title: "Best Difficulty Finished",
                    value: gameManager.statistics.bestDifficultyCompleted?.rawValue ?? "None",
                    color: gameManager.statistics.bestDifficultyCompleted?.color ?? .gray
                )
                
                Divider()
                    .background(Color.white.opacity(0.1))
                
                StatRow(
                    icon: "medal.fill",
                    title: "Achievements Unlocked",
                    value: "\(gameManager.unlockedAchievementsCount) / \(gameManager.achievements.count)",
                    color: AppTheme.orangeRed
                )
                
                Divider()
                    .background(Color.white.opacity(0.1))
                
                StatRow(
                    icon: "sparkles",
                    title: "Perfect Runs",
                    value: "\(gameManager.statistics.perfectRuns)",
                    color: .cyan
                )
                
                Divider()
                    .background(Color.white.opacity(0.1))
                
                StatRow(
                    icon: "bolt.fill",
                    title: "Best Perfect Streak",
                    value: "\(gameManager.statistics.bestPerfectStreak)",
                    color: .purple
                )
            }
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
        }
        .opacity(appearAnimation ? 1 : 0)
        .offset(y: appearAnimation ? 0 : 20)
    }
    
    // MARK: - Progress Section
    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Progress by Difficulty", icon: "flag.fill")
            
            VStack(spacing: 12) {
                ForEach(Difficulty.allCases, id: \.self) { difficulty in
                    DifficultyProgressRow(
                        difficulty: difficulty,
                        completed: gameManager.levels[difficulty]?.filter { $0.isCompleted }.count ?? 0,
                        total: difficulty.levelCount,
                        perfectCount: gameManager.levels[difficulty]?.filter { $0.completedWithoutCollision }.count ?? 0
                    )
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
        }
        .opacity(appearAnimation ? 1 : 0)
        .offset(y: appearAnimation ? 0 : 20)
        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1), value: appearAnimation)
    }
    
    // MARK: - Reset Section
    private var resetSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Data", icon: "externaldrive.fill")
            
            Button {
                showResetConfirmation = true
            } label: {
                HStack {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.red)
                    
                    Text("Reset Progress")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.red)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.red.opacity(0.5))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.red.opacity(0.1))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.red.opacity(0.2), lineWidth: 1)
                )
            }
            .buttonStyle(PlainButtonStyle())
        }
        .opacity(appearAnimation ? 1 : 0)
        .offset(y: appearAnimation ? 0 : 20)
        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2), value: appearAnimation)
    }
    
    // MARK: - Reset Confirmation Overlay
    private var resetConfirmationOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    if !resetComplete {
                        showResetConfirmation = false
                    }
                }
            
            VStack(spacing: 24) {
                if resetComplete {
                    // Success state
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.green)
                    
                    Text("Progress Reset")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("Your game data has been reset successfully.")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                    
                    Button {
                        showResetConfirmation = false
                        resetComplete = false
                    } label: {
                        Text("Done")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 40)
                } else {
                    // Confirmation state
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.orange)
                    
                    Text("Reset All Progress?")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("This will delete all your completed levels, achievements, and statistics. This action cannot be undone.")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 10)
                    
                    VStack(spacing: 12) {
                        Button {
                            gameManager.resetAllProgress()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                resetComplete = true
                            }
                        } label: {
                            Text("Reset Everything")
                        }
                        .buttonStyle(PrimaryButtonStyle(color: .red))
                        
                        Button {
                            showResetConfirmation = false
                        } label: {
                            Text("Cancel")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 28)
                    .fill(AppTheme.deepTeal)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28)
                            .stroke(Color.white.opacity(0.1), lineWidth: 2)
                    )
            )
            .padding(.horizontal, 30)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }
}

// MARK: - Section Header
struct SectionHeader: View {
    let title: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(AppTheme.goldenYellow)
            
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))
        }
    }
}

// MARK: - Stat Row
struct StatRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
                .frame(width: 24)
            
            Text(title)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.8))
            
            Spacer()
            
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(color)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

// MARK: - Difficulty Progress Row
struct DifficultyProgressRow: View {
    let difficulty: Difficulty
    let completed: Int
    let total: Int
    let perfectCount: Int
    
    var progress: CGFloat {
        CGFloat(completed) / CGFloat(total)
    }
    
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: difficulty.icon)
                    .font(.system(size: 14))
                    .foregroundColor(difficulty.color)
                
                Text(difficulty.rawValue)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(completed)/\(total)")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(difficulty.color)
                
                if perfectCount > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                        Text("\(perfectCount)")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(AppTheme.goldenYellow)
                }
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(difficulty.color)
                        .frame(width: geometry.size.width * progress, height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}

#Preview {
    SettingsView()
}

