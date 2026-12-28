import SwiftUI

struct Library: Decodable, Sendable {
    struct Game: Decodable, Identifiable, Sendable {
        let appID: UInt32
        let name: String
        let installDir: String
        var id: UInt32 { appID }
        var folder: URL { URL(fileURLWithPath: installDir, isDirectory: true) }
        enum CodingKeys: String, CodingKey {
            case appID = "app_id", name, installDir = "install_dir"
        }
    }

    let games: [Game]
    let unavailable: [String]

    static func scan() throws -> Library {
        guard let executable = Bundle.main.url(forAuxiliaryExecutable: "library-scan") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let process = Process()
        let pipe = Pipe()
        process.executableURL = executable
        process.standardOutput = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw CocoaError(.fileReadUnknown)
        }
        return try JSONDecoder().decode(Self.self, from: data)
    }
}

@main
struct LibraryPreview: App {
    var body: some Scene {
        WindowGroup("Orca Unlocker Next") { LibraryView() }
            .defaultSize(width: 940, height: 610)
            .commands { CreditsCommands() }
    }
}

struct LibraryView: View {
    @State private var games: [Library.Game] = []
    @State private var warnings: [String] = []
    @State private var selected: UInt32?
    @State private var query = ""
    @State private var scanning = false
    @State private var failed = false
    @State private var refreshed: Date?
    @State private var showWarnings = false
    @State private var folderMissing = false

    private var results: [Library.Game] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return games.filter { text.isEmpty || $0.name.localizedStandardContains(text) || String($0.id).contains(text) }
    }

    @MainActor private func refresh() async {
        guard !scanning else { return }
        scanning = true
        defer { scanning = false }
        do {
            let library = try await Task.detached(priority: .userInitiated) { try Library.scan() }.value
            games = library.games.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            warnings = library.unavailable
            refreshed = Date()
            failed = false
            selectVisible()
        } catch {
            failed = true
            games = []
            warnings = []
            selected = nil
            refreshed = nil
        }
    }

    private func selectVisible() {
        if !results.contains(where: { $0.id == selected }) { selected = results.first?.id }
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                TextField("Search by title or App ID", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .padding(12)
                    .onChange(of: query) { _ in selectVisible() }
                List(selection: $selected) {
                    Section("Installed games (\(results.count))") {
                        ForEach(results) { game in
                            Label(game.name, systemImage: "gamecontroller")
                                .lineLimit(2).padding(.vertical, 4).tag(game.id)
                        }
                    }
                }
                Divider()
                ProjectFooter()
            }
            .navigationSplitViewColumnWidth(min: 235, ideal: 270, max: 360)
        } detail: {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Label("Library preview", systemImage: "books.vertical.fill")
                        .font(.headline)
                    Spacer()
                    Text("Read-only").font(.callout.weight(.medium))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.teal.opacity(0.13), in: Capsule())
                }
                if !warnings.isEmpty {
                    Button { showWarnings.toggle() } label: {
                        Label("Unavailable libraries (\(warnings.count))", systemImage: "externaldrive.badge.exclamationmark")
                    }
                    .popover(isPresented: $showWarnings) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Reconnect the drive and refresh with ⌘R.").font(.headline)
                            ScrollView {
                                Text(warnings.joined(separator: "\n\n")).textSelection(.enabled)
                            }.frame(maxHeight: 160)
                        }.padding().frame(width: 380)
                    }
                }
                Spacer()
                if scanning && games.isEmpty {
                    ProgressView("Reading Steam libraries…")
                } else if failed {
                    message("Couldn’t read Steam libraries", "Open Steam, check that your drives are connected, then refresh.")
                } else if games.isEmpty {
                    message("No installed games found", "Install a game in Steam or reconnect a library drive, then refresh.")
                } else if let game = results.first(where: { $0.id == selected }) {
                    gameDetails(game)
                } else if results.isEmpty {
                    message("No matching games", "Try a different title or Steam App ID.")
                    Button("Clear search") { query = "" }
                } else {
                    Text("Select a game in the sidebar.")
                }
                Spacer()
                Divider()
                HStack {
                    if let refreshed {
                        Text("Updated \(refreshed.formatted(date: .omitted, time: .standard))")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { Task { await refresh() } } label: {
                        Label(scanning ? "Refreshing…" : "Refresh", systemImage: "arrow.clockwise")
                    }.keyboardShortcut("r").disabled(scanning)
                }
            }
            .padding(28)
            .navigationSubtitle("Version \(ProjectCredits.version)")
        }
        .frame(minWidth: 760, minHeight: 510)
        .task { await refresh() }
        .alert("Folder unavailable", isPresented: $folderMissing) {
            Button("OK", role: .cancel) {}
        } message: { Text("Reconnect the drive and refresh your library.") }
    }

    private func message(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.title2.bold())
            Text(detail).foregroundStyle(.secondary)
        }
    }

    private func gameDetails(_ game: Library.Game) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(game.name).font(.largeTitle.bold()).lineLimit(2)
            Text("Steam App ID  \(String(game.id))").monospacedDigit().foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                Label("Installation folder", systemImage: "folder").font(.headline)
                Text(game.installDir).font(.callout.monospaced()).lineLimit(3)
                    .truncationMode(.middle).textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding().background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
            HStack {
                Button("Show in Finder") {
                    if FileManager.default.fileExists(atPath: game.installDir) {
                        NSWorkspace.shared.activateFileViewerSelecting([game.folder])
                    } else { folderMissing = true }
                }.buttonStyle(.borderedProminent)
                Button("Copy path") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(game.installDir, forType: .string)
                }
            }
        }
    }
}
