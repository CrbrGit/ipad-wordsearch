import GameCore
import SwiftUI
import UniformTypeIdentifiers

struct SettingsPage: View {
    @Environment(Store.self) private var store
    @State private var file: BackupFile?
    @State private var isSaving = false
    @State private var choosesBackup = false
    @State private var backup: Backup?
    @State private var note: LocalizedStringResource?

    var body: some View {
        Form {
            Section("Game") {
                OptionToggles()
                LabeledContent("Background") { TableChoice() }
            }
            Section("Backup") {
                Text("A backup holds your games in progress, your results and your settings.")
                HStack(spacing: 14) {
                    Button("Create Backup") {
                        file = (try? store.backup().file()).map(BackupFile.init)
                        isSaving = file != nil
                    }
                    .accessibilityIdentifier("create-backup")
                    Button("Restore Backup") { choosesBackup = true }.accessibilityIdentifier("restore-backup")
                }
                .buttonStyle(.bordered)
            }
            Section {} footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No ads, no purchases, no tracking. The app never connects to the internet; your games stay on this iPad.")
                    if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String { Text("Version \(version)") }
                }
            }
        }
        .navigationTitle("Settings")
        .fileExporter(isPresented: $isSaving, document: file, contentType: .json, defaultFilename: "\(Game.app)-\(Date.now.formatted(.iso8601.year().month().day()))") { _ in file = nil }
        .fileImporter(isPresented: $choosesBackup, allowedContentTypes: [.json]) { result in if let url = try? result.get() { read(url) } }
        .confirmationDialog("Add this backup to what is on this device?", isPresented: Binding { backup != nil } set: { if !$0 { backup = nil } }, titleVisibility: .visible, presenting: backup) { backup in
            Button("Restore") {
                store.merge(backup)
                note = "The backup was restored."
            }
        } message: { Text("\($0.games.count) games in progress, \($0.results.count) results") }
        .alert(note.map { Text($0) } ?? Text(verbatim: ""), isPresented: Binding { note != nil } set: { if !$0 { note = nil } }) {}
    }

    private func read(_ url: URL) {
        let isGuarded = url.startAccessingSecurityScopedResource()
        defer { if isGuarded { url.stopAccessingSecurityScopedResource() } }
        do { backup = try Backup(file: Data(contentsOf: url)) } catch { note = "This file is not a usable backup" }
    }
}

private nonisolated struct BackupFile: FileDocument {
    static let readableContentTypes = [UTType.json]
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
