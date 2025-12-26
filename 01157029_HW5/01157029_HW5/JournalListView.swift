//
//  JournalListView.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/17.
//

import SwiftUI
import TipKit
import Combine

struct JournalListView: View {
    
    @EnvironmentObject var journalStore: JournalStore
    @EnvironmentObject var tipKitManager: TipKitManager
    
    @State private var searchText = ""
    @State private var sortOrder: SortOrder = .dateDescending
    
    // TipKit 提示
    private let deleteJournalTip = DeleteJournalTip()
    
    enum SortOrder: String, CaseIterable {
        case dateDescending = "最新優先"
        case dateAscending = "最舊優先"
        case moodHighToLow = "心情好→壞"
        case moodLowToHigh = "心情壞→好"
    }
    
    var filteredAndSortedJournals: [JournalEntry] {
        var journals = journalStore.journals
        
        // 搜尋過濾
        if !searchText.isEmpty {
            journals = journals.filter { journal in
                journal.title.localizedCaseInsensitiveContains(searchText) ||
                journal.content.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // 排序
        switch sortOrder {
        case .dateDescending:
            return journals.sorted { $0.date > $1.date }
        case .dateAscending:
            return journals.sorted { $0.date < $1.date }
        case .moodHighToLow:
            return journals.sorted { $0.moodLevel > $1.moodLevel }
        case .moodLowToHigh:
            return journals.sorted { $0.moodLevel < $1.moodLevel }
        }
    }
    
    var body: some View {
        List {
            // 刪除管理提示
            if !journalStore.journals.isEmpty {
                Section {
                    TipView(deleteJournalTip, arrowEdge: .top)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            
            Section {
                ForEach(filteredAndSortedJournals) { journal in
                    NavigationLink {
                        JournalDetailView(journalId: journal.id)
                    } label: {
                        JournalRowView(journal: journal)
                    }
                }
                .onDelete { offsets in
                    deleteJournals(at: offsets)
                }
            } header: {
                if !filteredAndSortedJournals.isEmpty {
                    HStack {
                        Text("共 \(filteredAndSortedJournals.count) 篇日記")
                        Spacer()
                        Menu {
                            Picker("排序方式", selection: $sortOrder) {
                                ForEach(SortOrder.allCases, id: \.self) { order in
                                    Text(order.rawValue).tag(order)
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(sortOrder.rawValue)
                                Image(systemName: "arrow.up.arrow.down")
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                    }
                }
            }
        }
        .navigationTitle("我的日記")
        .searchable(text: $searchText, prompt: "搜尋日記...")
        .overlay {
            if journalStore.journals.isEmpty {
                emptyStateView
            } else if filteredAndSortedJournals.isEmpty {
                searchEmptyView
            }
        }
    }
    
    // MARK: - 空狀態視圖
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "book.closed")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("還沒有日記")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("開始記錄你的每日心情")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            NavigationLink("＋ 記錄第一篇日記") {
                JournalEditorView()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    private var searchEmptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("找不到符合的日記")
                .font(.headline)
            
            Text("試試其他關鍵字")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - 刪除功能
    
    private func deleteJournals(at offsets: IndexSet) {
        // 標記已刪除日記
        tipKitManager.markJournalDeleted()
        
        // 從過濾後的陣列取得要刪除的日記
        let journalsToDelete = offsets.map { filteredAndSortedJournals[$0] }
        
        // 從原始陣列中刪除
        for journal in journalsToDelete {
            journalStore.deleteJournal(journal)
        }
        
        journalStore.saveToUserDefaults()
        tipKitManager.updateJournalCount(journalStore.journals.count)
    }
}

// MARK: - 日記行視圖

struct JournalRowView: View {
    let journal: JournalEntry
    
    var body: some View {
        HStack(spacing: 12) {
            // 心情指標
            VStack {
                Text(journal.moodEmoji)
                    .font(.title2)
                Text("\(journal.moodLevel)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(width: 44)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(journal.moodColor.opacity(0.2))
            )
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(journal.title)
                        .font(.headline)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if journal.hasAIAnalysis {
                        Image(systemName: "sparkles")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
                
                Text(journal.content)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                
                HStack {
                    Text(journal.formattedDate)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if let aiMood = journal.aiMood {
                        Text("•")
                            .foregroundColor(.secondary)
                        Text(aiMood)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        JournalListView()
            .environmentObject(JournalStore())
            .environmentObject(TipKitManager.shared)
    }
}
