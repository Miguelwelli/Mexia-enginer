import XCTest
import UIKit
import SpriteKit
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

extension ProjectStoreTests {
    func testImageImportAndProjectIsolation() throws {
        let first = Project(name: "A", mode: .twoD)
        let second = Project(name: "B", mode: .twoD)
        try store.save(first)
        try store.save(second)
        let source = root.appendingPathComponent("source.png")
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2))
        let png = try XCTUnwrap(renderer.image { context in
            UIColor.red.setFill()
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }.pngData())
        try png.write(to: source)
        let filename = try store.importImage(from: source, projectID: first.id)
        let firstURL = try XCTUnwrap(store.assetURL(projectID: first.id, filename: filename))
        let secondURL = try XCTUnwrap(store.assetURL(projectID: second.id, filename: filename))
        XCTAssertEqual(try Data(contentsOf: firstURL), png)
        XCTAssertFalse(FileManager.default.fileExists(atPath: secondURL.path))
        XCTAssertNil(store.assetURL(projectID: first.id, filename: "../project.json"))
        var sprite = SceneObject(kind: .sprite)
        sprite.textureFile = filename
        var textured = first
        textured.objects = [sprite]
        try store.save(textured)
        let reloaded = try store.load(id: first.id)
        let scene = SceneFactory.make2D(reloaded, store: store)
        let node = try XCTUnwrap(scene.childNode(withName: sprite.id.uuidString) as? SKSpriteNode)
        XCTAssertNotNil(node.texture)
    }

    func testRejectsInvalidImage() throws {
        let project = Project(name: "A")
        try store.save(project)
        let source = root.appendingPathComponent("bad.png")
        try Data("not an image".utf8).write(to: source)
        XCTAssertThrowsError(try store.importImage(from: source, projectID: project.id))
    }
}

extension ProjectStoreTests {
    func testAnimationPersistenceAndPreviewIsolation() throws {
        var project = Project(name: "Animação", mode: .twoD)
        var object = SceneObject(kind: .sprite)
        object.animation.enabled = true
        object.animation.destination = Vector3(x: 3, y: 1, z: 0)
        object.animation.duration = 2
        object.animation.repeats = true
        project.objects = [object]
        try store.save(project)
        let loaded = try store.load(id: project.id)
        XCTAssertEqual(loaded.objects[0].animation, object.animation)
        let editScene = SceneFactory.make2D(loaded)
        let playScene = SceneFactory.make2D(loaded, playing: true)
        let editNode = try XCTUnwrap(editScene.childNode(withName: object.id.uuidString))
        let playNode = try XCTUnwrap(playScene.childNode(withName: object.id.uuidString))
        XCTAssertNil(editNode.action(forKey: "motion"))
        XCTAssertNotNil(playNode.action(forKey: "motion"))
        XCTAssertEqual(try store.load(id: project.id).objects[0].position, object.position)
    }

    func testAnimationRejectsInvalidDurationAndPhysicsConflict() throws {
        var project = Project(name: "3D")
        var object = SceneObject(kind: .cube)
        object.animation.enabled = true
        object.animation.duration = 0
        project.objects = [object]
        var scene = SceneFactory.make3D(project, topDown: false, playing: true)
        XCTAssertNil(scene.rootNode.childNode(withName: object.id.uuidString, recursively: false)?.action(forKey: "motion"))
        project.objects[0].animation.duration = 1
        project.objects[0].physics = .dynamic
        scene = SceneFactory.make3D(project, topDown: false, playing: true)
        XCTAssertNil(scene.rootNode.childNode(withName: object.id.uuidString, recursively: false)?.action(forKey: "motion"))
        project.objects[0].physics = .none
        scene = SceneFactory.make3D(project, topDown: false, playing: true)
        XCTAssertNotNil(scene.rootNode.childNode(withName: object.id.uuidString, recursively: false)?.action(forKey: "motion"))
    }
}

extension ProjectStoreTests {
    func testWebExportAndUnsupportedScenes() throws {
        var project = Project(name: "Web", mode: .twoD)
        var sprite = SceneObject(kind: .sprite)
        sprite.animation.enabled = true
        project.objects = [sprite]
        let html = try XCTUnwrap(String(data: WebExporter.export(project, store: store), encoding: .utf8))
        XCTAssertTrue(html.contains("<canvas"))
        XCTAssertTrue(html.contains("requestAnimationFrame"))
        project.objects[0].physics = .dynamic
        XCTAssertThrowsError(try WebExporter.export(project, store: store))
        project.mode = .threeD
        XCTAssertThrowsError(try WebExporter.export(project, store: store))
    }

    func testRejectsInvalidModelAndMissingWebTexture() throws {
        var project = Project(name: "Projetos", mode: .twoD)
        try store.save(project)
        let invalid = root.appendingPathComponent("invalid.usdz")
        try Data("invalid".utf8).write(to: invalid)
        XCTAssertThrowsError(try store.importModel(from: invalid, projectID: project.id))
        var sprite = SceneObject(kind: .sprite)
        sprite.textureFile = "\(UUID().uuidString).png"
        project.objects = [sprite]
        XCTAssertThrowsError(try WebExporter.export(project, store: store))
    }
}
