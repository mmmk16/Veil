import Testing
import Foundation
@testable import Veil

struct NoteTests {
    @Test func 初期化時に各プロパティが設定される() {
        let id = UUID()
        let createdAt = Date(timeIntervalSince1970: 1000)
        let updatedAt = Date(timeIntervalSince1970: 2000)
        let note = Note(id: id, content: "こんにちは", createdAt: createdAt, updatedAt: updatedAt)

        #expect(note.id == id)
        #expect(note.content == "こんにちは")
        #expect(note.createdAt == createdAt)
        #expect(note.updatedAt == updatedAt)
    }

    @Test func JSONエンコードとデコードでラウンドトリップできる() throws {
        let note = Note(
            id: UUID(),
            content: "静かな部屋で文章を書く。\n二行目。",
            createdAt: Date(timeIntervalSince1970: 1000),
            updatedAt: Date(timeIntervalSince1970: 2000)
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let data = try encoder.encode(note)
        let decoded = try decoder.decode(Note.self, from: data)

        #expect(decoded == note)
    }
}
