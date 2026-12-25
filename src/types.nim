import std/[tables, strutils, json]
from std/unicode import Rune, runes, `$`, `==`, isAlpha, isUpper, isWhiteSpace

type
  Annotation* = object
    translation*: string
    vocabulary*: string
    grammar*: string

  Document* = object
    sourcePath*: string
    lines*: seq[string]
    cursor*: int
    cache*: Table[string, Annotation]

  Overlay* = object
    visible*: bool
    loading*: bool
    title*: string
    body*: Annotation
    scroll*: int
    loadingText*: string

  AppState* = object
    doc*: Document
    overlay*: Overlay
    statusMsg*: string

const
  SentenceTerminators* = [
    Rune(0x0021), Rune(0x002E), Rune(0x003F),  # ! . ?
    Rune(0x037E), Rune(0x0589), Rune(0x05C3),  # Greek ;, Armenian ։, Hebrew ׃
    Rune(0x061F), Rune(0x06D4),                # Arabic ؟, ۔
    Rune(0x0701), Rune(0x0702),                # Syriac ܁, ܂
    Rune(0x0964), Rune(0x0965),                # Devanagari/Indic ।, ॥
    Rune(0x0DF4), Rune(0x0F0D), Rune(0x0F0E),  # Sinhala ෴, Tibetan །, ༎
    Rune(0x104B), Rune(0x1362), Rune(0x1368),  # Myanmar ။, Ethiopic ።, ፨
    Rune(0x166E), Rune(0x17D4), Rune(0x17D5),  # Canadian ᙮, Khmer ។, ៕
    Rune(0x1802), Rune(0x1803),                # Mongolian ᠂, ᠃
    Rune(0x2026), Rune(0x203C), Rune(0x203D),  # …, ‼, ‽
    Rune(0x2047), Rune(0x2048), Rune(0x2049),  # ⁇, ⁈, ⁉
    Rune(0x2E2E), Rune(0x3002),                # ⸮, 。
    Rune(0xFF01), Rune(0xFF0E), Rune(0xFF1F),  # ！, ．, ？
    Rune(0xFF61)                               # ｡
  ]

  SentenceClosers* = [
    Rune(0x0022), Rune(0x0027), Rune(0x0029), Rune(0x005D), Rune(0x007D),
    Rune(0x00BB), Rune(0x2019), Rune(0x201D), Rune(0x203A),
    Rune(0x3009), Rune(0x300B), Rune(0x300D), Rune(0x300F),
    Rune(0x3011), Rune(0x3015), Rune(0x3017), Rune(0x3019), Rune(0x301B),
    Rune(0xFF09), Rune(0xFF3D), Rune(0xFF5D)
  ]

  CommonAbbreviations = [
    "mr", "mrs", "ms", "dr", "prof", "sr", "jr", "st", "mt", "rev",
    "gen", "col", "gov", "sen", "rep", "capt", "lt", "sgt", "vs",
    "fig", "vol", "approx", "dept", "univ", "ph", "ph.d",
    "jan", "feb", "mar", "apr", "jun", "jul", "aug", "sep", "sept",
    "oct", "nov", "dec"
  ]

  DecimalDigitRanges = [
    (0x0030, 0x0039),  # ASCII
    (0x0660, 0x0669), (0x06F0, 0x06F9),  # Arabic-Indic, Extended Arabic-Indic
    (0x0966, 0x096F), (0x09E6, 0x09EF),  # Devanagari, Bengali
    (0x0A66, 0x0A6F), (0x0AE6, 0x0AEF),  # Gurmukhi, Gujarati
    (0x0B66, 0x0B6F), (0x0BE6, 0x0BEF),  # Oriya, Tamil
    (0x0C66, 0x0C6F), (0x0CE6, 0x0CEF),  # Telugu, Kannada
    (0x0D66, 0x0D6F), (0x0DE6, 0x0DEF),  # Malayalam, Sinhala
    (0x0E50, 0x0E59), (0x0ED0, 0x0ED9),  # Thai, Lao
    (0x0F20, 0x0F29), (0x1040, 0x1049),  # Tibetan, Myanmar
    (0x17E0, 0x17E9), (0x1810, 0x1819),  # Khmer, Mongolian
    (0x1B50, 0x1B59), (0xFF10, 0xFF19)   # Balinese, Fullwidth
  ]

proc isSentenceTerminator*(r: Rune): bool =
  r in SentenceTerminators

proc isSentenceCloser(r: Rune): bool =
  r in SentenceClosers

proc isAsciiLetter(r: Rune): bool =
  let cp = ord(r)
  (cp >= ord('A') and cp <= ord('Z')) or (cp >= ord('a') and cp <= ord('z'))

proc isAsciiDigit(r: Rune): bool =
  let cp = ord(r)
  cp >= ord('0') and cp <= ord('9')

proc isDecimalDigit(r: Rune): bool =
  let cp = ord(r)
  for rng in DecimalDigitRanges:
    if cp >= rng[0] and cp <= rng[1]:
      return true

proc isWhitespaceRune(r: Rune): bool =
  isWhiteSpace(r)

proc isNoSpaceScript(r: Rune): bool =
  ## Scripts that normally wrap without inserting a space. Other scripts,
  ## including Korean and space-delimited languages, get a space on hard wraps.
  let cp = ord(r)
  (cp >= 0x3040 and cp <= 0x30FF) or   # Hiragana + Katakana
  (cp >= 0x31F0 and cp <= 0x31FF) or   # Katakana extensions
  (cp >= 0x3400 and cp <= 0x4DBF) or   # CJK Extension A
  (cp >= 0x4E00 and cp <= 0x9FFF) or   # CJK Unified Ideographs
  (cp >= 0xF900 and cp <= 0xFAFF) or   # CJK Compatibility Ideographs
  (cp >= 0xFF65 and cp <= 0xFF9F) or   # Halfwidth Katakana
  (cp >= 0x20000 and cp <= 0x2FA1F)    # CJK extensions B-F

proc isPeriod(r: Rune): bool =
  r == Rune(0x002E) or r == Rune(0xFF0E)

proc tokenBefore(runes: seq[Rune], idx: int): string =
  var start = idx
  while start > 0:
    let r = runes[start - 1]
    if isAsciiLetter(r) or isAsciiDigit(r) or
       r == Rune('.') or r == Rune('\'') or r == Rune('-'):
      dec start
    else:
      break
  for i in start ..< idx:
    result.add($runes[i])

proc isDottedInitialism(token: string): bool =
  if '.' notin token: return false
  var letters = 0
  for part in token.split('.'):
    if part.len == 0:
      continue
    if part.len == 1 and
       ((part[0] >= 'A' and part[0] <= 'Z') or (part[0] >= 'a' and part[0] <= 'z')):
      inc letters
    else:
      return false
  letters >= 2

proc isAbbreviation(token: string): bool =
  if token.len == 0: return false
  let lower = token.toLowerAscii()
  if lower in CommonAbbreviations: return true
  if token.len == 1 and token[0] >= 'A' and token[0] <= 'Z': return true
  isDottedInitialism(lower)

proc canEndAt(runes: seq[Rune], idx: int): bool =
  if idx >= runes.len: return true
  let next = runes[idx]
  if isWhitespaceRune(next) or isNoSpaceScript(next): return true
  if isAlpha(next):
    return isUpper(next)
  if isDecimalDigit(next):
    return false
  next notin [
    Rune(0x002C), Rune(0x003B), Rune(0x003A),  # , ; :
    Rune(0xFF0C), Rune(0xFF1B), Rune(0xFF1A)   # ，；：
  ]

proc shouldSplitAfter(runes: seq[Rune], runStart, afterRun: int): bool =
  var periods = 0
  var hasEllipsis = false
  var hasStrongMark = false
  for i in runStart ..< afterRun:
    let r = runes[i]
    if isPeriod(r):
      inc periods
    elif r == Rune(0x2026):
      hasEllipsis = true
    else:
      hasStrongMark = true
  if hasStrongMark:
    return true

  if afterRun == runStart + 1 and runes[runStart] == Rune(0x2026):
    # A single ellipsis inside CJK text is usually a pause, not a boundary.
    return afterRun >= runes.len or isWhitespaceRune(runes[afterRun])

  if periods + (if hasEllipsis: 2 else: 0) >= 2:
    return canEndAt(runes, afterRun)

  if afterRun == runStart + 1 and isPeriod(runes[runStart]):
    # Keep decimals such as 3.14 and ３．１４ together.
    if runStart > 0 and runStart + 1 < runes.len and
       isDecimalDigit(runes[runStart - 1]) and isDecimalDigit(runes[runStart + 1]):
      return false
    if runes[runStart] == Rune(0xFF0E):
      return true
    # Latin abbreviations and initials only suppress an ASCII period.
    if runes[runStart] == Rune(0x002E):
      if isAbbreviation(tokenBefore(runes, runStart)):
        return false
      # A tight period in domains/paths/code is not a sentence boundary;
      # normal sentence periods are followed by whitespace or CJK text.
      if afterRun < runes.len and
         not isWhitespaceRune(runes[afterRun]) and
         not isNoSpaceScript(runes[afterRun]) and
         (isAlpha(runes[afterRun]) or isDecimalDigit(runes[afterRun])):
        return false

  canEndAt(runes, afterRun)

proc toRuneSeq(s: string): seq[Rune] =
  for r in s.runes:
    result.add(r)

proc trimWhitespace(runes: seq[Rune]): seq[Rune] =
  var first = 0
  var last = runes.len
  while first < last and isWhitespaceRune(runes[first]):
    inc first
  while last > first and isWhitespaceRune(runes[last - 1]):
    dec last
  if first < last:
    result = runes[first ..< last]

proc flushSentence(buf: var seq[Rune], sentences: var seq[string]) =
  let trimmed = trimWhitespace(buf)
  let s = $trimmed
  if s.len > 0:
    sentences.add(s)
  buf.setLen(0)

proc splitParagraph(text: seq[Rune], sentences: var seq[string]) =
  var buf = newSeq[Rune]()
  var i = 0
  while i < text.len:
    let r = text[i]
    if not isSentenceTerminator(r):
      buf.add(r)
      inc i
      continue

    let runStart = i
    var j = i
    while j < text.len and isSentenceTerminator(text[j]):
      buf.add(text[j])
      inc j

    while j < text.len and isSentenceCloser(text[j]):
      buf.add(text[j])
      inc j

    if shouldSplitAfter(text, runStart, j):
      flushSentence(buf, sentences)
    i = j

  flushSentence(buf, sentences)

proc splitSentences*(raw: string): seq[string] =
  ## Split a multilingual stream into sentences. Blank lines are paragraph
  ## boundaries; hard-wrapped lines are joined with a space, except for
  ## scripts such as CJK that do not use spaces between words. Sentence-final
  ## punctuation stays attached, including repeated marks and closing quotes.
  var paragraph = newSeq[Rune]()
  for line in raw.splitLines():
    let lineRunes = trimWhitespace(toRuneSeq(line))
    if lineRunes.len == 0:
      if paragraph.len > 0:
        splitParagraph(paragraph, result)
        paragraph.setLen(0)
      continue

    if paragraph.len > 0 and
       not isNoSpaceScript(paragraph[^1]) and not isNoSpaceScript(lineRunes[0]):
      paragraph.add(Rune(' '))
    for r in lineRunes:
      paragraph.add(r)

  if paragraph.len > 0:
    splitParagraph(paragraph, result)

proc splitJapaneseSentences*(raw: string): seq[string] =
  ## Backwards-compatible name; splitting is now multilingual.
  splitSentences(raw)

proc documentFromText*(raw: string, path: string, parse: bool): Document =
  ## Build a Document from in-memory text. `parse` selects multilingual sentence
  ## splitting (splitSentences) vs the default one-non-blank-line-per-entry.
  var lines: seq[string]
  if parse:
    lines = splitSentences(raw)
  else:
    for line in raw.splitLines():
      let s = $trimWhitespace(toRuneSeq(line))
      if s.len > 0:
        lines.add(s)
  Document(sourcePath: path, lines: lines, cursor: 0,
           cache: initTable[string, Annotation]())

proc loadDocument*(path: string): Document =
  documentFromText(readFile(path), path, parse = false)

proc loadDocumentParsed*(path: string): Document =
  documentFromText(readFile(path), path, parse = true)

proc moveCursor*(d: var Document, delta: int) =
  d.cursor = max(0, min(d.lines.len - 1, d.cursor + delta))

proc currentSentence*(d: Document): string =
  if d.lines.len == 0: return ""
  d.lines[d.cursor]

proc saveDocumentJson*(doc: Document, path: string) =
  var cacheObj = newJObject()
  for sentence, ann in doc.cache:
    cacheObj[sentence] = %* {
      "translation": ann.translation,
      "vocabulary": ann.vocabulary,
      "grammar": ann.grammar
    }
  let root = %* {
    "lines": doc.lines,
    "cache": cacheObj
  }
  writeFile(path, root.pretty() & "\n")

proc loadDocumentJson*(path: string): Document =
  let root =
    try: parseFile(path)
    except JsonParsingError as e:
      raise newException(IOError, "JSON 解析失败：" & e.msg)
    except CatchableError as e:
      raise newException(IOError, "读取失败：" & e.msg)
  if root.kind != JObject:
    raise newException(IOError, ".manabu 根节点必须是 JSON object")
  if not root.hasKey("lines") or root["lines"].kind != JArray:
    raise newException(IOError, ".manabu 缺少 lines 数组")
  var lines: seq[string]
  for item in root["lines"]:
    if item.kind != JString:
      raise newException(IOError, "lines 元素必须是字符串")
    lines.add(item.getStr())
  var cache = initTable[string, Annotation]()
  if root.hasKey("cache"):
    if root["cache"].kind != JObject:
      raise newException(IOError, "cache 必须是 JSON object")
    for sentence, node in root["cache"].pairs:
      if node.kind != JObject:
        raise newException(IOError, "cache 项必须是 object")
      cache[sentence] = Annotation(
        translation: if node.hasKey("translation"): node["translation"].getStr() else: "",
        vocabulary:  if node.hasKey("vocabulary"):  node["vocabulary"].getStr()  else: "",
        grammar:     if node.hasKey("grammar"):     node["grammar"].getStr()     else: ""
      )
  Document(sourcePath: path, lines: lines, cursor: 0, cache: cache)
