import SwiftUI

struct ContentView: View {
    
    // MARK: - State
    
    @StateObject var motion: MotionTest
    @StateObject var settings: UserSettings
    
    @State private var showSettings = false
    @State private var showShare = false
    @State private var shareURL: URL?
    
    // MARK: - Environment
    
    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
    
    // MARK: - Init
    
    init(
        motion: MotionTest = MotionTest(),
        settings: UserSettings = UserSettings()
    ) {
        _motion = StateObject(wrappedValue: motion)
        _settings = StateObject(wrappedValue: settings)
    }
    
    // MARK: - Body
    
    var body: some View {
        
        ZStack {
            
            VStack(spacing: 20) {
                
                headerView
                
                statusView
                
                graphView
                
                instructionView
                
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding()
            .safeAreaPadding(.top)
            .safeAreaPadding(.horizontal)
            
            flashOverlay
        }
        
        .contentShape(Rectangle())
        .onTapGesture {
            handleTap()
        }
        .onAppear {
            handleAppear()
        }
        .onDisappear {
            handleDisappear()
        }
        .sheet(isPresented: $showSettings) {
            settingsSheet
        }
        .sheet(isPresented: $showShare) {
            shareSheet
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("RoadPulse")
                    .font(.largeTitle)
                Text("Data Capture Tool")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // ▶️ ⏸ Recording toggle
            Button {
                motion.isRecording.toggle()
            } label: {
                Image(systemName: motion.isRecording ? "pause.circle.fill" : "play.circle.fill")
                    .font(.largeTitle)
                    .foregroundColor(motion.isRecording ? .red : .green)
            }
            
            // 📤 Share button (NEW)
            Button {
                handleExport()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.title2)
                    .padding(10)
            }
            
            // ⚙️ Settings
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title2)
                    .padding(10)
            }
        }
    }
    
    private var statusView: some View {
        Group {
            if !motion.hasLocation {
                Text("⚠️ No GPS — not recording")
                    .foregroundColor(.red)
            } else if !motion.isRecording {
                Text("⏸ Recording paused")
                    .foregroundColor(.gray)
            } else if motion.isStable {
                Text("✅ Device stable (recording)")
                    .foregroundColor(.green)
            } else {
                Text("📱 Mount device rigidly")
                    .foregroundColor(.orange)
            }
        }
    }
    
    private var graphView: some View {
        GraphView(samples: motion.latestSamples)
            .frame(height: 200)
    }
    
    private var instructionView: some View {
        Text("Tap anywhere when you feel a pothole")
            .font(.subheadline)
            .foregroundColor(.secondary)
    }
    
    private var flashOverlay: some View {
        Group {
            if Date().timeIntervalSince1970 - motion.lastMarkTime < 0.2 {
                Color.green.opacity(0.3)
                    .ignoresSafeArea()
            }
        }
    }
    
    private var settingsSheet: some View {
        SettingsView(settings: settings)
            .interactiveDismissDisabled(!settings.isValid)
    }
    
    private var shareSheet: some View {
        Group {
            if let url = shareURL {
                ShareSheet(items: [url])
            }
        }
    }
    
    // MARK: - Actions
    
    private func handleTap() {
        guard !showSettings else { return }
        guard motion.isRecording else { return }
        guard motion.isStable else { return }
        motion.markPothole()
    }
    
    private func handleAppear() {
        if !isPreview {
            UIApplication.shared.isIdleTimerDisabled = true
            motion.settings = settings
        }
        
        if !settings.isValid {
            showSettings = true
        }
    }
    
    private func handleDisappear() {
        if !isPreview {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
    
    private func handleExport() {
        let url = getFileURL()
        
        if FileManager.default.fileExists(atPath: url.path),
           let size = try? Data(contentsOf: url).count,
           size > 0 {
            shareURL = url
            showShare = true
        } else {
            print("❌ No data to export")
        }
    }
    
    // MARK: - Helpers
    
    private func getFileURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let reg = settings.registration.trimmingCharacters(in: .whitespacesAndNewlines)
        let filename = reg.isEmpty ? "potholes.ndjson" : "\(reg).ndjson"
        
        return docs.appendingPathComponent(filename)
    }
}

#Preview {
    let motion = MotionTest(isPreview: true)
    motion.latestSamples = (0..<200).map { _ in Double.random(in: -0.3...0.3) }
    motion.isStable = true
    motion.isRecording = true
    motion.hasLocation = true
    
    let settings = UserSettings()
    settings.make = "Tesla"
    settings.model = "Model 3"
    settings.registration = "AF70XGG"
    
    return ContentView(motion: motion, settings: settings)
}
