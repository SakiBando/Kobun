import UIKit

private struct KeyboardHistoryItem: Codable {
    let id: UUID
    let ancient: String
    let modern: String
    let usedAt: Date
    var count: Int

    init(id: UUID, ancient: String, modern: String, usedAt: Date, count: Int) {
        self.id = id
        self.ancient = ancient
        self.modern = modern
        self.usedAt = usedAt
        self.count = count
    }

    private enum CodingKeys: String, CodingKey { case id, ancient, modern, usedAt, count }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        ancient = try container.decode(String.self, forKey: .ancient)
        modern = try container.decode(String.self, forKey: .modern)
        usedAt = try container.decode(Date.self, forKey: .usedAt)
        count = try container.decodeIfPresent(Int.self, forKey: .count) ?? 1
    }
}

private final class FlickKeyButton: UIButton {
    struct Characters {
        let center: String
        let left: String
        let up: String
        let right: String
        let down: String
    }

    var characters: Characters?
    var onInput: ((String) -> Void)?
    private var touchStart = CGPoint.zero

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStart = touches.first?.location(in: self) ?? .zero
        isHighlighted = true
        super.touchesBegan(touches, with: event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer {
            isHighlighted = false
            super.touchesEnded(touches, with: event)
        }
        guard let characters, let point = touches.first?.location(in: self) else { return }

        let horizontal = point.x - touchStart.x
        let vertical = point.y - touchStart.y
        let threshold: CGFloat = 18
        let value: String

        if abs(horizontal) < threshold, abs(vertical) < threshold {
            value = characters.center
        } else if abs(horizontal) > abs(vertical) {
            value = horizontal < 0 ? characters.left : characters.right
        } else {
            value = vertical < 0 ? characters.up : characters.down
        }
        onInput?(value)
    }
}

final class KeyboardViewController: UIInputViewController {
    private let appGroupID = "group.app.Bando.saki.Kobun"
    private var composing = ""
    private var kanaKanjiCandidates: [String] = []
    private var candidateTask: Task<Void, Never>?
    /// 入力のたびに増える世代番号。古い推論結果を候補欄へ反映しないために使う。
    private var candidateGeneration = 0
    /// AzooKey・辞書・Zenzaiモデルはキーボード表示時には初期化せず、最初の候補生成時に生成する。
    private lazy var kanaKanjiProvider = KanaKanjiCandidateProvider()
    private var hasCreatedKanaKanjiProvider = false
    private let keyboardStack = UIStackView()
    private let candidateStack = UIStackView()
    private var keyboardHeightConstraint: NSLayoutConstraint!

    override func viewDidLoad() {
        super.viewDidLoad()
        configureKeyboard()
        buildCandidateBar()
        buildKanaRows()
        refreshCandidates()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // キーボード切り替え・非表示時は推論待ちのタスクを破棄する。
        cancelCandidateTask()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let screenHeight = view.window?.windowScene?.screen.bounds.height ?? view.bounds.height
        let targetHeight: CGFloat = screenHeight <= 667 ? 270 : 300
        if keyboardHeightConstraint.constant != targetHeight {
            keyboardHeightConstraint.constant = targetHeight
        }
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        cancelCandidateTask()
        kanaKanjiCandidates = []
    }

    private func configureKeyboard() {
        view.backgroundColor = .systemGray5

        // ホームボタン付きの小型iPhoneは、候補欄と4段を収める高さを少し低くする。
        keyboardHeightConstraint = view.heightAnchor.constraint(equalToConstant: 300)
        keyboardHeightConstraint.isActive = true

        keyboardStack.axis = .vertical
        // 余った高さをボタンへ配分せず、行間に逃がす。
        keyboardStack.distribution = .equalSpacing
        keyboardStack.spacing = 5
        keyboardStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardStack)

        NSLayoutConstraint.activate([
            keyboardStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 5),
            keyboardStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -5),
            keyboardStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 5),
            keyboardStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -5)
        ])
    }

    private func buildCandidateBar() {
        let container = UIView()
        container.backgroundColor = .secondarySystemBackground
        container.heightAnchor.constraint(equalToConstant: 42).isActive = true

        candidateStack.axis = .horizontal
        candidateStack.distribution = .fillEqually
        candidateStack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(candidateStack)

        NSLayoutConstraint.activate([
            candidateStack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            candidateStack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            candidateStack.topAnchor.constraint(equalTo: container.topAnchor),
            candidateStack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        keyboardStack.addArrangedSubview(container)
    }

    private func buildKanaRows() {
        addRow([
            makeFunctionKey("☆123", action: #selector(nextKeyboardPressed)),
            makeFlickKey(.init(center: "あ", left: "い", up: "う", right: "え", down: "お")),
            makeFlickKey(.init(center: "か", left: "き", up: "く", right: "け", down: "こ")),
            makeFlickKey(.init(center: "さ", left: "し", up: "す", right: "せ", down: "そ")),
            makeFunctionKey("⌫", action: #selector(deletePressed))
        ])

        addRow([
            makeFunctionKey("ABC", action: #selector(nextKeyboardPressed)),
            makeFlickKey(.init(center: "た", left: "ち", up: "つ", right: "て", down: "と")),
            makeFlickKey(.init(center: "な", left: "に", up: "ぬ", right: "ね", down: "の")),
            makeFlickKey(.init(center: "は", left: "ひ", up: "ふ", right: "へ", down: "ほ")),
            makeFunctionKey("空白", action: #selector(spacePressed))
        ])

        addRow([
            makeFunctionKey("あいう", action: nil),
            makeFlickKey(.init(center: "ま", left: "み", up: "む", right: "め", down: "も")),
            makeFlickKey(.init(center: "や", left: "（", up: "ゆ", right: "）", down: "よ")),
            makeFlickKey(.init(center: "ら", left: "り", up: "る", right: "れ", down: "ろ")),
            makeFunctionKey("確定", action: #selector(confirmPressed))
        ])

        addRow([
            makeFunctionKey("🌐", action: #selector(nextKeyboardPressed)),
            makeFunctionKey("小゛゜", action: #selector(modifierPressed)),
            makeFlickKey(.init(center: "わ", left: "を", up: "ん", right: "ー", down: "〜")),
            makeFlickKey(.init(center: "、", left: "。", up: "？", right: "！", down: "…")),
            makeFunctionKey("改行", action: #selector(returnPressed), isReturnKey: true)
        ])
    }

    private func addRow(_ buttons: [UIButton]) {
        let row = UIStackView(arrangedSubviews: buttons)
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 6
        row.heightAnchor.constraint(equalToConstant: 48).isActive = true
        keyboardStack.addArrangedSubview(row)
    }

    private func makeFlickKey(_ characters: FlickKeyButton.Characters) -> UIButton {
        let button = FlickKeyButton(type: .system)
        button.characters = characters
        button.onInput = { [weak self] character in
            self?.append(character)
        }
        styleKey(button, title: characters.center, backgroundColor: .systemBackground)
        button.accessibilityHint = "左・上・右・下へフリックして入力"
        return button
    }

    private func makeFunctionKey(_ title: String, action: Selector?, isReturnKey: Bool = false) -> UIButton {
        let button = UIButton(type: .system)
        styleKey(button, title: title, backgroundColor: isReturnKey ? .systemBlue : .systemGray3)
        button.setTitleColor(isReturnKey ? .white : .label, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: title.count > 2 ? 13 : 17, weight: .medium)
        if title == "⌫" {
            button.setTitle(nil, for: .normal)
            button.setImage(UIImage(systemName: "delete.left"), for: .normal)
        } else if title == "🌐" {
            button.setTitle(nil, for: .normal)
            button.setImage(UIImage(systemName: "globe"), for: .normal)
        }
        if let action {
            button.addTarget(self, action: action, for: .touchUpInside)
        } else {
            button.isEnabled = false
            button.alpha = 1
        }
        return button
    }

    private func styleKey(_ button: UIButton, title: String, backgroundColor: UIColor) {
        button.setTitle(title, for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 20, weight: .regular)
        button.backgroundColor = backgroundColor
        button.layer.cornerRadius = 5
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.22
        button.layer.shadowOffset = CGSize(width: 0, height: 1)
        button.layer.shadowRadius = 0
    }

    private func append(_ character: String) {
        composing += character
        textDocumentProxy.insertText(character)
        scheduleKanaKanjiCandidates()
        refreshCandidates()
    }

    private func refreshCandidates() {
        candidateStack.arrangedSubviews.forEach { item in
            candidateStack.removeArrangedSubview(item)
            item.removeFromSuperview()
        }

        guard !composing.isEmpty else {
            for _ in 0..<3 { candidateStack.addArrangedSubview(makeCandidateButton("", value: nil)) }
            return
        }

        let converted = ConversionEngine.candidates(for: composing).map(\.text)
        var seen = Set(converted)
        seen.insert(composing)
        let standardCandidates = kanaKanjiCandidates.filter { seen.insert($0).inserted }

        // 独自の古文⇔現代文変換を先頭に固定し、末尾には未変換の入力を残す。
        var displayed = converted
        displayed.append(contentsOf: standardCandidates.prefix(max(0, 2 - displayed.count)))
        displayed = Array(displayed.prefix(2))

        var values = displayed.map { ($0, Optional($0)) }
        values.append((composing, Optional(composing)))
        while values.count < 3 { values.append(("", nil)) }

        for (index, value) in values.prefix(3).enumerated() {
            let button = makeCandidateButton(value.0, value: value.1)
            if index > 0 {
                let separator = UIView()
                separator.backgroundColor = .separator
                separator.translatesAutoresizingMaskIntoConstraints = false
                button.addSubview(separator)
                NSLayoutConstraint.activate([
                    separator.leadingAnchor.constraint(equalTo: button.leadingAnchor),
                    separator.topAnchor.constraint(equalTo: button.topAnchor, constant: 8),
                    separator.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: -8),
                    separator.widthAnchor.constraint(equalToConstant: 1 / traitCollection.displayScale)
                ])
            }
            candidateStack.addArrangedSubview(button)
        }
    }

    private func scheduleKanaKanjiCandidates() {
        cancelCandidateTask()
        let source = composing
        // 前の入力に対するAzooKey候補は捨て、古文⇔現代文候補だけを即座に表示しておく。
        kanaKanjiCandidates = []

        guard !source.isEmpty else { return }

        let generation = candidateGeneration
        candidateTask = Task { [weak self] in
            // 120msのデバウンス。連続入力中は推論を開始しない。
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled, let self else { return }

            let provider = self.provider()
            let candidates = await provider.candidates(for: source)
            // 推論中に次の入力・確定があった場合は結果を捨てる。
            guard !Task.isCancelled,
                  self.candidateGeneration == generation,
                  self.composing == source else { return }

            self.kanaKanjiCandidates = candidates
            self.refreshCandidates()
        }
    }

    private func provider() -> KanaKanjiCandidateProvider {
        hasCreatedKanaKanjiProvider = true
        return kanaKanjiProvider
    }

    private func cancelCandidateTask() {
        candidateTask?.cancel()
        candidateTask = nil
        candidateGeneration &+= 1
    }

    private func stopKanaKanjiComposition() {
        // 一度も候補生成していなければプロバイダーを作らない。
        guard hasCreatedKanaKanjiProvider else { return }
        let provider = kanaKanjiProvider
        Task { await provider.stopComposition() }
    }

    private func makeCandidateButton(_ title: String, value: String?) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16)
        button.titleLabel?.lineBreakMode = .byTruncatingTail
        button.accessibilityValue = value
        button.addTarget(self, action: #selector(candidatePressed(_:)), for: .touchUpInside)
        button.isEnabled = value != nil
        return button
    }

    @objc private func candidatePressed(_ sender: UIButton) {
        guard let value = sender.accessibilityValue else { return }
        replaceComposingText(with: value)
    }

    @objc private func deletePressed() {
        if composing.isEmpty {
            textDocumentProxy.deleteBackward()
        } else {
            textDocumentProxy.deleteBackward()
            composing.removeLast()
            scheduleKanaKanjiCandidates()
            refreshCandidates()
        }
    }

    @objc private func modifierPressed() {
        guard let last = composing.last, let replacement = modifiedCharacter(for: last) else { return }
        textDocumentProxy.deleteBackward()
        textDocumentProxy.insertText(String(replacement))
        composing.removeLast()
        composing.append(replacement)
        scheduleKanaKanjiCandidates()
        refreshCandidates()
    }

    private func modifiedCharacter(for character: Character) -> Character? {
        let replacements: [Character: Character] = [
            "つ":"っ", "や":"ゃ", "ゆ":"ゅ", "よ":"ょ", "わ":"ゎ",
            "あ":"ぁ", "い":"ぃ", "う":"ぅ", "え":"ぇ", "お":"ぉ",
            "か":"が", "き":"ぎ", "く":"ぐ", "け":"げ", "こ":"ご",
            "さ":"ざ", "し":"じ", "す":"ず", "せ":"ぜ", "そ":"ぞ",
            "た":"だ", "ち":"ぢ", "て":"で", "と":"ど",
            "は":"ば", "ひ":"び", "ふ":"ぶ", "へ":"べ", "ほ":"ぼ",
            "ば":"ぱ", "び":"ぴ", "ぶ":"ぷ", "べ":"ぺ", "ぼ":"ぽ",
            "っ":"つ", "ゃ":"や", "ゅ":"ゆ", "ょ":"よ", "ゎ":"わ",
            "ぁ":"あ", "ぃ":"い", "ぅ":"う", "ぇ":"え", "ぉ":"お",
            "が":"か", "ぎ":"き", "ぐ":"く", "げ":"け", "ご":"こ",
            "ざ":"さ", "じ":"し", "ず":"す", "ぜ":"せ", "ぞ":"そ",
            "だ":"た", "ぢ":"ち", "で":"て", "ど":"と",
            "ぱ":"は", "ぴ":"ひ", "ぷ":"ふ", "ぺ":"へ", "ぽ":"ほ"
        ]
        return replacements[character]
    }

    @objc private func confirmPressed() {
        finishComposing()
    }

    @objc private func spacePressed() {
        finishComposing()
        textDocumentProxy.insertText("　")
    }

    @objc private func returnPressed() {
        finishComposing()
        textDocumentProxy.insertText("\n")
    }

    @objc private func nextKeyboardPressed() {
        finishComposing()
        advanceToNextInputMode()
    }

    private func finishComposing() {
        cancelCandidateTask()
        guard !composing.isEmpty else { return }
        composing = ""
        kanaKanjiCandidates = []
        refreshCandidates()
        stopKanaKanjiComposition()
    }

    private func replaceComposingText(with value: String) {
        let source = composing
        let isModernCandidate = value != source && ConversionEngine.candidates(for: source).contains(where: { $0.text == value })
        if isModernCandidate {
            let sharedDefaults = UserDefaults(suiteName: appGroupID)
            sharedDefaults?.set(source, forKey: "lastClassicalCandidate")
            sharedDefaults?.synchronize()
            recordHistory(ancient: source, modern: value)
        }
        cancelCandidateTask()
        if value != composing {
            for _ in composing {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(value)
        }
        composing = ""
        kanaKanjiCandidates = []
        refreshCandidates()
        stopKanaKanjiComposition()
    }

    private func recordHistory(ancient: String, modern: String) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else { return }
        let decoder = JSONDecoder()
        let encoder = JSONEncoder()
        var history = (try? decoder.decode([KeyboardHistoryItem].self, from: defaults.data(forKey: "kobunHistory") ?? Data())) ?? []
        let segments = ConversionEngine.historySegments(ancient).filter { segment in
            segment.ancient.rangeOfCharacter(from: .letters) != nil
        }
        for segment in segments {
            if let index = history.firstIndex(where: { $0.ancient == segment.ancient && $0.modern == segment.modern }) {
                history[index].count += 1
                history[index] = KeyboardHistoryItem(
                    id: history[index].id,
                    ancient: history[index].ancient,
                    modern: history[index].modern,
                    usedAt: .now,
                    count: history[index].count
                )
            } else {
                history.append(KeyboardHistoryItem(id: UUID(), ancient: segment.ancient, modern: segment.modern, usedAt: .now, count: 1))
            }
        }
        history = Array(history.suffix(500))
        if let data = try? encoder.encode(history) {
            defaults.set(data, forKey: "kobunHistory")
        }
    }
}

