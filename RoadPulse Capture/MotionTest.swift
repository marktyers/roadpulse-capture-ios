import Foundation
import CoreMotion
import Combine
import CoreLocation

class MotionTest: NSObject, ObservableObject, CLLocationManagerDelegate {
    
    // MARK: - Motion
    
    private let motionManager = CMMotionManager()
    private let sampleRate = 100.0
    
    private var buffer: [Double] = []
    private let bufferSize = 500
    
    private var filteredAccel: Double = 0
    
    // MARK: - NEW: Gravity-based stability
    
    private var gravityBuffer: [Double] = []
    private let gravityWindow = 100
    private let gravityVarianceThreshold = 0.0005
    
    // MARK: - Location
    
    private let locationManager = CLLocationManager()
    private var currentLocation: CLLocation?
    
    // MARK: - Timing
    
    private var lastNormalSave: TimeInterval = 0
    private var lastPotholeTime: TimeInterval = 0
    
    // MARK: - External
    
    var settings: UserSettings?
    
    // MARK: - State
    
    @Published var latestSamples: [Double] = []
    @Published var isStable: Bool = false
    @Published var lastMarkTime: TimeInterval = 0
    @Published var isRecording: Bool = false
    @Published var hasLocation: Bool = false
    
    // MARK: - Dynamic graph window
    
    private var displaySeconds: Double {
        settings?.graphSeconds ?? 2.0
    }
    
    // MARK: - Init
    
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
            hasLocation = false
            
        case .authorizedWhenInUse, .authorizedAlways:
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
    
    // MARK: - Motion Updates
    
    private func startMotionUpdates() {
        guard motionManager.isDeviceMotionAvailable else { return }
        
        motionManager.deviceMotionUpdateInterval = 1.0 / sampleRate
        
        motionManager.startDeviceMotionUpdates(to: OperationQueue()) { motion, _ in
            guard let motion = motion else { return }
            
            let g = motion.gravity
            let a = motion.userAcceleration
            
            // Vertical acceleration
            let rawVertical = a.x * g.x + a.y * g.y + a.z * g.z
            
            // Low-pass filter
            let alpha = 0.2
            self.filteredAccel = self.filteredAccel * (1 - alpha) + rawVertical * alpha
            
            let vertical = abs(self.filteredAccel) < 0.02 ? 0 : self.filteredAccel
            
            let now = Date().timeIntervalSince1970
            
            DispatchQueue.main.async {
                
                // 👇 Always update stability (even if not recording)
                self.updateStability(gravity: g)
                
                guard self.isRecording else { return }
                guard self.hasLocation else { return }
                
                self.addSample(vertical)
                
                // Normal data capture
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
    
    // MARK: - Sample Buffer
    
    private func addSample(_ value: Double) {
        buffer.append(value)
        
        if buffer.count > bufferSize {
            buffer.removeFirst()
        }
        
        let displayCount = Int(sampleRate * displaySeconds)
        latestSamples = Array(buffer.suffix(displayCount))
    }
    
    // MARK: - NEW Stability Logic (Gravity-based)
    
    private func updateStability(gravity: CMAcceleration) {
        
        // Normalize gravity vector
        let mag = sqrt(gravity.x * gravity.x +
                       gravity.y * gravity.y +
                       gravity.z * gravity.z)
        
        guard mag > 0 else {
            isStable = false
            return
        }
        
        let nx = gravity.x / mag
        let ny = gravity.y / mag
        let nz = gravity.z / mag
        
        // Convert to angle relative to vertical
        let angle = atan2(sqrt(nx * nx + ny * ny), nz)
        
        gravityBuffer.append(angle)
        
        if gravityBuffer.count > gravityWindow {
            gravityBuffer.removeFirst()
        }
        
        guard gravityBuffer.count == gravityWindow else {
            isStable = false
            return
        }
        
        let variance = calculateVariance(gravityBuffer)
        
        isStable = variance < gravityVarianceThreshold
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
