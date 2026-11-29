import SwiftUI
import SceneKit
import SpriteKit

struct EditorView: View {
    @State var project: Project
    let store: ProjectStore
    @State private var selectedID: UUID?
    @State private var topDown = false
    @State private var playing = false
    @State private var scene3D: SCNScene?
    @State private var scene2D: SKScene?
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if project.mode == .threeD {
                    SceneView(scene: scene3D, options: [.allowsCameraControl, .autoenablesDefaultLighting], isPlaying: playing)
                } else if let scene2D {
                    SpriteView(scene: scene2D)
                } else {
                    Color.black
                }
            }.frame(minHeight: 230, maxHeight: .infinity)
            HStack {
                Button { playing.toggle(); rebuildScene() } label: {
                    Label(playing ? "Parar" : "Testar", systemImage: playing ? "stop.fill" : "play.fill")
                }.buttonStyle(.borderedProminent)
                if project.mode == .threeD {
                    Picker("Visualização", selection: $topDown) {
                        Text("Perspectiva").tag(false)
                        Text("Superior").tag(true)
                    }.pickerStyle(.segmented).disabled(playing)
                } else {
                    Text(playing ? "Simulação temporária" : "1 unidade = 50 pontos").font(.caption).foregroundStyle(.secondary)
                }
            }.padding(8)
            List {
                Section("Hierarquia") {
                    if project.objects.isEmpty { Text("Adicione um objeto pelo botão +.").foregroundStyle(.secondary) }
                    ForEach(project.objects) { object in
                        Button { selectedID = object.id } label: {
                            HStack {
                                Image(systemName: selectedID == object.id ? "checkmark.circle.fill" : "cube")
                                Text(object.name)
                                Spacer()
                                Text(object.kind.title).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { project.objects[$0].id }
                        project.objects.remove(atOffsets: offsets)
                        if let selectedID, ids.contains(selectedID) { self.selectedID = nil }
                    }
                }
                if let index = project.objects.firstIndex(where: { $0.id == selectedID }) {
                    Section("Inspetor") {
                        TextField("Nome", text: $project.objects[index].name)
                        vectorFields("Posição", value: $project.objects[index].position)
                        vectorFields("Rotação (radianos)", value: $project.objects[index].rotation)
                        vectorFields("Escala", value: $project.objects[index].scale)
                        if project.objects[index].kind != .light && project.objects[index].kind != .camera {
                            Picker("Física", selection: $project.objects[index].physics) {
                                ForEach(PhysicsBody.allCases) { body in Text(body.title).tag(body) }
                            }
                        }
                        Button("Duplicar objeto") {
                            var copy = project.objects[index]
                            copy.id = UUID()
                            copy.name += " cópia"
                            project.objects.append(copy)
                            selectedID = copy.id
                        }
                    }
                }
            }.disabled(playing).frame(minHeight: 220, idealHeight: 300, maxHeight: 400)
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    ForEach(project.mode.availableObjects) { kind in
                        Button(kind.title) { let object = SceneObject(kind: kind); project.objects.append(object); selectedID = object.id }
                    }
                } label: { Label("Adicionar objeto", systemImage: "plus") }.disabled(playing)
            }
            ToolbarItem(placement: .secondaryAction) { Button("Salvar", action: save).disabled(playing) }
        }
        .onAppear(perform: rebuildScene)
        .onChange(of: topDown) { _, _ in rebuildScene() }
        .onChange(of: project) { _, _ in save(); rebuildScene() }
        .alert("Erro ao salvar", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }
    private func rebuildScene() {
        if project.mode == .threeD {
            scene3D = SceneFactory.make3D(project, topDown: topDown)
        } else {
            let scene = SceneFactory.make2D(project)
            scene.isPaused = !playing
            scene2D = scene
        }
    }
    private func save() {
        var snapshot = project
        snapshot.modifiedAt = Date()
        do { try store.save(snapshot) } catch { self.error = error.localizedDescription }
    }
    private func vectorFields(_ title: String, value: Binding<Vector3>) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            HStack {
                numberField("X", value: value.x)
                numberField("Y", value: value.y)
                if project.mode == .threeD || title.hasPrefix("Rotação") { numberField("Z", value: value.z) }
            }
        }
    }
    private func numberField(_ axis: String, value: Binding<Double>) -> some View {
        HStack {
            Text(axis).font(.caption).foregroundStyle(.secondary)
            TextField(axis, value: value, format: .number).keyboardType(.numbersAndPunctuation)
        }
    }
}
