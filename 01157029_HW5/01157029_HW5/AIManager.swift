//
//  AIManager.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/19.
//

import Foundation
import FoundationModels
import Combine

@MainActor
class AIManager: ObservableObject {
    
    private let model: SystemLanguageModel
    private var session: LanguageModelSession
    
    // 用於追蹤狀態
    @Published var isAnalyzing = false
    @Published var lastError: String?
    
    init() {
        // 取得系統語言模型
        self.model = SystemLanguageModel.default
        self.session = LanguageModelSession(model: SystemLanguageModel.default)
        
        print("AIManager 初始化完成")
    }
    
    /// 取得簡短情緒分析（返回 emotion 字串）
    func analyzeMoodOnly(_ text: String) async throws -> String {
        guard !text.isEmpty else {
            throw AIError.emptyInput
        }
        
        let prompt = """
        請分析以下日記內容的心情，並僅回傳一個情緒描述詞（例如：快樂、悲傷、平靜、焦慮等）。
        不要有任何其他說明，只要一個情緒詞即可。
        
        日記內容：
        \(text)
        """
        
        print("🤖 開始分析情緒...")
        
        do {
            let response = try await session.respond(to: prompt)
            let mood = response.content
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .components(separatedBy: .newlines)
                .first ?? "平靜"
            
            return mood
            
        } catch {
            throw AIError.analysisFailure(error.localizedDescription)
        }
    }
    
    /// 取得情緒分析 + 摘要
    func analyzeMoodAndSummary(_ text: String) async throws -> (String, String) {
        guard !text.isEmpty else {
            throw AIError.emptyInput
        }
        
        isAnalyzing = true
        lastError = nil
        
        defer {
            isAnalyzing = false
        }
        
        // 簡化的 prompt,更容易讓 AI 理解
        let prompt = """
        請用繁體中文分析這篇日記:
        \(text)
        
        請按照以下格式回答:
        情緒: [一個情緒詞,例如快樂/悲傷/平靜]
        摘要: [一句話摘要,不超過20字]
        """
        
        do {
            let response = try await session.respond(to: prompt)
            let result = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            
            
            var mood = "平靜"
            var summary = "今日心情記錄"
            
            // 方法 1: 嘗試用「情緒:」和「摘要:」來分割
            if result.contains("情緒:") && result.contains("摘要:") {
                let components = result.components(separatedBy: "\n")
                
                for component in components {
                    let line = component.trimmingCharacters(in: .whitespaces)
                    
                    if line.hasPrefix("情緒:") {
                        mood = line.replacingOccurrences(of: "情緒:", with: "")
                            .trimmingCharacters(in: .whitespaces)
                    } else if line.hasPrefix("摘要:") {
                        summary = line.replacingOccurrences(of: "摘要:", with: "")
                            .trimmingCharacters(in: .whitespaces)
                    }
                }
            }
            // 方法 2: 如果沒有標籤,嘗試用換行分割
            else {
                let lines = result.split(separator: "\n", omittingEmptySubsequences: true)
                
                if lines.count >= 2 {
                    mood = String(lines[0]).trimmingCharacters(in: .whitespacesAndNewlines)
                    summary = String(lines[1]).trimmingCharacters(in: .whitespacesAndNewlines)
                } else if lines.count == 1 {
                    // 如果只有一行,當作情緒
                    mood = String(lines[0]).trimmingCharacters(in: .whitespacesAndNewlines)
                    summary = "今日心情記錄"
                }
            }
            
            // 清理結果
            mood = mood.replacingOccurrences(of: "[", with: "")
                       .replacingOccurrences(of: "]", with: "")
                       .trimmingCharacters(in: .whitespaces)
            
            summary = summary.replacingOccurrences(of: "[", with: "")
                             .replacingOccurrences(of: "]", with: "")
                             .trimmingCharacters(in: .whitespaces)
            
            print("✅ 解析結果 - 情緒：\(mood)")
            print("✅ 解析結果 - 摘要：\(summary)")
            
            return (mood, summary)
            
        } catch let error as NSError {
            
            lastError = error.localizedDescription
            throw AIError.analysisFailure(error.localizedDescription)
        }
    }
    
    /// 重置 Session
    func resetSession() {
        session = LanguageModelSession(model: model)

    }
}

// MARK: - 錯誤定義

enum AIError: LocalizedError {
    case emptyInput
    case analysisFailure(String)
    case modelUnavailable
    
    var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "日記內容不能為空"
        case .analysisFailure(let detail):
            return "AI 分析失敗：\(detail)"
        case .modelUnavailable:
            return "系統語言模型不可用"
        }
    }
}

// MARK: - 測試用擴充

extension AIManager {
    
    /// 測試 AI 連接是否正常
    func testConnection() async -> Bool {
        do {
            let response = try await session.respond(to: "請回答：正常")
            print("✅ AI 連接測試成功：\(response.content)")
            return true
        } catch {
            print("❌ AI 連接測試失敗：\(error)")
            return false
        }
    }
    
    /// 產生測試用的情緒分析
    static func mockAnalysis() -> (String, String) {
        let moods = ["快樂", "平靜", "滿足", "愉快", "放鬆"]
        let summaries = [
            "今天過得很充實",
            "心情平靜愉快",
            "感覺很有成就感",
            "度過美好的一天",
            "輕鬆愉快的日子"
        ]
        
        return (moods.randomElement() ?? "平靜",
                summaries.randomElement() ?? "今日心情記錄")
    }
}
