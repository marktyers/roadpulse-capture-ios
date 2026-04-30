import Foundation
import Combine

class UserSettings: ObservableObject {
    
    @Published var make: String = ""
    @Published var model: String = ""
    @Published var registration: String = ""
    @Published var graphSeconds: Double = 2.0 // 👈 NEW
    
    private let defaults = UserDefaults.standard
    
    init() {
        loadAll()
    }
    
    var isValid: Bool {
        !make.isEmpty && !model.isEmpty && !registration.isEmpty
    }
    
    func saveAll() {
        defaults.set(make, forKey: "make")
        defaults.set(model, forKey: "model")
        defaults.set(registration, forKey: "registration")
        defaults.set(graphSeconds, forKey: "graphSeconds") // 👈 NEW
    }
    
    func loadAll() {
        make = defaults.string(forKey: "make") ?? ""
        model = defaults.string(forKey: "model") ?? ""
        registration = defaults.string(forKey: "registration") ?? ""
        
        let stored = defaults.double(forKey: "graphSeconds")
        graphSeconds = stored == 0 ? 2.0 : stored // 👈 default fallback
    }
    
    func cleanRegistration() {
        let allowed = registration.uppercased().filter {
            $0.isLetter || $0.isNumber
        }
        registration = allowed
    }
}
