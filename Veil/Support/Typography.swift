import Foundation

/// 日本語長文向けのタイポグラフィ定数
enum Typography {
    /// エディタ本文のフォントサイズ
    static let editorFontSize: CGFloat = 16
    /// 行間の余白。日本語組版の推奨（0.5em）に基づく
    static let editorLineSpacing: CGFloat = editorFontSize * 0.5
}
