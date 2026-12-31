import Foundation
import VocabmaxxingCore

/// Runs searches away from the main thread, one at a time, so typing never waits.
final class Finder {
    private let queue = DispatchQueue(label: "search", qos: .userInitiated)
    private var search: WordSearch? // only touched on the queue
    private var topics: [Topic] = []
    private var hidden: Set<String> = []
    private var latest = 0
    private var rest: Timer?
    /// False until the words were read once, which takes a moment.
    private(set) var isReady = false

    func read(_ topics: [Topic], extras: Extras, hidden: Set<String>) {
        rest?.invalidate()
        guard topics != self.topics || hidden != self.hidden || !isReady else { return }
        self.topics = topics
        self.hidden = hidden
        queue.async { [weak self] in
            guard let self else { return }
            let search = self.search ?? WordSearch()
            search.load(topics, extras: extras) { !hidden.contains($0) }
            self.search = search
            DispatchQueue.main.async { self.isReady = true }
        }
    }

    /// Answers on the main thread. A newer question replaces an older one that is still waiting.
    func find(_ question: String, done: @escaping (WordSearch.Found) -> Void) {
        latest += 1
        let number = latest
        queue.async { [weak self] in
            guard let self, DispatchQueue.main.sync(execute: { number == self.latest }) else { return }
            let found = self.search?.find(question) ?? WordSearch.Found()
            DispatchQueue.main.async { if number == self.latest { done(found) } }
        }
    }

    /// Gives the memory back when the search was not used for a while.
    func restLater() {
        rest?.invalidate()
        let next = Timer.scheduledTimer(withTimeInterval: 120, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.isReady = false
            self.topics = []
            self.queue.async { self.search = nil }
        }
        next.tolerance = 30
        rest = next
    }
}
