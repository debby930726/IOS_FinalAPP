//
//  MoodChartView.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/12.
//

import SwiftUI
import Charts
import TipKit
import Combine

struct MoodChartView: View {
    
    @EnvironmentObject var journalStore: JournalStore
    @EnvironmentObject var tipKitManager: TipKitManager
    
    @State private var selectedPeriod: Period = .week
    
    enum Period: String, CaseIterable {
        case week = "最近 7 天"
        case twoWeeks = "最近 14 天"
        case month = "最近 30 天"
        case all = "全部"
        
        var days: Int? {
            switch self {
            case .week: return 7
            case .twoWeeks: return 14
            case .month: return 30
            case .all: return nil
            }
        }
    }
    
    var displayedJournals: [JournalEntry] {
        if let days = selectedPeriod.days {
            return journalStore.journalsInLast(days: days)
        } else {
            return journalStore.sortedJournals
        }
    }
    
    var averageMood: Double {
        guard !displayedJournals.isEmpty else { return 0 }
        let total = displayedJournals.reduce(0) { $0 + $1.moodLevel }
        return Double(total) / Double(displayedJournals.count)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 時間範圍選擇
                Picker("時間範圍", selection: $selectedPeriod) {
                    ForEach(Period.allCases, id: \.self) { period in
                        Text(period.rawValue).tag(period)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                if displayedJournals.isEmpty {
                    emptyStateView
                } else {
                    // 統計卡片
                    statsCardsView
                    
                    // 心情趨勢圖
                    moodTrendChart
                    
                    // 心情分布圖
                    moodDistributionChart
                    
                    // AI 分析詞雲（如果有 AI 分析）
                    if !journalStore.journalsWithAI.isEmpty {
                        aiMoodWordsView
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("心情趨勢")
        .onAppear {
            // ✅ 標記已查看趨勢圖表
            tipKitManager.markChartViewed()
        }
    }
    
    // MARK: - 統計卡片
    
    private var statsCardsView: some View {
        HStack(spacing: 16) {
            StatCard(
                title: "平均心情",
                value: String(format: "%.1f", averageMood),
                icon: "heart.fill",
                color: .red
            )
            
            StatCard(
                title: "記錄天數",
                value: "\(displayedJournals.count)",
                icon: "calendar",
                color: .blue
            )
            
            StatCard(
                title: "最高心情",
                value: "\(displayedJournals.map { $0.moodLevel }.max() ?? 0)",
                icon: "arrow.up.circle.fill",
                color: .green
            )
        }
        .padding(.horizontal)
    }
    
    // MARK: - 心情趨勢圖
    
    private var moodTrendChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("心情變化趨勢")
                .font(.headline)
                .padding(.horizontal)
            
            Chart(displayedJournals) { journal in
                LineMark(
                    x: .value("日期", journal.date),
                    y: .value("心情", journal.moodLevel)
                )
                .foregroundStyle(Color.blue)
                .symbol(Circle())
                
                PointMark(
                    x: .value("日期", journal.date),
                    y: .value("心情", journal.moodLevel)
                )
                .foregroundStyle(journal.moodColor)
            }
            .chartYScale(domain: 0...5)
            .chartYAxis {
                AxisMarks(position: .leading, values: [1, 2, 3, 4, 5]) { value in
                    AxisValueLabel {
                        if let intValue = value.as(Int.self) {
                            Text("\(intValue)")
                        }
                    }
                    AxisGridLine()
                }
            }
            .frame(height: 250)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
            .padding(.horizontal)
        }
    }
    
    // MARK: - 心情分布圖
    
    private var moodDistributionChart: some View {
        let distribution = Dictionary(grouping: displayedJournals) { $0.moodLevel }
            .mapValues { $0.count }
            .sorted { $0.key < $1.key }
        
        return VStack(alignment: .leading, spacing: 12) {
            Text("心情分布")
                .font(.headline)
                .padding(.horizontal)
            
            Chart {
                ForEach(distribution, id: \.key) { mood, count in
                    BarMark(
                        x: .value("心情等級", moodLabel(mood)),
                        y: .value("次數", count)
                    )
                    .foregroundStyle(moodColor(mood))
                    .annotation(position: .top) {
                        Text("\(count)")
                            .font(.caption)
                    }
                }
            }
            .frame(height: 200)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
            .padding(.horizontal)
        }
    }
    
    // MARK: - AI 情緒詞雲
    
    private var aiMoodWordsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AI 情緒分析")
                .font(.headline)
                .padding(.horizontal)
            
            let moodWords = journalStore.journalsWithAI
                .compactMap { $0.aiMood }
                .reduce(into: [:]) { counts, mood in
                    counts[mood, default: 0] += 1
                }
                .sorted { $0.value > $1.value }
                .prefix(10)
            
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 80))
            ], spacing: 12) {
                ForEach(Array(moodWords), id: \.key) { mood, count in
                    VStack(spacing: 4) {
                        Text(mood)
                            .font(.headline)
                        Text("\(count) 次")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.blue.opacity(0.1))
                    )
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
            .padding(.horizontal)
        }
    }
    
    // MARK: - 空狀態
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("沒有足夠的資料")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("記錄更多日記來查看趨勢")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: 400)
    }
    
    // MARK: - 輔助方法
    
    private func moodLabel(_ level: Int) -> String {
        switch level {
        case 1: return "😢 很糟"
        case 2: return "😕 不好"
        case 3: return "😐 普通"
        case 4: return "🙂 不錯"
        case 5: return "😄 很棒"
        default: return ""
        }
    }
    
    private func moodColor(_ level: Int) -> Color {
        switch level {
        case 1: return .red
        case 2: return .orange
        case 3: return .yellow
        case 4: return .green
        case 5: return .blue
        default: return .gray
        }
    }
}

// MARK: - 統計卡片組件

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
}

#Preview {
    NavigationStack {
        MoodChartView()
            .environmentObject(JournalStore())
            .environmentObject(TipKitManager.shared)
    }
}
