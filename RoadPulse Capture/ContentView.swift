import SwiftUI

struct ContentView: View {
    
    @StateObject var motion: MotionTest
    @StateObject var settings: UserSettings
    
    @State private var showSettings = false
    @State private var showShare = false
    @State private var shareURL: URL?
    
    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
    
    init(
        motion: MotionTest = MotionTest(),
        settings: UserSettings = UserSettings()
    ) {
        _motion = StateObject(wrappedValue: motion)
        _settings = StateObject(wrappedValue: settings)
    }
    
    var body: some View {
        
        ZStack {
            
            VStack(spacing: 20) {
                
                // HEADER
                HStack {
                    VStack(alignment: .leading) {
                        Text("RoadPulse")
                            .font(.largeTitle)
                        Text("Data Capture Tool")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .padding(10)
                    }
                }
                
                // STATUS (single source of truth)
                if !motion.hasLocation {
                    Text("⚠️ No GPS signal")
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
                
                // GRAPH
                GraphView(samples: motion.latestSamples)
                    .frame(height: 200)
                
                // ▶️ START / STOP BUTTON (NOW UNDER GRAPH)
                Button(action: {
                    motion.isRecording.toggle()
                }) {
                    Text(motion.isRecording ? "Stop Recording" : "Start Recording")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            motion.isRecording
                            ? Color.red.opacity(0.2)
                            : Color.green.opacity(0.2)
                        )
                        .cornerRadius(12)
                }
                
                // INSTRUCTIONS
                Text("Tap anywhere when you feel a pothole")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding()
            .safeAreaPadding(.top)
            .safeAreaPadding(.horizontal)
            
            // FLASH FEEDBACK
            if Date().timeIntervalSince1970 - motion.lastMarkTime < 0.2 {
                Color.green.opacity(0.3)
                    .ignoresSafeArea()
            }
        }
        
        // EXPORT BUTTON
        .safeAreaInset(edge: .bottom) {
            Button("Export Data") {
                let url = getFileURL()
                
                if FileManager.default.fileExists(atPath: url.path) {
                    let size = (try? Data(contentsOf: url).count) ?? 0
                    
                    if size > 0 {
                        shareURL = url
                        showShare = true
                    } else {
                        print("❌ File empty")
                    }
                } else {
                    print("❌ No file yet")
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal)
            .background(Color(.systemBackground))
        }
        
        .contentShape(Rectangle())
        .onTapGesture {
            guard motion.isRecording else { return }
            guard !showSettings else { return }
            guard motion.isStable else { return }
            motion.markPothole()
        }
        .onAppear {
            if !isPreview {
                UIApplication.shared.isIdleTimerDisabled = true
                motion.settings = settings
            }
            
            if !settings.isValid {
                showSettings = true
            }
        }
        .onDisappear {
            if !isPreview {
                UIApplication.shared.isIdleTimerDisabled = false
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(settings: settings)
                .interactiveDismissDisabled(!settings.isValid)
        }
        .sheet(isPresented: $showShare) {
            if let url = shareURL {
                ShareSheet(items: [url])
            }
        }
    }
    
    func getFileURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let reg = settings.registration.trimmingCharacters(in: .whitespacesAndNewlines)
        let filename = reg.isEmpty ? "potholes.ndjson" : "\(reg).ndjson"
        
        return docs.appendingPathComponent(filename)
    }
}
