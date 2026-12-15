import Testing
import Foundation
import SwiftUI
@testable import Veil

final class MockNoteStorage: NoteStorageProtocol, @unchecked Sendable {
    var notesToLoad: [Note] = []
    var errorToThrow: (any Error)?
    private(set) var savedNotes: [Note] = []
    private(set) var deletedIDs: [Note.ID] = []

    func save(_ note: Note) throws {
        if let errorToThrow {
            throw errorToThrow
        }
        savedNotes.append(note)
    }

    func loadAll() throws -> [Note] {
        notesToLoad
    }

    func delete(_ id: Note.ID) throws {
        if let errorToThrow {
            throw errorToThrow
        }
        deletedIDs.append(id)
    }
}

@MainActor
struct NoteStoreTests {
    private let storage = MockNoteStorage()
    private let store: NoteStore

    init() {
        store = NoteStore(storage: storage)
    }

    private func makeNote(content: String, updatedAt: TimeInterval) -> Note {
        Note(
            id: UUID(),
            content: content,
            createdAt: Date(timeIntervalSince1970: 0),
            updatedAt: Date(timeIntervalSince1970: updatedAt)
        )
    }

    @Test func loadでノートが無ければtextは空でcurrentNoteはnil() {

        store.load()

        #expect(store.text.isEmpty)
        #expect(store.currentNote == nil)
    }

    @Test func loadで最新更新のノートが復元される() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]

        store.load()

        #expect(store.text == "最新のノート")
        #expect(store.currentNote == latest)
    }

    @Test func ノート未作成かつ空テキストでsaveしても何も保存されない() {
        store.load()

        store.save()

        #expect(storage.savedNotes.isEmpty)
        #expect(store.currentNote == nil)
    }

    @Test func 初回saveで新規ノートが作成され本文が保存される() {
        store.load()

        store.text = "はじめての文章"
        store.save()

        #expect(storage.savedNotes.count == 1)
        #expect(storage.savedNotes.first?.content == "はじめての文章")
        #expect(store.currentNote == storage.savedNotes.first)
    }

    @Test func 二回目のsaveは同じidで内容が更新される() {
        store.load()
        store.text = "初版"
        store.save()
        let firstNote = try! #require(store.currentNote)

        store.text = "改訂版"
        store.save()

        #expect(storage.savedNotes.count == 2)
        #expect(storage.savedNotes.last?.id == firstNote.id)
        #expect(storage.savedNotes.last?.content == "改訂版")
        #expect(storage.savedNotes.last!.updatedAt >= firstNote.updatedAt)
    }

    @Test func 内容が変わっていなければsaveはスキップされる() {
        let note = makeNote(content: "変わらない本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()

        store.save()

        #expect(storage.savedNotes.isEmpty)
    }

    @Test func 既存ノートの本文を空にしてsaveすると空で保存される() {
        let note = makeNote(content: "消される本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()

        store.text = ""
        store.save()

        #expect(storage.savedNotes.count == 1)
        #expect(storage.savedNotes.first?.content == "")
        #expect(storage.savedNotes.first?.id == note.id)
    }

    @Test func loadで全ノートがupdatedAt降順でnotesに保持される() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let middle = makeNote(content: "中間のノート", updatedAt: 2000)
        let latest = makeNote(content: "最新のノート", updatedAt: 3000)
        storage.notesToLoad = [middle, old, latest]

        store.load()

        #expect(store.notes == [latest, middle, old])
    }

    @Test func loadで最新ノートが選択されselectedNoteIDに反映される() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]

        store.load()

        #expect(store.selectedNoteID == latest.id)
    }

    @Test func saveで選択中ノートの更新がnotesに反映され先頭に並ぶ() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()

        store.text = "書き換えた本文"
        store.save()

        #expect(store.notes.count == 2)
        #expect(store.notes.first?.id == latest.id)
        #expect(store.notes.first?.content == "書き換えた本文")
    }

    @Test func 未選択での初回saveでnotesの先頭に追加され選択される() {
        store.load()

        store.text = "はじめての文章"
        store.save()

        #expect(store.notes.count == 1)
        #expect(store.notes.first?.content == "はじめての文章")
        #expect(store.selectedNoteID == store.notes.first?.id)
    }

    @Test func storageのsaveが失敗したらnotesは変更されない() {
        let note = makeNote(content: "元の本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()
        storage.errorToThrow = CocoaError(.fileWriteUnknown)

        store.text = "失敗する編集"
        store.save()

        #expect(store.notes == [note])
    }

    @Test func selectで切替前の編集内容が保存される() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()

        store.text = "切替前の編集"
        store.select(old.id)

        #expect(storage.savedNotes.count == 1)
        #expect(storage.savedNotes.first?.id == latest.id)
        #expect(storage.savedNotes.first?.content == "切替前の編集")
        #expect(store.notes.first { $0.id == latest.id }?.content == "切替前の編集")
    }

    @Test func selectで対象ノートの内容がtextに反映されselectedNoteIDが切り替わる() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()

        store.select(old.id)

        #expect(store.selectedNoteID == old.id)
        #expect(store.text == "古いノート")
    }

    @Test func 同じノートをselectしてもsaveされない() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()

        store.text = "編集中"
        store.select(note.id)

        #expect(storage.savedNotes.isEmpty)
        #expect(store.text == "編集中")
    }

    @Test func 存在しないIDをselectしても無視される() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()

        store.text = "編集中"
        store.select(UUID())

        #expect(storage.savedNotes.isEmpty)
        #expect(store.selectedNoteID == note.id)
        #expect(store.text == "編集中")
    }

    @Test func createNoteで空の新規ノートが作成され選択されtextが空になる() {
        let existing = makeNote(content: "既存ノート", updatedAt: 1000)
        storage.notesToLoad = [existing]
        store.load()

        store.text = "切替前の編集"
        store.createNote()

        #expect(storage.savedNotes.count == 2)
        #expect(storage.savedNotes.first?.id == existing.id)
        #expect(storage.savedNotes.first?.content == "切替前の編集")
        #expect(storage.savedNotes.last?.content == "")
        #expect(store.notes.count == 2)
        #expect(store.notes.first?.content == "")
        #expect(store.selectedNoteID == store.notes.first?.id)
        #expect(store.text.isEmpty)
    }

    @Test func 非選択ノートをdeleteNoteしても選択は維持される() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()

        store.deleteNote(old.id)

        #expect(storage.deletedIDs == [old.id])
        #expect(store.notes == [latest])
        #expect(store.selectedNoteID == latest.id)
        #expect(store.text == "最新のノート")
    }

    @Test func 選択中ノートをdeleteNoteすると次のノートが選択される() {
        let first = makeNote(content: "1番目", updatedAt: 3000)
        let second = makeNote(content: "2番目", updatedAt: 2000)
        let third = makeNote(content: "3番目", updatedAt: 1000)
        storage.notesToLoad = [first, second, third]
        store.load()

        store.deleteNote(first.id)

        #expect(store.notes == [second, third])
        #expect(store.selectedNoteID == second.id)
        #expect(store.text == "2番目")
    }

    @Test func 末尾の選択中ノートをdeleteNoteすると一つ前のノートが選択される() {
        let first = makeNote(content: "1番目", updatedAt: 2000)
        let last = makeNote(content: "末尾", updatedAt: 1000)
        storage.notesToLoad = [first, last]
        store.load()
        store.select(last.id)

        store.deleteNote(last.id)

        #expect(store.notes == [first])
        #expect(store.selectedNoteID == first.id)
        #expect(store.text == "1番目")
    }

    @Test func 最後の一件をdeleteNoteすると未選択で空テキストになる() {
        let note = makeNote(content: "最後のノート", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()

        store.deleteNote(note.id)

        #expect(store.notes.isEmpty)
        #expect(store.selectedNoteID == nil)
        #expect(store.text.isEmpty)
    }

    @Test func 選択中ノートのdeleteNoteでは編集中テキストは保存されない() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()

        store.text = "編集中の内容"
        store.deleteNote(note.id)

        #expect(storage.savedNotes.isEmpty)
    }

    @Test func storageのdeleteが失敗したら状態は変化しない() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()
        storage.errorToThrow = CocoaError(.fileWriteUnknown)

        store.deleteNote(latest.id)

        #expect(store.notes == [latest, old])
        #expect(store.selectedNoteID == latest.id)
        #expect(store.text == "最新のノート")
    }

    @Test func 存在しないIDのdeleteNoteは無視される() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()

        store.deleteNote(UUID())

        #expect(storage.deletedIDs.isEmpty)
        #expect(store.notes == [note])
        #expect(store.selectedNoteID == note.id)
    }

    @Test func deleteNoteにundoManagerを渡すと削除後にundoが可能になる() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()
        let undoManager = UndoManager()

        store.deleteNote(note.id, undoManager: undoManager)

        #expect(undoManager.canUndo)
    }

    @Test func 削除のundoActionNameはノートを削除() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()
        let undoManager = UndoManager()

        store.deleteNote(note.id, undoManager: undoManager)

        #expect(undoManager.undoActionName == "ノートを削除")
    }

    @Test func storageのdeleteが失敗したらundoは登録されない() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()
        storage.errorToThrow = CocoaError(.fileWriteUnknown)
        let undoManager = UndoManager()

        store.deleteNote(note.id, undoManager: undoManager)

        #expect(!undoManager.canUndo)
    }

    @Test func 中間ノート削除のundoで元の位置に復元されstorageに再保存される() {
        let first = makeNote(content: "1番目", updatedAt: 3000)
        let second = makeNote(content: "2番目", updatedAt: 2000)
        let third = makeNote(content: "3番目", updatedAt: 1000)
        storage.notesToLoad = [first, second, third]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(second.id, undoManager: undoManager)

        undoManager.undo()

        #expect(store.notes == [first, second, third])
        #expect(storage.savedNotes.last == second)
    }

    @Test func 選択中ノート削除のundoで選択とtextが復元される() {
        let first = makeNote(content: "1番目", updatedAt: 2000)
        let second = makeNote(content: "2番目", updatedAt: 1000)
        storage.notesToLoad = [first, second]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(first.id, undoManager: undoManager)

        undoManager.undo()

        #expect(store.notes == [first, second])
        #expect(store.selectedNoteID == first.id)
        #expect(store.text == "1番目")
    }

    @Test func 未保存編集のある選択中ノート削除のundoで編集中textが復元され保存はされない() {
        let note = makeNote(content: "本文", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()
        let undoManager = UndoManager()

        store.text = "編集中の内容"
        store.deleteNote(note.id, undoManager: undoManager)
        undoManager.undo()

        #expect(store.text == "編集中の内容")
        #expect(store.notes == [note])
        #expect(!storage.savedNotes.contains { $0.content == "編集中の内容" })
    }

    @Test func 非選択ノート削除のundoでは選択とtextは変わらない() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(old.id, undoManager: undoManager)

        undoManager.undo()

        #expect(store.notes == [latest, old])
        #expect(store.selectedNoteID == latest.id)
        #expect(store.text == "最新のノート")
    }

    @Test func 最後の一件削除のundoで選択と本文が戻る() {
        let note = makeNote(content: "最後のノート", updatedAt: 1000)
        storage.notesToLoad = [note]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(note.id, undoManager: undoManager)

        undoManager.undo()

        #expect(store.notes == [note])
        #expect(store.selectedNoteID == note.id)
        #expect(store.text == "最後のノート")
    }

    @Test func undo時に切替前の編集内容が保存されてから復元される() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(latest.id, undoManager: undoManager)

        store.text = "別ノートの編集"
        undoManager.undo()

        #expect(storage.savedNotes.contains { $0.id == old.id && $0.content == "別ノートの編集" })
        #expect(store.selectedNoteID == latest.id)
        #expect(store.text == "最新のノート")
    }

    @Test func undo時にstorageのsaveが失敗したら状態は変化せずredoも登録されない() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(old.id, undoManager: undoManager)
        storage.errorToThrow = CocoaError(.fileWriteUnknown)

        undoManager.undo()

        #expect(store.notes == [latest])
        #expect(!undoManager.canRedo)
    }

    @Test func undo後にredoで再び削除される() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(old.id, undoManager: undoManager)
        undoManager.undo()

        undoManager.redo()

        #expect(storage.deletedIDs == [old.id, old.id])
        #expect(store.notes == [latest])
    }

    @Test func redo後に再度undoで復元できる() {
        let old = makeNote(content: "古いノート", updatedAt: 1000)
        let latest = makeNote(content: "最新のノート", updatedAt: 2000)
        storage.notesToLoad = [old, latest]
        store.load()
        let undoManager = UndoManager()
        store.deleteNote(old.id, undoManager: undoManager)
        undoManager.undo()
        undoManager.redo()

        undoManager.undo()

        #expect(store.notes == [latest, old])
    }

    @Test func 個別グループの複数削除は新しく削除した順にundoで復元される() {
        let first = makeNote(content: "1番目", updatedAt: 3000)
        let second = makeNote(content: "2番目", updatedAt: 2000)
        let third = makeNote(content: "3番目", updatedAt: 1000)
        storage.notesToLoad = [first, second, third]
        store.load()
        let undoManager = UndoManager()
        undoManager.groupsByEvent = false
        undoManager.beginUndoGrouping()
        store.deleteNote(second.id, undoManager: undoManager)
        undoManager.endUndoGrouping()
        undoManager.beginUndoGrouping()
        store.deleteNote(third.id, undoManager: undoManager)
        undoManager.endUndoGrouping()

        undoManager.undo()
        #expect(store.notes == [first, third])

        undoManager.undo()
        #expect(store.notes == [first, second, third])
    }

    @Test func columnVisibilityの初期値は全カラム表示() {
        #expect(store.columnVisibility == .all)
    }

    @Test func toggleSidebarで全カラム表示とサイドバー非表示を交互に切り替える() {
        store.toggleSidebar()
        #expect(store.columnVisibility == .detailOnly)

        store.toggleSidebar()
        #expect(store.columnVisibility == .all)
    }

    @Test func toggleSidebarはautomaticをサイドバー表示扱いとして非表示へ遷移する() {
        store.columnVisibility = .automatic

        store.toggleSidebar()

        #expect(store.columnVisibility == .detailOnly)
    }

    @Test func loadは二回目以降は何もしない() {
        storage.notesToLoad = [makeNote(content: "最初のノート", updatedAt: 1000)]
        store.load()

        store.text = "編集中の文章"
        store.load()

        #expect(store.text == "編集中の文章")
    }
}
