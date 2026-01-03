import SwiftUI

struct GameView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var engine: GameEngine
    @State private var showPauseMenu = false
    @State private var showWinOverlay = false
    @State private var navigateToNextLevel = false
    @State private var nextLevelToPlay: GameLevel?
    
    let level: GameLevel
    
    init(level: GameLevel) {
        self.level = level
        _engine = StateObject(wrappedValue: GameEngine(level: level, gameWidth: UIScreen.main.bounds.width - 40))
    }
    
    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                gameHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                
                // Game Area
                gameArea
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                
                Spacer()
                
                // Start button (only shown when ready)
                if engine.gameState == .ready {
                    startButton
                        .padding(.horizontal, 40)
                        .padding(.bottom, 40)
                }
            }
            
            // Tutorial Overlay
            if engine.showTutorial {
                tutorialOverlay
            }
            
            // Pause Menu
            if showPauseMenu {
                pauseMenuOverlay
            }
            
            // Win Overlay
            if showWinOverlay {
                winOverlay
            }
        }
        .navigationBarHidden(true)
        .onChange(of: engine.gameState) { newState in
            if newState == .won {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                    showWinOverlay = true
                }
            }
        }
        .fullScreenCover(isPresented: $navigateToNextLevel) {
            if let nextLevel = nextLevelToPlay {
                GameView(level: nextLevel)
            }
        }
    }
    
    // MARK: - Game Header
    private var gameHeader: some View {
        HStack {
            // Back/Pause button
            Button {
                if engine.gameState == .playing {
                    engine.pauseGame()
                    showPauseMenu = true
                } else {
                    dismiss()
                }
            } label: {
                Image(systemName: engine.gameState == .playing ? "pause.fill" : "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.15))
                    )
            }
            
            Spacer()
            
            // Level info
            VStack(spacing: 2) {
                Text(level.displayName)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(level.difficulty.rawValue)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(level.difficulty.color)
            }
            
            Spacer()
            
            // Timer
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.1f", engine.elapsedTime))
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundColor(AppTheme.goldenYellow)
                
                Text("seconds")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }
            .frame(width: 70)
        }
    }
    
    // MARK: - Game Area
    private var gameArea: some View {
        GeometryReader { geometry in
            let gameWidth = geometry.size.width
            let laneWidth = gameWidth / CGFloat(level.laneCount)
            let rowHeight: CGFloat = 70
            let totalHeight = CGFloat(level.rowCount + 2) * rowHeight
            
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    ZStack {
                        // Lane background
                        VStack(spacing: 0) {
                            // Start zone
                            Rectangle()
                                .fill(AppTheme.goldenYellow.opacity(0.2))
                                .frame(height: rowHeight)
                                .overlay(
                                    Text("START")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(AppTheme.goldenYellow.opacity(0.6))
                                )
                            
                            // Obstacle rows
                            ForEach(0..<level.rowCount, id: \.self) { row in
                                Rectangle()
                                    .fill(row % 2 == 0 ? AppTheme.deepTeal : AppTheme.darkTeal)
                                    .frame(height: rowHeight)
                                    .overlay(
                                        // Lane dividers
                                        HStack(spacing: 0) {
                                            ForEach(0..<level.laneCount, id: \.self) { lane in
                                                Rectangle()
                                                    .fill(Color.clear)
                                                    .frame(width: laneWidth)
                                                    .overlay(
                                                        Rectangle()
                                                            .fill(Color.white.opacity(0.05))
                                                            .frame(width: 1),
                                                        alignment: .trailing
                                                    )
                                            }
                                        }
                                    )
                            }
                            
                            // Finish zone
                            Rectangle()
                                .fill(AppTheme.goldenYellow.opacity(0.3))
                                .frame(height: rowHeight)
                                .overlay(
                                    Text("FINISH")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(AppTheme.goldenYellow)
                                )
                        }
                        .frame(width: gameWidth)
                        .id("gameBoard")
                        
                        // Obstacles
                        ForEach(0..<engine.obstacles.count, id: \.self) { rowIndex in
                            ForEach(engine.obstacles[rowIndex]) { obstacle in
                                ObstacleView(obstacle: obstacle, rowHeight: rowHeight, rowIndex: rowIndex)
                            }
                        }
                        
                        // Player
                        PlayerView(
                            player: engine.player,
                            hasCollided: engine.player.hasCollided,
                            laneWidth: laneWidth,
                            rowHeight: rowHeight
                        )
                    }
                    .frame(width: gameWidth, height: totalHeight)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(AppTheme.deepTeal)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.1), lineWidth: 2)
                    )
                }
                .onChange(of: engine.player.currentRow) { _ in
                    // Auto-scroll to follow player
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 20)
                    .onEnded { value in
                        handleSwipe(value)
                    }
            )
            .simultaneousGesture(
                TapGesture()
                    .onEnded {
                        engine.moveForward()
                    }
            )
        }
        .frame(height: min(CGFloat(level.rowCount + 2) * 70, UIScreen.main.bounds.height * 0.6))
    }
    
    private func handleSwipe(_ value: DragGesture.Value) {
        let horizontalDistance = value.translation.width
        let verticalDistance = value.translation.height
        
        if abs(horizontalDistance) > abs(verticalDistance) {
            if horizontalDistance > 0 {
                engine.moveRight()
            } else {
                engine.moveLeft()
            }
        } else if verticalDistance < 0 {
            engine.moveForward()
        }
    }
    
    // MARK: - Start Button
    private var startButton: some View {
        Button {
            engine.startGame()
        } label: {
            HStack {
                Image(systemName: "play.fill")
                    .font(.system(size: 18))
                Text("Start")
            }
        }
        .buttonStyle(PrimaryButtonStyle())
        .pulse()
    }
    
    // MARK: - Tutorial Overlay
    private var tutorialOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Tutorial content
                VStack(spacing: 20) {
                    Image(systemName: tutorialIcon)
                        .font(.system(size: 60))
                        .foregroundColor(AppTheme.goldenYellow)
                    
                    Text(tutorialTitle)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    
                    Text(tutorialDescription)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .padding(30)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(AppTheme.deepTeal)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .stroke(AppTheme.goldenYellow.opacity(0.3), lineWidth: 2)
                        )
                )
                .padding(.horizontal, 30)
                
                Spacer()
                
                Button {
                    engine.dismissTutorial()
                } label: {
                    Text(engine.tutorialStep < 2 ? "Next" : "Got it!")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 60)
                .padding(.bottom, 50)
            }
        }
        .transition(.opacity)
    }
    
    private var tutorialIcon: String {
        switch engine.tutorialStep {
        case 0: return "hand.tap.fill"
        case 1: return "hand.draw.fill"
        default: return "checkmark.circle.fill"
        }
    }
    
    private var tutorialTitle: String {
        switch engine.tutorialStep {
        case 0: return "Tap to Move Forward"
        case 1: return "Swipe to Change Lane"
        default: return "Avoid Obstacles"
        }
    }
    
    private var tutorialDescription: String {
        switch engine.tutorialStep {
        case 0: return "Tap anywhere on the game area to move your cube forward by one row."
        case 1: return "Swipe left or right to quickly change lanes and avoid obstacles."
        default: return "Time your moves carefully. Watch the patterns and cross safely to the finish!"
        }
    }
    
    // MARK: - Pause Menu Overlay
    private var pauseMenuOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    showPauseMenu = false
                    engine.resumeGame()
                }
            
            VStack(spacing: 20) {
                Text("Paused")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                VStack(spacing: 14) {
                    Button {
                        showPauseMenu = false
                        engine.resumeGame()
                    } label: {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Resume")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    
                    Button {
                        showPauseMenu = false
                        engine.restartGame()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Restart")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    
                    Button {
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "xmark")
                            Text("Exit")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.horizontal, 40)
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(AppTheme.deepTeal)
            )
            .padding(.horizontal, 30)
        }
    }
    
    // MARK: - Win Overlay
    private var winOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 25) {
                // Trophy icon
                ZStack {
                    Circle()
                        .fill(AppTheme.goldenYellow.opacity(0.2))
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 50))
                        .foregroundColor(AppTheme.goldenYellow)
                }
                .glow(color: AppTheme.goldenYellow, radius: 20)
                
                Text("Level Complete!")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                // Stats
                HStack(spacing: 30) {
                    VStack(spacing: 4) {
                        Text(String(format: "%.1fs", engine.elapsedTime))
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .foregroundColor(AppTheme.goldenYellow)
                        Text("Time")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    
                    Rectangle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 1, height: 40)
                    
                    VStack(spacing: 4) {
                        HStack(spacing: 4) {
                            if engine.player.collisionCount == 0 {
                                Image(systemName: "star.fill")
                                    .foregroundColor(AppTheme.goldenYellow)
                            }
                            Text("\(engine.player.collisionCount)")
                                .font(.system(size: 24, weight: .bold, design: .monospaced))
                                .foregroundColor(engine.player.collisionCount == 0 ? AppTheme.goldenYellow : AppTheme.orangeRed)
                        }
                        Text("Collisions")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
                .padding(.vertical, 10)
                
                VStack(spacing: 14) {
                    if hasNextLevel {
                        Button {
                            goToNextLevel()
                        } label: {
                            HStack {
                                Text("Next Level")
                                Image(systemName: "arrow.right")
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    
                    Button {
                        showWinOverlay = false
                        engine.restartGame()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Play Again")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    
                    Button {
                        dismiss()
                    } label: {
                        Text("Back to Levels")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.horizontal, 30)
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(AppTheme.deepTeal)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(AppTheme.goldenYellow.opacity(0.3), lineWidth: 2)
                    )
            )
            .padding(.horizontal, 20)
        }
    }
    
    private var hasNextLevel: Bool {
        guard let levels = GameManager.shared.levels[level.difficulty] else { return false }
        return level.levelNumber < levels.count
    }
    
    private func goToNextLevel() {
        guard let levels = GameManager.shared.levels[level.difficulty],
              level.levelNumber < levels.count else { return }
        
        let nextLevel = levels[level.levelNumber]
        guard nextLevel.isUnlocked else {
            // If next level somehow not unlocked, just dismiss
            dismiss()
            return
        }
        
        nextLevelToPlay = nextLevel
        showWinOverlay = false
        navigateToNextLevel = true
    }
}

// MARK: - Next Level Navigation
extension GameView {
    @ViewBuilder
    var nextLevelDestination: some View {
        if let nextLevel = nextLevelToPlay {
            GameView(level: nextLevel)
        }
    }
}

// MARK: - Player View
struct PlayerView: View {
    let player: Player
    let hasCollided: Bool
    let laneWidth: CGFloat
    let rowHeight: CGFloat
    
    var body: some View {
        ZStack {
            // Glow effect
            RoundedRectangle(cornerRadius: 8)
                .fill(AppTheme.goldenYellow.opacity(0.4))
                .frame(width: 50, height: 50)
                .blur(radius: 10)
            
            // Player cube
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    LinearGradient(
                        colors: hasCollided ? [.red, .red.opacity(0.7)] : [AppTheme.goldenYellow, AppTheme.orangeRed],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 40, height: 40)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.5), lineWidth: 2)
                )
                .shadow(color: AppTheme.goldenYellow.opacity(0.5), radius: 8)
        }
        .position(x: player.xPosition, y: player.yPosition)
        .scaleEffect(hasCollided ? 0.8 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.6), value: hasCollided)
    }
}

// MARK: - Obstacle View
struct ObstacleView: View {
    let obstacle: Obstacle
    let rowHeight: CGFloat
    let rowIndex: Int
    
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(
                LinearGradient(
                    colors: [AppTheme.orangeRed, AppTheme.orangeRed.opacity(0.8)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: obstacle.width, height: 35)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: AppTheme.orangeRed.opacity(0.4), radius: 4)
            .position(
                x: obstacle.xOffset + obstacle.width / 2,
                y: CGFloat(rowIndex + 1) * rowHeight + rowHeight / 2
            )
    }
}

#Preview {
    GameView(level: GameLevel(difficulty: .easy, levelNumber: 1, isUnlocked: true))
}

