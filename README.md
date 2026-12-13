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

## Build

```bash
swift build -c release
```

Binaries land in `.build/release/`. Copy them to your PATH:

```bash
cp .build/release/{sentiment,entities,langid,similar,summarize,tagit,rewrite,proofread,extract,classify} /usr/local/bin/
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

## License

MIT
