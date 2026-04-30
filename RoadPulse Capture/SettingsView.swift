import SwiftUI

struct SettingsView: View {
    
    @ObservedObject var settings: UserSettings
    @Environment(\.dismiss) var dismiss
    
    @State private var showDeleteConfirm = false
    
    var body: some View {
        NavigationView {
            Form {
                
                // MARK: - Vehicle
                
                Section(header: Text("Vehicle")) {
                    TextField("Make", text: $settings.make)
                    TextField("Model", text: $settings.model)
                    
                    TextField("Registration", text: $settings.registration)
                        .onChange(of: settings.registration) {
                            settings.cleanRegistration()
                        }
                }
                
                // MARK: - Graph
                
                Section(header: Text("Graph")) {
                    
                    VStack(alignment: .leading) {
                        Text("Time Window: \(settings.graphSeconds, specifier: "%.1f")s")
                        Slider(value: $settings.graphSeconds, in: 0.5...4, step: 0.1)
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Y Scale: ±\(settings.graphMaxAmplitude, specifier: "%.2f")g")
                        Slider(value: $settings.graphMaxAmplitude, in: 0.2...2.0, step: 0.05)
                    }
                }
                
                // MARK: - Debug
                
                Section(header: Text("Debug")) {
                    Toggle("Enable Debug Logging", isOn: $settings.debugLoggingEnabled)
                }
                
                // MARK: - Data
                
                Section(header: Text("Data")) {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Text("Delete Captured Data")
                    }
                    .disabled(!hasDataFile)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Delete all captured data?", isPresented: $showDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    deleteData()
                }
                Button("Cancel", role: .cancel) { }
            }
        }
    }
    
    // MARK: - Helpers
    
    private var hasDataFile: Bool {
        let url = getFileURL()
        
        guard FileManager.default.fileExists(atPath: url.path),
              let size = try? Data(contentsOf: url).count else {
            return false
        }
        
        return size > 0
    }
    
    private func deleteData() {
        let url = getFileURL()
        
        do {
            if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
                log("Data file deleted")
            }
        } catch {
            log("Delete error:", error)
        }
    }
    
    private func getFileURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let reg = settings.registration.trimmingCharacters(in: .whitespacesAndNewlines)
        let filename = reg.isEmpty ? "potholes.ndjson" : "\(reg).ndjson"
        
        return docs.appendingPathComponent(filename)
    }
}
