//
//  MainView.swift
//  Veil
//
//  Created by Mio Kato on 2026/07/16.
//

import SwiftUI


struct MainView: View {
    @Environment(\.noteStore) private var noteStore

    var body: some View {
        @Bindable var noteStore = noteStore
        NavigationSplitView(columnVisibility: $noteStore.columnVisibility) {
            SidebarView()
        } detail: {
            EditorView()
        }
    }
}


#Preview {
    MainView()
        .frame(width: 480, height: 320)
}
