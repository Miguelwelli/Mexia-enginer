import SwiftUI
import SceneKit
import SpriteKit
import UniformTypeIdentifiers

struct EditorView: View {
    @State var project: Project
    let store: ProjectStore
    @State private var selectedID: UUID?
    @State private var topDown = false
    @State private var playing = false
    @State private var scene3D: SCNScene?
    @State private var scene2D: SKScene?
    @State private var error: String?
    @State private var importingImage = false
    @State private var importingModel = false
    @State private var exportingWeb = false
    @State private var webDocument: WebDocument?
    @State private var importTarget: UUID?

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
                        if project.objects[index].kind != .light && project.objects[index].kind != .camera && project.objects[index].kind != .model {
                            Picker("Física", selection: $project.objects[index].physics) {
                                ForEach(PhysicsBody.allCases) { body in Text(body.title).tag(body) }
                            }
                        }
                        if project.objects[index].kind == .model, let filename = project.objects[index].modelFile {
                            Text(store.assetURL(projectID: project.id, filename: filename).map { FileManager.default.fileExists(atPath: $0.path) } == true ? "Modelo vinculado" : "Modelo não encontrado")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        if project.objects[index].kind == .sprite {
                            Button("Importar imagem para sprite") {
                                importTarget = project.objects[index].id
                                importingImage = true
                            }
                            if let filename = project.objects[index].textureFile {
                                Text(store.assetURL(projectID: project.id, filename: filename).map { FileManager.default.fileExists(atPath: $0.path) } == true ? "Imagem vinculada" : "Imagem não encontrada")
                                    .font(.caption).foregroundStyle(.secondary)
                                Button("Remover imagem do sprite") { project.objects[index].textureFile = nil }
                            }
                        }
                        Toggle("Animar posição no teste", isOn: $project.objects[index].animation.enabled)
                        if project.objects[index].animation.enabled {
                            vectorFields("Destino", value: $project.objects[index].animation.destination)
                            HStack {
                                Text("Duração (s)")
                                TextField("Duração", value: $project.objects[index].animation.duration, format: .number)
                                    .keyboardType(.decimalPad)
                            }
                            Toggle("Repetir ida e volta", isOn: $project.objects[index].animation.repeats)
                            if !project.objects[index].animation.isValid {
                                Text("Duração permitida: 0,05 a 3600 segundos.").font(.caption).foregroundStyle(.orange)
                            }
                            if project.objects[index].physics != .none {
                                Text("Desative a física para executar esta animação.").font(.caption).foregroundStyle(.orange)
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
                    if project.mode == .threeD {
                        Button("Importar modelo USDZ") { importingModel = true }
                    }
                } label: { Label("Adicionar objeto", systemImage: "plus") }.disabled(playing)
            }
            ToolbarItem(placement: .secondaryAction) { Button("Salvar", action: save).disabled(playing) }
            if project.mode == .twoD {
                ToolbarItem(placement: .secondaryAction) {
                    Button("Exportar cena 2D para web") { exportWeb() }.disabled(playing)
                }
            }
        }
        .onAppear(perform: rebuildScene)
        .onChange(of: topDown) { _, _ in rebuildScene() }
        .onChange(of: project) { _, _ in save(); rebuildScene() }
        .fileImporter(isPresented: $importingImage, allowedContentTypes: [.png, .jpeg]) { result in
            importImage(result)
        }
        .fileImporter(isPresented: $importingModel, allowedContentTypes: [UTType(filenameExtension: "usdz") ?? .data]) { result in
            importModel(result)
        }
        .fileExporter(isPresented: $exportingWeb, document: webDocument, contentType: .html, defaultFilename: "NexusGame") { result in
            if case .failure(let error) = result { self.error = error.localizedDescription }
        }
        .alert("Erro", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }
    private func rebuildScene() {
        if project.mode == .threeD {
            scene3D = SceneFactory.make3D(project, topDown: topDown, playing: playing, store: store)
        } else {
            let scene = SceneFactory.make2D(project, store: store, playing: playing)
            scene.isPaused = !playing
            scene2D = scene
        }
    }
    private func importImage(_ result: Result<URL, Error>) {
        guard let target = importTarget else { return }
        importTarget = nil
        do {
            let url = try result.get()
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            guard let index = project.objects.firstIndex(where: { $0.id == target && $0.kind == .sprite }) else { return }
            let filename = try store.importImage(from: url, projectID: project.id)
            project.objects[index].textureFile = filename
        } catch { self.error = error.localizedDescription }
    }
    private func importModel(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            let filename = try store.importModel(from: url, projectID: project.id)
            var object = SceneObject(kind: .model)
            object.modelFile = filename
            project.objects.append(object)
            selectedID = object.id
        } catch { self.error = error.localizedDescription }
    }
    private func exportWeb() {
        do {
            webDocument = WebDocument(data: try WebExporter.export(project, store: store))
            exportingWeb = true
        } catch { self.error = error.localizedDescription }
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
