//
//  JournalEditView.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/20.
//

import SwiftUI
import PhotosUI
import TipKit
import Kingfisher

struct JournalEditView: View {
    
    let journalId: UUID
    
    @EnvironmentObject var journalStore: JournalStore
    @EnvironmentObject var aiManager: AIManager
    @Environment(\.dismiss) var dismiss
    
    @State private var moodLevel: Double = 3
    @State private var titleText: String = ""
    @State private var contentText: String = ""
    @State private var moodColor: Color = .blue
    @State private var date: Date = Date()
    @State private var selectedPhotoData: Data?  // 本地
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoURLString: String = ""  // 網路圖片
    @State private var showURLInput = false
    
    @State private var isAnalyzing = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    // 從 store 中取得最新的 journal
    private var journal: JournalEntry? {
        journalStore.journals.first { $0.id == journalId }
    }
    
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
                        Text("情緒強度：\(Int(moodLevel)) / 5")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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
                
                // 心情色調
                GroupBox("心情色調") {
                    ColorPicker("選擇代表色", selection: $moodColor)
                }
                
                // 照片
                GroupBox("照片") {
                    VStack(spacing: 12) {
                        // 顯示照片 (本地或網路)
                        if let photoData = selectedPhotoData,
                           let uiImage = UIImage(data: photoData) {
                            // 本地照片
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
                                    print("已移除本地照片")
                                } label: {
                                    Label("移除照片", systemImage: "trash")
                                        .font(.caption)
                                }
                            }
                        } else if !photoURLString.isEmpty, let url = URL(string: photoURLString) {
                            // 網路圖片
                            VStack(spacing: 8) {
                                KFImage(url)
                                    .placeholder {
                                        ProgressView()
                                            .frame(height: 200)
                                    }
                                    .resizable()
                                    .scaledToFill()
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
                                    print("已移除網路圖片")
                                } label: {
                                    Label("移除照片", systemImage: "trash")
                                        .font(.caption)
                                }
                            }
                        } else {
                            // 選擇方式
                            VStack(spacing: 12) {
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
                            photoURLString = ""
                        }
                    }
                }
                .alert("輸入圖片網址", isPresented: $showURLInput) {
                    TextField("https://example.com/image.jpg", text: $photoURLString)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    
                    Button("確定") {
                        selectedPhotoData = nil
                        selectedPhoto = nil
                    }
                    Button("取消", role: .cancel) {
                        photoURLString = ""
                    }
                } message: {
                    Text("請輸入圖片的完整網址")
                }
                
                // 按鈕
                VStack(spacing: 12) {
                    Button {
                        saveChanges()
                    } label: {
                        Text("儲存變更")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isAnalyzing)
                    
                    Button {
                        reanalyzeWithAI()
                    } label: {
                        HStack {
                            if isAnalyzing {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .scaleEffect(0.8)
                            }
                            Text(isAnalyzing ? "AI 分析中..." : "重新進行 AI 分析")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isAnalyzing || contentText.isEmpty)
                }
            }
            .padding()
        }
        .navigationTitle("編輯日記")
        .navigationBarTitleDisplayMode(.inline)
        .alert("錯誤", isPresented: $showError) {
            Button("確定", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .disabled(isAnalyzing)
        .onAppear {
            loadJournalData()
        }
    }
    
    // MARK: - 載入資料
    
    private func loadJournalData() {
        guard let journal = journal else { return }
        
        moodLevel = Double(journal.moodLevel)
        titleText = journal.title
        contentText = journal.content
        moodColor = journal.moodColor
        date = journal.date
        selectedPhotoData = journal.photoData
        photoURLString = journal.photoURLString ?? ""
    }
    
    // MARK: - 儲存變更
    
    private func saveChanges() {
        guard let journal = journal else {
            print("找不到日記")
            return
        }
        
        // 判斷照片狀態
        let hasLocalPhoto = selectedPhotoData != nil
        let hasNetworkPhoto = !photoURLString.isEmpty
        let clearPhoto = !hasLocalPhoto && !hasNetworkPhoto
        
        if clearPhoto {
            // 沒有任何照片，清除
            journalStore.updateJournal(
                journal,
                title: titleText,
                content: contentText,
                moodLevel: Int(moodLevel),
                moodColor: moodColor,
                clearPhoto: true
            )
        } else {
            // 有照片，更新
            journalStore.updateJournal(
                journal,
                title: titleText,
                content: contentText,
                moodLevel: Int(moodLevel),
                moodColor: moodColor,
                photoData: selectedPhotoData,
                photoURLString: photoURLString.isEmpty ? nil : photoURLString
            )
        }
        
        // 立即儲存
        journalStore.saveToUserDefaults()
        
        print("日記已更新並儲存")
        dismiss()
    }
    
    // MARK: - AI 重新分析
    
    private func reanalyzeWithAI() {
        guard let journal = journal else { return }
        guard !contentText.isEmpty else {
            errorMessage = "請先輸入日記內容"
            showError = true
            return
        }
        
        isAnalyzing = true
        
        Task {
            do {
                let (mood, summary) = try await aiManager.analyzeMoodAndSummary(contentText)
                
                // 更新 AI 分析結果
                journalStore.updateAI(
                    for: journal,
                    mood: mood,
                    summary: summary
                )
                
                journalStore.saveToUserDefaults()
                
                await MainActor.run {
                    isAnalyzing = false
                    dismiss()
                }
                
            } catch {
                await MainActor.run {
                    errorMessage = "AI 分析失敗：\(error.localizedDescription)\n\n變更已儲存，但 AI 分析未更新。"
                    showError = true
                    isAnalyzing = false
                }
                
                print("重新分析失敗：", error)
            }
        }
    }
}

#Preview {
    NavigationStack {
        JournalEditView(journalId: JournalEntry.sample.id)
            .environmentObject(JournalStore())
            .environmentObject(AIManager())
    }
}
