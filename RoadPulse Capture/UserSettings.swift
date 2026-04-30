import Foundation
import Combine

class UserSettings: ObservableObject {
    
    // MARK: - Properties
    
    @Published var make: String = ""
    @Published var model: String = ""
    @Published var registration: String = ""
    @Published var graphSeconds: Double = 2.0
    @Published var graphMaxAmplitude: Double = 0.5
    
    @Published var debugLoggingEnabled: Bool = false
    
    // MARK: - Private
    
    private let defaults = UserDefaults.standard
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Init
    
    init() {
        loadAll()
        setupAutoSave()
    }
    
    // MARK: - Validation
    
    var isValid: Bool {
        !make.isEmpty && !model.isEmpty && !registration.isEmpty
    }
    
    // MARK: - Persistence
    
    func saveAll() {
        defaults.set(make, forKey: "make")
        defaults.set(model, forKey: "model")
        defaults.set(registration, forKey: "registration")
        defaults.set(graphSeconds, forKey: "graphSeconds")
        defaults.set(graphMaxAmplitude, forKey: "graphMaxAmplitude")
        defaults.set(debugLoggingEnabled, forKey: "debugLoggingEnabled")
    }
    
    func loadAll() {
        make = defaults.string(forKey: "make") ?? ""
        model = defaults.string(forKey: "model") ?? ""
        registration = defaults.string(forKey: "registration") ?? ""
        
        let stored = defaults.double(forKey: "graphSeconds")
        graphSeconds = stored == 0 ? 2.0 : stored
        
        let amp = defaults.double(forKey: "graphMaxAmplitude")
        graphMaxAmplitude = amp == 0 ? 0.5 : amp
        
        debugLoggingEnabled = defaults.bool(forKey: "debugLoggingEnabled")
    }
    
    // MARK: - Auto Save
    
    private func setupAutoSave() {
        $make.sink { [weak self] _ in self?.saveAll() }.store(in: &cancellables)
        $model.sink { [weak self] _ in self?.saveAll() }.store(in: &cancellables)
        $registration.sink { [weak self] _ in self?.saveAll() }.store(in: &cancellables)
        $graphSeconds.sink { [weak self] _ in self?.saveAll() }.store(in: &cancellables)
        $graphMaxAmplitude.sink { [weak self] _ in self?.saveAll() }.store(in: &cancellables)
        $debugLoggingEnabled.sink { [weak self] _ in self?.saveAll() }.store(in: &cancellables)
    }
    
    // MARK: - Helpers
    
    func cleanRegistration() {
        let allowed = registration.uppercased().filter {
            $0.isLetter || $0.isNumber
        }
        registration = allowed
    }
}
