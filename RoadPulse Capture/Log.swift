import Foundation

/// Runtime + build-controlled logging
func log(_ items: Any..., separator: String = " ", terminator: String = "\n") {
#if DEBUG
    guard LogConfig.isEnabled else { return }
    let message = items.map { "\($0)" }.joined(separator: separator)
    print(message, terminator: terminator)
#endif
}
