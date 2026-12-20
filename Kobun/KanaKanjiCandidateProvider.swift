import Foundation

/// Kobun 2 と同じ遅延候補生成の境界を用意する。
/// かな漢字変換辞書は既存の古文変換処理と分離し、後から差し替えられる構成にする。
actor KanaKanjiCandidateProvider {
    init() {}

    func candidates(for source: String, limit: Int = 3) -> [String] {
        []
    }

    func stopComposition() {}
}
