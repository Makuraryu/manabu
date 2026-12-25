import std/[os, strutils, httpclient, json]
import parsetoml
import types

const systemPromptTemplate = """你是多语言学习助手。用户的每条消息可以是任何自然语言（包括混合语言）的句子或片段；自动识别源语言，不得默认输入是日语或任何特定语言。你必须严格按下面三段格式输出，每段以分隔符行开头，分隔符行单独占一行；不得有任何额外文字、Markdown、引号或对格式本身的说明。除原文、读音及必要的语言学术语外，所有翻译、释义和说明都必须使用{OUTPUT_LANGUAGE}。

###TRANSLATION###
（在此写出整句或片段的自然{OUTPUT_LANGUAGE}翻译，简洁，一行；如果原文已经是{OUTPUT_LANGUAGE}，则忠实保留原意并给出自然表达）
###VOCABULARY###
（按原文顺序逐词或按最小语义单位列出；每行格式："原文词形（读音/发音）— 词性·{OUTPUT_LANGUAGE}释义"。保留原文文字；读音系统须适合源语言，例如日语汉字用假名、中文汉字用拼音，其他语言可使用IPA或通用罗马化；没有合适的读音标注时省略括号，不得编造。虚词、助词、副词、连词等按其对理解原文的作用列出；混合语言按各词所属语言分别处理）
###GRAMMAR###
（列出原文的关键语法点与句型；每行格式："句型/词缀 — 用法说明"；只列与原文直接相关者，3-6 条为宜，所有用法说明使用{OUTPUT_LANGUAGE}）"""

proc buildSystemPrompt*(outputLanguage: string): string =
  systemPromptTemplate.replace("{OUTPUT_LANGUAGE}", outputLanguage)

type
  Config* = object
    apiKey*: string
    model*: string
    baseUrl*: string
    outputLanguage*: string
    maxTokens*: int
    reasoningEffort*: string   ## "" = don't send the field

proc loadConfig*(): Config =
  let cfgPath = getHomeDir() / ".config" / "manabu" / "config.toml"
  if not fileExists(cfgPath):
    stderr.writeLine("错误：找不到配置文件 " & cfgPath)
    stderr.writeLine("请创建该文件并填入 api_key = \"sk-...\"")
    quit(1)
  let t = parsetoml.parseFile(cfgPath)
  if not t.hasKey("api_key"):
    stderr.writeLine("错误：config.toml 中缺少 api_key 字段")
    quit(1)
  let apiKey = t["api_key"].getStr()
  if apiKey.strip() == "":
    stderr.writeLine("错误：api_key 不能为空")
    quit(1)
  let outputLanguage =
    if t.hasKey("output_language") and t["output_language"].getStr().strip() != "":
      t["output_language"].getStr().strip()
    else:
      "中文"
  Config(
    apiKey: apiKey,
    model: if t.hasKey("model"): t["model"].getStr() else: "deepseek-chat",
    baseUrl: if t.hasKey("base_url"): t["base_url"].getStr() else: "https://api.deepseek.com",
    outputLanguage: outputLanguage,
    maxTokens: if t.hasKey("max_tokens"): t["max_tokens"].getInt() else: 8192,
    # Thinking only burns output budget and latency for this task; off by default.
    reasoningEffort: if t.hasKey("reasoning_effort"): t["reasoning_effort"].getStr().strip() else: "none"
  )

proc parseResponse*(raw: string): Annotation =
  let tMarker = "###TRANSLATION###"
  let vMarker = "###VOCABULARY###"
  let gMarker = "###GRAMMAR###"

  let ti = raw.find(tMarker)
  let vi = raw.find(vMarker)
  let gi = raw.find(gMarker)

  if ti < 0 or vi < 0 or gi < 0:
    return Annotation(
      translation: raw.strip(),
      vocabulary: "(模型未返回词汇段)",
      grammar: "(模型未返回文法段)"
    )

  let translation = raw[ti + tMarker.len ..< vi].strip()
  let vocabulary  = raw[vi + vMarker.len ..< gi].strip()
  let grammar     = raw[gi + gMarker.len ..< raw.len].strip()
  Annotation(translation: translation, vocabulary: vocabulary, grammar: grammar)

proc requestAnnotation*(cfg: Config, sentence: string): Annotation =
  let messages = %* [
    {"role": "system", "content": buildSystemPrompt(cfg.outputLanguage)},
    {"role": "user",   "content": sentence}
  ]
  var body = %* {
    "model": cfg.model,
    "messages": messages,
    "temperature": 0.3,
    "max_tokens": cfg.maxTokens
  }
  if cfg.reasoningEffort != "":
    body["reasoning_effort"] = %(cfg.reasoningEffort)

  var client = newHttpClient(timeout = 180_000)  # slow models (e.g. via a proxy, non-streaming) can take >30s
  client.headers = newHttpHeaders({
    "Content-Type": "application/json",
    "Authorization": "Bearer " & cfg.apiKey
  })
  try:
    var resp = client.post(cfg.baseUrl & "/chat/completions", body = $body)
    # Some backends reject reasoning_effort; retry once without it.
    if resp.code == Http400 and body.hasKey("reasoning_effort"):
      body.delete("reasoning_effort")
      resp = client.post(cfg.baseUrl & "/chat/completions", body = $body)
    if resp.code != Http200:
      return Annotation(
        translation: "API 错误：" & resp.status,
        vocabulary: resp.body[0 .. min(200, resp.body.len-1)],
        grammar: ""
      )
    let j = parseJson(resp.body)
    let content = j["choices"][0]["message"]["content"].getStr()
    result = parseResponse(content)
  except CatchableError as e:
    result = Annotation(
      translation: "请求失败：" & e.msg,
      vocabulary: "",
      grammar: ""
    )
  finally:
    client.close()
