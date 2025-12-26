//
//  AIJournalAssistant.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/26.
//

import Foundation
import FoundationModels
import Combine

@MainActor
class AIJournalAssistant: ObservableObject {
    
    private let model = SystemLanguageModel.default
    private var session: LanguageModelSession
    
    @Published var isProcessing = false
    @Published var conversation: [Message] = []
    
    struct Message: Identifiable {
        let id = UUID()
        let role: Role
        let content: String
        let timestamp = Date()
        
        enum Role {
            case user
            case assistant
            case system
        }
    }
    
    init() {
        session = LanguageModelSession(model: model)
        print("AI助手初始化完成")
    }
    
    // MARK: - Tool Definitions
    
    /// 定義 AI 可以使用的工具
    private func getAvailableTools() -> [JournalTool] {
        return [
            .searchJournals,
            .getMoodStats,
            .getRecentJournals,
            .suggestJournalPrompt
        ]
    }
    
    // MARK: - 與 AI 對話
    
    func chat(message: String, journalStore: JournalStore, weather: LocationWeather?) async throws -> String {
        
        isProcessing = true
        defer { isProcessing = false }
        
        // 添加使用者訊息
        conversation.append(Message(role: .user, content: message))
        
        // 構建包含工具的 Prompt
        let systemPrompt = buildSystemPrompt(journalStore: journalStore, weather: weather)
        let fullPrompt = """
        \(systemPrompt)
        
        使用者問題: \(message)
        
        請根據提供的工具和資料回答使用者的問題。
        """
        
        print("AI 處理中...")
        print("問題: \(message)")
        
        do {
            let response = try await session.respond(to: fullPrompt)
            let reply = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // 檢查是否需要執行工具
            let (needsTool, toolResult) = await checkAndExecuteTool(
                response: reply,
                journalStore: journalStore
            )
            
            var finalReply = reply
            
            if needsTool, let toolResult = toolResult {
                // 如果執行了工具,用結果再問一次 AI
                let followUpPrompt = """
                工具執行結果:
                \(toolResult)
                
                請根據這個結果回答使用者的問題: \(message)
                """
                
                let finalResponse = try await session.respond(to: followUpPrompt)
                finalReply = finalResponse.content.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            
            conversation.append(Message(role: .assistant, content: finalReply))
            print("AI回應完成")
            
            return finalReply
            
        } catch {
            print("AI處理失敗: \(error)")
            throw error
        }
    }
    
    // MARK: - System Prompt
    
    private func buildSystemPrompt(journalStore: JournalStore, weather: LocationWeather?) -> String {
        let journalCount = journalStore.journals.count
        let avgMood = journalStore.averageMoodLevel
        let todayJournal = journalStore.todayJournal
        
        var prompt = """
        你是一個溫暖、支持性的日記助手。你可以幫助使用者:
        1. 查詢過去的日記
        2. 分析心情趨勢
        3. 提供記錄建議
        
        當前狀態:
        - 日記總數: \(journalCount) 篇
        - 平均心情: \(String(format: "%.1f", avgMood)) / 5.0
        - 今日已記錄: \(todayJournal != nil ? "是" : "否")
        """
        
        if let weather = weather {
            prompt += """
            
            - 當前天氣: \(weather.weatherDescription ?? "未知")
            - 溫度: \(weather.minTemperature ?? "--")°C - \(weather.maxTemperature ?? "--")°C
            """
        }
        
        prompt += """
        
        
        可用工具:
        1. searchJournals(關鍵字) - 搜尋包含特定關鍵字的日記
        2. getMoodStats(天數) - 取得最近N天的心情統計
        3. getRecentJournals(數量) - 取得最近的日記
        4. suggestJournalPrompt() - 根據天氣和歷史記錄建議今日記錄內容
        """
        
        return prompt
    }
    
    // MARK: - Tool Execution
    
    private func checkAndExecuteTool(
        response: String,
        journalStore: JournalStore
    ) async -> (Bool, String?) {
        
        // 簡單的關鍵字匹配來判斷要用哪個工具
        if response.contains("searchJournals") || response.contains("搜尋") {
            // 提取關鍵字
            let keyword = extractKeyword(from: response)
            return (true, searchJournals(keyword: keyword, store: journalStore))
        }
        
        if response.contains("getMoodStats") || response.contains("統計") || response.contains("趨勢") {
            let days = extractDays(from: response) ?? 7
            return (true, getMoodStats(days: days, store: journalStore))
        }
        
        if response.contains("getRecentJournals") || response.contains("最近") {
            let count = extractCount(from: response) ?? 5
            return (true, getRecentJournals(count: count, store: journalStore))
        }
        
        if response.contains("suggestJournalPrompt") || response.contains("建議") {
            return (true, suggestJournalPrompt(store: journalStore))
        }
        
        return (false, nil)
    }
    
    // MARK: - Tool Implementations
    
    private func searchJournals(keyword: String, store: JournalStore) -> String {
        print("搜尋日記: \(keyword)")
        
        let results = store.journals.filter { journal in
            journal.title.contains(keyword) || journal.content.contains(keyword)
        }
        
        if results.isEmpty {
            return "沒有找到包含「\(keyword)」的日記。"
        }
        
        var output = "找到 \(results.count) 篇相關日記:\n\n"
        for (index, journal) in results.prefix(5).enumerated() {
            output += "\(index + 1). \(journal.formattedDate) - \(journal.title)\n"
            output += "   心情: \(journal.moodLevel)/5, 內容: \(journal.content.prefix(50))...\n\n"
        }
        
        return output
    }
    
    private func getMoodStats(days: Int, store: JournalStore) -> String {
        print("統計最近 \(days) 天心情")
        
        let recentJournals = store.journalsInLast(days: days)
        
        if recentJournals.isEmpty {
            return "最近 \(days) 天沒有日記記錄。"
        }
        
        let avgMood = recentJournals.reduce(0) { $0 + $1.moodLevel } / recentJournals.count
        let maxMood = recentJournals.map { $0.moodLevel }.max() ?? 0
        let minMood = recentJournals.map { $0.moodLevel }.min() ?? 0
        
        return """
        最近 \(days) 天統計:
        - 記錄天數: \(recentJournals.count) 天
        - 平均心情: \(avgMood)/5
        - 最高心情: \(maxMood)/5
        - 最低心情: \(minMood)/5
        """
    }
    
    private func getRecentJournals(count: Int, store: JournalStore) -> String {
        print("取得最近 \(count) 篇日記")
        
        let recent = Array(store.journals.prefix(count))
        
        if recent.isEmpty {
            return "還沒有任何日記記錄。"
        }
        
        var output = "最近 \(recent.count) 篇日記:\n\n"
        for (index, journal) in recent.enumerated() {
            output += "\(index + 1). \(journal.formattedDate) - \(journal.title)\n"
            output += "   心情: \(journal.moodEmoji) \(journal.moodLevel)/5\n"
            if let aiMood = journal.aiMood {
                output += "   AI分析: \(aiMood)\n"
            }
            output += "\n"
        }
        
        return output
    }
    
    private func suggestJournalPrompt(store: JournalStore) -> String {
        print("💡 產生記錄建議")
        
        let recentMood = store.journals.prefix(3).map { $0.moodLevel }
        let avgRecent = recentMood.isEmpty ? 3.0 : Double(recentMood.reduce(0, +)) / Double(recentMood.count)
        
        var suggestions = "今日記錄建議:\n\n"
        
        if avgRecent >= 4.0 {
            suggestions += "最近心情很好!可以記錄:\n"
            suggestions += "- 是什麼讓你感到開心?\n"
            suggestions += "- 有什麼想持續保持的習慣?\n"
        } else if avgRecent <= 2.0 {
            suggestions += "最近似乎有些低落,可以寫寫:\n"
            suggestions += "- 今天有什麼小確幸?\n"
            suggestions += "- 有什麼想改變的嗎?\n"
        } else {
            suggestions += "今天過得如何?可以記錄:\n"
            suggestions += "- 今天做了什麼有趣的事?\n"
            suggestions += "- 有什麼感觸或想法?\n"
        }
        
        return suggestions
    }
    
    // MARK: - Helper Functions
    
    private func extractKeyword(from text: String) -> String {
        // 簡單提取,實際可以更複雜
        if text.contains("「") && text.contains("」") {
            let start = text.range(of: "「")?.upperBound
            let end = text.range(of: "」")?.lowerBound
            if let start = start, let end = end {
                return String(text[start..<end])
            }
        }
        return ""
    }
    
    private func extractDays(from text: String) -> Int? {
        let numbers = text.components(separatedBy: CharacterSet.decimalDigits.inverted)
            .compactMap { Int($0) }
        return numbers.first
    }
    
    private func extractCount(from text: String) -> Int? {
        let numbers = text.components(separatedBy: CharacterSet.decimalDigits.inverted)
            .compactMap { Int($0) }
        return numbers.first
    }
    
    func clearConversation() {
        conversation.removeAll()
    }
}

// MARK: - Tool Enum

enum JournalTool {
    case searchJournals
    case getMoodStats
    case getRecentJournals
    case suggestJournalPrompt
    
    var name: String {
        switch self {
        case .searchJournals: return "搜尋日記"
        case .getMoodStats: return "心情統計"
        case .getRecentJournals: return "最近日記"
        case .suggestJournalPrompt: return "記錄建議"
        }
    }
    
    var description: String {
        switch self {
        case .searchJournals:
            return "搜尋包含特定關鍵字的日記"
        case .getMoodStats:
            return "取得指定天數內的心情統計"
        case .getRecentJournals:
            return "取得最近的幾篇日記"
        case .suggestJournalPrompt:
            return "根據歷史記錄建議今日記錄內容"
        }
    }
}
