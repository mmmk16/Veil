import Testing
import Foundation
@testable import Veil

struct TypographyTests {
    @Test func エディタのフォントサイズは16ptである() {
        #expect(Typography.editorFontSize == 16)
    }

    @Test func エディタの行間は0_5em換算の8ptである() {
        #expect(Typography.editorLineSpacing == Typography.editorFontSize * 0.5)
        #expect(Typography.editorLineSpacing == 8)
    }
}
