import Foundation
import KanaKanjiConverterModuleWithDefaultDictionary

/// AzooKey によるかな漢字変換候補を生成する(Zenzaiは使わない)。
///
/// - キーボード選択直後には何も初期化しない。コンバーター・辞書は
///   最初に `candidates(for:)` が呼ばれた時点で、actor上(メインスレッド外)で生成する。
/// - actorなので変換は常に1本ずつ直列に実行され、コンバーターも1インスタンスのみ。
actor KanaKanjiCandidateProvider {
    private var converter: KanaKanjiConverter?
    private var textReplacer: TextReplacer?

    init() {}

    func candidates(for source: String, limit: Int = 3) -> [String] {
        guard !source.isEmpty, !Task.isCancelled else { return [] }

        let converter = loadConverter()
        let options = makeOptions(limit: limit)
        guard !Task.isCancelled else { return [] }

        var composingText = ComposingText()
        composingText.insertAtCursorPosition(source, inputStyle: .direct)

        let results = converter.requestCandidates(composingText, options: options).mainResults

        // 重複除去は通常のループで行う。lazyなfilterの中で状態(seen)を書き換えると、
        // prefix(_:)がインデックスを数え直す際に判定が変わり、アサーションで落ちる。
        var seen = Set<String>()
        var texts: [String] = []
        for candidate in results where !candidate.text.isEmpty {
            guard seen.insert(candidate.text).inserted else { continue }
            texts.append(candidate.text)
            if texts.count >= limit { break }
        }
        return texts
    }

    func stopComposition() {
        // まだ一度も変換していない場合はコンバーターを生成しない。
        converter?.stopComposition()
    }

    // MARK: - Lazy resources

    private func loadConverter() -> KanaKanjiConverter {
        if let converter { return converter }
        let converter = KanaKanjiConverter.withDefaultDictionary(preloadDictionary: false)
        converter.setKeyboardLanguage(.ja_JP)
        self.converter = converter
        return converter
    }

    private func loadTextReplacer() -> TextReplacer {
        if let textReplacer { return textReplacer }
        // 絵文字辞書のパースは重いので一度だけ行う。
        let replacer = TextReplacer.withDefaultEmojiDictionary()
        self.textReplacer = replacer
        return replacer
    }

    private var workingDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }

    private func makeOptions(limit: Int) -> ConvertRequestOptions {
        ConvertRequestOptions(
            N_best: limit,
            requireJapanesePrediction: true,
            requireEnglishPrediction: false,
            keyboardLanguage: .ja_JP,
            learningType: .nothing,
            maxMemoryCount: 0,
            shouldResetMemory: false,
            memoryDirectoryURL: workingDirectory,
            sharedContainerURL: workingDirectory,
            textReplacer: loadTextReplacer(),
            specialCandidateProviders: KanaKanjiConverter.defaultSpecialCandidateProviders,
            zenzaiMode: .off,
            preloadDictionary: false,
            metadata: .init(versionString: "KobunKeyboard 1.0")
        )
    }
}
