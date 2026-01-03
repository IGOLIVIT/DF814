import SwiftUI

struct AchievementsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var gameManager = GameManager.shared
    @State private var selectedCategory: Achievement.AchievementCategory? = nil
    @State private var selectedAchievement: Achievement?
    @State private var showAchievementDetail = false
    @State private var appearAnimation = false
    
    var filteredAchievements: [Achievement] {
        if let category = selectedCategory {
            return gameManager.achievements.filter { $0.category == category }
        }
        return gameManager.achievements
    }
    
    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Stats summary
                statsSummary
                    .padding(.top, 20)
                
                // Category Filter
                categoryFilter
                    .padding(.top, 20)
                
                // Achievements Grid
                achievementsGrid
                    .padding(.top, 16)
            }
            
            // Achievement Detail Sheet
            if showAchievementDetail, let achievement = selectedAchievement {
                achievementDetailOverlay(achievement)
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
            
            Text("Achievements")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Spacer()
            
            Color.clear
                .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }
    
    // MARK: - Stats Summary
    private var statsSummary: some View {
        HStack(spacing: 20) {
            StatCard(
                value: "\(gameManager.unlockedAchievementsCount)",
                label: "Unlocked",
                icon: "checkmark.seal.fill",
                color: AppTheme.goldenYellow
            )
            
            StatCard(
                value: "\(gameManager.achievements.count - gameManager.unlockedAchievementsCount)",
                label: "Locked",
                icon: "lock.fill",
                color: .white.opacity(0.5)
            )
            
            StatCard(
                value: "\(gameManager.achievements.count > 0 ? Int(Double(gameManager.unlockedAchievementsCount) / Double(gameManager.achievements.count) * 100) : 0)%",
                label: "Progress",
                icon: "chart.pie.fill",
                color: AppTheme.orangeRed
            )
        }
        .padding(.horizontal, 20)
        .opacity(appearAnimation ? 1 : 0)
        .offset(y: appearAnimation ? 0 : 20)
    }
    
    // MARK: - Category Filter
    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                CategoryChip(
                    title: "All",
                    icon: "square.grid.2x2.fill",
                    isSelected: selectedCategory == nil,
                    color: AppTheme.goldenYellow
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedCategory = nil
                    }
                }
                
                ForEach(Achievement.AchievementCategory.allCases, id: \.self) { category in
                    CategoryChip(
                        title: category.rawValue,
                        icon: iconForCategory(category),
                        isSelected: selectedCategory == category,
                        color: category.color
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedCategory = category
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .opacity(appearAnimation ? 1 : 0)
        .offset(y: appearAnimation ? 0 : 20)
        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1), value: appearAnimation)
    }
    
    private func iconForCategory(_ category: Achievement.AchievementCategory) -> String {
        switch category {
        case .progression: return "flag.fill"
        case .skill: return "bolt.fill"
        case .mastery: return "crown.fill"
        case .special: return "sparkles"
        }
    }
    
    // MARK: - Achievements Grid
    private var achievementsGrid: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ], spacing: 16) {
                ForEach(Array(filteredAchievements.enumerated()), id: \.element.id) { index, achievement in
                    AchievementCard(achievement: achievement) {
                        selectedAchievement = achievement
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            showAchievementDetail = true
                        }
                    }
                    .opacity(appearAnimation ? 1 : 0)
                    .offset(y: appearAnimation ? 0 : 30)
                    .animation(
                        .spring(response: 0.5, dampingFraction: 0.7)
                        .delay(Double(index) * 0.03),
                        value: appearAnimation
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
    }
    
    // MARK: - Achievement Detail Overlay
    private func achievementDetailOverlay(_ achievement: Achievement) -> some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        showAchievementDetail = false
                    }
                }
            
            VStack(spacing: 24) {
                // Icon
                ZStack {
                    Circle()
                        .fill(achievement.isUnlocked ? achievement.category.color.opacity(0.2) : Color.gray.opacity(0.2))
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: achievement.icon)
                        .font(.system(size: 40))
                        .foregroundColor(achievement.isUnlocked ? achievement.category.color : .gray)
                }
                .glow(color: achievement.isUnlocked ? achievement.category.color : .clear, radius: 15)
                
                // Title
                Text(achievement.title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                // Description
                Text(achievement.description)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                
                // Category badge
                HStack(spacing: 6) {
                    Image(systemName: iconForCategory(achievement.category))
                        .font(.system(size: 12))
                    Text(achievement.category.rawValue)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                }
                .foregroundColor(achievement.category.color)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(achievement.category.color.opacity(0.2))
                )
                
                // Unlock date or status
                if achievement.isUnlocked {
                    if let date = achievement.unlockedDate {
                        Text("Unlocked \(date, style: .date)")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.5))
                    }
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12))
                        Text("Not yet unlocked")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                    }
                    .foregroundColor(.white.opacity(0.4))
                }
                
                // Close button
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        showAchievementDetail = false
                    }
                } label: {
                    Text("Close")
                }
                .buttonStyle(SecondaryButtonStyle())
                .padding(.horizontal, 60)
                .padding(.top, 10)
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 28)
                    .fill(AppTheme.deepTeal)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28)
                            .stroke(
                                achievement.isUnlocked ? achievement.category.color.opacity(0.3) : Color.white.opacity(0.1),
                                lineWidth: 2
                            )
                    )
            )
            .padding(.horizontal, 30)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
            
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }
}

// MARK: - Category Chip
struct CategoryChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundColor(isSelected ? AppTheme.darkTeal : .white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(isSelected ? color : Color.white.opacity(0.1))
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : Color.white.opacity(0.15), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Achievement Card
struct AchievementCard: View {
    let achievement: Achievement
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(achievement.isUnlocked ? achievement.category.color.opacity(0.2) : Color.white.opacity(0.05))
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: achievement.icon)
                        .font(.system(size: 24))
                        .foregroundColor(achievement.isUnlocked ? achievement.category.color : .white.opacity(0.2))
                }
                
                Text(achievement.title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(achievement.isUnlocked ? .white : .white.opacity(0.4))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(height: 28)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(achievement.isUnlocked ? 0.1 : 0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                achievement.isUnlocked ? achievement.category.color.opacity(0.3) : Color.white.opacity(0.05),
                                lineWidth: 1
                            )
                    )
            )
            .blur(radius: achievement.isUnlocked ? 0 : 0.5)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    AchievementsView()
}

