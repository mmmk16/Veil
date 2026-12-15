import Testing
import Foundation
@testable import Veil

struct NoteRowViewStateTests {
    private func makeNote(content: String) -> Note {
        Note(
            id: UUID(),
            content: content,
            createdAt: Date(timeIntervalSince1970: 0),
            updatedAt: Date(timeIntervalSince1970: 0)
        )
    }

    @Test func 一行のcontentはそのままタイトルになる() {
        let viewState = NoteRowViewState(note: makeNote(content: "買い物リスト"))

        #expect(viewState.title == "買い物リスト")
    }

    @Test func 複数行のcontentは先頭行がタイトルになる() {
        let viewState = NoteRowViewState(note: makeNote(content: "会議メモ\n本文の一行目\n本文の二行目"))

        #expect(viewState.title == "会議メモ")
    }

    @Test func 先頭が空行なら最初の非空行がタイトルになる() {
        let viewState = NoteRowViewState(note: makeNote(content: "\n\n  \nようやく本文"))

        #expect(viewState.title == "ようやく本文")
    }

    @Test func 空のcontentは無題のノートになる() {
        let viewState = NoteRowViewState(note: makeNote(content: ""))

        #expect(viewState.title == "無題のノート")
    }

    @Test func 空白と改行のみのcontentは無題のノートになる() {
        let viewState = NoteRowViewState(note: makeNote(content: "  \n\t\n   "))

        #expect(viewState.title == "無題のノート")
    }

    @Test func タイトルの前後の空白はtrimされる() {
        let viewState = NoteRowViewState(note: makeNote(content: "  タイトル  \n本文"))

        #expect(viewState.title == "タイトル")
    }
}
