import Foundation
import CoreMotion
import Combine
import CoreLocation

class MotionTest: NSObject, ObservableObject, CLLocationManagerDelegate {
    
    private let motionManager = CMMotionManager()
    
    private let sampleRate = 100.0
    
    private var buffer: [Double] = []
    private let bufferSize = 500
    
    private var filteredAccel: Double = 0
    
    private var stabilityBuffer: [Double] = []
    private let stabilityWindow = 50
    
    private let locationManager = CLLocationManager()
    private var currentLocation: CLLocation?
    
    private var lastNormalSave: TimeInterval = 0
    private var lastPotholeTime: TimeInterval = 0
    
    var settings: UserSettings?
    
    @Published var latestSamples: [Double] = []
    @Published var isStable: Bool = false
    @Published var lastMarkTime: TimeInterval = 0
    @Published var isRecording: Bool = false
    @Published var hasLocation: Bool = false
    
    private var displaySeconds: Double {
        settings?.graphSeconds ?? 2.0
    }
    
    init(isPreview: Bool = false) {
        super.init()
        
        if !isPreview {
            setupLocation()
            startMotionUpdates()
        }
    }
    
    // MARK: - Location Setup
    
    private func setupLocation() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = kCLDistanceFilterNone
        locationManager.requestWhenInUseAuthorization()
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
            
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
            
        case .restricted, .denied:
            print("❌ Location denied")
            hasLocation = false
            
        case .authorizedWhenInUse, .authorizedAlways:
            print("✅ Location authorized")
            manager.startUpdatingLocation()
            
        @unknown default:
            break
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        
        currentLocation = loc
        
        if loc.horizontalAccuracy > 0 && loc.horizontalAccuracy < 50 {
            hasLocation = true
        }
    }
    
    // MARK: - Motion
    
    private func startMotionUpdates() {
        guard motionManager.isDeviceMotionAvailable else { return }
        
        motionManager.deviceMotionUpdateInterval = 1.0 / sampleRate
        
        motionManager.startDeviceMotionUpdates(to: OperationQueue()) { motion, _ in
            guard let motion = motion else { return }
            
            let g = motion.gravity
            let a = motion.userAcceleration
            
            let rawVertical = a.x * g.x + a.y * g.y + a.z * g.z
            
            let alpha = 0.2
            self.filteredAccel = self.filteredAccel * (1 - alpha) + rawVertical * alpha
            
            let vertical = abs(self.filteredAccel) < 0.02 ? 0 : self.filteredAccel
            
            let now = Date().timeIntervalSince1970
            
            DispatchQueue.main.async {
                
                guard self.isRecording else { return }
                guard self.hasLocation else { return }
                
                self.addSample(vertical)
                self.updateStability(vertical)
                
                let exclusionWindow = 2.0
                
                if self.isStable &&
                   now - self.lastNormalSave > 3 &&
                   now - self.lastPotholeTime > exclusionWindow {
                    
                    self.lastNormalSave = now
                    
                    let window = Array(self.buffer.suffix(200))
                    
                    DispatchQueue.global().async {
                        self.saveEvent(window, type: "normal")
                    }
                }
            }
        }
    }
    
    private func addSample(_ value: Double) {
        buffer.append(value)
        
        if buffer.count > bufferSize {
            buffer.removeFirst()
        }
        
        let displayCount = Int(sampleRate * displaySeconds)
        latestSamples = Array(buffer.suffix(displayCount))
    }
    
    private func updateStability(_ value: Double) {
        stabilityBuffer.append(value)
        
        if stabilityBuffer.count > stabilityWindow {
            stabilityBuffer.removeFirst()
        }
        
        let variance = calculateVariance(stabilityBuffer)
        
        let isLowAccel = abs(value) < 0.02
        let isLowVariance = variance < 0.0005
        
        isStable = isLowAccel && isLowVariance
    }
    
    private func calculateVariance(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        
        let mean = values.reduce(0, +) / Double(values.count)
        
        return values.reduce(0) { sum, v in
            sum + (v - mean) * (v - mean)
        } / Double(values.count)
    }
    
    // MARK: - Pothole Capture
    
    func markPothole() {
        guard isRecording else { return }
        guard hasLocation else { return }
        
        let now = Date().timeIntervalSince1970
        
        if now - lastMarkTime < 0.5 { return }
        lastMarkTime = now
        
        lastPotholeTime = now
        
        SoundPlayer.shared.play()
        
        let pre = Array(buffer.suffix(300))
        latestSamples = pre
        
        DispatchQueue.global().async {
            self.saveEvent(pre, type: "pothole")
        }
    }
    
    // MARK: - Save
    
    private func saveEvent(_ samples: [Double], type: String) {
        guard let location = currentLocation else { return }
        
        let timestamp = Int(Date().timeIntervalSince1970)
        
        let scaled = samples.map { Int($0 * 1000) }
        
        let json: [String: Any] = [
            "type": type,
            "ts": timestamp,
            "make": settings?.make ?? "",
            "model": settings?.model ?? "",
            "registration": settings?.registration ?? "",
            "lat": location.coordinate.latitude,
            "lng": location.coordinate.longitude,
            "samples": scaled
        ]
        
        guard let data = try? JSONSerialization.data(withJSONObject: json),
              let line = String(data: data, encoding: .utf8) else { return }
        
        let url = getFileURL()
        let lineData = (line + "\n").data(using: .utf8)!
        
        do {
            if FileManager.default.fileExists(atPath: url.path) {
                let handle = try FileHandle(forWritingTo: url)
                try handle.seekToEnd()
                try handle.write(contentsOf: lineData)
                try handle.close()
            } else {
                try lineData.write(to: url, options: .atomic)
            }
        } catch {
            print("❌ Write error:", error)
        }
    }
    
    private func getFileURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let reg = settings?.registration.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let filename = reg.isEmpty ? "potholes.ndjson" : "\(reg).ndjson"
        
        return docs.appendingPathComponent(filename)
    }
}
