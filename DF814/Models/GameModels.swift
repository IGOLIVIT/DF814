import Foundation
import SwiftUI

// MARK: - Difficulty Enum
enum Difficulty: String, CaseIterable, Codable {
    case easy = "Easy"
    case normal = "Normal"
    case hard = "Hard"
    
    var levelCount: Int { 10 }
    
    var baseObstacleSpeed: Double {
        switch self {
        case .easy: return 2.0
        case .normal: return 3.0
        case .hard: return 4.5
        }
    }
    
    var obstacleCountMultiplier: Double {
        switch self {
        case .easy: return 1.0
        case .normal: return 1.5
        case .hard: return 2.0
        }
    }
    
    var color: Color {
        switch self {
        case .easy: return Color("GoldenYellow")
        case .normal: return Color("OrangeRed")
        case .hard: return .red
        }
    }
    
    var icon: String {
        switch self {
        case .easy: return "leaf.fill"
        case .normal: return "flame.fill"
        case .hard: return "bolt.fill"
        }
    }
}

// MARK: - Level Model
struct GameLevel: Identifiable, Codable {
    let id: UUID
    let difficulty: Difficulty
    let levelNumber: Int
    var isUnlocked: Bool
    var isCompleted: Bool
    var bestTime: Double?
    var completedWithoutCollision: Bool
    
    init(difficulty: Difficulty, levelNumber: Int, isUnlocked: Bool = false) {
        self.id = UUID()
        self.difficulty = difficulty
        self.levelNumber = levelNumber
        self.isUnlocked = isUnlocked
        self.isCompleted = false
        self.bestTime = nil
        self.completedWithoutCollision = false
    }
    
    var displayName: String {
        "Level \(levelNumber)"
    }
    
    var laneCount: Int {
        switch difficulty {
        case .easy: return 3
        case .normal: return 4
        case .hard: return 5
        }
    }
    
    var rowCount: Int {
        5 + (levelNumber - 1) / 2
    }
    
    var obstacleSpeed: Double {
        let baseSpeed = difficulty.baseObstacleSpeed
        let levelBonus = Double(levelNumber - 1) * 0.2
        return baseSpeed + levelBonus
    }
    
    var obstaclesPerRow: Int {
        let base = Int(Double(laneCount - 1) * difficulty.obstacleCountMultiplier)
        let levelBonus = (levelNumber - 1) / 3
        return min(laneCount - 1, base + levelBonus)
    }
}

// MARK: - Obstacle Model
struct Obstacle: Identifiable {
    let id = UUID()
    var lane: Int
    var xOffset: CGFloat
    var speed: CGFloat
    var direction: Int // 1 = right, -1 = left
    var width: CGFloat
    
    init(lane: Int, laneWidth: CGFloat, speed: CGFloat, direction: Int) {
        self.lane = lane
        self.speed = speed
        self.direction = direction
        self.width = laneWidth * CGFloat.random(in: 0.15...0.25)
        self.xOffset = direction == 1 ? -width : laneWidth + width
    }
}

// MARK: - Player Model
struct Player {
    var currentLane: Int = 0
    var currentRow: Int = 0
    var xPosition: CGFloat = 0
    var yPosition: CGFloat = 0
    var isMoving: Bool = false
    var hasCollided: Bool = false
    var collisionCount: Int = 0
}

// MARK: - Achievement Model
struct Achievement: Identifiable, Codable {
    let id: String
    let title: String
    let description: String
    let icon: String
    let category: AchievementCategory
    var isUnlocked: Bool
    var unlockedDate: Date?
    
    enum AchievementCategory: String, Codable, CaseIterable {
        case progression = "Progression"
        case skill = "Skill"
        case mastery = "Mastery"
        case special = "Special"
        
        var color: Color {
            switch self {
            case .progression: return Color("GoldenYellow")
            case .skill: return Color("OrangeRed")
            case .mastery: return .purple
            case .special: return .cyan
            }
        }
    }
}

// MARK: - All Achievements
struct AchievementRegistry {
    static let allAchievements: [Achievement] = [
        // Progression Badges
        Achievement(id: "first_step", title: "First Step", description: "Complete your first level", icon: "figure.walk", category: .progression, isUnlocked: false),
        Achievement(id: "easy_5", title: "Steady Progress", description: "Complete 5 Easy levels", icon: "5.circle.fill", category: .progression, isUnlocked: false),
        Achievement(id: "easy_complete", title: "Easy Champion", description: "Complete all Easy levels", icon: "checkmark.seal.fill", category: .progression, isUnlocked: false),
        Achievement(id: "normal_5", title: "Rising Star", description: "Complete 5 Normal levels", icon: "star.fill", category: .progression, isUnlocked: false),
        Achievement(id: "normal_complete", title: "Normal Master", description: "Complete all Normal levels", icon: "crown.fill", category: .progression, isUnlocked: false),
        Achievement(id: "hard_5", title: "Fearless", description: "Complete 5 Hard levels", icon: "flame.fill", category: .progression, isUnlocked: false),
        Achievement(id: "hard_complete", title: "Ultimate Champion", description: "Complete all Hard levels", icon: "trophy.fill", category: .progression, isUnlocked: false),
        
        // Skill Trophies
        Achievement(id: "perfect_run", title: "Perfect Run", description: "Complete a level without any collision", icon: "sparkles", category: .skill, isUnlocked: false),
        Achievement(id: "perfect_streak_3", title: "Streak Master", description: "Complete 3 levels in a row without collision", icon: "bolt.fill", category: .skill, isUnlocked: false),
        Achievement(id: "perfect_streak_5", title: "Untouchable", description: "Complete 5 levels in a row without collision", icon: "shield.fill", category: .skill, isUnlocked: false),
        Achievement(id: "speed_demon", title: "Speed Demon", description: "Complete any level in under 10 seconds", icon: "hare.fill", category: .skill, isUnlocked: false),
        Achievement(id: "patience", title: "Patience is Key", description: "Wait 5 seconds before making your first move", icon: "hourglass", category: .skill, isUnlocked: false),
        
        // Mastery Cards
        Achievement(id: "all_easy_perfect", title: "Easy Perfectionist", description: "Complete all Easy levels without collision", icon: "leaf.fill", category: .mastery, isUnlocked: false),
        Achievement(id: "all_normal_perfect", title: "Normal Perfectionist", description: "Complete all Normal levels without collision", icon: "flame.fill", category: .mastery, isUnlocked: false),
        Achievement(id: "all_hard_perfect", title: "Hard Perfectionist", description: "Complete all Hard levels without collision", icon: "bolt.circle.fill", category: .mastery, isUnlocked: false),
        Achievement(id: "total_master", title: "Grand Master", description: "Complete all levels on all difficulties", icon: "medal.fill", category: .mastery, isUnlocked: false),
        
        // Special Achievements
        Achievement(id: "night_owl", title: "Night Owl", description: "Play a level after midnight", icon: "moon.stars.fill", category: .special, isUnlocked: false),
        Achievement(id: "early_bird", title: "Early Bird", description: "Play a level before 7 AM", icon: "sunrise.fill", category: .special, isUnlocked: false),
        Achievement(id: "dedicated", title: "Dedicated Player", description: "Complete 50 total levels", icon: "heart.fill", category: .special, isUnlocked: false),
        Achievement(id: "comeback", title: "Never Give Up", description: "Retry a level 5 times and complete it", icon: "arrow.counterclockwise.circle.fill", category: .special, isUnlocked: false),
    ]
}

// MARK: - Game Statistics
struct GameStatistics: Codable {
    var totalLevelsCompleted: Int = 0
    var totalPlayTime: TimeInterval = 0
    var perfectRuns: Int = 0
    var totalCollisions: Int = 0
    var currentPerfectStreak: Int = 0
    var bestPerfectStreak: Int = 0
    var levelRetryCount: [String: Int] = [:]
    var bestDifficultyCompleted: Difficulty?
    
    mutating func reset() {
        totalLevelsCompleted = 0
        totalPlayTime = 0
        perfectRuns = 0
        totalCollisions = 0
        currentPerfectStreak = 0
        bestPerfectStreak = 0
        levelRetryCount = [:]
        bestDifficultyCompleted = nil
    }
}


