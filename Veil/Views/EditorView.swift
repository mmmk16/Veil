import SwiftUI

struct EditorView: View {
    @Environment(\.noteStore) private var noteStore

    var body: some View {
        @Bindable var store = noteStore
        TextEditor(text: $store.text)
            .font(.system(size: Typography.editorFontSize))
            .lineSpacing(Typography.editorLineSpacing)
            .typesettingLanguage(.init(languageCode: .japanese))
            .scrollContentBackground(.hidden)
            .scrollIndicators(.never)
            .padding(24)
            .frame(minWidth: 400, maxWidth: .infinity, minHeight: 300, maxHeight: .infinity)
    }
}

#Preview {
    EditorView()
        .frame(width: 600, height: 600)
}
