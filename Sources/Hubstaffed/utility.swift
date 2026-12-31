import AppKit

final class DisplayUtility: ObservableObject {
    @Published var pointer = UserDefaults.standard.bool(forKey: "movePointer") {
        didSet { UserDefaults.standard.set(pointer, forKey: "movePointer"); restart() }
    }
    @Published var prompts = UserDefaults.standard.bool(forKey: "acceptIdlePrompts") {
        didSet { UserDefaults.standard.set(prompts, forKey: "acceptIdlePrompts"); restart() }
    }
    @Published private(set) var running = false
    @Published private(set) var error: String?
    private var tracking = false
    private var worker: Process?
    private let executable: URL
    private let logURL: URL

    init(executable: URL = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/display-utility"),
         logURL: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Hubstaffed.log")) {
        self.executable = executable
        self.logURL = logURL
    }

    var status: String {
        if running { return "Running · Access granted" }
        if error != nil || (!pointer && !prompts) { return "Off" }
        return "Waiting for timer"
    }

    func update(tracking: Bool) {
        guard self.tracking != tracking else { return }
        self.tracking = tracking
        restart()
    }

    func restart() {
        if let worker, worker.isRunning { worker.terminate() }
        worker = nil
        running = false
        error = nil
        guard tracking && (pointer || prompts) else { return }
        let process = Process()
        process.executableURL = executable
        process.arguments = (pointer ? ["--pointer"] : []) + (prompts ? ["--prompts"] : [])
        do {
            let log = try openLogFile()
            defer { try? log.close() }
            process.standardOutput = log
            process.standardError = log
            process.terminationHandler = { [weak self] finished in
                DispatchQueue.main.async {
                    guard let self, self.worker === finished else { return }
                    self.worker = nil
                    self.running = false
                    self.error = finished.terminationStatus == 2
                        ? "Allow Accessibility in System Settings, then restart Display Utility."
                        : "Display Utility stopped. Check the log."
                }
            }
            try process.run()
            worker = process
            running = true
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func openLogFile() throws -> FileHandle {
        if !FileManager.default.fileExists(atPath: logURL.path) {
            FileManager.default.createFile(atPath: logURL.path, contents: nil)
        }
        let file = try FileHandle(forWritingTo: logURL)
        try file.seekToEnd()
        return file
    }

    func openLog() {
        do {
            try openLogFile().close()
            NSWorkspace.shared.open(logURL)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
