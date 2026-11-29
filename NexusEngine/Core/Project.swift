import Foundation

struct Vector3: Codable, Equatable {
    var x: Double = 0
    var y: Double = 0
    var z: Double = 0
}

enum ObjectKind: String, Codable, CaseIterable, Identifiable {
    case cube, sphere, plane, cylinder, light, camera
    var id: String { rawValue }
    var title: String {
        switch self {
        case .cube: return "Cubo"
        case .sphere: return "Esfera"
        case .plane: return "Plano"
        case .cylinder: return "Cilindro"
        case .light: return "Luz"
        case .camera: return "Câmera"
        }
    }
}

struct SceneObject: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var kind: ObjectKind
    var position = Vector3()
    var rotation = Vector3()
    var scale = Vector3(x: 1, y: 1, z: 1)

    init(kind: ObjectKind) {
        self.kind = kind
        self.name = kind.title
    }
}

struct Project: Codable, Identifiable, Equatable {
    static let currentVersion = 1
    var version = currentVersion
    var id = UUID()
    var name: String
    var objects: [SceneObject] = []
    var modifiedAt = Date()

    init(name: String) { self.name = name }
}
