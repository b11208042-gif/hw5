import SwiftUI
import Combine

// ====== 遊戲狀態與邏輯 ======
class PigGameViewModel: ObservableObject {
    // 兩位玩家的分數（playerScores[0] = 玩家1，playerScores[1] = 玩家2）
    @Published var playerScores: [Int] = [0, 0]
    
    // 目前輪到哪位玩家（0 = 玩家1，1 = 玩家2）
    @Published var currentPlayer: Int = 0
    
    // 本回合的暫時計分
    @Published var turnScore: Int = 0
    
    // 最後一次擲出的點數
    @Published var lastRoll: Int? = nil
    
    // 提示訊息（顯示狀態）
    @Published var message: String = "遊戲開始，玩家 1 先手"
    
    // 設定獲勝分數與雙 1 獎勵分數
    let winningScore: Int = 100
    let doubleOneBonus: Int = 10
    
    // 紀錄「上一個自己的回合是否是因為丟到 1 而結束」
    // rolledOneLastTurn[0] 對應玩家1，rolledOneLastTurn[1] 對應玩家2
    private var rolledOneLastTurn: [Bool] = [false, false]
    
    // 擲骰子
    func rollDice() {
        // 若已經有人贏了，就不再動作
        if playerScores[currentPlayer] >= winningScore {
            message = "遊戲已結束，請按『重新開始』。"
            return
        }
        
        let roll = Int.random(in: 1...6)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            lastRoll = roll
        }
        
        if roll == 1 {
            handleRollOne()
        } else {
            // 擲到 2–6：加入本回合暫分（不要在這裡改 rolledOneLastTurn）
            turnScore += roll
            message = "玩家 \(currentPlayer + 1) 擲出 \(roll)，本回合暫分：\(turnScore)"
        }
    }
    
    // 處理擲到 1 的情況（在這裡統一決定「是不是以 1 結束回合」）
    private func handleRollOne() {
        if rolledOneLastTurn[currentPlayer] {
            // ✅ 觸發「連續兩個自己的回合都是因 1 結束」的獎勵效果
            playerScores[currentPlayer] += doubleOneBonus
            turnScore = 0
            rolledOneLastTurn[currentPlayer] = false   // 發完獎勵後重置
            
            message = """
            玩家 \(currentPlayer + 1) 又丟到 1！
            連續兩個自己的回合都是因 1 結束，獎勵 +\(doubleOneBonus) 分。
            本回合 0 分，換人。
            """
            
            checkWinOrSwitch()
        } else {
            // 第一次以 1 結束自己的回合
            turnScore = 0
            rolledOneLastTurn[currentPlayer] = true
            message = "玩家 \(currentPlayer + 1) 擲出 1，本回合 0 分，換人。"
            checkWinOrSwitch()
        }
    }
    
    // 停手：把暫分加到總分，換人
    func hold() {
        if playerScores[currentPlayer] >= winningScore {
            message = "遊戲已結束，請按『重新開始』。"
            return
        }
        
        playerScores[currentPlayer] += turnScore
        let gained = turnScore
        turnScore = 0
        
        // 用「停手」結束，不算是因 1 結束回合
        rolledOneLastTurn[currentPlayer] = false
        
        message = "玩家 \(currentPlayer + 1) 停手，獲得 \(gained) 分。"
        
        checkWinOrSwitch()
    }
    
    // 檢查是否有人勝利；沒贏就換人
    private func checkWinOrSwitch() {
        if playerScores[currentPlayer] >= winningScore {
            message = "🎉 玩家 \(currentPlayer + 1) 以 \(playerScores[currentPlayer]) 分獲勝！按『重新開始』再玩一局。"
        } else {
            switchPlayer()
        }
    }
    
    // 換下一位玩家
    private func switchPlayer() {
        withAnimation(.easeInOut(duration: 0.25)) {
            currentPlayer = 1 - currentPlayer
        }
    }
    
    // 重新開始遊戲
    func resetGame() {
        withAnimation(.spring()) {
            playerScores = [0, 0]
            currentPlayer = 0
            turnScore = 0
            lastRoll = nil
            rolledOneLastTurn = [false, false]
            message = "遊戲重新開始，玩家 1 先手"
        }
    }
}

// ====== UI 元件：玩家卡片 ======
struct PlayerCard: View {
    let name: String
    let score: Int
    let isActive: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            Text(name)
                .font(.headline)
                .textCase(.uppercase)
                .foregroundStyle(isActive ? .white : .secondary)
            
            Text("\(score)")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            if isActive {
                Text("目前回合")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.15))
                    .clipShape(Capsule())
                    .foregroundStyle(.white)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: isActive
                ? [Color.blue.opacity(0.95), Color.cyan.opacity(0.8)]
                : [Color.gray.opacity(0.4), Color.gray.opacity(0.25)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(.white.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 8)
        .animation(.easeInOut(duration: 0.25), value: isActive)
    }
}

// ====== UI 元件：骰子視覺 ======
struct DiceView: View {
    let value: Int?
    let tint: Color      // 不同玩家用不同顏色
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.white.opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(tint.opacity(0.9), lineWidth: 4)
                )
                .shadow(color: tint.opacity(0.5), radius: 12, x: 0, y: 10)
            
            if let v = value {
                DicePipGrid(value: v, pipColor: tint)
                    .padding(20)
            } else {
                Text("準備擲骰")
                    .font(.headline)
                    .foregroundStyle(.gray)
            }
        }
        .frame(width: 140, height: 140)
    }
}

// 顯示骰子點點的 3x3 排列
struct DicePipGrid: View {
    let value: Int
    let pipColor: Color
    
    private var pattern: [[Bool]] {
        switch value {
        case 1:
            return [
                [false, false, false],
                [false, true,  false],
                [false, false, false]
            ]
        case 2:
            return [
                [true,  false, false],
                [false, false, false],
                [false, false, true ]
            ]
        case 3:
            return [
                [true,  false, false],
                [false, true,  false],
                [false, false, true ]
            ]
        case 4:
            return [
                [true,  false, true ],
                [false, false, false],
                [true,  false, true ]
            ]
        case 5:
            return [
                [true,  false, true ],
                [false, true,  false],
                [true,  false, true ]
            ]
        default: // 6
            return [
                [true,  false, true ],
                [true,  false, true ],
                [true,  false, true ]
            ]
        }
    }
    
    var body: some View {
        VStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { col in
                        if pattern[row][col] {
                            Circle()
                                .fill(pipColor.opacity(0.9))
                                .frame(width: 16, height: 16)
                        } else {
                            Circle()
                                .fill(Color.clear)
                                .frame(width: 16, height: 16)
                        }
                    }
                }
            }
        }
    }
}

// ====== 主畫面 ======
struct ContentView: View {
    @StateObject private var game = PigGameViewModel()
    
    // 用來觸發骰子旋轉動畫
    @State private var diceSpin: Double = 0
    
    var body: some View {
        ZStack {
            // 背景漸層
            LinearGradient(
                colors: [Color.black, Color.blue.opacity(0.6)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // 標題
                VStack(spacing: 4) {
                    Text("Pig Dice")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    Text("目標：先達到 \(game.winningScore) 分")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(.top, 12)
                
                // 玩家卡片
                HStack(spacing: 16) {
                    PlayerCard(
                        name: "玩家 1",
                        score: game.playerScores[0],
                        isActive: game.currentPlayer == 0
                    )
                    
                    PlayerCard(
                        name: "玩家 2",
                        score: game.playerScores[1],
                        isActive: game.currentPlayer == 1
                    )
                }
                
                // 中央區塊：骰子 + 本回合資訊
                HStack(spacing: 24) {
                    // 根據目前玩家切換骰子顏色
                    let currentTint: Color = (game.currentPlayer == 0) ? .green : .pink
                    
                    DiceView(value: game.lastRoll, tint: currentTint)
                        .rotation3DEffect(
                            .degrees(diceSpin),
                            axis: (x: 0.2, y: 0.8, z: 0.0)
                        )
                        .scaleEffect(1.0 + 0.05 * sin(diceSpin * .pi / 180))
                        .animation(.easeOut(duration: 0.4), value: diceSpin)
                    
                    VStack(alignment: .leading, spacing: 10) {
                        Text("目前輪到：玩家 \(game.currentPlayer + 1)")
                            .font(.headline)
                            .foregroundStyle(.white)
                        
                        Text("本回合暫分：\(game.turnScore)")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                        
                        if let roll = game.lastRoll {
                            Text("最後一次擲出：\(roll)")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.8))
                        } else {
                            Text("尚未擲骰")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        .ultraThinMaterial,
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(.white.opacity(0.2), lineWidth: 1)
                    )
                }
                
                // 按鈕區
                VStack(spacing: 12) {
                    HStack(spacing: 16) {
                        Button {
                            diceSpin += 360        // 每按一次多轉一圈
                            game.rollDice()
                        } label: {
                            Label("擲骰子", systemImage: "die.face.5.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.cyan)
                        
                        Button {
                            game.hold()
                        } label: {
                            Label("停手", systemImage: "hand.raised.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                        .tint(.orange)
                    }
                    
                    Button {
                        diceSpin = 0
                        game.resetGame()
                    } label: {
                        Label("重新開始", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.medium))
                            .padding(.vertical, 8)
                            .padding(.horizontal, 16)
                    }
                    .foregroundStyle(.white.opacity(0.9))
                }
                .padding(.top, 4)
                
                // 訊息顯示
                Text(game.message)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                
                Spacer()
            }
            .padding(.horizontal, 20)
        }
    }
}

// 預覽（在 Xcode Canvas 用）
#Preview {
    ContentView()
}
