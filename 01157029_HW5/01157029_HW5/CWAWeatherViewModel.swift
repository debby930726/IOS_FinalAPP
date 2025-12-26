//
//  CWAWeatherViewModel.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/23.
//

//
//  CWAWeatherViewModel.swift
//  01157029_HW5
//

import Foundation
import Combine
import CoreLocation

@MainActor
class CWAWeatherViewModel: ObservableObject {
    
    @Published var weather: LocationWeather?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let service = CWAWeatherService()
    private var currentCity: String?
    
    /// 根據位置載入天氣
    func loadWeather(lat: Double, lon: Double) async {
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        // 根據座標找最近的城市
        let cityName = CWAWeatherService.findNearestCity(lat: lat, lon: lon)
        currentCity = cityName
        print("📍 偵測到的城市：\(cityName)")
        
        do {
            let result = try await service.getCurrentWeather(for: cityName)
            
            if let weatherData = result {
                weather = weatherData
            } else {
                print("找不到 \(cityName) 的天氣資料")
                errorMessage = "找不到該城市的天氣資料"

            }
            
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    /// 根據城市載入天氣
    func loadWeather(for cityName: String) async {
        isLoading = true
        errorMessage = nil
        currentCity = cityName
        
        defer {
            isLoading = false
        }
        
        do {
            let result = try await service.getCurrentWeather(for: cityName)
            
            if let weatherData = result {
                weather = weatherData
            } else {
                errorMessage = "找不到該城市的天氣資料"
            }
            
        } catch {
            errorMessage = error.localizedDescription
            
        }
    }
    
    /// 重新載入天氣
    func refresh() async {
        // 優先使用儲存的城市名稱
        if let city = currentCity {
            await loadWeather(for: city)
        } else if let currentCity = weather?.locationName {
            await loadWeather(for: currentCity)
        } else {
            // 如果都沒有，載入預設城市
            await loadWeather(for: "高雄市")
        }
    }
}

// MARK: - 格式化輔助

extension CWAWeatherViewModel {
    
    /// 取得當前溫度文字
    var temperatureText: String {
        guard let weather = weather else { return "--" }
        
        if let max = weather.maxTemperature, let min = weather.minTemperature {
            return "\(min)° - \(max)°"
        } else if let temp = weather.temperature {
            return "\(temp)°"
        } else {
            return "--"
        }
    }
    
    /// 取得天氣描述
    var weatherDescription: String {
        weather?.weatherDescription ?? "無資料"
    }
    
    /// 取得城市名稱
    var cityName: String {
        weather?.locationName ?? "未知"
    }
    
    /// 取得降雨機率文字
    var rainProbabilityText: String? {
        guard let prob = weather?.rainProbability else { return nil }
        return "降雨機率 \(prob)%"
    }
    
    /// 是否有錯誤
    var hasError: Bool {
        errorMessage != nil
    }
}
