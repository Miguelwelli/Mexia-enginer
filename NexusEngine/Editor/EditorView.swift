import SwiftUI

struct EditorView: View {
    @State var project: Project
    let store: ProjectStore
    @State private var selectedID: UUID?
    @State private var topDown = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            SceneView3D(project: project, topDown: topDown)
                .frame(minHeight: 230, maxHeight: .infinity)
            Picker("Visualização", selection: $topDown) {
                Text("Perspectiva 3D").tag(false)
                Text("Superior ortográfica").tag(true)
            }.pickerStyle(.segmented).padding(8)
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
                    }
                }
            }.frame(minHeight: 220, idealHeight: 300, maxHeight: 400)
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    ForEach(ObjectKind.allCases) { kind in
                        Button(kind.title) { let object = SceneObject(kind: kind); project.objects.append(object); selectedID = object.id }
                    }
                } label: { Label("Adicionar objeto", systemImage: "plus") }
            }
            ToolbarItem(placement: .secondaryAction) { Button("Salvar", action: save) }
        }
        .onChange(of: project) { _, _ in save() }
        .alert("Erro ao salvar", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }
    private func save() {
        // Do not change state here: doing so would trigger onChange recursively.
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
                numberField("Z", value: value.z)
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
