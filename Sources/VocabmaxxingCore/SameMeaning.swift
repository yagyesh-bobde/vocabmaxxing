/// Everyday words next to the words experts use. Apple's language data misses many of these, for example "popup".
/// One group per line. It is about language, not about the words that come with the app, so it helps with your own words too.
enum SameMeaning {
    private static let groups = """
        halfway midway middle
        popup modal dialog sheet overlay
        stop cancel interrupt halt quit
        buzz vibrate vibration haptic
        tap press click touch
        phone device mobile
        picture photo image
        fast quick speed rapid
        slow lag delay latency
        stutter jank choppy laggy freeze
        big large huge
        small tiny little
        broken break fail crash wrong
        bug error problem mistake
        fix repair solve
        undo revert reverse rollback
        old stale outdated
        old retro vintage classic
        look style aesthetic
        cartoon toon
        light lighting lit
        colour color
        new fresh latest
        login signin password authentication
        allowed permission access authorization
        lie false fake invent
        money cash
        cost price expensive
        pay charge purchase buy
        customer user people person
        remember memory recall
        test check verify
        delete remove erase
        show display appear visible
        hide hidden invisible
        letter text font
        above top over
        below bottom under
        same identical equal
        again repeat twice retry
        start begin open launch
        end finish done complete
        all everything entire whole
        nothing empty none blank
        join combine merge group
        split separate divide
        limit max most
        scroll swipe drag
        move motion animation animate
        bounce bouncy spring
        ask request call
        save store keep
        safe secure protect
        guess assume assumption
        many lots multiple
        maths math
        easy simple basic
        part piece component
        link url
        page screen
        dark dim
        camera notch
        grow bigger increase
        shrink smaller decrease
        copy duplicate
        explain describe
        fight argue argument
        lucky luck chance
        """.split(separator: "\n").map { WordSearch.words(in: String($0)).map(WordSearch.stem) }

    private static let numbers: [String: Set<Int>] = {
        var numbers: [String: Set<Int>] = [:]
        for (number, group) in groups.enumerated() {
            for stem in group { numbers[stem, default: []].insert(number) }
        }
        return numbers
    }()

    /// Every stem that means the same as this one. Takes and gives words that went through `WordSearch.stem`.
    static func stems(like stem: String) -> Set<String> {
        (numbers[stem] ?? []).reduce(into: []) { $0.formUnion(groups[$1]) }
    }
}
