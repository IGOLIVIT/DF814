import Foundation
import SwiftUI
import Combine

// MARK: - Game Manager
class GameManager: ObservableObject {
    static let shared = GameManager()
    
    @Published var levels: [Difficulty: [GameLevel]] = [:]
    @Published var achievements: [Achievement] = []
    @Published var statistics: GameStatistics = GameStatistics()
    @Published var hasCompletedOnboarding: Bool = false
    
    private let levelsKey = "game_levels"
    private let achievementsKey = "game_achievements"
    private let statisticsKey = "game_statistics"
    private let onboardingKey = "onboarding_completed"
    
    init() {
        loadData()
    }
    
    // MARK: - Data Persistence
    func loadData() {
        // Load onboarding state
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: onboardingKey)
        
        // Load levels
        if let data = UserDefaults.standard.data(forKey: levelsKey),
           let decoded = try? JSONDecoder().decode([String: [GameLevel]].self, from: data) {
            levels = Dictionary(uniqueKeysWithValues: decoded.compactMap { key, value in
                guard let difficulty = Difficulty(rawValue: key) else { return nil }
                return (difficulty, value)
            })
        }
        
        // Initialize levels if empty
        if levels.isEmpty {
            initializeLevels()
        }
        
        // Load achievements
        if let data = UserDefaults.standard.data(forKey: achievementsKey),
           let decoded = try? JSONDecoder().decode([Achievement].self, from: data) {
            achievements = decoded
        } else {
            achievements = AchievementRegistry.allAchievements
        }
        
        // Load statistics
        if let data = UserDefaults.standard.data(forKey: statisticsKey),
           let decoded = try? JSONDecoder().decode(GameStatistics.self, from: data) {
            statistics = decoded
        }
    }
    
    func saveData() {
        // Save levels
        let levelsDict = Dictionary(uniqueKeysWithValues: levels.map { ($0.key.rawValue, $0.value) })
        if let encoded = try? JSONEncoder().encode(levelsDict) {
            UserDefaults.standard.set(encoded, forKey: levelsKey)
        }
        
        // Save achievements
        if let encoded = try? JSONEncoder().encode(achievements) {
            UserDefaults.standard.set(encoded, forKey: achievementsKey)
        }
        
        // Save statistics
        if let encoded = try? JSONEncoder().encode(statistics) {
            UserDefaults.standard.set(encoded, forKey: statisticsKey)
        }
    }
    
    func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: onboardingKey)
    }
    
    // MARK: - Level Management
    func initializeLevels() {
        for difficulty in Difficulty.allCases {
            var difficultyLevels: [GameLevel] = []
            for i in 1...difficulty.levelCount {
                let isUnlocked = (difficulty == .easy && i == 1)
                difficultyLevels.append(GameLevel(difficulty: difficulty, levelNumber: i, isUnlocked: isUnlocked))
            }
            levels[difficulty] = difficultyLevels
        }
        saveData()
    }
    
    func getLevel(difficulty: Difficulty, levelNumber: Int) -> GameLevel? {
        return levels[difficulty]?.first { $0.levelNumber == levelNumber }
    }
    
    func completeLevel(difficulty: Difficulty, levelNumber: Int, time: Double, withoutCollision: Bool) {
        guard var difficultyLevels = levels[difficulty],
              let index = difficultyLevels.firstIndex(where: { $0.levelNumber == levelNumber }) else { return }
        
        difficultyLevels[index].isCompleted = true
        if difficultyLevels[index].bestTime == nil || time < difficultyLevels[index].bestTime! {
            difficultyLevels[index].bestTime = time
        }
        if withoutCollision {
            difficultyLevels[index].completedWithoutCollision = true
        }
        
        // Unlock next level
        if levelNumber < difficultyLevels.count {
            difficultyLevels[levelNumber].isUnlocked = true
        }
        
        // Unlock first level of next difficulty if all completed
        let allCompleted = difficultyLevels.allSatisfy { $0.isCompleted }
        if allCompleted {
            switch difficulty {
            case .easy:
                if var normalLevels = levels[.normal], !normalLevels.isEmpty {
                    normalLevels[0].isUnlocked = true
                    levels[.normal] = normalLevels
                }
            case .normal:
                if var hardLevels = levels[.hard], !hardLevels.isEmpty {
                    hardLevels[0].isUnlocked = true
                    levels[.hard] = hardLevels
                }
            case .hard:
                break
            }
        }
        
        levels[difficulty] = difficultyLevels
        
        // Update statistics
        statistics.totalLevelsCompleted += 1
        if withoutCollision {
            statistics.perfectRuns += 1
            statistics.currentPerfectStreak += 1
            if statistics.currentPerfectStreak > statistics.bestPerfectStreak {
                statistics.bestPerfectStreak = statistics.currentPerfectStreak
            }
        } else {
            statistics.currentPerfectStreak = 0
        }
        
        // Update best difficulty
        if allCompleted {
            switch difficulty {
            case .easy:
                if statistics.bestDifficultyCompleted == nil {
                    statistics.bestDifficultyCompleted = .easy
                }
            case .normal:
                if statistics.bestDifficultyCompleted == nil || statistics.bestDifficultyCompleted == .easy {
                    statistics.bestDifficultyCompleted = .normal
                }
            case .hard:
                statistics.bestDifficultyCompleted = .hard
            }
        }
        
        // Check achievements
        checkAchievements(difficulty: difficulty, levelNumber: levelNumber, time: time, withoutCollision: withoutCollision)
        
        saveData()
    }
    
    func incrementRetry(difficulty: Difficulty, levelNumber: Int) {
        let key = "\(difficulty.rawValue)_\(levelNumber)"
        statistics.levelRetryCount[key, default: 0] += 1
        saveData()
    }
    
    func getRetryCount(difficulty: Difficulty, levelNumber: Int) -> Int {
        let key = "\(difficulty.rawValue)_\(levelNumber)"
        return statistics.levelRetryCount[key] ?? 0
    }
    
    // MARK: - Achievement Management
    func checkAchievements(difficulty: Difficulty, levelNumber: Int, time: Double, withoutCollision: Bool) {
        var updated = false
        
        // First Step
        if !isAchievementUnlocked("first_step") {
            unlockAchievement("first_step")
            updated = true
        }
        
        // Easy progression
        let easyCompleted = levels[.easy]?.filter { $0.isCompleted }.count ?? 0
        if easyCompleted >= 5 && !isAchievementUnlocked("easy_5") {
            unlockAchievement("easy_5")
            updated = true
        }
        if easyCompleted >= 10 && !isAchievementUnlocked("easy_complete") {
            unlockAchievement("easy_complete")
            updated = true
        }
        
        // Normal progression
        let normalCompleted = levels[.normal]?.filter { $0.isCompleted }.count ?? 0
        if normalCompleted >= 5 && !isAchievementUnlocked("normal_5") {
            unlockAchievement("normal_5")
            updated = true
        }
        if normalCompleted >= 10 && !isAchievementUnlocked("normal_complete") {
            unlockAchievement("normal_complete")
            updated = true
        }
        
        // Hard progression
        let hardCompleted = levels[.hard]?.filter { $0.isCompleted }.count ?? 0
        if hardCompleted >= 5 && !isAchievementUnlocked("hard_5") {
            unlockAchievement("hard_5")
            updated = true
        }
        if hardCompleted >= 10 && !isAchievementUnlocked("hard_complete") {
            unlockAchievement("hard_complete")
            updated = true
        }
        
        // Perfect run
        if withoutCollision && !isAchievementUnlocked("perfect_run") {
            unlockAchievement("perfect_run")
            updated = true
        }
        
        // Perfect streaks
        if statistics.currentPerfectStreak >= 3 && !isAchievementUnlocked("perfect_streak_3") {
            unlockAchievement("perfect_streak_3")
            updated = true
        }
        if statistics.currentPerfectStreak >= 5 && !isAchievementUnlocked("perfect_streak_5") {
            unlockAchievement("perfect_streak_5")
            updated = true
        }
        
        // Speed demon
        if time < 10 && !isAchievementUnlocked("speed_demon") {
            unlockAchievement("speed_demon")
            updated = true
        }
        
        // Perfectionist achievements
        let allEasyPerfect = levels[.easy]?.allSatisfy { $0.completedWithoutCollision } ?? false
        if allEasyPerfect && easyCompleted >= 10 && !isAchievementUnlocked("all_easy_perfect") {
            unlockAchievement("all_easy_perfect")
            updated = true
        }
        
        let allNormalPerfect = levels[.normal]?.allSatisfy { $0.completedWithoutCollision } ?? false
        if allNormalPerfect && normalCompleted >= 10 && !isAchievementUnlocked("all_normal_perfect") {
            unlockAchievement("all_normal_perfect")
            updated = true
        }
        
        let allHardPerfect = levels[.hard]?.allSatisfy { $0.completedWithoutCollision } ?? false
        if allHardPerfect && hardCompleted >= 10 && !isAchievementUnlocked("all_hard_perfect") {
            unlockAchievement("all_hard_perfect")
            updated = true
        }
        
        // Grand Master
        if easyCompleted >= 10 && normalCompleted >= 10 && hardCompleted >= 10 && !isAchievementUnlocked("total_master") {
            unlockAchievement("total_master")
            updated = true
        }
        
        // Time-based achievements
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 0 && hour < 5 && !isAchievementUnlocked("night_owl") {
            unlockAchievement("night_owl")
            updated = true
        }
        if hour >= 5 && hour < 7 && !isAchievementUnlocked("early_bird") {
            unlockAchievement("early_bird")
            updated = true
        }
        
        // Dedicated player
        if statistics.totalLevelsCompleted >= 50 && !isAchievementUnlocked("dedicated") {
            unlockAchievement("dedicated")
            updated = true
        }
        
        // Comeback achievement
        let retryCount = getRetryCount(difficulty: difficulty, levelNumber: levelNumber)
        if retryCount >= 5 && !isAchievementUnlocked("comeback") {
            unlockAchievement("comeback")
            updated = true
        }
        
        if updated {
            saveData()
        }
    }
    
    func checkPatienceAchievement() {
        guard !isAchievementUnlocked("patience") else { return }
        unlockAchievement("patience")
        saveData()
    }
    
    func isAchievementUnlocked(_ id: String) -> Bool {
        return achievements.first { $0.id == id }?.isUnlocked ?? false
    }
    
    func unlockAchievement(_ id: String) {
        if let index = achievements.firstIndex(where: { $0.id == id }) {
            achievements[index].isUnlocked = true
            achievements[index].unlockedDate = Date()
        }
    }
    
    var unlockedAchievementsCount: Int {
        achievements.filter { $0.isUnlocked }.count
    }
    
    // MARK: - Reset Progress
    func resetAllProgress() {
        levels = [:]
        initializeLevels()
        achievements = AchievementRegistry.allAchievements
        statistics.reset()
        saveData()
    }
}

