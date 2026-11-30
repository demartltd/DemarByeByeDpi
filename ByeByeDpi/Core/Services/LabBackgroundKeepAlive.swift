import AVFoundation
import Foundation

/// Silent playback keeps the lab running when the user leaves the app.
enum LabBackgroundKeepAlive {
    private static var player: AVAudioPlayer?
    private static var interruptionObserver: NSObjectProtocol?

    static func begin() {
        #if os(iOS)
        let apply = {
            if let player, player.isPlaying { return }
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, options: [.mixWithOthers])
                try session.setActive(true)
                guard let url = Bundle.main.url(forResource: "silent", withExtension: "wav") else { return }
                let p = try AVAudioPlayer(contentsOf: url)
                p.numberOfLoops = -1
                guard p.play() else { return }
                player = p
                if interruptionObserver == nil {
                    interruptionObserver = NotificationCenter.default.addObserver(
                        forName: AVAudioSession.interruptionNotification,
                        object: session,
                        queue: .main
                    ) { note in
                        guard
                            let typeVal = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                            AVAudioSession.InterruptionType(rawValue: typeVal) == .ended,
                            player != nil
                        else { return }
                        _ = player?.play()
                    }
                }
            } catch {}
        }
        if Thread.isMainThread { apply() } else { DispatchQueue.main.async(execute: apply) }
        #endif
    }

    static func end() {
        #if os(iOS)
        let apply = {
            player?.stop()
            player = nil
            if let interruptionObserver {
                NotificationCenter.default.removeObserver(interruptionObserver)
                Self.interruptionObserver = nil
            }
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        if Thread.isMainThread { apply() } else { DispatchQueue.main.async(execute: apply) }
        #endif
    }
}
