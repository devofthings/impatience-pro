import AppKit
import Darwin

final class Activity {
    enum Client: String {
        case codex = "Codex"
        case claude = "Claude Code"

        var executable: URL? {
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            let command = self == .codex ? "codex" : "claude"
            var candidates = [String]()
            if self == .codex {
                for root in ["/Applications", home + "/Applications"] {
                    for app in ["ChatGPT", "Codex"] {
                        let resources = root + "/" + app + ".app/Contents/Resources"
                        candidates.append(resources + "/codex-cli/CodexCLI.app/Contents/MacOS/codex")
                        candidates.append(resources + "/codex")
                    }
                }
            }
            candidates += ["/opt/homebrew/bin", "/usr/local/bin", home + "/.local/bin"].map {
                $0 + "/" + command
            }
            return candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) })
                .map { URL(fileURLWithPath: $0) }
        }

        var instructions: String {
            switch self {
            case .codex:
                return "Open Settings → Hooks in Codex or run /hooks in the CLI. Review and trust the Impatience Pro hooks to enable activity. Restart Codex if needed."
            case .claude:
                return "Restart Claude Code and run /hooks to review the activity hooks. For a terminal, choose Visibility → Always visible or include your terminal in Only when focused."
            }
        }

        func commands(install: Bool, source: URL) -> [[String]] {
            let marketplace = "impatience-pro-local"
            let name = self == .codex ? "impatience-activity" : "impatience-pro-activity"
            let plugin = name + "@" + marketplace
            if install {
                return [
                    ["marketplace", "add", source.path],
                    [self == .codex ? "add" : "install", plugin],
                ]
            }
            return [
                [self == .codex ? "remove" : "uninstall", plugin],
                ["marketplace", "remove", marketplace],
            ]
        }
    }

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
        let errors = Pipe()
        process.standardOutput = errors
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
                    NSLocalizedDescriptionKey: error.isEmpty ? "The plugin command failed." : error
                ])
        }
    }

    static func configure(_ client: Client, install: Bool, cli: URL, source: URL) throws {
        for args in client.commands(install: install, source: source) {
            try run(cli, args, from: source)
        }
    }

    private func show(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }

    func settings(_ client: Client) {
        guard !changing, let resources = Bundle.main.resourceURL else { return }
        let source = resources.appendingPathComponent("Marketplace", isDirectory: true)
        let name = client.rawValue
        let alert = NSAlert()
        alert.messageText = "React to \(name) activity"
        alert.informativeText = """
            The robot types while \(name) works and celebrates when a turn ends. It follows the latest signal from any connected chat on this Mac.

            Install the bundled local marketplace and plugin for \(name). The hooks send fixed start, finish, and cancel signals. They ignore chat content.

            Move Impatience Pro to Applications before installing the plugin.
            """
        alert.addButton(withTitle: "Install Plugin")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Remove Plugin")
        let answer = alert.runModal()
        guard answer == .alertFirstButtonReturn || answer == .alertThirdButtonReturn else { return }
        let install = answer == .alertFirstButtonReturn
        guard let cli = client.executable else {
            show(
                "\(name) CLI unavailable",
                "Install a current version of the \(name) CLI. Both buttons work without it."
            )
            return
        }
        changing = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result {
                try Activity.configure(client, install: install, cli: cli, source: source)
            }
            DispatchQueue.main.async {
                self.changing = false
                switch result {
                case .success:
                    if install {
                        self.show("Review the activity hooks", client.instructions)
                    } else {
                        self.show(
                            "Activity plugin removed",
                            "Restart \(name) if the change is not visible yet. Whip and Cheer still work.")
                    }
                case .failure(let error):
                    self.show("Couldn’t update \(name) activity", error.localizedDescription)
                }
            }
        }
    }
}
