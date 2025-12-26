//
//  HomeView.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/12.
//

import SwiftUI
import Combine
import CoreLocation
import Foundation
import TipKit

struct HomeView: View {
    @EnvironmentObject var journalStore: JournalStore
    @EnvironmentObject var tipKitManager: TipKitManager
    @EnvironmentObject var aiManager: AIManager
    @StateObject private var weatherViewModel = CWAWeatherViewModel()
    @StateObject private var locationManager = LocationManager()
    
    // TipKit 提示
    private let firstJournalTip = FirstJournalTip()
    private let aiAnalysisTip = AIAnalysisTip()
    private let trendChartTip = TrendChartTip()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    let today = journalStore.todayJournal
                    
                    // 首次使用提示
                    if journalStore.journals.isEmpty {
                        TipView(firstJournalTip, arrowEdge: .bottom)
                            .padding(.horizontal)
                    }
                    
                    // 今日心情卡
                    TodayMoodCard(journal: today)
                    
                    // AI 分析功能提示
                    TipView(aiAnalysisTip, arrowEdge: .top) { action in
                        if action.id == "learn-more" {
                            print("使用者想了解更多 AI 功能")
                        }
                    }
                    .padding(.horizontal)
                    
                    // 天氣卡片
                    CWAWeatherCard(
                        weather: weatherViewModel.weather,
                        isLoading: weatherViewModel.isLoading
                    )
                    .onTapGesture {
                        Task {
                            if let location = locationManager.location {
                                await weatherViewModel.loadWeather(
                                    lat: location.coordinate.latitude,
                                    lon: location.coordinate.longitude
                                )
                            } else {
                                await weatherViewModel.refresh()
                            }
                        }
                    }
                    
                    // 功能按鈕列
                    HStack(spacing: 20) {
                        NavigationLink("＋記錄心情") {
                            JournalEditorView()
                        }
                        
                        NavigationLink("📚 我的日記") {
                            JournalListView()
                        }
                        
                        NavigationLink("📊 查看趨勢") {
                            MoodChartView()
                        }
                        NavigationLink("🧠 AI助手") {
                            AIChatView()
                        }
                        .onAppear {
                            tipKitManager.updateJournalCount(journalStore.journals.count)
                        }
                    }
                    .padding(.top, 10)
                    
                    // 📌 查看趨勢提示
                    if journalStore.journals.count >= 3 {
                        TipView(trendChartTip, arrowEdge: .top)
                            .padding(.horizontal)
                    }
                }
                .padding()
            }
            .navigationTitle("你好,今天過得如何？☺️")
            .task {
                // 請求定位權限
                locationManager.requestPermission()
                
                // 先載入預設城市的天氣
                await weatherViewModel.loadWeather(for: "臺北市")
                
                // 等待定位並更新天氣
                for _ in 1...10 {
                    if let location = locationManager.location {
                        await weatherViewModel.loadWeather(
                            lat: location.coordinate.latitude,
                            lon: location.coordinate.longitude
                        )
                        break
                    }
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                }
                
                // 更新提示狀態
                tipKitManager.updateJournalCount(journalStore.journals.count)
            }
        }
    }
}

struct TodayMoodCard: View {
    let journal: JournalEntry?
    
    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill((journal?.moodColor ?? .gray).opacity(0.15))
            .frame(height: 140)
            .overlay(
                VStack(alignment: .leading, spacing: 8) {
                    if let journal = journal {
                        Text("😊 今日情緒指標：\(journal.moodLevel) / 5")
                            .font(.headline)
                        
                        Text(journal.title)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else {
                        Text("尚未記錄今日心情")
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    NavigationLink("記錄心情") {
                        JournalEditorView()
                    }
                }
                .padding()
            )
    }
}

#Preview {
    HomeView()
        .environmentObject(JournalStore())
        .environmentObject(AIManager())
        .environmentObject(TipKitManager.shared)
}
