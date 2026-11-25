import Foundation
@preconcurrency import Tun2SocksKit

extension Socks5Tunnel {
    private static var hevThread: Thread?

    static func run(with config: Socks5Tunnel.Config) async -> Int32 {
        var opCode: Int32 = 0
        let thread = Thread {
            let code = Socks5Tunnel.run(withConfig: config)
            if code != 0 { opCode = code }
        }
        thread.name = "Tun2Socks"
        hevThread = thread
        thread.start()
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        return opCode
    }

    static func stop() {
        hevThread?.cancel()
        hevThread = nil
        Socks5Tunnel.quit()
    }
}
