# apple-intelligence-helpers

A suite of Unix-friendly CLI tools that leverage on-device Apple Intelligence.
No API keys, no network calls — everything runs locally on Apple Silicon.

## Requirements

- macOS 15+ (Sequoia) with Apple Silicon
- Swift 6.1+
- For generative tools: macOS 26+ (Tahoe) with Apple Intelligence enabled in System Settings

## Tools

### NaturalLanguage-based — works on macOS 15+

These use Apple's NaturalLanguage framework directly. Fast, no model loading.

| Tool | What it does |
|------|-------------|
| `sentiment` | Sentiment analysis (-1.0 to +1.0) |
| `entities` | Named entity extraction (people, places, orgs) |
| `langid` | Language identification |
| `similar` | Cosine similarity between two texts |
| `tokens` | Word, character, sentence, and paragraph counts |
| `readability` | Flesch–Kincaid grade level and reading time |
| `words` | Show the most frequent words in a text |
| `diff` | Compare two texts and show the differences |
| `ngrams` | Count repeated word sequences in a text |
| `grammar-check` | Flag common mechanical issues in a text |
| `transliterate` | Convert text between writing systems |

### FoundationModels-based — requires macOS 26+

These use Apple's on-device foundation model for generative AI. They compile on
macOS 15 but will print a clear error if you run them before upgrading.

| Tool | What it does |
|------|-------------|
| `summarize` | Summarize text in different styles |
| `tagit` | Generate tags/keywords for text |
| `rewrite` | Rewrite text in a different tone |
| `proofread` | Grammar and style correction |
| `extract` | Pull structured data from unstructured text |
| `classify` | Score text against a fixed set of labels |
| `translate` | Translate text to a target language |
| `qa` | Answer questions about the text |
| `simplify` | Simplify text to plain language |
| `title` | Generate titles for text |
| `outline` | Generate an outline of the text |
| `action-items` | Pull action items and commitments from text |
| `expand` | Expand notes or bullets into fuller prose |

## Build

```bash
swift build -c release
```

Binaries land in `.build/release/`. Copy them to your PATH:

```bash
cp .build/release/{sentiment,entities,langid,similar,tokens,readability,words,diff,ngrams,grammar-check,transliterate,summarize,tagit,rewrite,proofread,extract,classify,translate,qa,simplify,title,outline,action-items,expand} /usr/local/bin/
```

## Testing

The tools share a small `AIHelpers` library — input handling, text analysis,
formatting, and JSON output — so the behavior is defined in one place. That
library is covered by a unit test suite, which also pins the uniform error
contract (the `Error: …` message and exit code `64`) every tool follows.

```bash
swift test
```

## Usage

Every tool reads from a file argument or stdin, and supports `--json` for structured output.

### sentiment

```bash
echo "I love this product, it's amazing!" | sentiment
# 😊 positive (+0.80)

echo "The service was terrible." | sentiment --per-sentence --json
```

### entities

```bash
echo "Tim Cook announced new products at Apple Park in Cupertino." | entities
# person:
#   - Tim Cook
# place:
#   - Apple Park
#   - Cupertino
# organization:
#   - Apple

cat article.txt | entities --type person --json
```

### langid

```bash
echo "Bonjour le monde" | langid
# French (fr)

echo "Hola mundo" | langid --top-k 3 --json
```

### similar

```bash
similar doc_a.txt doc_b.txt
# [████████████████░░░░] 82.3% similar

similar doc_a.txt doc_b.txt --json
```

### tokens

```bash
echo "The quick brown fox jumps over the lazy dog." | tokens
# words:        9
# characters:   45
# sentences:    2
# paragraphs:   1
# language:     en
# reading time: 3 sec

cat article.txt | tokens --json
```

### readability

```bash
echo "The quick brown fox jumps over the lazy dog." | readability
# grade level:     0.6
# sentences:       2
# words:           9
# syllables:       11
# avg words/sentence: 4.5
# avg syllables/word: 1.22
# language:        en
# reading time:    3 sec

cat article.txt | readability --json
```

### summarize

```bash
cat long_article.txt | summarize
cat long_article.txt | summarize --sentences 5 --style detailed
cat long_article.txt | summarize --style bullets --json
```

### tagit

```bash
cat blog_post.txt | tagit
cat blog_post.txt | tagit --max 5 --style hashtags
cat blog_post.txt | tagit --style keywords --json
```

### rewrite

```bash
echo "hey can u fix the bug asap thx" | rewrite --tone professional
# Could you please address the bug at your earliest convenience? Thank you.

cat draft.txt | rewrite --tone concise
cat draft.txt | rewrite --tone academic --json
```

### proofread

```bash
cat essay.txt | proofread
cat essay.txt | proofread --suggestions
cat essay.txt | proofread | diff essay.txt -
```

### extract

```bash
echo "Lunch at Café Roma, Jan 5 2025, total $42.50" | \
  extract --schema '{"vendor":"string","date":"string","amount":"string"}'
# {
#   "amount": "$42.50",
#   "date": "Jan 5 2025",
#   "vendor": "Café Roma"
# }
```

### classify

```bash
echo "The app keeps crashing on launch" | classify --labels 'bug,question,feature'
# ████░░░░░░░░░░░░░░░░  bug  73.2%

echo "How do I reset my password?" | classify --labels 'bug,question,feature' --top 2
```

### translate

```bash
echo "The quick brown fox jumps over the lazy dog." | translate --to es
# El rápido marrón zorro salta sobre el perezoso perro.

cat article.txt | translate --to fr --json
```

### qa

```bash
echo "The quick brown fox jumps over the lazy dog." | qa --question "What animal is mentioned?"
# Fox

cat article.txt | qa --question "What is the main topic?" --json
```

### simplify

```bash
echo "The quick brown fox jumps over the lazy dog." | simplify
# A fast brown fox leaps over a lazy dog.

cat article.txt | simplify --level 5 --json
```

### title

```bash
echo "The quick brown fox jumps over the lazy dog." | title
# The Quick Brown Fox
# Jumps Over the Lazy Dog

cat article.txt | title --count 5 --json
```

### outline

```bash
echo "The quick brown fox jumps over the lazy dog." | outline
# **Outline**
#
# I. **Main Sentence**
#    - The quick brown fox jumps over the lazy dog.

cat article.txt | outline --json
```

### action-items

```bash
echo "Sarah will demo the API on Friday, and Mike owes me the config files." | action-items
# - Demo the API on Friday (owner: Sarah)
# - Send the config files to Sarah (owner: Mike)

cat notes.txt | action-items --json
```

### expand

```bash
echo "draft sections: intro, methods, results, discussion" | expand --target 300
# Expanded prose draft

echo "draft sections: intro, methods, results, discussion" | expand --target 300 --json
```

### words

```bash
echo "the quick brown fox" | words --top 2
# fox  1
# quick  1
```

Building a frequency table of every distinct word in the input, counting them, and printing the most common ones.

### diff

```bash
echo "the quick brown fox" > a.txt
echo "the quick brown dog" > b.txt
diff a.txt b.txt
# the quick brown [-fox-] {+dog+}
# 1 change: 1 deletion, 1 insertion.

diff a.txt b.txt --json
```

### ngrams

```bash
echo "the quick brown fox jumps over the lazy dog" | ngrams --top 3
# brown fox  1
# fox jumps  1
# jumps over  1

echo "ha ha ha" | ngrams --n 2 --json
# {"distinct": 1, "n": 2, "top": [{"word": "ha ha", "count": 2}]}

ngrams article.txt
```

### grammar-check

```bash
echo "the the cat and the dog" | grammar-check
# repeated-word  'the' is repeated

echo "There is a big big problem" | grammar-check --json
# {"issues": [{"kind": "repeated-word", "detail": "'big' is repeated"}]}
```

### transliterate

```bash
echo "Привет мир" | transliterate --transform cyrillic-latin
# Privet mir

echo "café" | transliterate --transform latin-ascii
# cafe

transliterate notes.txt --transform greek-latin --json
```

## Composing tools

All tools are designed to play nicely together and with standard Unix tools:

```bash
# Summarize, then generate tags for the summary
cat article.txt | summarize | tagit

# Find the language, then summarize
cat mystery.txt | langid && cat mystery.txt | summarize

# Extract data from all receipts in a folder
for f in receipts/*.txt; do
  echo "=== $f ==="
  extract --schema '{"vendor":"string","date":"string","total":"string"}' "$f"
done

# Find near-duplicate files
for a in docs/*.txt; do
  for b in docs/*.txt; do
    [ "$a" \< "$b" ] && similar "$a" "$b"
  done
done
```

## Real-world examples

**Process a folder of articles** — summarize each one, then generate keywords for indexing:

```bash
for f in articles/*.md; do
  echo "=== $f ==="
  cat "$f" | summarize --style bullets
  cat "$f" | tagit --style keywords
done
```

**Triage customer feedback** — see the overall tone, then pull out what people are talking about:

```bash
cat feedback.txt | sentiment
cat feedback.txt | entities --json | head -40
```

**Work with multilingual content** — translate a foreign-language article, then summarize it in English:

```bash
cat article_de.txt | translate --to en | summarize
```

**Check your writing** — make sure a draft is accessible to a general audience:

```bash
cat draft.md | readability
cat draft.md | simplify --level 5
```

## Pipelines

The tools compose with each other and with standard Unix tools.

**Compare a draft to the original, then count what changed** — the diff is the
source of truth, and the n-grams show which phrases moved most:

```bash
diff original.txt draft.txt | head -20
cat original.txt draft.txt | ngrams --top 5
```

**Catch typos before committing** — flag the mechanical issues, fix, then
re-check:

```bash
git diff --name-only | xargs grammar-check
# or only the files you touched in the last commit
git diff --name-only HEAD~1 | xargs grammar-check
```

**Strip accents for a filename-friendly slug**, then check the result:

```bash
cat notes.txt | transliterate --transform latin-ascii | words --top 3
```

**Three stages: detect the language, translate, then summarize** — one file in,
an English summary out:

```bash
langid article_de.txt | head -1
cat article_de.txt | translate --to en | summarize --style bullets
```

**Sort a list of receipts by amount** — extract, then let `sort` do the work:

```bash
for f in receipts/*.txt; do
  extract --schema '{"vendor":"string","total":"number","date":"string"}' "$f"
done | jq -s 'sort_by(.total) | reverse'
```

## License

MIT
