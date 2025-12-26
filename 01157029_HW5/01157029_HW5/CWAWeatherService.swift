//
//  CWAWeatherService.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/23.
//

import Foundation

/// 中央氣象署天氣服務
class CWAWeatherService {
    
    // 預報 API
    private let apiURL = "https://opendata.cwa.gov.tw/api/v1/rest/datastore/F-C0032-001"
    
    // API
    private let apiKey: String? = "CWA-80A811DD-FF07-485D-884F-09F70FAE0CFA"
    
    enum WeatherError: LocalizedError {
        case invalidURL
        case networkError(Error)
        case noData
        case parseError
        case unauthorized
        
        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "URL 無效"
            case .networkError(let error):
                return "網路錯誤：\(error.localizedDescription)"
            case .noData:
                return "沒有天氣資料"
            case .parseError:
                return "資料解析失敗"
            case .unauthorized:
                return "API 授權失敗，請檢查授權碼"
            }
        }
    }
    
    /// 取得指定縣市的天氣預報
    func fetchWeather(for cityName: String = "高雄市") async throws -> CWAWeatherResponse {
        
        // 組合 URL
        var urlComponents = URLComponents(string: apiURL)!
        
        if let apiKey = apiKey {
            urlComponents.queryItems = [
                URLQueryItem(name: "Authorization", value: apiKey)
            ]
        }
        
        guard let url = urlComponents.url else {
            throw WeatherError.invalidURL
        }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            if let httpResponse = response as? HTTPURLResponse {
                
                // 檢查授權是否成功
                if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                    throw WeatherError.unauthorized
                }
            }
            
            // 解碼
            let decoder = JSONDecoder()
            let weatherData = try decoder.decode(CWAWeatherResponse.self, from: data)
            
            return weatherData
            
        } catch let error as DecodingError {
            print("JSON 解析失敗：\(error)")
            throw WeatherError.parseError
        } catch {
            print("網路請求失敗：\(error)")
            throw WeatherError.networkError(error)
        }
    }
    
    func getCurrentWeather(for cityName: String = "高雄市") async throws -> LocationWeather? {
        let response = try await fetchWeather(for: cityName)
        
        // 尋找指定城市
        let result = response.records.location.first { location in
            location.locationName == cityName
        }
        
        if result == nil {
            print("在回傳資料中找不到 \(cityName)")
            print("可用城市列表：")
            response.records.location.prefix(5).forEach { loc in
                print("   - \(loc.locationName)")
            }
        }
        
        return result
    }
}

// MARK: - 資料模型

/// 回應資料
struct CWAWeatherResponse: Codable {
    let success: String
    let result: Result
    let records: Records
    
    struct Result: Codable {
        let resource_id: String
        let fields: [Field]
        
        struct Field: Codable {
            let id: String
            let type: String
        }
    }
    
    struct Records: Codable {
        let datasetDescription: String
        let location: [LocationWeather]
    }
}

/// 地點天氣資料
struct LocationWeather: Codable {
    let locationName: String
    let weatherElement: [WeatherElement]
    
    // 便利屬性
    var temperature: String? {
        weatherElement.first { $0.elementName == "MinT" }?.time.first?.parameter.parameterName
    }
    
    var maxTemperature: String? {
        weatherElement.first { $0.elementName == "MaxT" }?.time.first?.parameter.parameterName
    }
    
    var minTemperature: String? {
        weatherElement.first { $0.elementName == "MinT" }?.time.first?.parameter.parameterName
    }
    
    var weatherDescription: String? {
        weatherElement.first { $0.elementName == "Wx" }?.time.first?.parameter.parameterName
    }
    
    var rainProbability: String? {
        weatherElement.first { $0.elementName == "PoP" }?.time.first?.parameter.parameterName
    }
    
    var comfort: String? {
        weatherElement.first { $0.elementName == "CI" }?.time.first?.parameter.parameterName
    }
    
    // 天氣狀況轉 emoji
    var weatherEmoji: String {
        guard let description = weatherDescription else { return "🌤️" }
        
        if description.contains("晴") {
            return "☀️"
        } else if description.contains("多雲") || description.contains("陰") {
            return "☁️"
        } else if description.contains("雨") {
            return "🌧️"
        } else if description.contains("雷") {
            return "⛈️"
        } else if description.contains("雪") {
            return "❄️"
        } else if description.contains("霧") {
            return "🌫️"
        } else {
            return "🌤️"
        }
    }
}

/// 天氣要素
struct WeatherElement: Codable {
    let elementName: String
    let time: [TimeData]
    
    struct TimeData: Codable {
        let startTime: String
        let endTime: String
        let parameter: Parameter
        
        struct Parameter: Codable {
            let parameterName: String
            let parameterUnit: String?
        }
    }
}

// MARK: - 支援的城市列表

extension CWAWeatherService {
    
    /// 台灣所有縣市列表
    static let availableCities = [
        "臺北市", "新北市", "桃園市", "臺中市", "臺南市", "高雄市",
        "基隆市", "新竹市", "嘉義市",
        "新竹縣", "苗栗縣", "彰化縣", "南投縣", "雲林縣", "嘉義縣",
        "屏東縣", "宜蘭縣", "花蓮縣", "臺東縣", "澎湖縣", "金門縣", "連江縣"
    ]
    
    /// 根據位置座標找最近的城市
    static func findNearestCity(lat: Double, lon: Double) -> String {
        print("🗺️ 正在判斷城市... 緯度: \(lat), 經度: \(lon)")
        
        // 台灣主要城市的大概座標範圍
        let city: String
        
        switch (lat, lon) {
        // 北部
        case (25.0...25.2, 121.4...121.7):
            city = "臺北市"
        case (24.9...25.3, 121.3...121.8):
            city = "新北市"
        case (24.9...25.1, 121.1...121.5):
            city = "桃園市"
        case (24.6...24.9, 120.9...121.1):
            city = "新竹市"
        case (24.7...25.2, 121.0...121.9):
            city = "新竹縣"
            
        // 中部
        case (24.0...24.3, 120.6...120.8):
            city = "臺中市"
        case (24.0...24.5, 120.4...121.0):
            city = "南投縣"
        case (23.8...24.2, 120.4...120.7):
            city = "彰化縣"
        case (23.5...24.0, 120.3...120.7):
            city = "雲林縣"
            
        // 南部
        case (22.9...23.3, 120.1...120.5):
            city = "臺南市"
        case (22.5...23.0, 120.2...120.4):
            city = "高雄市"
        case (22.0...23.0, 120.3...120.9):
            city = "屏東縣"
            
        // 東部
        case (24.0...24.8, 121.5...121.8):
            city = "宜蘭縣"
        case (23.5...24.3, 121.3...121.7):
            city = "花蓮縣"
        case (22.5...23.2, 120.9...121.4):
            city = "臺東縣"
            
        // 預設
        default:
            city = "高雄市"
            print("無法精確判斷，使用預設城市")
        }
        
        print("✅ 判斷結果：\(city)")
        return city
    }
}
