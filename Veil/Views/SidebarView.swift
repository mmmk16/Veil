import SwiftUI

struct SidebarView: View {
    @Environment(\.noteStore) private var noteStore
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        List(noteStore.notes, selection: selectionBinding) { note in
            Text(NoteRowViewState(note: note).title)
                .lineLimit(1)
        }
        .contextMenu(forSelectionType: Note.ID.self) { ids in
            if !ids.isEmpty {
                Button("削除", systemImage: "trash", role: .destructive) {
                    ids.forEach { noteStore.deleteNote($0, undoManager: undoManager) }
                }
            }
        }
        .onDeleteCommand {
            guard let id = noteStore.selectedNoteID else { return }
            noteStore.deleteNote(id, undoManager: undoManager)
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        .toolbar {
            Button("新規ノート", systemImage: "square.and.pencil") {
                noteStore.createNote()
            }
        }
    }

    // 空白クリック等による選択解除(nil)は無視し、常にいずれかのノートを選択状態に保つ
    private var selectionBinding: Binding<Note.ID?> {
        Binding(
            get: { noteStore.selectedNoteID },
            set: { if let id = $0 { noteStore.select(id) } }
        )
    }
}

#Preview {
    NavigationSplitView {
        SidebarView()
    } detail: {
        EditorView()
    }
    .frame(width: 800, height: 600)
}
