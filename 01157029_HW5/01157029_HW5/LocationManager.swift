//
//  LocationManager.swift
//  01157029_HW5
//
//  Created by user16 on 2025/12/23.
//

import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject {
    
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var errorMessage: String?
    
    private let locationManager = CLLocationManager()
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
        locationManager.distanceFilter = 1000 // 1 公里才更新一次
    }
    
    /// 請求定位權限
    func requestPermission() {
        let status = locationManager.authorizationStatus
        
        switch status {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .restricted, .denied:
            errorMessage = "定位權限被拒絕，請至設定中開啟"
        case .authorizedWhenInUse, .authorizedAlways:
            startUpdatingLocation()
        @unknown default:
            break
        }
    }
    
    /// 開始更新位置
    func startUpdatingLocation() {
        locationManager.startUpdatingLocation()
    }
    
    /// 停止更新位置
    func stopUpdatingLocation() {
        locationManager.stopUpdatingLocation()
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let newLocation = locations.last else { return }
        
        // 避免過於頻繁更新
        if let lastLocation = location,
           newLocation.distance(from: lastLocation) < 1000 {
            return
        }
        
        location = newLocation
        
        // 取得位置後可以停止更新
        stopUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        errorMessage = "定位失敗：\(error.localizedDescription)"
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            startUpdatingLocation()
        case .denied, .restricted:
            errorMessage = "定位權限被拒絕"
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }
}

// MARK: - 授權狀態描述

extension CLAuthorizationStatus {
    var description: String {
        switch self {
        case .notDetermined: return "尚未決定"
        case .restricted: return "受限制"
        case .denied: return "被拒絕"
        case .authorizedAlways: return "永遠授權"
        case .authorizedWhenInUse: return "使用時授權"
        @unknown default: return "未知"
        }
    }
}
