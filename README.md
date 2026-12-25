# manabu（学ぶ）

A terminal-based multilingual reading tool. Load a `.txt` or `.md` file, navigate sentence by sentence, and press **Enter** to get an instant analysis powered by the DeepSeek API. The input language is detected automatically; mixed-language input is supported.

- **【翻译】** Natural translation in your configured output language
- **【词汇】** Per-word breakdown with pronunciation where appropriate
- **【文法】** Key grammar points and sentence patterns

Analyses are cached in memory for the session and exported to `<file>.manabu` on exit.

## Install

```sh
brew tap Makuraryu/tap
brew install manabu
```

## Setup

Create `~/.config/manabu/config.toml`:

```toml
api_key = "sk-your-deepseek-key"
# model   = "deepseek-chat"   # optional override
# base_url = "https://api.deepseek.com"
# output_language = "English" # optional; defaults to "中文"
# max_tokens = 8192           # optional, output budget per sentence
# reasoning_effort = "none"    # optional; "" to omit, or "low"/"high" for thinking models
```

Get a key at <https://platform.deepseek.com>.

`output_language` accepts a language name such as `"中文"`, `"English"`, or
`"Français"` and controls translations, vocabulary meanings, and grammar
explanations. It defaults to `"中文"`; an empty value also falls back to the
default. After changing it, restart manabu and press `r` to regenerate an
existing cached analysis. The TUI labels and messages remain Chinese.

## Usage

```sh
manabu your-text.txt
manabu --parse your-text.txt   # split into multilingual sentences
manabu                         # no file: type text in $EDITOR
```

Running `manabu` with no file opens your `$EDITOR` (`$VISUAL`/`$EDITOR`, falling
back to `vi`). Type or paste text, then save and quit: the text is split into
multilingual sentences, enters the normal flow, and is saved to a timestamped
`./<timestamp>.manabu` in the current directory.

By default each non-empty line is one navigable entry. With `--parse`, manabu
reads the whole file as one stream, rejoins hard-wrapped lines (with a space for
space-delimited languages and without one for CJK), treats blank lines as
paragraph boundaries, and splits on Unicode sentence punctuation. Standard
sentence marks (`.`, `!`, `?`), CJK punctuation (`。`, `！`, `？`, `．`), and
language-specific marks from Arabic, Indic, Armenian, Ethiopic,
Myanmar, Khmer, Tibetan, Sinhala, and other scripts are supported. Repeated
marks (`?!`, `...`, `…`) and trailing quotes/brackets stay with the sentence.
Common Latin abbreviations (`Dr.`, `Ph.D.`, `U.S.`) and decimals/URLs are kept
together.

| Key | Action |
|-----|--------|
| `↑` / `↓` / `j` / `k` | Move between sentences |
| Two-finger scroll | Move between sentences / scroll analysis |
| `Enter` | Analyse selected sentence |
| `a` | Analyse all sentences (shows progress overlay) |
| `↑` / `↓` (in analysis) | Scroll long analysis |
| `Esc` / `Enter` / any key | Close analysis |
| `r` | Re-run analysis for current sentence |
| `c` | Copy current sentence to clipboard |
| `q` | Quit (saves `.manabu` export) |

## Build from source

```sh
brew install nim
git clone https://github.com/Makuraryu/manabu
cd manabu
nimble build -d:release
```

## License

MIT
