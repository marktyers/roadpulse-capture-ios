import SwiftUI

struct SettingsView: View {
    
    @ObservedObject var settings: UserSettings
    @Environment(\.dismiss) var dismiss
    
    @State private var showDeleteConfirm = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    
                    VStack(alignment: .leading) {
                        Text("Make")
                        TextField("Make", text: $settings.make)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Model")
                        TextField("Model", text: $settings.model)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Registration")
                        TextField("Registration", text: $settings.registration)
                            .textInputAutocapitalization(.characters)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { settings.cleanRegistration() }
                    }
                    
                    // 🔥 GRAPH WINDOW SLIDER
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Graph Window: \(settings.graphSeconds, specifier: "%.1f") seconds")
                        
                        Slider(
                            value: $settings.graphSeconds,
                            in: 0.5...4.0,
                            step: 0.1
                        )
                    }
                    
                    Divider()
                    
                    Button("Delete Captured Data", role: .destructive) {
                        showDeleteConfirm = true
                    }
                    .disabled(!fileExists())
                }
                .padding()
            }
            .navigationTitle("Settings")
            .toolbar {
                Button("Done") {
                    settings.cleanRegistration()
                    settings.saveAll()
                    dismiss()
                }
                .disabled(!settings.isValid)
            }
        }
        .alert("Delete all captured data?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                deleteData()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
    
    func fileExists() -> Bool {
        let url = getFileURL()
        return FileManager.default.fileExists(atPath: url.path)
    }
    
    func deleteData() {
        let url = getFileURL()
        try? FileManager.default.removeItem(at: url)
    }
    
    func getFileURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let reg = settings.registration.trimmingCharacters(in: .whitespacesAndNewlines)
        let filename = reg.isEmpty ? "potholes.ndjson" : "\(reg).ndjson"
        
        return docs.appendingPathComponent(filename)
    }
}
