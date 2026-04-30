import AVFoundation

class SoundPlayer {
    
    static let shared = SoundPlayer()
    private var player: AVAudioPlayer?
    
    init() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            print("✅ Audio session configured")
        } catch {
            print("❌ Audio session error:", error)
        }
        
        if let url = Bundle.main.url(forResource: "beep", withExtension: "wav") {
            print("✅ Found sound at:", url)
            
            do {
                player = try AVAudioPlayer(contentsOf: url)
                player?.volume = 1.0
                player?.prepareToPlay()
            } catch {
                print("❌ Player init error:", error)
            }
        }
    }
    
    func play() {
        print("🔊 play() called")
        
        player?.currentTime = 0   // restart sound cleanly
        player?.play()
    }
}
