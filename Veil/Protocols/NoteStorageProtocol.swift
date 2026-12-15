import Foundation

protocol NoteStorageProtocol: Sendable {
    func save(_ note: Note) throws
    func loadAll() throws -> [Note]
    func delete(_ id: Note.ID) throws
}
