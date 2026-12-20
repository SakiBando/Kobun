import Foundation

struct ConversionCandidate: Equatable {
    let label: String
    let text: String
}

enum ConversionEngine {
    private struct Entry {
        let ancient: String
        let modern: String
        let modernAliases: [String]

        init(_ ancient: String, _ modern: String, aliases: [String] = []) {
            self.ancient = ancient
            self.modern = modern
            self.modernAliases = aliases
        }
    }

    private static let entries: [Entry] = [
        Entry("もののあはれ", "しみじみとした情趣", aliases: ["ものごとのしみじみとした趣"]),
        Entry("いとをかし", "とても趣がある", aliases: ["とてもおもむきがある"]),
        Entry("あはれなり", "しみじみと心を打つ", aliases: ["しみじみとこころをうつ"]),
        Entry("つれづれなり", "することもなく退屈だ", aliases: ["することもなくたいくつだ"]),
        Entry("いかでか", "どうしてだろうか、いや、ない", aliases: ["どうしてだろうか"]),
        Entry("ありがたし", "めったにない"),
        Entry("ありがたう", "めったになく"),
        Entry("おもしろし", "趣深い", aliases: ["おもむきぶかい"]),
        Entry("めでたし", "すばらしい"),
        Entry("いとほし", "気の毒だ", aliases: ["きのどくだ"]),
        Entry("うつくし", "かわいらしい"),
        Entry("あやし", "不思議だ", aliases: ["ふしぎだ"]),
        Entry("をかし", "趣がある", aliases: ["おもむきがある"]),
        Entry("あはれ", "しみじみとした趣", aliases: ["しみじみとしたおもむき"]),
        Entry("おぼゆ", "思われる", aliases: ["おもわれる"]),
        Entry("おぼえ", "思われ", aliases: ["おもわれ"]),
        Entry("たまふ", "お与えになる", aliases: ["おあたえになる"]),
        Entry("給ふ", "お与えになる", aliases: ["おあたえになる"]),
        Entry("まゐる", "参上する", aliases: ["さんじょうする"]),
        Entry("参る", "参上する", aliases: ["さんじょうする"]),
        Entry("候ふ", "ございます"),
        Entry("さぶらふ", "おります"),
        Entry("おはす", "いらっしゃる"),
        Entry("いかに", "どのように"),
        Entry("なほ", "やはり"),
        Entry("いと", "とても"),
        Entry("かなし", "いとしい"),
        Entry("なり", "だ／である", aliases: ["である"]),
        Entry("けり", "過去・詠嘆", aliases: ["過去"]),
        Entry("べし", "はずだ／べきだ", aliases: ["べきだ"]),
        Entry("ず", "ない"),
        Entry("ぬ", "完了した", aliases: ["完了"]),
        Entry("き", "過去だった"),
        Entry("む", "だろう／しよう", aliases: ["だろう"]),
        Entry("あり", "ある"),
        Entry("をり", "いる"),
        Entry("言ふ", "言う", aliases: ["いう"]),
        Entry("思ふ", "思う", aliases: ["おもう"])
    ]

    static func candidates(for source: String) -> [ConversionCandidate] {
        guard !source.isEmpty else { return [] }

        let modern = replace(source, using: ancientToModernMappings)
        let ancient = replace(source, using: modernToAncientMappings)
        var result: [ConversionCandidate] = []

        if modern != source {
            result.append(ConversionCandidate(label: "現代文", text: modern))
        }
        if ancient != source, ancient != modern {
            result.append(ConversionCandidate(label: "古文", text: ancient))
        }
        return result
    }

    static func primaryConversion(for source: String) -> String {
        candidates(for: source).first?.text ?? source
    }

    private static var ancientToModernMappings: [(String, String)] {
        entries.map { ($0.ancient, $0.modern) }
    }

    private static var modernToAncientMappings: [(String, String)] {
        entries.flatMap { entry in
            [(entry.modern, entry.ancient)] + entry.modernAliases.map { ($0, entry.ancient) }
        }
    }

    private static func replace(_ source: String, using mappings: [(String, String)]) -> String {
        let sorted = mappings.sorted { $0.0.count > $1.0.count }
        var result = ""
        var index = source.startIndex

        while index < source.endIndex {
            if let match = sorted.first(where: { source[index...].hasPrefix($0.0) }) {
                result += match.1
                index = source.index(index, offsetBy: match.0.count)
            } else {
                result.append(source[index])
                index = source.index(after: index)
            }
        }
        return result
    }
}
