import SwiftUI

struct GraphView: View {
    var samples: [Double]
    
    var body: some View {
        GeometryReader { geo in
            Path { path in
                
                guard samples.count > 1 else { return }
                
                let width = geo.size.width
                let height = geo.size.height
                
                let maxVal = samples.max() ?? 1
                let minVal = samples.min() ?? -1
                let range = max(maxVal - minVal, 0.001)
                
                for i in samples.indices {
                    
                    let x = CGFloat(i) / CGFloat(samples.count - 1) * width
                    
                    let normalized = (samples[i] - minVal) / range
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
