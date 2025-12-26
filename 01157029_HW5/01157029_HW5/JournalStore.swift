//
//  JournalStore.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/17.
//

import SwiftUI
import TipKit
import Combine
import Charts
import Foundation

class JournalStore: ObservableObject {

    @Published var journals: [JournalEntry] = []

    // MARK: - 新增日記
    
    /// 新增日記
    func addJournal(_ journal: JournalEntry) {
        journals.insert(journal, at: 0)
    }

    // MARK: - AI

    func updateAI(for journal: JournalEntry, mood: String, summary: String) {
        guard let index = journals.firstIndex(where: { $0.id == journal.id }) else {
            print("找不到對應的日記 ID: \(journal.id)")
            return
        }

        DispatchQueue.main.async { [weak self] in
            self?.journals[index].aiMood = mood
            self?.journals[index].aiSummary = summary
            print("已更新日記 \(journal.id) 的 AI 分析結果")
        }
    }
    
    func batchUpdateAI(_ updates: [(journal: JournalEntry, mood: String, summary: String)]) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            for update in updates {
                if let index = self.journals.firstIndex(where: { $0.id == update.journal.id }) {
                    self.journals[index].aiMood = update.mood
                    self.journals[index].aiSummary = update.summary
                }
            }
        }
    }

    // MARK: - 今日日記

    /// 取得今天的日記
    var todayJournal: JournalEntry? {
        let calendar = Calendar.current
        return journals.first {
            calendar.isDateInToday($0.date)
        }
    }
    
    /// 檢查今天是否已有日記
    var hasTodayJournal: Bool {
        todayJournal != nil
    }

    // MARK: - 刪除與編輯
    
    /// 刪除指定日記
    func deleteJournal(_ journal: JournalEntry) {
        journals.removeAll { $0.id == journal.id }
    }
    
    /// 刪除多筆日記
    func deleteJournals(at offsets: IndexSet) {
        journals.remove(atOffsets: offsets)
    }
    
    /// 更新日記內容
    func updateJournal(_ journal: JournalEntry,
                      title: String? = nil,
                      content: String? = nil,
                      moodLevel: Int? = nil,
                      moodColor: Color? = nil,
                      photoData: Data? = nil,
                      photoURLString: String? = nil,
                      clearPhoto: Bool = false) {
        guard let index = journals.firstIndex(where: { $0.id == journal.id }) else {
            print("找不到要更新的日記 ID: \(journal.id)")
            return
        }
        
        if let title = title {
            journals[index].title = title
        }
        if let content = content {
            journals[index].content = content
        }
        if let moodLevel = moodLevel {
            journals[index].moodLevel = moodLevel
        }
        if let moodColor = moodColor {
            journals[index].moodColor = moodColor
        }
        
        // 照片處理
        if clearPhoto {
            // 清除所有照片
            journals[index].photoData = nil
            journals[index].photoURLString = nil
        } else {
            // 更新照片
            if let photoData = photoData {
                journals[index].photoData = photoData
                journals[index].photoURLString = nil
            } else if let photoURLString = photoURLString {
                journals[index].photoURLString = photoURLString
                journals[index].photoData = nil
            }
        }
        
        // 強制觸發 UI 更新
        objectWillChange.send()
    }
}

// MARK: - 查詢與統計

extension JournalStore {

    /// 取得依日期排序的日記（舊 → 新）
    var sortedJournals: [JournalEntry] {
        journals.sorted { $0.date < $1.date }
    }
    
    /// 取得依日期排序的日記（新 → 舊）
    var sortedJournalsDescending: [JournalEntry] {
        journals.sorted { $0.date > $1.date }
    }

    /// 取得最近 N 天的日記
    func journalsInLast(days: Int) -> [JournalEntry] {
        let calendar = Calendar.current
        guard let startDate = calendar.date(
            byAdding: .day,
            value: -days + 1,
            to: Date()
        ) else {
            return []
        }

        return sortedJournals.filter {
            $0.date >= startDate
        }
    }
    
    /// 取得指定月份的日記
    func journalsInMonth(_ date: Date) -> [JournalEntry] {
        let calendar = Calendar.current
        return journals.filter {
            calendar.isDate($0.date, equalTo: date, toGranularity: .month)
        }
    }
    
    /// 取得指定日期範圍的日記
    func journals(from startDate: Date, to endDate: Date) -> [JournalEntry] {
        journals.filter {
            $0.date >= startDate && $0.date <= endDate
        }.sorted { $0.date < $1.date }
    }
    
    /// 計算平均心情指數
    var averageMoodLevel: Double {
        guard !journals.isEmpty else { return 0 }
        let total = journals.reduce(0) { $0 + $1.moodLevel }
        return Double(total) / Double(journals.count)
    }
    
    /// 計算最近 N 天的平均心情
    func averageMoodLevel(lastDays: Int) -> Double {
        let recentJournals = journalsInLast(days: lastDays)
        guard !recentJournals.isEmpty else { return 0 }
        
        let total = recentJournals.reduce(0) { $0 + $1.moodLevel }
        return Double(total) / Double(recentJournals.count)
    }
    
    /// 取得擁有 AI 分析的日記
    var journalsWithAI: [JournalEntry] {
        journals.filter { $0.aiMood != nil && $0.aiSummary != nil }
    }
    
    /// 計算 AI 分析完成率
    var aiAnalysisRate: Double {
        guard !journals.isEmpty else { return 0 }
        let analyzed = journalsWithAI.count
        return Double(analyzed) / Double(journals.count)
    }
}

// MARK: - 儲存

extension JournalStore {
    
    private static let saveKey = "SavedJournals"
    
    /// 儲存到 UserDefaults
    func saveToUserDefaults() {
        if let encoded = try? JSONEncoder().encode(journals) {
            UserDefaults.standard.set(encoded, forKey: Self.saveKey)
            print("已儲存 \(journals.count) 筆日記")
        }
    }
    
    /// 從 UserDefaults 載入
    func loadFromUserDefaults() {
        if let data = UserDefaults.standard.data(forKey: Self.saveKey),
           let decoded = try? JSONDecoder().decode([JournalEntry].self, from: data) {
            journals = decoded
            print("已載入 \(journals.count) 筆日記")
        }
    }
    
    /// 清除所有資料
    func clearAll() {
        journals.removeAll()
        UserDefaults.standard.removeObject(forKey: Self.saveKey)
    }
}
