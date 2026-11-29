import Foundation

/// Each project has an independent directory and an atomically replaced manifest.
final class ProjectStore {
    let root: URL
    private let files: FileManager

    init(root: URL, files: FileManager = .default) {
        self.root = root
        self.files = files
    }

    private func directory(for id: UUID) -> URL {
        root.appendingPathComponent(id.uuidString, isDirectory: true)
    }

    func save(_ project: Project) throws {
        let directory = directory(for: project.id)
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(project)
        try data.write(to: directory.appendingPathComponent("project.json"), options: .atomic)
    }

    func load(id: UUID) throws -> Project {
        let data = try Data(contentsOf: directory(for: id).appendingPathComponent("project.json"))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let project = try decoder.decode(Project.self, from: data)
        guard project.id == id, project.version == Project.currentVersion else {
            throw StoreError.invalidManifest
        }
        return project
    }

    /// A corrupt project must not hide the remaining projects.
    func list() throws -> (projects: [Project], failures: Int) {
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        let entries = try files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        var projects: [Project] = []
        var failures = 0
        for entry in entries {
            guard let id = UUID(uuidString: entry.lastPathComponent) else { continue }
            do { projects.append(try load(id: id)) } catch { failures += 1 }
        }
        return (projects.sorted { $0.modifiedAt > $1.modifiedAt }, failures)
    }

    enum StoreError: LocalizedError {
        case invalidManifest
        var errorDescription: String? { "Projeto inválido ou versão não suportada." }
    }
}
