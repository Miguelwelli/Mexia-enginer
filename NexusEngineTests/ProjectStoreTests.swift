import XCTest
@testable import NexusEngine

final class ProjectStoreTests: XCTestCase {
    private var root: URL!
    private var store: ProjectStore!
    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        store = ProjectStore(root: root)
    }
    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: root.path) { try FileManager.default.removeItem(at: root) }
    }
    func testRoundTripAndIsolation() throws {
        var first = Project(name: "Primeiro")
        first.objects.append(SceneObject(kind: .cube))
        let second = Project(name: "Segundo")
        try store.save(first)
        try store.save(second)
        let loaded = try store.load(id: first.id)
        XCTAssertEqual(loaded.id, first.id)
        XCTAssertEqual(loaded.objects, first.objects)
        XCTAssertTrue(try store.load(id: second.id).objects.isEmpty)
        XCTAssertEqual(try store.list().projects.count, 2)
    }
    func testCorruptProjectDoesNotHideOthers() throws {
        let good = Project(name: "Bom")
        try store.save(good)
        let bad = root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: bad, withIntermediateDirectories: true)
        try Data("invalid".utf8).write(to: bad.appendingPathComponent("project.json"))
        let result = try store.list()
        XCTAssertEqual(result.projects.map(\.id), [good.id])
        XCTAssertEqual(result.failures, 1)
    }
}
