//
//  AppTips.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/19.
//

import Foundation
import TipKit
import SwiftUI
import Combine

// MARK: - 首頁提示

/// 記錄第一篇日記的提示
struct FirstJournalTip: Tip {
    
    var title: Text {
        Text("開始記錄心情日記")
    }
    
    var message: Text? {
        Text("點擊「＋記錄心情」按鈕,寫下今天的感受和想法。")
    }
    
    var image: Image? {
        Image(systemName: "square.and.pencil")
    }
    
    // 規則：只在沒有日記時顯示
    var rules: [Rule] {
        [
            #Rule(Self.$hasCreatedJournal) { $0 == false }
        ]
    }
    
    @Parameter
    static var hasCreatedJournal: Bool = false
}

/// AI 分析功能提示
struct AIAnalysisTip: Tip {
    
    var title: Text {
        Text("試試 AI 心情分析")
    }
    
    var message: Text? {
        Text("使用「儲存與 AI 分析」按鈕,讓 AI 幫你分析情緒並產生摘要。")
    }
    
    var image: Image? {
        Image(systemName: "sparkles")
    }
    
    var actions: [Action] {
        [
            Action(id: "learn-more", title: "了解更多")
        ]
    }
    
    // 規則：已經有至少一篇日記,但還沒用過 AI 分析
    var rules: [Rule] {
        [
            #Rule(Self.$hasUsedAI) { $0 == false },
            #Rule(FirstJournalTip.$hasCreatedJournal) { $0 == true }
        ]
    }
    
    @Parameter
    static var hasUsedAI: Bool = false
}

/// 查看趨勢圖表提示
struct TrendChartTip: Tip {
    
    var title: Text {
        Text("查看心情變化趨勢")
    }
    
    var message: Text? {
        Text("記錄多篇日記後,可以在「查看趨勢」中看到你的心情變化圖表。")
    }
    
    var image: Image? {
        Image(systemName: "chart.line.uptrend.xyaxis")
    }
    
    // 規則：已經有 3 篇以上日記
    var rules: [Rule] {
        [
            #Rule(Self.$journalCount) { $0 >= 3 },
            #Rule(Self.$hasViewedChart) { $0 == false }
        ]
    }
    
    @Parameter
    static var journalCount: Int = 0
    
    @Parameter
    static var hasViewedChart: Bool = false
}

// MARK: - 編輯器提示

/// 選擇心情色調提示
struct MoodColorTip: Tip {
    
    var title: Text {
        Text("用顏色表達心情")
    }
    
    var message: Text? {
        Text("選擇一個代表今天心情的顏色,讓日記更加生動。")
    }
    
    var image: Image? {
        Image(systemName: "paintpalette")
    }
}

/// 情緒強度說明提示
struct MoodLevelTip: Tip {
    
    var title: Text {
        Text("標記情緒強度")
    }
    
    var message: Text? {
        Text("1 = 很糟糕,3 = 普通,5 = 很棒。這個數值會用於心情趨勢分析。")
    }
    
    var image: Image? {
        Image(systemName: "slider.horizontal.3")
    }
}

// MARK: - 日記列表提示

/// 長按刪除提示
struct DeleteJournalTip: Tip {
    
    var title: Text {
        Text("管理你的日記")
    }
    
    var message: Text? {
        Text("向左滑動可以刪除日記,或點擊日記進入編輯模式。")
    }
    
    var image: Image? {
        Image(systemName: "trash")
    }
    
    var rules: [Rule] {
        [
            #Rule(Self.$hasDeletedJournal) { $0 == false },
            #Rule(FirstJournalTip.$hasCreatedJournal) { $0 == true }
        ]
    }
    
    @Parameter
    static var hasDeletedJournal: Bool = false
}

// MARK: - TipKit 管理器

@MainActor
class TipKitManager: ObservableObject {
    
    static let shared = TipKitManager()
    
    // 發布狀態變更
    @Published var lastUpdate = Date()
    
    private init() {}
    
    /// 初始化 TipKit
    func configure() {
        #if DEBUG
        // 開發模式：每次啟動都重置提示（方便測試）
        try? Tips.resetDatastore()
        #endif
        
        // 配置 TipKit
        try? Tips.configure([
            .displayFrequency(.immediate),  // 立即顯示
            .datastoreLocation(.applicationDefault)  // 資料儲存位置
        ])
        
        print("✅ TipKit 已初始化")
    }
    
    /// 重置所有提示
    func resetAllTips() {
        try? Tips.resetDatastore()
        print("🔄 已重置所有提示")
    }
    
    // MARK: - 更新參數
    
    /// 使用者創建了第一篇日記
    func markFirstJournalCreated() {
        FirstJournalTip.hasCreatedJournal = true
        lastUpdate = Date()
        print("✅ 標記：已創建第一篇日記")
    }
    
    /// 使用者使用 AI 分析
    func markAIAnalysisUsed() {
        AIAnalysisTip.hasUsedAI = true
        lastUpdate = Date()
        print("✅ 標記：已使用 AI 分析")
    }
    
    /// 更新日記數量
    func updateJournalCount(_ count: Int) {
        TrendChartTip.journalCount = count
        lastUpdate = Date()
        print("✅ 更新日記數量：\(count)")
    }
    
    /// 使用者查看了趨勢圖表
    func markChartViewed() {
        TrendChartTip.hasViewedChart = true
        lastUpdate = Date()
        print("✅ 標記：已查看趨勢圖表")
    }
    
    /// 使用者刪除了日記
    func markJournalDeleted() {
        DeleteJournalTip.hasDeletedJournal = true
        lastUpdate = Date()
        print("✅ 標記：已刪除日記")
    }
}

// MARK: - 自訂提示樣式（可選）

struct CustomTipViewStyle: TipViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: 12) {
            if let image = configuration.image {
                image
                    .font(.title2)
                    .foregroundStyle(.blue)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                configuration.title
                    .font(.headline)
                
                if let message = configuration.message {
                    message
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                // 移除 actions 處理，讓系統自動處理
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
        )
        .padding(.horizontal)
    }
}
