//
//  PhotoManager.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/20.
//

import SwiftUI
import PhotosUI
import Kingfisher

// MARK: - 照片選擇器

struct PhotoPickerView: View {
    
    @Binding var selectedImageData: Data?
    @State private var selectedItem: PhotosPickerItem?
    
    var body: some View {
        VStack(spacing: 12) {
            if let imageData = selectedImageData,
               let uiImage = UIImage(data: imageData) {
                // 顯示已選擇的照片
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
                
                Button(role: .destructive) {
                    selectedImageData = nil
                } label: {
                    Label("移除照片", systemImage: "trash")
                        .font(.caption)
                }
            } else {
                // 選擇照片按鈕
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 40))
                            .foregroundColor(.blue)
                        
                        Text("新增照片")
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.1))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [10, 5]))
                            .foregroundColor(.blue.opacity(0.3))
                    )
                }
            }
        }
        .onChange(of: selectedItem) { oldValue, newValue in
            Task {
                if let data = try? await newValue?.loadTransferable(type: Data.self) {
                    selectedImageData = data
                }
            }
        }
    }
}

// MARK: - Kingfisher 圖片視圖

struct RemoteImageView: View {
    let url: URL?
    var placeholder: String = "photo"
    
    var body: some View {
        Group {
            if let url = url {
                KFImage(url)
                    .placeholder {
                        ProgressView()
                    }
                    .retry(maxCount: 3, interval: .seconds(2))
                    .onSuccess { result in
                        print("圖片載入成功: \(url)")
                    }
                    .onFailure { error in
                        print("圖片載入失敗: \(error)")
                    }
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: placeholder)
                    .font(.title)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - 照片網格視圖

struct PhotoGridView: View {
    let photos: [URL]
    var columns: Int = 3
    
    private var gridItems: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: columns)
    }
    
    var body: some View {
        LazyVGrid(columns: gridItems, spacing: 8) {
            ForEach(photos, id: \.self) { url in
                NavigationLink {
                    PhotoDetailView(url: url)
                } label: {
                    RemoteImageView(url: url)
                        .frame(height: 100)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }
}

// MARK: - 照片詳細視圖

struct PhotoDetailView: View {
    let url: URL
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            KFImage(url)
                .resizable()
                .scaledToFit()
                .pinchToZoom()
        }
        .navigationTitle("照片")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    saveImageToPhotos()
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
            }
        }
    }
    
    private func saveImageToPhotos() {
        KingfisherManager.shared.retrieveImage(with: url) { result in
            switch result {
            case .success(let imageResult):
                UIImageWriteToSavedPhotosAlbum(imageResult.image, nil, nil, nil)
                print("已儲存照片")
            case .failure(let error):
                print("儲存失敗: \(error)")
            }
        }
    }
}

// MARK: - 縮放手勢擴充

extension View {
    func pinchToZoom() -> some View {
        modifier(PinchToZoomModifier())
    }
}

struct PinchToZoomModifier: ViewModifier {
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        scale = lastScale * value
                    }
                    .onEnded { _ in
                        lastScale = scale
                        // 限制縮放範圍
                        if scale < 1 {
                            withAnimation {
                                scale = 1
                                lastScale = 1
                            }
                        } else if scale > 5 {
                            withAnimation {
                                scale = 5
                                lastScale = 5
                            }
                        }
                    }
            )
    }
}

// MARK: - 示範：Unsplash 隨機圖片

struct UnsplashRandomImageView: View {
    let category: String = "nature"
    let width: Int = 400
    let height: Int = 300
    
    // Unsplash 的隨機圖片 API
    private var imageURL: URL? {
        URL(string: "https://source.unsplash.com/random/\(width)x\(height)/?\(category)")
    }
    
    var body: some View {
        VStack {
            Text("隨機 \(category) 圖片")
                .font(.headline)
            
            RemoteImageView(url: imageURL)
                .frame(width: CGFloat(width), height: CGFloat(height))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            
            Button("重新載入") {
                // 清除快取並重新載入
                KingfisherManager.shared.cache.clearMemoryCache()
            }
            .buttonStyle(.bordered)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        PhotoPickerView(selectedImageData: .constant(nil))
            .padding()
        
        Divider()
        
        UnsplashRandomImageView()
            .padding()
    }
}
