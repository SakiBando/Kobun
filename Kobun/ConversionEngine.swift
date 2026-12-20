//
//  ConversionEngine.swift
//  Kobun
//
//  Created by Saki on 2026/11/08.
//

import Foundation

struct ConversionCandidate: Equatable {
    let label: String
    let text: String
}

struct ConversionSegment: Identifiable {
    let id: Int
    let ancient: String
    let modern: String
}

enum ConversionEngine {
    // Small, transparent starter lexicon. Longest phrases are matched first.
    private static let phrases: [(String, String)] = [
        ("いとをかし", "とても趣がある"), ("あはれなり", "しみじみと心を打つ"),
        ("いかでか", "どうして〜だろうか、いや〜ない"), ("いかに", "どのように"),
        ("なほ", "やはり"), ("をかし", "趣がある"), ("あはれ", "しみじみとした趣"),
        ("もののあはれ", "しみじみとした情趣"), ("おぼゆ", "思われる"),
        ("おぼえ", "思われ"), ("たまふ", "お与えになる"), ("給ふ", "お与えになる"),
        ("まゐる", "参上する"), ("参る", "参上する"), ("いと", "とても"),
        ("あやし", "不思議だ／身分が低い"), ("めでたし", "すばらしい"),
        ("つれづれなり", "することもなく退屈だ"), ("つれづれ", "することもなく退屈"),
        ("ありがたし", "めったにない"), ("ありがたう", "めったになく"),
        ("おもしろし", "趣深い"), ("うつくし", "かわいらしい"),
        ("かなし", "いとしい"), ("こころ", "心"), ("いとほし", "気の毒だ"),
        ("候ふ", "ございます／おります"), ("さぶらふ", "ございます／おります"),
        ("なり", "だ／である"), ("けり", "た（過去・詠嘆）"),
        ("べし", "はずだ／べきだ"), ("ず", "ない"), ("ぬ", "た（完了）"),
        ("き", "た（過去）"), ("む", "だろう／しよう"),
        ("あり", "ある"), ("をり", "いる"), ("おはす", "いらっしゃる"),
        ("見る", "見る"), ("言ふ", "言う"), ("思ふ", "思う"),
        ("人", "人"), ("山", "山"), ("花", "花"), ("月", "月")
    ]

    static func convert(_ source: String) -> String {
        guard !source.isEmpty else { return source }
        let sorted = phrases.sorted { $0.0.count > $1.0.count }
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

    static func convertToAncient(_ source: String) -> String {
        guard !source.isEmpty else { return source }
        let mappings = phrases.sorted { $0.1.count > $1.1.count }
        var result = ""
        var index = source.startIndex
        while index < source.endIndex {
            if let match = mappings.first(where: { source[index...].hasPrefix($0.1) }) {
                result += match.0
                index = source.index(index, offsetBy: match.1.count)
            } else {
                result.append(source[index])
                index = source.index(after: index)
            }
        }
        return result
    }

    static func segments(_ source: String) -> [ConversionSegment] {
        guard !source.isEmpty else { return [] }
        let sorted = phrases.sorted { $0.0.count > $1.0.count }
        var result: [ConversionSegment] = []
        var index = source.startIndex
        var segmentID = 0

        while index < source.endIndex {
            if let match = sorted.first(where: { source[index...].hasPrefix($0.0) }) {
                result.append(ConversionSegment(id: segmentID, ancient: match.0, modern: match.1))
                index = source.index(index, offsetBy: match.0.count)
            } else {
                let character = String(source[index])
                result.append(ConversionSegment(id: segmentID, ancient: character, modern: character))
                index = source.index(after: index)
            }
            segmentID += 1
        }
        return result
    }

    /// 履歴用の分割。複合表現「いとをかし」は、単語として「いと」「をかし」に分ける。
    static func historySegments(_ source: String) -> [ConversionSegment] {
        guard !source.isEmpty else { return [] }
        let sorted = phrases.filter { $0.0 != "いとをかし" }.sorted { $0.0.count > $1.0.count }
        var result: [ConversionSegment] = []
        var index = source.startIndex
        var segmentID = 0

        while index < source.endIndex {
            if let match = sorted.first(where: { source[index...].hasPrefix($0.0) }) {
                result.append(ConversionSegment(id: segmentID, ancient: match.0, modern: match.1))
                index = source.index(index, offsetBy: match.0.count)
            } else {
                let character = String(source[index])
                result.append(ConversionSegment(id: segmentID, ancient: character, modern: character))
                index = source.index(after: index)
            }
            segmentID += 1
        }
        return result
    }

    static func candidates(for source: String) -> [ConversionCandidate] {
        guard !source.isEmpty else { return [] }
        let converted = convert(source)
        guard converted != source else { return [] }
        return [ConversionCandidate(label: "現代語", text: converted)]
    }
}
