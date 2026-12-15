import Testing
import Foundation
@testable import Veil

struct NoteStorageServiceTests {
    private let directory: URL
    private let service: NoteStorageService

    init() {
        directory = FileManager.default.temporaryDirectory
            .appending(path: "NoteStorageServiceTests")
            .appending(path: UUID().uuidString)
        service = NoteStorageService(directory: directory)
    }

    private func makeNote(content: String = "本文") -> Note {
        Note(
            id: UUID(),
            content: content,
            createdAt: Date(timeIntervalSince1970: 1000),
            updatedAt: Date(timeIntervalSince1970: 2000)
        )
    }

    @Test func 保存するとJSONファイルが作成される() throws {
        let note = makeNote()

        try service.save(note)

        let fileURL = directory.appending(path: "\(note.id.uuidString).json")
        #expect(FileManager.default.fileExists(atPath: fileURL.path))
    }

    @Test func 保存したノートをloadAllで復元できる() throws {
        let note = makeNote(content: "静かな部屋で文章を書く。")

        try service.save(note)
        let loaded = try service.loadAll()

        #expect(loaded == [note])
    }

    @Test func ノートが無ければ空配列を返す() throws {
        let loaded = try service.loadAll()

        #expect(loaded.isEmpty)
    }

    @Test func 同じidで再保存すると上書きされる() throws {
        var note = makeNote(content: "初版")
        try service.save(note)

        note.content = "改訂版"
        try service.save(note)
        let loaded = try service.loadAll()

        #expect(loaded == [note])
    }

    @Test func deleteで保存したノートのファイルが削除される() throws {
        let note = makeNote()
        try service.save(note)

        try service.delete(note.id)

        let fileURL = directory.appending(path: "\(note.id.uuidString).json")
        #expect(!FileManager.default.fileExists(atPath: fileURL.path))
    }

    @Test func 存在しないIDをdeleteしてもエラーにならない() throws {
        try service.delete(UUID())
    }

    @Test func deleteは対象以外のノートファイルを消さない() throws {
        let target = makeNote(content: "消えるノート")
        let other = makeNote(content: "残るノート")
        try service.save(target)
        try service.save(other)

        try service.delete(target.id)

        let loaded = try service.loadAll()
        #expect(loaded == [other])
    }

    @Test func 壊れたJSONファイルはスキップして他のノートを読み込む() throws {
        let note = makeNote()
        try service.save(note)
        let brokenURL = directory.appending(path: "broken.json")
        try Data("これはJSONではない".utf8).write(to: brokenURL)

        let loaded = try service.loadAll()

        #expect(loaded == [note])
    }
}
