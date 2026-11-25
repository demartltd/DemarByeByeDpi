import Foundation
import ByeDPIC

public enum ByeDPI {
    public static var proxyStarted: Bool { proxy_running() == 1 }

    nonisolated(unsafe) private static var dpiThread: Thread?

    public static func start(args: [String]) async -> BDError? {
        if proxyStarted { return .alreadyRunning }

        nonisolated(unsafe) var err: BDError?
        let thread = Thread {
            err = runProxy(args: args)
        }
        thread.name = "ByeDPI(ciadpi)"
        dpiThread = thread
        thread.start()
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        return err
    }

    @discardableResult
    public static func forceStop() -> Int32 {
        let code = stop_proxy_tun()
        dpiThread = nil
        return code
    }

    private static func runProxy(args: [String]) -> BDError? {
        let argc = Int32(clamping: args.count)
        let utf8 = args.map(\.utf8CString)
        var pointers: [UnsafeMutablePointer<CChar>] = []
        pointers.reserveCapacity(utf8.count)
        for chars in utf8 {
            let p = UnsafeMutablePointer<CChar>.allocate(capacity: chars.count)
            chars.withUnsafeBytes { buf in
                p.initialize(from: buf.bindMemory(to: CChar.self).baseAddress!, count: chars.count)
            }
            pointers.append(p)
        }
        let argv = UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>.allocate(capacity: args.count + 1)
        defer {
            pointers.forEach { $0.deallocate() }
            argv.deallocate()
        }
        for (i, p) in pointers.enumerated() { argv[i] = p }
        argv[args.count] = nil
        let code = start_proxy(argc, argv)
        return code == 0 ? nil : .startError(errCode: Int(code))
    }
}
