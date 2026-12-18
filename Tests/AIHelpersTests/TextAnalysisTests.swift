import XCTest
@testable import AIHelpers

/// Deterministic text statistics, shared by the tokens and readability tools.
final class TextAnalysisTests: XCTestCase {
    // MARK: - Words

    func testCountWordsSplitsOnWhitespace() {
        XCTAssertEqual(TextAnalysis.countWords("The quick brown fox jumps over the lazy dog"), 9)
    }

    func testCountWordsKeepsPunctuationAttachedToWords() {
        // Words are split on whitespace, so punctuation stays attached.
        XCTAssertEqual(TextAnalysis.countWords("hello, world. hello, world."), 4)
    }

    func testCountWordsCollapsesMultipleSpaces() {
        XCTAssertEqual(TextAnalysis.countWords("  spaces   between   words  "), 3)
    }

    func testCountWordsTreatsNewlineAsSeparator() {
        XCTAssertEqual(TextAnalysis.countWords("one\ntwo\nthree"), 3)
    }

    func testCountWordsOnEmptyStringReturnsZero() {
        XCTAssertEqual(TextAnalysis.countWords(""), 0)
    }

    func testCountWordsOnWhitespaceOnlyStringReturnsZero() {
        XCTAssertEqual(TextAnalysis.countWords("   \n  "), 0)
    }

    // MARK: - Sentence units

    func testCountUnitsCountsEachTerminatedRun() {
        XCTAssertEqual(TextAnalysis.countUnits("Hello world. How are you? Today is fine."), 3)
    }

    func testCountUnitsIgnoresSeparatorsWithNoTextBetweenThem() {
        // A run of terminators with nothing between them is not a unit.
        XCTAssertEqual(TextAnalysis.countUnits("Hi... there. ok?"), 3)
    }

    func testCountUnitsDoesNotCountABareRunOfSeparators() {
        XCTAssertEqual(TextAnalysis.countUnits("!!!..."), 0)
    }

    func testCountUnitsTreatsCommaAndNewlineAsOrdinaryText() {
        // Commas and newlines are not sentence terminates, so the whole
        // message is a single unit terminated by the final period.
        XCTAssertEqual(TextAnalysis.countUnits("Dear json,\n\nSincerely,\n\nJohn."), 1)
    }

    func testCountUnitsOnEmptyStringReturnsZero() {
        XCTAssertEqual(TextAnalysis.countUnits(""), 0)
    }

    func testCountUnitsMatchesWordCountOnTextWithoutSentenceTerminators() {
        // No terminates at all: the string is a single unit.
        XCTAssertEqual(TextAnalysis.countUnits("One two three"), 1)
    }

    // MARK: - Paragraphs

    func testCountParagraphsSplitsOnBlankLine() {
        XCTAssertEqual(TextAnalysis.countParagraphs("First paragraph.\n\nSecond paragraph."), 2)
    }

    func testCountParagraphsCollapseMultipleBlankLines() {
        XCTAssertEqual(TextAnalysis.countParagraphs("unique\n\n\n\nbetween"), 2)
    }

    func testCountParagraphsIgnoresLeadingWhitespace() {
        XCTAssertEqual(TextAnalysis.countParagraphs("  \n  Hello there!"), 1)
    }

    func testCountParagraphsDoesNotCountTerminalBlankLines() {
        // No blank line between the two sentences: a single paragraph.
        XCTAssertEqual(TextAnalysis.countParagraphs("two lines\n\nsecond line"), 2)
    }

    func testCountParagraphsOnFirstLineOnly() {
        XCTAssertEqual(TextAnalysis.countParagraphs("  Hello\nWorld. \n"), 1)
    }

    func testCountParagraphsOnEmptyStringReturnsZero() {
        XCTAssertEqual(TextAnalysis.countParagraphs(""), 0)
    }

    // MARK: - Syllables
    //
    // The estimator approximates syllables as vowel groups: each maximal run of
    // vowels (a, e, i, o, u, y) counts as one.

    func testCountSyllablesCountsEachVowelGroup() {
        // "cat" - 1, "dog" - 1, "street" - 1 ("ee" is one group)
        XCTAssertEqual(TextAnalysis.countSyllables("cat dog street"), 3)
    }

    func testCountSyllablesCountsSeparateAdjacentVowels() {
        // "bay" - 1 (adjacent o, y count as one group), "shoe" - 1 (o, e adjacent)
        XCTAssertEqual(TextAnalysis.countSyllables("bay shoe"), 2)
    }

    func testCountSyllablesSplitsOnConsonants() {
        // "banana" - a, a, a each separated by 'n' -> 3 groups
        XCTAssertEqual(TextAnalysis.countSyllables("banana"), 3)
    }

    func testCountSyllablesWithTrailingSilentE() {
        // "stone" - o and e each form their own group -> 2
        XCTAssertEqual(TextAnalysis.countSyllables("stone"), 2)
    }

    func testCountSyllablesInPhrase() {
        // "come" - o, e -> 2; "more" - o, e -> 2
        XCTAssertEqual(TextAnalysis.countSyllables("come more"), 4)
    }

    func testCountSyllablesOnEmptyStringReturnsZero() {
        XCTAssertEqual(TextAnalysis.countSyllables(""), 0)
    }

    func testCountSyllablesWithSingleLetterWord() {
        // A lone "a" is one vowel group
        XCTAssertEqual(TextAnalysis.countSyllables("a a a"), 3)
    }

    // MARK: - Reading time

    func testReadingTimeForEmptyText() {
        XCTAssertEqual(TextAnalysis.readingTime(wordCount: 0), "0 min")
    }

    func testReadingTimeForShortText() {
        // 9 words at 200 WPM: under a minute, so seconds.
        XCTAssertEqual(TextAnalysis.readingTime(wordCount: 9), "3 sec")
    }

    func testReadingTimeForOneMinute() {
        // 200 words at 200 WPM: exactly one minute.
        XCTAssertEqual(TextAnalysis.readingTime(wordCount: 200), "1 min")
    }

    func testReadingTimeForMultipleMinutes() {
        // 1200 words: 1200 / 200 = 6 minutes
        XCTAssertEqual(TextAnalysis.readingTime(wordCount: 1200), "6 min")
    }

    func testReadingTimeForExactHour() {
        // 12000 words: 12000 / 200 = 60 minutes = 1 hour
        XCTAssertEqual(TextAnalysis.readingTime(wordCount: 12000), "1 hr")
    }

    func testReadingTimeForHoursAndMinutes() {
        // 15000 words: 75 minutes = 1 hr 15 min
        XCTAssertEqual(TextAnalysis.readingTime(wordCount: 15000), "1 hr 15 min")
    }

    func testReadingTimeRoundsSecondsUp() {
        // 199 words: 199 / 200 = 0.995 min -> 60 seconds
        XCTAssertEqual(TextAnalysis.readingTime(wordCount: 199), "60 sec")
    }

    // MARK: - Language detection

    func testDetectLanguageReturnsEnglishForPangram() {
        XCTAssertEqual(TextAnalysis.detectLanguage("The quick brown fox jumps over the lazy dog"), "en")
    }

    func testDetectLanguageReturnsFrench() {
        XCTAssertEqual(TextAnalysis.detectLanguage("Bonjour le monde, comment allez-vous?"), "fr")
    }

    func testDetectLanguageReturnsGerman() {
        XCTAssertEqual(TextAnalysis.detectLanguage("Guten Tag, wie geht es Ihnen?"), "de")
    }

    func testDetectLanguageOnEmptyTextReturnsUndetermined() {
        // NLLanguageRecognizer cannot identify a language for an empty string.
        XCTAssertEqual(TextAnalysis.detectLanguage(""), "und")
    }

    // MARK: - Word frequencies

    func testWordFrequenciesCountsEachDistinctWord() {
        let counts = TextAnalysis.wordFrequencies("one two three two one one")
        XCTAssertEqual(counts["one"], 3)
        XCTAssertEqual(counts["two"], 2)
        XCTAssertEqual(counts["three"], 1)
        XCTAssertEqual(counts.count, 3)
    }

    func testWordFrequenciesLowercasesAndStripsPunctuation() {
        // "Hello," and "hello" land in the same bucket.
        let counts = TextAnalysis.wordFrequencies("Hello, world. hello, world.")
        XCTAssertEqual(counts["hello"], 2)
        XCTAssertEqual(counts["world"], 2)
    }

    func testWordFrequenciesOnEmptyStringReturnsEmptyDictionary() {
        XCTAssertTrue(TextAnalysis.wordFrequencies("").isEmpty)
    }

    func testWordFrequenciesRankedOrdersByCountDescending() {
        let ranked = TextAnalysis.wordFrequenciesRanked("apple apple banana")
        XCTAssertEqual(ranked.map(\.word), ["apple", "banana"])
        XCTAssertEqual(ranked.map(\.count), [2, 1])
    }

    func testWordFrequenciesRankedBreaksTiesAlphabetically() {
        // All counts are 1, so the alphabetical tiebreak decides the order.
        let ranked = TextAnalysis.wordFrequenciesRanked("b a c")
        XCTAssertEqual(ranked.map(\.word), ["a", "b", "c"])
    }

    // MARK: - N-grams

    func testNgramsCountsDistinctSequencesOfGivenLength() {
        let counts = TextAnalysis.ngrams("the quick brown fox jumps over the lazy dog", n: 2)
        XCTAssertEqual(counts["the quick"], 1)
        XCTAssertEqual(counts["quick brown"], 1)
        XCTAssertEqual(counts["the lazy"], 1)
        XCTAssertEqual(counts.count, 8)
    }

    func testNgramsRepeatedSequenceIsCountedOncePerOccurrence() {
        let counts = TextAnalysis.ngrams("ha ha ha", n: 2)
        XCTAssertEqual(counts["ha ha"], 2)
        XCTAssertEqual(counts.count, 1)
    }

    func testNgramsOnSingleWordTextHasNoRepeatedBigrams() {
        XCTAssertTrue(TextAnalysis.ngrams("hello", n: 2).isEmpty)
    }

    func testNgramsWithNOneReturnsSingleWordCounts() {
        let counts = TextAnalysis.ngrams("a b a", n: 1)
        XCTAssertEqual(counts["a"], 2)
        XCTAssertEqual(counts["b"], 1)
    }

    func testNgramsOnEmptyStringReturnsEmptyDictionary() {
        XCTAssertTrue(TextAnalysis.ngrams("", n: 2).isEmpty)
    }
}
