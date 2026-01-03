import Foundation
import SwiftUI
import Combine

// MARK: - Game State
enum GameState {
    case ready
    case playing
    case paused
    case won
    case lost
}

// MARK: - Game Engine
class GameEngine: ObservableObject {
    @Published var player: Player = Player()
    @Published var obstacles: [[Obstacle]] = []
    @Published var gameState: GameState = .ready
    @Published var showTutorial: Bool = false
    @Published var tutorialStep: Int = 0
    @Published var elapsedTime: Double = 0
    
    let level: GameLevel
    let laneWidth: CGFloat
    let rowHeight: CGFloat
    let gameWidth: CGFloat
    let gameHeight: CGFloat
    
    private var displayLink: CADisplayLink?
    private var lastUpdateTime: CFTimeInterval = 0
    private var gameStartTime: Date?
    private var waitStartTime: Date?
    private var hasCheckedPatience: Bool = false
    private var pausedTime: TimeInterval = 0 // Accumulated time before pause
    private var pauseStartTime: Date? // When pause started
    private var hasCompletedLevel: Bool = false // Prevent duplicate completion
    
    private let playerSize: CGFloat = 40
    private let obstacleHeight: CGFloat = 35
    
    init(level: GameLevel, gameWidth: CGFloat) {
        self.level = level
        self.gameWidth = gameWidth
        self.laneWidth = gameWidth / CGFloat(level.laneCount)
        self.rowHeight = 70
        self.gameHeight = CGFloat(level.rowCount + 2) * rowHeight
        
        setupGame()
    }
    
    func setupGame() {
        // Reset player
        player = Player()
        player.currentLane = level.laneCount / 2
        player.currentRow = 0
        player.xPosition = CGFloat(player.currentLane) * laneWidth + laneWidth / 2
        player.yPosition = rowHeight / 2
        player.hasCollided = false
        player.collisionCount = 0
        
        // Create obstacles for each row
        obstacles = []
        for row in 1...level.rowCount {
            var rowObstacles: [Obstacle] = []
            let direction = row % 2 == 0 ? 1 : -1
            let speedVariation = CGFloat.random(in: 0.8...1.2)
            let baseSpeed = CGFloat(level.obstacleSpeed) * speedVariation
            
            // Create obstacles for this row
            let obstacleCount = level.obstaclesPerRow
            var usedLanes: Set<Int> = []
            
            for _ in 0..<obstacleCount {
                var lane: Int
                repeat {
                    lane = Int.random(in: 0..<level.laneCount)
                } while usedLanes.contains(lane) && usedLanes.count < level.laneCount - 1
                usedLanes.insert(lane)
                
                var obstacle = Obstacle(lane: lane, laneWidth: gameWidth, speed: baseSpeed, direction: direction)
                obstacle.xOffset = CGFloat.random(in: 0...gameWidth)
                rowObstacles.append(obstacle)
            }
            obstacles.append(rowObstacles)
        }
        
        gameState = .ready
        elapsedTime = 0
        hasCheckedPatience = false
        pausedTime = 0
        pauseStartTime = nil
        hasCompletedLevel = false
        
        // Show tutorial on first level
        if level.difficulty == .easy && level.levelNumber == 1 {
            let isFirstTime = !UserDefaults.standard.bool(forKey: "tutorial_shown")
            if isFirstTime {
                showTutorial = true
                tutorialStep = 0
            }
        }
    }
    
    func startGame() {
        guard gameState == .ready || gameState == .paused else { return }
        
        if gameState == .ready {
            gameStartTime = Date()
            waitStartTime = Date()
        }
        
        gameState = .playing
        startGameLoop()
    }
    
    func pauseGame() {
        guard gameState == .playing else { return }
        gameState = .paused
        pauseStartTime = Date()
        stopGameLoop()
    }
    
    func resumeGame() {
        guard gameState == .paused else { return }
        
        // Add paused duration to accumulated time
        if let pauseStart = pauseStartTime {
            pausedTime += Date().timeIntervalSince(pauseStart)
        }
        pauseStartTime = nil
        
        gameState = .playing
        startGameLoop()
    }
    
    func restartGame() {
        stopGameLoop()
        
        // Only increment retry if level was not completed in this session
        if !hasCompletedLevel {
            GameManager.shared.incrementRetry(difficulty: level.difficulty, levelNumber: level.levelNumber)
        }
        
        setupGame()
    }
    
    // MARK: - Game Loop
    private func startGameLoop() {
        displayLink = CADisplayLink(target: self, selector: #selector(gameLoop))
        displayLink?.add(to: .main, forMode: .common)
        lastUpdateTime = CACurrentMediaTime()
    }
    
    private func stopGameLoop() {
        displayLink?.invalidate()
        displayLink = nil
    }
    
    @objc private func gameLoop() {
        let currentTime = CACurrentMediaTime()
        let deltaTime = currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        
        guard gameState == .playing else { return }
        
        // Update elapsed time (subtract paused time)
        if let start = gameStartTime {
            elapsedTime = Date().timeIntervalSince(start) - pausedTime
        }
        
        // Check patience achievement
        if !hasCheckedPatience, let waitStart = waitStartTime, player.currentRow == 0 {
            if Date().timeIntervalSince(waitStart) >= 5 {
                GameManager.shared.checkPatienceAchievement()
                hasCheckedPatience = true
            }
        }
        
        // Update obstacles
        updateObstacles(deltaTime: deltaTime)
        
        // Check collisions
        checkCollisions()
        
        // Check win condition
        if player.currentRow > level.rowCount {
            gameWon()
        }
    }
    
    private func updateObstacles(deltaTime: CFTimeInterval) {
        for rowIndex in 0..<obstacles.count {
            for obstacleIndex in 0..<obstacles[rowIndex].count {
                var obstacle = obstacles[rowIndex][obstacleIndex]
                obstacle.xOffset += obstacle.speed * CGFloat(obstacle.direction) * CGFloat(deltaTime) * 60
                
                // Wrap around
                if obstacle.direction == 1 && obstacle.xOffset > gameWidth + obstacle.width {
                    obstacle.xOffset = -obstacle.width
                } else if obstacle.direction == -1 && obstacle.xOffset < -obstacle.width {
                    obstacle.xOffset = gameWidth + obstacle.width
                }
                
                obstacles[rowIndex][obstacleIndex] = obstacle
            }
        }
    }
    
    private func checkCollisions() {
        guard !player.isMoving, player.currentRow > 0, player.currentRow <= level.rowCount else { return }
        
        let rowIndex = player.currentRow - 1
        guard rowIndex < obstacles.count else { return }
        
        // Player hitbox - use a slightly smaller hitbox for forgiving gameplay
        let playerCenterX = player.xPosition
        let playerHalfWidth = (playerSize - 12) / 2 // Slightly smaller for forgiveness
        
        for obstacle in obstacles[rowIndex] {
            // Obstacle bounds
            let obstacleLeft = obstacle.xOffset
            let obstacleRight = obstacle.xOffset + obstacle.width
            
            // Check horizontal overlap only (same row means vertical overlap already)
            let playerLeft = playerCenterX - playerHalfWidth
            let playerRight = playerCenterX + playerHalfWidth
            
            // Check if ranges overlap
            if playerRight > obstacleLeft && playerLeft < obstacleRight {
                playerCollided()
                return
            }
        }
    }
    
    private func playerCollided() {
        player.hasCollided = true
        player.collisionCount += 1
        GameManager.shared.statistics.totalCollisions += 1
        GameManager.shared.saveData() // Persist collision count
        
        // Visual feedback - player bounces back
        let haptic = UIImpactFeedbackGenerator(style: .heavy)
        haptic.impactOccurred()
        
        // Move back to previous row
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            if player.currentRow > 0 {
                player.currentRow -= 1
                player.yPosition = CGFloat(player.currentRow) * rowHeight + rowHeight / 2
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.player.hasCollided = false
        }
    }
    
    private func gameWon() {
        // Prevent duplicate completion
        guard !hasCompletedLevel else { return }
        hasCompletedLevel = true
        
        stopGameLoop()
        gameState = .won
        
        let haptic = UINotificationFeedbackGenerator()
        haptic.notificationOccurred(.success)
        
        let withoutCollision = player.collisionCount == 0
        GameManager.shared.completeLevel(
            difficulty: level.difficulty,
            levelNumber: level.levelNumber,
            time: elapsedTime,
            withoutCollision: withoutCollision
        )
        
        // Mark tutorial as shown
        UserDefaults.standard.set(true, forKey: "tutorial_shown")
    }
    
    // MARK: - Player Controls
    func moveForward() {
        guard gameState == .playing, !player.isMoving else { return }
        
        waitStartTime = nil // Reset patience timer on first move
        
        player.isMoving = true
        
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()
        
        withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
            player.currentRow += 1
            player.yPosition = CGFloat(player.currentRow) * rowHeight + rowHeight / 2
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.player.isMoving = false
        }
    }
    
    func moveLeft() {
        guard gameState == .playing, !player.isMoving, player.currentLane > 0 else { return }
        
        player.isMoving = true
        
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()
        
        withAnimation(.spring(response: 0.15, dampingFraction: 0.8)) {
            player.currentLane -= 1
            player.xPosition = CGFloat(player.currentLane) * laneWidth + laneWidth / 2
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.player.isMoving = false
        }
    }
    
    func moveRight() {
        guard gameState == .playing, !player.isMoving, player.currentLane < level.laneCount - 1 else { return }
        
        player.isMoving = true
        
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()
        
        withAnimation(.spring(response: 0.15, dampingFraction: 0.8)) {
            player.currentLane += 1
            player.xPosition = CGFloat(player.currentLane) * laneWidth + laneWidth / 2
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.player.isMoving = false
        }
    }
    
    func dismissTutorial() {
        if tutorialStep < 2 {
            tutorialStep += 1
        } else {
            showTutorial = false
            UserDefaults.standard.set(true, forKey: "tutorial_shown")
        }
    }
    
    deinit {
        stopGameLoop()
    }
}

