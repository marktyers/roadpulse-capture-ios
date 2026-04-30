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
        
        .onTapGesture { handleTap() }
        
        .onAppear {
            handleAppear()
            LogConfig.isEnabled = settings.debugLoggingEnabled
        }
        
        .onChange(of: settings.debugLoggingEnabled) { _, newValue in
            LogConfig.isEnabled = newValue
        }
        
        .onDisappear { handleDisappear() }
        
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
            
            // ▶️ ⏸ Recording
            Button {
                motion.isRecording.toggle()
            } label: {
                Image(systemName: motion.isRecording ? "pause.circle.fill" : "play.circle.fill")
                    .font(.largeTitle)
                    .foregroundColor(motion.isRecording ? .red : .green)
            }
            
            // 📤 Share
            Button {
                handleExport()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.title2)
                    .padding(10)
                    .foregroundColor(hasExportData ? .primary : .gray)
            }
            .disabled(!hasExportData)
            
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
        GraphView(
            samples: motion.latestSamples,
            maxAmplitude: settings.graphMaxAmplitude
        )
        .frame(height: 200)
    }
    
    // ✅ UPDATED INSTRUCTION VIEW
    
    private var instructionView: some View {
        VStack(spacing: 6) {
            
            if !motion.isRecording {
                Text("Press ▶ to start recording")
                
                Text("Tap 📤 to share captured data")
                    .font(.caption)
            } else {
                Text("Tap anywhere when you feel a pothole")
                
                Text("Press ⏸ to stop recording")
                    .font(.caption)
            }
            
            // Vehicle info
            if settings.isValid {
                Text("\(settings.make) • \(settings.model) • \(settings.registration)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .font(.subheadline)
        .foregroundColor(.secondary)
        .multilineTextAlignment(.center)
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
        
        if hasExportData {
            shareURL = url
            showShare = true
        } else {
            log("No data to export")
        }
    }
    
    // MARK: - Helpers
    
    private var hasExportData: Bool {
        let url = getFileURL()
        
        guard FileManager.default.fileExists(atPath: url.path),
              let size = try? Data(contentsOf: url).count else {
            return false
        }
        
        return size > 0
    }
    
    private func getFileURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let reg = settings.registration.trimmingCharacters(in: .whitespacesAndNewlines)
        let filename = reg.isEmpty ? "potholes.ndjson" : "\(reg).ndjson"
        
        return docs.appendingPathComponent(filename)
    }
}
