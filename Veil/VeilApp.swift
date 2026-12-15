//
//  VeilApp.swift
//  Veil
//
//  Created by Mio Kato on 2026/07/16.
//

import SwiftUI

@main
struct VeilApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var noteStore = NoteStore(storage: NoteStorageService())

    var body: some Scene {
        WindowGroup {
            MainView()
                .environment(\.noteStore, noteStore)
                .onAppear {
                    noteStore.load()
                    appDelegate.onWillTerminate = { noteStore.save() }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 820, height: 600)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("新規ノート") {
                    noteStore.createNote()
                }
                .keyboardShortcut("n")
            }
            CommandGroup(after: .saveItem) {
                Button("保存") {
                    noteStore.save()
                }
                .keyboardShortcut("s")
            }
            CommandGroup(after: .sidebar) {
                Button(noteStore.columnVisibility == .detailOnly ? "サイドバーを表示" : "サイドバーを隠す") {
                    noteStore.toggleSidebar()
                }
                .keyboardShortcut("b")

                Button("フルスクリーンを切り替え") {
                    NSApp.keyWindow?.toggleFullScreen(nil)
                }
                .keyboardShortcut("f", modifiers: [.control, .command])
            }
        }
    }
}
