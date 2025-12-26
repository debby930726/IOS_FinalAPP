//
//  JournalDetailView.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/20.
//

import SwiftUI
import Kingfisher

struct JournalDetailView: View {
    let journalId: UUID  
    
    @EnvironmentObject var journalStore: JournalStore
    @Environment(\.dismiss) var dismiss
    @State private var showDeleteAlert = false
    

    private var journal: JournalEntry? {
        journalStore.journals.first { $0.id == journalId }
    }
    
    var body: some View {
        Group {
            if let journal = journal {
                journalContent(journal)
            } else {
                Text("找不到此日記")
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("日記詳情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    NavigationLink {
                        JournalEditView(journalId: journalId)
                    } label: {
                        Label("編輯", systemImage: "pencil")
                    }
                    
                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        Label("刪除", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("刪除日記", isPresented: $showDeleteAlert) {
            Button("取消", role: .cancel) { }
            Button("刪除", role: .destructive) {
                if let journal = journal {
                    deleteJournal(journal)
                }
            }
        } message: {
            Text("確定要刪除這篇日記嗎？此操作無法復原。")
        }
    }
    
    @ViewBuilder
    private func journalContent(_ journal: JournalEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 日期和心情
                HStack {
                    VStack(alignment: .leading) {
                        Text(journal.formattedDate)
                            .font(.title3)
                            .fontWeight(.semibold)
                        Text(journal.weekday)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack {
                        Text(journal.moodEmoji)
                            .font(.system(size: 44))
                        Text(journal.moodDescription)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(journal.moodColor.opacity(0.15))
                )
                
                // 標題
                Text(journal.title)
                    .font(.title2)
                    .fontWeight(.bold)
                
                // 照片
                if let photoData = journal.photoData,
                   let uiImage = UIImage(data: photoData) {
                    // 本地照片
                    VStack(spacing: 4) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 250)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(radius: 4)
                        
                        Text("📷 本地照片")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } else if let photoURL = journal.photoURL {
                    // 網路圖片 (使用 Kingfisher)
                    VStack(spacing: 4) {
                        KFImage(photoURL)
                            .placeholder {
                                ProgressView()
                                    .frame(height: 250)
                            }
                            .retry(maxCount: 3, interval: .seconds(2))
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 250)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(radius: 4)
                        
                        HStack {
                            Text("🌐 網路圖片")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Button {
                                UIPasteboard.general.string = photoURL.absoluteString
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(.caption)
                            }
                        }
                    }
                }
                
                // 內容
                Text(journal.content)
                    .font(.body)
                    .lineSpacing(4)
                
                // AI 分析
                if journal.hasAIAnalysis {
                    Divider()
                        .padding(.vertical, 8)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Label("AI 分析", systemImage: "sparkles")
                            .font(.headline)
                            .foregroundColor(.blue)
                        
                        if let mood = journal.aiMood {
                            HStack {
                                Text("情緒：")
                                    .foregroundColor(.secondary)
                                Text(mood)
                                    .fontWeight(.medium)
                            }
                            .font(.subheadline)
                        }
                        
                        if let summary = journal.aiSummary {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("摘要：")
                                    .foregroundColor(.secondary)
                                    .font(.subheadline)
                                Text(summary)
                                    .font(.body)
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.1))
                    )
                }
                
                Spacer(minLength: 40)
            }
            .padding()
        }
    }
    
    private func deleteJournal(_ journal: JournalEntry) {
        journalStore.deleteJournal(journal)
        journalStore.saveToUserDefaults()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        JournalDetailView(journalId: JournalEntry.sample.id)
            .environmentObject(JournalStore())
    }
}
