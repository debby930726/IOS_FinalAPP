//
//  CWAWeatherCard.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/23.
//

import SwiftUI

struct CWAWeatherCard: View {
    
    let weather: LocationWeather?
    let isLoading: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            if isLoading {
                loadingView
            } else if let weather = weather {
                weatherContent(weather)
            } else {
                errorView
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(uiColor: .systemGray6))
        )
    }
    
    // MARK: - 載入中
    
    private var loadingView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("🌤")
                        .font(.title)
                    Text("今日天氣")
                        .font(.headline)
                }
                
                Text("載入中...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            ProgressView()
        }
        .padding()
    }
    
    // MARK: - 錯誤狀態
    
    private var errorView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("🌤")
                        .font(.title)
                    Text("今日天氣")
                        .font(.headline)
                }
                
                Text("無法取得天氣資料")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
    }
    
    // MARK: - 天氣內容
    
    @ViewBuilder
    private func weatherContent(_ weather: LocationWeather) -> some View {
        VStack(spacing: 12) {
            // 主要資訊
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(weather.weatherEmoji)
                            .font(.title)
                        
                        Text("今日天氣")
                            .font(.headline)
                    }
                    
                    Text(weather.locationName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if let description = weather.weatherDescription {
                        Text(description)
                            .font(.body)
                    }
                }
                
                Spacer()
                
                // 溫度
                VStack(spacing: 4) {
                    if let max = weather.maxTemperature,
                       let min = weather.minTemperature {
                        Text("\(max)°")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundColor(.orange)
                        
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.down")
                                .font(.caption)
                            Text("\(min)°")
                                .font(.title3)
                        }
                        .foregroundColor(.blue)
                    } else {
                        Text("--°")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                    }
                }
            }
            .padding()
            
            // 詳細資訊
            Divider()
                .padding(.horizontal)
            
            HStack(spacing: 20) {
                // 降雨機率
                if let rain = weather.rainProbability {
                    WeatherDetailItem(
                        icon: "cloud.rain",
                        title: "降雨機率",
                        value: "\(rain)%",
                        color: .blue
                    )
                }
                
                // 溫度範圍
                if let max = weather.maxTemperature,
                   let min = weather.minTemperature {
                    WeatherDetailItem(
                        icon: "thermometer",
                        title: "溫度範圍",
                        value: "\(min)° - \(max)°",
                        color: .orange
                    )
                }
                
                // 舒適度
                if let comfort = weather.comfort {
                    WeatherDetailItem(
                        icon: "hand.thumbsup",
                        title: "舒適度",
                        value: comfort,
                        color: .green
                    )
                }
            }
            .padding()
        }
    }
}

// MARK: - 詳細資訊項目

struct WeatherDetailItem: View {
    let icon: String
    let title: String
    let value: String
    var color: Color = .blue
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
            
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
