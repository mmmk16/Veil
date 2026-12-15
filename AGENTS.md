## 開発のガイドライン

### 開発の指針

- 簡潔に人間が読みやすいdocstringを書く
- red,green方式のTDDでコードを書く
- 適切な粒度のモジュールに分けて、疎結合なコードを書く
- シンプルにわかりやすいコードを書く
- 利用していないコードは削除し、リポジトリをクリーンに保つ

### ディレクトリ構成

- Models : Codable,Sendableに準拠した構造体。ビジネスロジックを持たない
- Extensions : Appleが用意したクラスや構造体を拡張した実装をおく `(例) Color+`
- Protocols : ServicesのAPIのインターフェースを定義 `XXXProtocol`もしくは`XXXable`
- Services : ステートレスなビジネスロジック `XXXService`
- Stores : 複数の画面を超えて状態を保持する層 `XXXStore`
- ViewStates : プレゼンテーションロジック層 `XXXViewSstate.swift`
- Views : 画面層 `XXXView.swfit`
- Support : 共有ヘルパー

### アーキテクチャガイドライン

- 並行処理はSwiftConcurrencyを利用
- SwiftUI + Observation フレームワークによる MVVM
- Viewには画面の構成を書きましょう
- 画面のプレゼンテーションロジックはViewStateに書きましょう
- 全ての画面から参照する状態を持つ処理はStoreに書きます。StoreはObservableなオブジェクトにして、Environmentを利用しViewにDIします。
- ビジネスロジックはServiceに書きます。Serviceは状態を持たず、状態はStoreやStateに持たせます。

### 実装パターン例

### Service + Store + View

```swift

protocol ChatServiceProtocol: Sendable {
    func sendMessage(_ message: String) async throws -> Chat
}

struct ChatService: ChatServiceProtocol {
    func sendMessage(_ message: String) async throws -> Chat {}
}

@MainActor @Observable
final class ChatStore {
    var chats: [Chat] = []
    func sendMessage(_ message: String) async {
        do {
            let chat = try await chatService.sendMessage(message)
            chats.append(chat)
        } catch {
            // error handling
        }
    }
}

extension EnvironmentValues {
    @Entry var chatStore = ChatStore(chatService: ChatService())
}

@main
struct ExampleApp: App {
    @State private var chatStore = ChatStore(chatService: ChatService())

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.chatStore, chatStore)
        }
    }
}

struct ContentView: View {
    @Environment(\.chatStore) private var chatStore
}

```

### テスト

- Red/Green TDDでコードを書く
- Swift Testing フレームワークを利用する
- ViewState / Store は Mock サービスを注入して検証する
- テストはmacOSで実行してください（本アプリはmacOS専用です）

## デザインガイドライン

AppleのHIG(Human Interface Guidelines)に基づく

### 色彩

- Light / Dark Mode の両方に対応。

### タイポグラフィ

- 標準テキストスタイル（`.title` / `.body` / `.caption` 等）を利用
- Dynamic Type に対応する。

### レイアウトとスペーシング

- 画面端からのマージンは 16pt 以上
- 要素間の間隔は 8 / 16 / 24pt（8 の倍数）
- セーフエリア（ノッチ・ホームインジケーター）を考慮

### インタラクション

- タップターゲットは最小 44×44pt
- タップ時に視覚的・触覚的フィードバックを返す
- アニメーションは短くスムーズに（300ms 以下が目安）、意味のある動きに限る
- プッシュ / モーダル / シートを適切に使い分ける

### アクセシビリティ

- コントラストは WCAG AA 基準（4.5:1 以上）
- VoiceOver: 全要素にラベルを設定
- 状態は色だけでなくアイコン・テキストでも表現
