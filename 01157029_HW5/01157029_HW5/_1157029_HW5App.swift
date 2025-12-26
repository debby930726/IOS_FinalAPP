//
//  _1157029_HW5App.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/12.
//

import SwiftUI
import TipKit
import Combine
import UIKit

@main
struct _1157029_HW5App: App {

    @StateObject private var journalStore = JournalStore()
    @StateObject private var aiManager = AIManager()
    @StateObject private var tipKitManager = TipKitManager.shared
    
    // 用於監控 App 進入背景
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // App 啟動時的初始化設定
        setupAppearance()
        
        // ✅ 初始化 TipKit
        TipKitManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(journalStore)
                .environmentObject(aiManager)
                .environmentObject(tipKitManager)
                .onAppear {
                    // ✅ App 啟動時載入資料
                    journalStore.loadFromUserDefaults()
                    
                    // 可選：載入測試資料（開發用）
                    #if DEBUG
                    loadSampleDataIfNeeded()
                    #endif
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    handleScenePhaseChange(oldPhase: oldPhase, newPhase: newPhase)
                }
        }
    }
    
    // MARK: - Scene Phase 處理
    
    private func handleScenePhaseChange(oldPhase: ScenePhase, newPhase: ScenePhase) {
        switch newPhase {
        case .active:
            // App 進入前景
            print("📱 App 進入前景")
            
        case .inactive:
            // App 即將進入背景（短暫狀態）
            print("📱 App 即將進入背景")
            
        case .background:
            // ✅ App 進入背景時儲存資料
            print("📱 App 進入背景，正在儲存資料...")
            journalStore.saveToUserDefaults()
            
        @unknown default:
            break
        }
    }
    
    // MARK: - 外觀設定
    
    private func setupAppearance() {
        // 自訂 Navigation Bar 外觀
        #if canImport(UIKit)
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        #endif
    }
    
    // MARK: - 開發用測試資料
    
    #if DEBUG
    private func loadSampleDataIfNeeded() {
        // 檢查是否需要載入範例資料
        let hasLaunched = UserDefaults.standard.bool(forKey: "HasLaunchedBefore")
        
        // 只在首次啟動且沒有任何資料時才載入
        if !hasLaunched && journalStore.journals.isEmpty {
            print("🎯 首次啟動，載入範例資料")
            
            // 載入範例日記
            for sample in JournalEntry.samples {
                journalStore.addJournal(sample)
            }
            
            journalStore.saveToUserDefaults()
            UserDefaults.standard.set(true, forKey: "HasLaunchedBefore")
        } else {
            print("✅ 已有資料或非首次啟動，跳過範例資料載入")
        }
    }
    #endif
}

// MARK: - App 生命週期擴充（可選）

extension _1157029_HW5App {
    
    /// 重置 App 資料（開發/測試用）
    static func resetAppData() {
        UserDefaults.standard.removeObject(forKey: "SavedJournals")
        UserDefaults.standard.removeObject(forKey: "HasLaunchedBefore")
        print("🗑️ 已清除所有 App 資料")
    }
    
    /// 匯出日記資料（未來可用於備份）
    static func exportJournalData(from store: JournalStore) -> Data? {
        try? JSONEncoder().encode(store.journals)
    }
    
    /// 匯入日記資料（未來可用於還原）
    static func importJournalData(_ data: Data, to store: JournalStore) {
        if let journals = try? JSONDecoder().decode([JournalEntry].self, from: data) {
            store.journals = journals
            store.saveToUserDefaults()
            print("✅ 已匯入 \(journals.count) 筆日記")
        }
    }
}
