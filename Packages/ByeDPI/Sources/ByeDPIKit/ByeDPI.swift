import Foundation
import ByeDPIC

public enum ByeDPI {
    public static var proxyStarted: Bool { proxy_running() == 1 }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var dpiThread: Thread?
    nonisolated(unsafe) private static var finished: DispatchSemaphore?

    public static func start(args: [String]) async -> BDError? {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                awaitPreviousLocked()

                lock.lock()
                if proxy_running() == 1 {
                    lock.unlock()
                    cont.resume(returning: .alreadyRunning)
                    return
                }

                let sem = DispatchSemaphore(value: 0)
                finished = sem
                nonisolated(unsafe) var err: BDError?
                let thread = Thread {
                    err = runProxy(args: args)
                    sem.signal()
                }
                thread.name = "ByeDPI(ciadpi)"
                dpiThread = thread
                thread.start()
                lock.unlock()

                // Wait until listen is up (or the thread exited with an error).
                let deadline = Date().addingTimeInterval(3)
                var up = false
                while Date() < deadline {
                    if proxy_running() == 1 {
                        up = true
                        break
                    }
                    if sem.wait(timeout: .now() + 0.05) == .success {
                        lock.lock()
                        dpiThread = nil
                        finished = nil
                        lock.unlock()
                        cont.resume(returning: err ?? .startError(errCode: -1))
                        return
                    }
                }
                if !up {
                    _ = stop_proxy_tun()
                    _ = sem.wait(timeout: .now() + 2)
                    lock.lock()
                    dpiThread = nil
                    finished = nil
                    lock.unlock()
                    cont.resume(returning: err ?? .startError(errCode: -1))
                    return
                }
                cont.resume(returning: nil)
            }
        }
    }

    @discardableResult
    public static func forceStop() -> Int32 {
        lock.lock()
        let code = stop_proxy_tun()
        let sem = finished
        lock.unlock()
        // Join the ciadpi thread so the next start cannot share global params.
        _ = sem?.wait(timeout: .now() + 3)
        lock.lock()
        dpiThread = nil
        finished = nil
        lock.unlock()
        return code
    }

    /// Stop any still-running proxy and wait for its thread (caller must not hold lock).
    private static func awaitPreviousLocked() {
        lock.lock()
        let needsStop = dpiThread != nil || proxy_running() == 1
        let sem = finished
        if needsStop {
            _ = stop_proxy_tun()
        }
        lock.unlock()
        if needsStop {
            _ = sem?.wait(timeout: .now() + 3)
            lock.lock()
            dpiThread = nil
            finished = nil
            lock.unlock()
        }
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
