import Foundation
import VocabmaxxingCore

/// Runs searches away from the main thread, one at a time, so typing never waits.
final class Finder {
    private let queue = DispatchQueue(label: "search", qos: .userInitiated)
    private lazy var search = WordSearch() // only touched on the queue, like the hints
    private lazy var hints = Bundle.main.url(forResource: "EverydayWords", withExtension: "csv")
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) }.map(WordSearch.hints) ?? [:]
    private var topics: [Topic] = []
    private var latest = 0
    /// False until the words were read once, which takes about a second.
    private(set) var isReady = false

    func read(_ topics: [Topic]) {
        guard topics != self.topics || !isReady else { return }
        self.topics = topics
        queue.async { [weak self] in
            guard let self else { return }
            self.search.load(topics, hints: self.hints)
            DispatchQueue.main.async { self.isReady = true }
        }
    }

    /// Answers on the main thread. A newer question replaces an older one that is still waiting.
    func find(_ question: String, done: @escaping ([WordSearch.Match]) -> Void) {
        latest += 1
        let number = latest
        queue.async { [weak self] in
            guard let self, DispatchQueue.main.sync(execute: { number == self.latest }) else { return }
            let found = self.search.find(question)
            DispatchQueue.main.async { if number == self.latest { done(found) } }
        }
    }
}
