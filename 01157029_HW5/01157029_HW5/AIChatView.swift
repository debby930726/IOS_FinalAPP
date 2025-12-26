//
//  AIChatView.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/26.
//

import SwiftUI

struct AIChatView: View {
    
    @EnvironmentObject var journalStore: JournalStore
    @StateObject private var assistant = AIJournalAssistant()
    @StateObject private var weatherViewModel = CWAWeatherViewModel()
    
    @State private var inputText = ""
    @FocusState private var isInputFocused: Bool
    
    // 預設問題建議
    private let suggestedQuestions = [
        "我最近心情如何?",
        "幫我找開心的日記",
        "最近7天的心情統計",
        "給我一些記錄建議",
        "我上週寫了什麼?"
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // 對話列表
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        // 歡迎訊息
                        if assistant.conversation.isEmpty {
                            welcomeView
                        }
                        
                        // 對話訊息
                        ForEach(assistant.conversation) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                        
                        // 載入指示器
                        if assistant.isProcessing {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("思考中...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                        }
                    }
                    .padding()
                }
                .onChange(of: assistant.conversation.count) { _, _ in
                    if let lastMessage = assistant.conversation.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }
            
            Divider()
            
            // 輸入區
            VStack(spacing: 12) {
                // 快速問題按鈕（只在沒有對話時顯示）
                if assistant.conversation.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestedQuestions, id: \.self) { question in
                                Button {
                                    sendMessage(question)
                                } label: {
                                    Text(question)
                                        .font(.caption)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule()
                                                .fill(Color.blue.opacity(0.1))
                                        )
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                
                // 輸入框
                HStack(spacing: 12) {
                    TextField("問我任何關於日記的問題...", text: $inputText)
                        .textFieldStyle(.roundedBorder)
                        .focused($isInputFocused)
                        .onSubmit {
                            sendMessage(inputText)
                        }
                    
                    Button {
                        sendMessage(inputText)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundColor(inputText.isEmpty ? .gray : .blue)
                    }
                    .disabled(inputText.isEmpty || assistant.isProcessing)
                }
                .padding()
            }
        }
        .navigationTitle("AI 日記助手")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // 載入天氣資料供 AI 參考
            await weatherViewModel.loadWeather(for: "臺北市")
        }
    }
    
    // MARK: - 歡迎訊息
    
    private var welcomeView: some View {
        VStack(spacing: 16) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            Text("AI 日記助手")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("我可以幫你:")
                .font(.headline)
                .padding(.top)
            
            VStack(alignment: .leading, spacing: 8) {
                FeatureRow(icon: "magnifyingglass", text: "搜尋過去的日記")
                FeatureRow(icon: "chart.line.uptrend.xyaxis", text: "分析心情趨勢")
                FeatureRow(icon: "lightbulb", text: "提供記錄建議")
                FeatureRow(icon: "book", text: "回顧最近的日記")
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(uiColor: .systemGray6))
            )
            
            Text("點擊下方的快速問題開始,或直接輸入你的問題!")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
    
    // MARK: - 發送訊息
    
    private func sendMessage(_ text: String) {
        guard !text.isEmpty else { return }
        
        inputText = ""
        isInputFocused = false
        
        Task {
            do {
                _ = try await assistant.chat(
                    message: text,
                    journalStore: journalStore,
                    weather: weatherViewModel.weather
                )
            } catch {
                print("對話失敗: \(error)")
            }
        }
    }
    
    private func showExamples() {
        // 可以顯示一個 sheet 說明功能
        print("顯示功能說明")
    }
}

// MARK: - 訊息氣泡

struct MessageBubble: View {
    let message: AIJournalAssistant.Message
    
    var body: some View {
        HStack {
            if message.role == .user {
                Spacer()
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(message.role == .user ? Color.blue : Color(uiColor: .systemGray5))
                    )
                    .foregroundColor(message.role == .user ? .white : .primary)
                
                Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity * 0.75, alignment: message.role == .user ? .trailing : .leading)
            
            if message.role == .assistant {
                Spacer()
            }
        }
    }
}

// MARK: - 功能列表行

struct FeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            
            Text(text)
                .font(.subheadline)
            
            Spacer()
        }
    }
}

#Preview {
    NavigationStack {
        AIChatView()
            .environmentObject(JournalStore())
    }
}
