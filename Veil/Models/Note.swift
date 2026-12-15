import Foundation

struct Note: Codable, Sendable, Identifiable, Equatable {
    let id: UUID
    var content: String
    let createdAt: Date
    var updatedAt: Date
}
