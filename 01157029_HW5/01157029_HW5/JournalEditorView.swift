//
//  JournalEditorView.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/12.
//

import SwiftUI
import PhotosUI
import Foundation
import FoundationModels
import TipKit
import Kingfisher

struct JournalEditorView: View {

    @State private var moodLevel: Double = 3
    @State private var titleText = ""
    @State private var contentText = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedPhotoData: Data?  // 本地照片
    @State private var photoURLString: String = ""  // 網路圖片 URL
    @State private var showURLInput = false  // 顯示 URL 輸入
    @State private var moodColor: Color = .blue
    @State private var date = Date()
    
    // AI 相關狀態
    @State private var isAnalyzing = false
    @State private var showError = false
    @State private var errorMessage = ""

    @EnvironmentObject var journalStore: JournalStore
    @EnvironmentObject var aiManager: AIManager
    @EnvironmentObject var tipKitManager: TipKitManager
    @Environment(\.dismiss) var dismiss
    
    // TipKit 提示
    private let moodColorTip = MoodColorTip()
    private let moodLevelTip = MoodLevelTip()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // 日期
                GroupBox("日期") {
                    DatePicker(
                        "選擇日期",
                        selection: $date,
                        displayedComponents: .date
                    )
                }

                // 情緒強度
                GroupBox("情緒強度") {
                    VStack(alignment: .leading, spacing: 8) {
                        Slider(value: $moodLevel, in: 1...5, step: 1)
                        Text("☺️ 情緒強度：\(Int(moodLevel)) / 5")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        // 📌 情緒強度說明提示
                        TipView(moodLevelTip, arrowEdge: .bottom)
                    }
                }

                // 標題
                GroupBox("標題") {
                    TextField("今天想記下什麼？", text: $titleText)
                        .textFieldStyle(.roundedBorder)
                }

                // 內容
                GroupBox("內容") {
                    TextEditor(text: $contentText)
                        .frame(minHeight: 150)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.secondary.opacity(0.2))
                        )
                }

                // 照片
                GroupBox("照片") {
                    VStack(spacing: 12) {
                        // 顯示照片 (本地或網路)
                        if let photoData = selectedPhotoData,
                           let uiImage = UIImage(data: photoData) {
                            // 顯示本地照片
                            VStack(spacing: 8) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(height: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                
                                Text("本地照片")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Button(role: .destructive) {
                                    selectedPhotoData = nil
                                    selectedPhoto = nil
                                } label: {
                                    Label("移除照片", systemImage: "trash")
                                        .font(.caption)
                                }
                            }
                        } else if !photoURLString.isEmpty, let url = URL(string: photoURLString) {
                            // 顯示網路圖片 (使用 Kingfisher)
                            VStack(spacing: 8) {
                                RemoteImageView(url: url)
                                    .frame(height: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                
                                Text("網路圖片")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Text(photoURLString)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                
                                Button(role: .destructive) {
                                    photoURLString = ""
                                } label: {
                                    Label("移除照片", systemImage: "trash")
                                        .font(.caption)
                                }
                            }
                        } else {
                            // 選擇照片方式
                            VStack(spacing: 12) {
                                // 本地照片
                                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                    HStack {
                                        Image(systemName: "photo")
                                        Text("從相簿選擇")
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.blue.opacity(0.1))
                                    )
                                }
                                
                                // 網路圖片
                                Button {
                                    showURLInput = true
                                } label: {
                                    HStack {
                                        Image(systemName: "link")
                                        Text("使用網路圖片")
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.green.opacity(0.1))
                                    )
                                }
                            }
                        }
                    }
                }
                .onChange(of: selectedPhoto) { oldValue, newValue in
                    Task {
                        if let data = try? await newValue?.loadTransferable(type: Data.self) {
                            selectedPhotoData = data
                            photoURLString = ""  // 清除網路圖片 URL
                        }
                    }
                }
                .alert("輸入圖片網址", isPresented: $showURLInput) {
                    TextField("https://example.com/image.jpg", text: $photoURLString)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    
                    Button("確定") {
                        selectedPhotoData = nil  // 清除本地照片
                        selectedPhoto = nil
                    }
                    Button("取消", role: .cancel) {
                        photoURLString = ""
                    }
                } message: {
                    Text("請輸入圖片的完整網址")
                }

                // 心情色調
                GroupBox("心情色調") {
                    VStack(alignment: .leading, spacing: 8) {
                        ColorPicker("選擇代表色", selection: $moodColor)
                        
                        // 📌 顏色選擇提示
                        TipView(moodColorTip, arrowEdge: .top)
                    }
                }

                // 按鈕
                VStack(spacing: 12) {
                    // 一般儲存按鈕
                    Button {
                        saveJournal(withAI: false)
                    } label: {
                        Text("儲存今日心情")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isAnalyzing)

                    // AI 分析按鈕
                    Button {
                        saveJournal(withAI: true)
                    } label: {
                        HStack {
                            if isAnalyzing {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .scaleEffect(0.8)
                            }
                            Text(isAnalyzing ? "AI 分析中..." : "儲存與 AI 分析")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isAnalyzing || contentText.isEmpty)
                }
                
                // 提示文字
                if contentText.isEmpty {
                    Text("請先輸入內容才能使用 AI 分析")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle("記錄今日心情")
        .alert("AI 分析錯誤", isPresented: $showError) {
            Button("確定", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .disabled(isAnalyzing)
    }
    
    // MARK: - 儲存邏輯
    
    private func saveJournal(withAI: Bool) {
        // 防止重複點擊
        guard !isAnalyzing else {
            print("⚠️ 正在處理中，請稍候...")
            return
        }
        
        if withAI {
            saveWithAIAnalysis()
        } else {
            saveNormally()
        }
    }
    
    private func saveNormally() {
        print("開始儲存日記（無 AI）")
        
        let newJournal = JournalEntry(
            date: date,
            moodLevel: Int(moodLevel),
            title: titleText,
            content: contentText,
            moodColor: moodColor,
            photoData: selectedPhotoData,  // 本地照片
            photoURLString: photoURLString.isEmpty ? nil : photoURLString  // 網路圖片 URL
        )
        
        journalStore.addJournal(newJournal)
        journalStore.saveToUserDefaults()
        
        // 標記已創建第一篇日記
        tipKitManager.markFirstJournalCreated()
        tipKitManager.updateJournalCount(journalStore.journals.count)
        dismiss()
    }
    
    private func saveWithAIAnalysis() {
        print("開始儲存日記（含 AI 分析）")
        
        // 檢查內容
        guard !contentText.isEmpty else {
            errorMessage = "請先輸入日記內容"
            showError = true
            return
        }
        
        // 先創建 journal
        let newJournal = JournalEntry(
            date: date,
            moodLevel: Int(moodLevel),
            title: titleText,
            content: contentText,
            moodColor: moodColor,
            aiMood: nil,
            aiSummary: nil,
            photoData: selectedPhotoData,  // 本地照片
            photoURLString: photoURLString.isEmpty ? nil : photoURLString  // 網路圖片 URL
        )
        
        // 標記分析
        isAnalyzing = true
        
        Task {
            do {
                // 先儲存基本資料
                journalStore.addJournal(newJournal)
                journalStore.saveToUserDefaults()
                print("基本資料已儲存，ID: \(newJournal.id)")
                
                // 執行 AI 分析
                print("開始 AI 分析...")
                let (mood, summary) = try await aiManager.analyzeMoodAndSummary(contentText)
                
                // 更新 AI 分析結果
                journalStore.updateAI(
                    for: newJournal,
                    mood: mood,
                    summary: summary
                )
                
                journalStore.saveToUserDefaults()
                print("AI 分析結果已儲存")
                
                // 標記已使用 AI 分析
                tipKitManager.markFirstJournalCreated()
                tipKitManager.markAIAnalysisUsed()
                tipKitManager.updateJournalCount(journalStore.journals.count)
                
                // 成功後關閉
                await MainActor.run {
                    dismiss()
                }
                
            } catch {
                // 顯示錯誤訊息
                await MainActor.run {
                    errorMessage = "AI 分析失敗：\(error.localizedDescription)\n\n日記已儲存，但沒有 AI 分析結果。"
                    showError = true
                    isAnalyzing = false
                }
                
                print("AI 分析失敗：", error)
            }
        }
    }
}

#Preview {
    NavigationStack {
        JournalEditorView()
            .environmentObject(JournalStore())
            .environmentObject(AIManager())
    }
}
