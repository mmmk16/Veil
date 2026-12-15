import Foundation

struct NoteRowViewState: Equatable {
    let note: Note

    var title: String {
        let firstLine = note.content
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty }
        return firstLine ?? "無題のノート"
    }
}
