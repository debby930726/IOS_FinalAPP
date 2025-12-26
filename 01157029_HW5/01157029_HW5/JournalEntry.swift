//
//  JournalEntry.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/17.
//
import Foundation
import SwiftUI

struct JournalEntry: Identifiable, Codable, Equatable {
    
    // MARK: - 屬性
    
    let id: UUID
    let date: Date
    var moodLevel: Int          // 1-5
    var title: String
    var content: String
    var moodColor: Color
    
    // AI 分析結果（可選）
    var aiMood: String?
    var aiSummary: String?
    
    // 照片（如果需要）
    var photoData: Data?
    var photoURLString: String?  // 網路圖片 URL
    
    // 便利屬性：取得照片 URL
    var photoURL: URL? {
        guard let urlString = photoURLString else { return nil }
        return URL(string: urlString)
    }
    
    // MARK: - 初始化
    
    init(id: UUID = UUID(),
         date: Date = Date(),
         moodLevel: Int,
         title: String,
         content: String,
         moodColor: Color,
         aiMood: String? = nil,
         aiSummary: String? = nil,
         photoData: Data? = nil,
         photoURLString: String? = nil) {
        
        self.id = id
        self.date = date
        self.moodLevel = moodLevel
        self.title = title
        self.content = content
        self.moodColor = moodColor
        self.aiMood = aiMood
        self.aiSummary = aiSummary
        self.photoData = photoData
        self.photoURLString = photoURLString
    }
    
    // MARK: - Codable 支援
    
    enum CodingKeys: String, CodingKey {
        case id, date, moodLevel, title, content
        case aiMood, aiSummary, photoData, photoURLString
        case colorRed, colorGreen, colorBlue, colorOpacity
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(Date.self, forKey: .date)
        moodLevel = try container.decode(Int.self, forKey: .moodLevel)
        title = try container.decode(String.self, forKey: .title)
        content = try container.decode(String.self, forKey: .content)
        aiMood = try container.decodeIfPresent(String.self, forKey: .aiMood)
        aiSummary = try container.decodeIfPresent(String.self, forKey: .aiSummary)
        photoData = try container.decodeIfPresent(Data.self, forKey: .photoData)
        photoURLString = try container.decodeIfPresent(String.self, forKey: .photoURLString)
        
        // 解碼 Color
        let red = try container.decode(Double.self, forKey: .colorRed)
        let green = try container.decode(Double.self, forKey: .colorGreen)
        let blue = try container.decode(Double.self, forKey: .colorBlue)
        let opacity = try container.decode(Double.self, forKey: .colorOpacity)
        
        moodColor = Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(id, forKey: .id)
        try container.encode(date, forKey: .date)
        try container.encode(moodLevel, forKey: .moodLevel)
        try container.encode(title, forKey: .title)
        try container.encode(content, forKey: .content)
        try container.encodeIfPresent(aiMood, forKey: .aiMood)
        try container.encodeIfPresent(aiSummary, forKey: .aiSummary)
        try container.encodeIfPresent(photoData, forKey: .photoData)
        try container.encodeIfPresent(photoURLString, forKey: .photoURLString)
        
        // 編碼 Color
        let uiColor = UIColor(moodColor)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        
        try container.encode(Double(red), forKey: .colorRed)
        try container.encode(Double(green), forKey: .colorGreen)
        try container.encode(Double(blue), forKey: .colorBlue)
        try container.encode(Double(alpha), forKey: .colorOpacity)
    }
    
    // MARK: - Equatable
    
    static func == (lhs: JournalEntry, rhs: JournalEntry) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - 便利方法

extension JournalEntry {
    
    /// 是否有 AI 分析結果
    var hasAIAnalysis: Bool {
        aiMood != nil && aiSummary != nil
    }
    
    /// 格式化日期
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "zh_TW")
        return formatter.string(from: date)
    }
    
    /// 短日期（例如：12/19）
    var shortDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd"
        return formatter.string(from: date)
    }
    
    /// 星期幾
    var weekday: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        formatter.locale = Locale(identifier: "zh_TW")
        return formatter.string(from: date)
    }
    
    /// 心情表情符號
    var moodEmoji: String {
        switch moodLevel {
        case 1: return "😢"
        case 2: return "😕"
        case 3: return "😐"
        case 4: return "🙂"
        case 5: return "😄"
        default: return "😐"
        }
    }
    
    /// 心情文字描述
    var moodDescription: String {
        switch moodLevel {
        case 1: return "很糟糕"
        case 2: return "不太好"
        case 3: return "普通"
        case 4: return "不錯"
        case 5: return "很棒"
        default: return "普通"
        }
    }
}

// MARK: - 測試資料

extension JournalEntry {
    
    /// 產生範例資料
    static var sample: JournalEntry {
        JournalEntry(
            date: Date(),
            moodLevel: 4,
            title: "美好的一天",
            content: "今天天氣很好，心情也很愉快。完成了很多工作，感覺很有成就感。",
            moodColor: .blue,
            aiMood: "快樂、滿足",
            aiSummary: "今天過得很充實，工作順利讓心情特別好。"
        )
    }
    
    /// 產生多筆測試資料
    static var samples: [JournalEntry] {
        let titles = ["美好的一天", "平靜的午後", "充實的週末", "忙碌的工作日", "放鬆時光"]
        let moods = [5, 4, 3, 2, 4]
        let colors: [Color] = [.blue, .green, .orange, .purple, .pink]
        
        return (0..<5).map { index in
            let date = Calendar.current.date(byAdding: .day, value: -index, to: Date()) ?? Date()
            return JournalEntry(
                date: date,
                moodLevel: moods[index],
                title: titles[index],
                content: "這是第 \(index + 1) 天的日記內容...",
                moodColor: colors[index],
                aiMood: index < 3 ? "愉快" : nil,
                aiSummary: index < 3 ? "今天過得很充實" : nil
            )
        }
    }
}
