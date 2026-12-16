import AppKit
import Darwin

final class Activity {
    private var tokens = [Int32]()
    private var changing = false

    func observe(_ update: @escaping (String) -> Void) {
        for event in ["start", "finish", "cancel"] {
            var token: Int32 = -1
            let status = notify_register_dispatch("app.codexwhip.activity." + event, &token, .main) { _ in
                update(event)
            }
            if status == NOTIFY_STATUS_OK { tokens.append(token) }
        }
    }

    deinit { tokens.forEach { _ = notify_cancel($0) } }

    static func run(_ cli: URL, _ args: [String], from: URL) throws {
        let process = Process()
        process.executableURL = cli
        process.arguments = ["plugin"] + args
        process.currentDirectoryURL = from
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        let errors = Pipe()
        process.standardError = errors
        try process.run()
        let data = errors.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        if process.terminationStatus != 0 {
            let error = String(decoding: data.prefix(750), as: UTF8.self).trimmingCharacters(
                in: .whitespacesAndNewlines)
            throw NSError(
                domain: "ImpatiencePro", code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: error.isEmpty ? "The Codex plugin command failed." : error
                ])
        }
    }

    static func configure(install: Bool, cli: URL, source: URL) throws {
        let marketplace = "impatience-pro-local"
        let plugin = "impatience-activity@" + marketplace
        if install {
            try run(cli, ["marketplace", "add", source.path], from: source)
            try run(cli, ["add", plugin], from: source)
        } else {
            try run(cli, ["remove", plugin], from: source)
            try run(cli, ["marketplace", "remove", marketplace], from: source)
        }
    }

    private func show(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }

    func settings() {
        guard !changing, let resources = Bundle.main.resourceURL else { return }
        let source = resources.appendingPathComponent("Marketplace", isDirectory: true)
        let alert = NSAlert()
        alert.messageText = "React to Codex activity"
        alert.informativeText = """
            Optional. The robot types while Codex works and celebrates when a turn ends. It follows the most recent signal across all chats on this Mac.

            Install the bundled local marketplace and activity plugin, then review the hooks in Codex. They send fixed start, finish, and cancel signals. They ignore chat content.

            Move Impatience Pro to Applications before installing the plugin.
            """
        alert.addButton(withTitle: "Install Plugin")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Remove Plugin")
        let answer = alert.runModal()
        guard answer == .alertFirstButtonReturn || answer == .alertThirdButtonReturn else { return }
        let install = answer == .alertFirstButtonReturn
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates =
            [
                "/Applications/ChatGPT.app", "/Applications/Codex.app",
                home + "/Applications/ChatGPT.app", home + "/Applications/Codex.app",
            ].flatMap {
                [
                    $0 + "/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex",
                    $0 + "/Contents/Resources/codex",
                ]
            } + [
                "/opt/homebrew/bin/codex", "/usr/local/bin/codex",
                FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".local/bin/codex").path,
            ]
        guard let path = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            show(
                "Codex CLI unavailable",
                "Install a current version of the ChatGPT desktop app or Codex CLI. The buttons work without it."
            )
            return
        }
        changing = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result {
                try Activity.configure(install: install, cli: URL(fileURLWithPath: path), source: source)
            }
            DispatchQueue.main.async {
                self.changing = false
                switch result {
                case .success:
                    if install {
                        self.show(
                            "Review the activity hooks",
                            "In Codex, open Settings → Hooks or run /hooks in the CLI. Review and trust the Impatience Pro hooks to enable activity. Restart Codex if they have not appeared yet."
                        )
                    } else {
                        self.show(
                            "Activity plugin removed",
                            "Restart Codex if the change is not visible yet. Whip and Cheer still work.")
                    }
                case .failure(let error):
                    self.show("Couldn’t update Codex activity", error.localizedDescription)
                }
            }
        }
    }
}
