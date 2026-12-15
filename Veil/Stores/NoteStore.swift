import Foundation
import Observation
import SwiftUI
import os

@MainActor @Observable
final class NoteStore {
    var text: String = ""
    var columnVisibility: NavigationSplitViewVisibility = .all
    private(set) var notes: [Note] = []
    private(set) var selectedNoteID: Note.ID?

    var currentNote: Note? {
        notes.first { $0.id == selectedNoteID }
    }

    private let storage: any NoteStorageProtocol
    private var hasLoaded = false
    private let logger = Logger(subsystem: "jp.miokato.Veil", category: "NoteStore")

    init(storage: any NoteStorageProtocol) {
        self.storage = storage
    }

    func load() {
        guard !hasLoaded else { return }
        hasLoaded = true
        do {
            notes = try storage.loadAll().sorted { $0.updatedAt > $1.updatedAt }
            guard let latest = notes.first else { return }
            selectedNoteID = latest.id
            text = latest.content
        } catch {
            logger.error("ノートの読み込みに失敗: \(error)")
        }
    }

    func save() {
        var note: Note
        if let currentNote {
            guard text != currentNote.content else { return }
            note = currentNote
            note.content = text
            note.updatedAt = .now
        } else {
            guard !text.isEmpty else { return }
            let now = Date.now
            note = Note(id: UUID(), content: text, createdAt: now, updatedAt: now)
        }
        do {
            try storage.save(note)
            notes.removeAll { $0.id == note.id }
            notes.insert(note, at: 0)
            selectedNoteID = note.id
        } catch {
            logger.error("ノートの保存に失敗: \(error)")
        }
    }

    func createNote() {
        save()
        let now = Date.now
        let note = Note(id: UUID(), content: "", createdAt: now, updatedAt: now)
        do {
            try storage.save(note)
            notes.insert(note, at: 0)
            selectedNoteID = note.id
            text = ""
        } catch {
            logger.error("ノートの作成に失敗: \(error)")
        }
    }

    func deleteNote(_ id: Note.ID, undoManager: UndoManager? = nil) {
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return }
        let deleted = notes[index]
        let wasSelected = selectedNoteID == id
        let editedText = wasSelected ? text : nil
        do {
            try storage.delete(id)
        } catch {
            logger.error("ノートの削除に失敗: \(error)")
            return
        }
        if let undoManager {
            undoManager.registerUndo(withTarget: self) { [weak undoManager] store in
                store.restoreNote(deleted, wasSelected: wasSelected, editedText: editedText, undoManager: undoManager)
            }
            undoManager.setActionName("ノートを削除")
        }
        notes.remove(at: index)
        guard wasSelected else { return }
        // 削除対象の編集中テキストは保存せず、同じ位置（無ければ末尾）のノートへ選択を移す
        let next = notes.indices.contains(index) ? notes[index] : notes.last
        selectedNoteID = next?.id
        text = next?.content ?? ""
    }

    // 削除のundoで呼ばれる。復元⇔削除が互いを登録し合うことでredoも成立する
    private func restoreNote(_ note: Note, wasSelected: Bool, editedText: String?, undoManager: UndoManager?) {
        do {
            try storage.save(note)
        } catch {
            logger.error("ノートの復元に失敗: \(error)")
            return
        }
        // updatedAtは変更しないため、降順の元の位置へ戻る
        let index = notes.firstIndex { $0.updatedAt < note.updatedAt } ?? notes.endIndex
        notes.insert(note, at: index)
        if wasSelected {
            // select()と同じ契約: 現在の編集を保存してから選択を切り替える
            save()
            selectedNoteID = note.id
            text = editedText ?? note.content
        }
        if let undoManager {
            undoManager.registerUndo(withTarget: self) { [weak undoManager] store in
                store.deleteNote(note.id, undoManager: undoManager)
            }
            undoManager.setActionName("ノートを削除")
        }
    }

    func toggleSidebar() {
        // NavigationSplitViewVisibilityの==はkindのみを比較するため、
        // .automaticはサイドバー表示側として扱われ.detailOnlyへ遷移する
        columnVisibility = columnVisibility == .detailOnly ? .all : .detailOnly
    }

    func select(_ id: Note.ID) {
        guard id != selectedNoteID, let target = notes.first(where: { $0.id == id }) else { return }
        save()
        selectedNoteID = id
        text = target.content
    }
}

extension EnvironmentValues {
    @Entry var noteStore = NoteStore(storage: NoteStorageService())
}
