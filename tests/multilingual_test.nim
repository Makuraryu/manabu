import std/[os, strutils, tempfiles]
import ../src/api

block:
  let prompt = buildSystemPrompt("English")
  doAssert "任何自然语言（包括混合语言）" in prompt
  doAssert "不得默认输入是日语" in prompt
  doAssert "所有翻译、释义和说明都必须使用English" in prompt
  doAssert "自然English翻译" in prompt
  doAssert "English释义" in prompt
  doAssert "用法说明使用English" in prompt
  doAssert "{OUTPUT_LANGUAGE}" notin prompt
  doAssert "###TRANSLATION###" in prompt
  doAssert "###VOCABULARY###" in prompt
  doAssert "###GRAMMAR###" in prompt

block:
  let previousHome = getEnv("HOME")
  let testHome = createTempDir("manabu_", "_config_test")
  defer:
    putEnv("HOME", previousHome)
    removeDir(testHome)

  let configDir = testHome / ".config" / "manabu"
  createDir(configDir)
  let configPath = configDir / "config.toml"
  putEnv("HOME", testHome)

  writeFile(configPath, "api_key = \"test-key\"\n")
  doAssert loadConfig().outputLanguage == "中文"

  writeFile(configPath, "api_key = \"test-key\"\noutput_language = \"  English  \"\n")
  doAssert loadConfig().outputLanguage == "English"

  writeFile(configPath, "api_key = \"test-key\"\noutput_language = \"   \"\n")
  doAssert loadConfig().outputLanguage == "中文"
