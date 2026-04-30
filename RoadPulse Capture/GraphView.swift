import SwiftUI

struct GraphView: View {
    var samples: [Double]
    
    // 🔒 Fixed scale
    let maxAmplitude: Double = 0.5
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                
                // ZERO LINE
                Path { path in
                    let y = geo.size.height / 2
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geo.size.width, y: y))
                }
                .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                
                // SIGNAL
                Path { path in
                    guard samples.count > 1 else { return }
                    
                    let width = geo.size.width
                    let height = geo.size.height
                    
                    for i in samples.indices {
                        
                        let x = CGFloat(i) / CGFloat(samples.count - 1) * width
                        
                        let clamped = max(-maxAmplitude, min(maxAmplitude, samples[i]))
                        let normalized = (clamped + maxAmplitude) / (2 * maxAmplitude)
                        
                        let y = height - CGFloat(normalized) * height
                        
                        if i == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(Color.blue, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
        }
    }
}
