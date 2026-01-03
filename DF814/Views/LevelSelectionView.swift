import SwiftUI

struct LevelSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var gameManager = GameManager.shared
    @State private var selectedDifficulty: Difficulty = .easy
    @State private var selectedLevel: GameLevel?
    @State private var appearAnimation = false
    
    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Difficulty Selector
                difficultySelector
                    .padding(.top, 20)
                
                // Level Grid
                levelGrid
                    .padding(.top, 20)
                
                Spacer()
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                appearAnimation = true
            }
        }
        .fullScreenCover(item: $selectedLevel) { level in
            GameView(level: level)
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
            
            Text("Adventure Run")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Spacer()
            
            // Placeholder for symmetry
            Color.clear
                .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }
    
    // MARK: - Difficulty Selector
    private var difficultySelector: some View {
        HStack(spacing: 12) {
            ForEach(Difficulty.allCases, id: \.self) { difficulty in
                DifficultyTab(
                    difficulty: difficulty,
                    isSelected: selectedDifficulty == difficulty,
                    completedCount: gameManager.levels[difficulty]?.filter { $0.isCompleted }.count ?? 0,
                    totalCount: difficulty.levelCount
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedDifficulty = difficulty
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .opacity(appearAnimation ? 1 : 0)
        .offset(y: appearAnimation ? 0 : 20)
    }
    
    // MARK: - Level Grid
    private var levelGrid: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ], spacing: 16) {
                ForEach(gameManager.levels[selectedDifficulty] ?? [], id: \.id) { level in
                    LevelCard(level: level, difficulty: selectedDifficulty) {
                        if level.isUnlocked {
                            selectedLevel = level
                        }
                    }
                    .opacity(appearAnimation ? 1 : 0)
                    .offset(y: appearAnimation ? 0 : 30)
                    .animation(
                        .spring(response: 0.5, dampingFraction: 0.7)
                        .delay(Double(level.levelNumber) * 0.05),
                        value: appearAnimation
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
    }
}

// MARK: - Difficulty Tab
struct DifficultyTab: View {
    let difficulty: Difficulty
    let isSelected: Bool
    let completedCount: Int
    let totalCount: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: difficulty.icon)
                    .font(.system(size: 18, weight: .semibold))
                
                Text(difficulty.rawValue)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                
                Text("\(completedCount)/\(totalCount)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .opacity(0.7)
            }
            .foregroundColor(isSelected ? AppTheme.darkTeal : .white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? difficulty.color : Color.white.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.clear : Color.white.opacity(0.15), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Level Card
struct LevelCard: View {
    let level: GameLevel
    let difficulty: Difficulty
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                ZStack {
                    if level.isUnlocked {
                        // Level number
                        Text("\(level.levelNumber)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundColor(level.isCompleted ? AppTheme.darkTeal : .white)
                        
                        // Completion indicator
                        if level.isCompleted {
                            Circle()
                                .stroke(AppTheme.goldenYellow, lineWidth: 3)
                                .frame(width: 60, height: 60)
                        }
                        
                        // Perfect run star
                        if level.completedWithoutCollision {
                            Image(systemName: "star.fill")
                                .font(.system(size: 14))
                                .foregroundColor(AppTheme.goldenYellow)
                                .offset(x: 25, y: -25)
                        }
                    } else {
                        // Locked state
                        Image(systemName: "lock.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
                .frame(height: 60)
                
                // Level name
                Text(level.displayName)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(level.isUnlocked ? .white : .white.opacity(0.4))
                
                // Best time
                if let bestTime = level.bestTime {
                    Text(String(format: "%.1fs", bestTime))
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(AppTheme.goldenYellow.opacity(0.8))
                } else {
                    Text("--")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.3))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(level.isCompleted ? difficulty.color : Color.white.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(
                                level.isUnlocked ? Color.white.opacity(0.15) : Color.white.opacity(0.05),
                                lineWidth: 1
                            )
                    )
            )
            .opacity(level.isUnlocked ? 1 : 0.6)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!level.isUnlocked)
    }
}

#Preview {
    LevelSelectionView()
}

