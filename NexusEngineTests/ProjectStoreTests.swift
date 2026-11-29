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

extension ProjectStoreTests {
    func testLegacyProjectDefaultsTo3DAndNoPhysics() throws {
        let id = UUID()
        let objectID = UUID()
        let json = """
        {"version":1,"id":"\(id.uuidString)","name":"Antigo","objects":[{"id":"\(objectID.uuidString)","name":"Cubo","kind":"cube","position":{"x":0,"y":0,"z":0},"rotation":{"x":0,"y":0,"z":0},"scale":{"x":1,"y":1,"z":1}}],"modifiedAt":"2024-01-01T00:00:00Z"}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let project = try decoder.decode(Project.self, from: Data(json.utf8))
        XCTAssertEqual(project.mode, .threeD)
        XCTAssertEqual(project.objects[0].physics, .none)
    }

    func test2DAndPhysicsRoundTrip() throws {
        var project = Project(name: "2D", mode: .twoD)
        var sprite = SceneObject(kind: .sprite)
        sprite.physics = .dynamic
        project.objects = [sprite]
        try store.save(project)
        let loaded = try store.load(id: project.id)
        XCTAssertEqual(loaded.mode, .twoD)
        XCTAssertEqual(loaded.objects, [sprite])
    }

    func testSimulationScenesDoNotChangeProject() throws {
        var project = Project(name: "Física", mode: .twoD)
        var sprite = SceneObject(kind: .sprite)
        sprite.physics = .dynamic
        project.objects = [sprite]
        let snapshot = project
        let scene = SceneFactory.make2D(project)
        let node = try XCTUnwrap(scene.childNode(withName: sprite.id.uuidString))
        node.position.x = 120
        XCTAssertEqual(project, snapshot)
        XCTAssertNotNil(node.physicsBody)
    }
}
