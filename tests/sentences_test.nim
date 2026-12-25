import ../src/types

proc check(raw: string, expected: openArray[string]) =
  let got = splitSentences(raw)
  let want = @expected
  doAssert got == want, "input: " & raw & "\ngot:  " & $got & "\nwant: " & $want

check("これは文です。これは二つ目です！本当？",
      ["これは文です。", "これは二つ目です！", "本当？"])
check("第一句。第二句！第三句？", ["第一句。", "第二句！", "第三句？"])
check("你好．世界！", ["你好．", "世界！"])
check("Hello world. How are you? Fine!", ["Hello world.", "How are you?", "Fine!"])
check("Stop!123 items? Yes!", ["Stop!", "123 items?", "Yes!"])
check("你好。123。", ["你好。", "123。"])
check("Привет. Как дела? Хорошо!", ["Привет.", "Как дела?", "Хорошо!"])
check("и т.д. Он ушёл.", ["и т.д.", "Он ушёл."])
check("안녕하세요. 반갑습니다!", ["안녕하세요.", "반갑습니다!"])
check("안녕하세요\n세계입니다.", ["안녕하세요 세계입니다."])
check("¿Hola! ¿Cómo estás?", ["¿Hola!", "¿Cómo estás?"])

check("He said, \"Stop!\" Then he left.",
      ["He said, \"Stop!\"", "Then he left."])
check("「本当ですか。」次へ。", ["「本当ですか。」", "次へ。"])
check("(Really?) Yes.", ["(Really?)", "Yes."])
check("Really?! Yes... No.", ["Really?!", "Yes...", "No."])
check("Wait… What happened?!", ["Wait…", "What happened?!"])
check("One; two. Three!", ["One; two.", "Three!"])

check("Dr. Smith earned a Ph.D. in the U.S. Army. Then he left.",
      ["Dr. Smith earned a Ph.D. in the U.S. Army.", "Then he left."])
check("He came 1st. Then he left.", ["He came 1st.", "Then he left."])
check("Bring pens, books, etc., and paper.",
      ["Bring pens, books, etc., and paper."])
check("Pi is 3.14. Version 1.3.0 is out.",
      ["Pi is 3.14.", "Version 1.3.0 is out."])
check("円周率は３．１４です。次。", ["円周率は３．１４です。", "次。"])
check("Visit https://example.com/docs. Then read.",
      ["Visit https://example.com/docs.", "Then read."])
check("Visit https://EXAMPLE.COM/docs. Then read.",
      ["Visit https://EXAMPLE.COM/docs.", "Then read."])
check("Stop!Go home.", ["Stop!", "Go home."])
check("そう…わかりました。", ["そう…わかりました。"])

check("مرحبا؟ كيف حالك؟", ["مرحبا؟", "كيف حالك؟"])
check("یہ جملہ ہے۔ اگلا جملہ ہے۔", ["یہ جملہ ہے۔", "اگلا جملہ ہے۔"])
check("नमस्ते। आप कैसे हैं?", ["नमस्ते।", "आप कैसे हैं?"])
check("Բարև։ Ինչպե՞ս ես։", ["Բարև։", "Ինչպե՞ս ես։"])
check("ተማሪ ነኝ። እንደምን አለህ።", ["ተማሪ ነኝ።", "እንደምን አለህ።"])
check("မင်္ဂလာပါ။ နေကောင်းလား။", ["မင်္ဂလာပါ။", "နေကောင်းလား။"])
check("សួស្តី។ អ្នកសុខសប្បាយទេ?", ["សួស្តី។", "អ្នកសុខសប្បាយទេ?"])
check("བཀྲ་ཤིས་བདེ་ལེགས། བདེ་མོ།", ["བཀྲ་ཤིས་བདེ་ལེགས།", "བདེ་མོ།"])
check("ආයුබෝවන්෴ කොහොමද?", ["ආයුබෝවන්෴", "කොහොමද?"])
check("ᐊᐃ᙮ ᐃᓄᖕᓇᖅᑐᖓ᙮", ["ᐊᐃ᙮", "ᐃᓄᖕᓇᖅᑐᖓ᙮"])

check("Hello\nworld. Next one.",
      ["Hello world.", "Next one."])
check("これは\n文です。次。", ["これは文です。", "次。"])
check("First paragraph\nstays together\n\nSecond paragraph.",
      ["First paragraph stays together", "Second paragraph."])
check("First paragraph\n　\nSecond paragraph.",
      ["First paragraph", "Second paragraph."])
check("   \n\n  ", [])
check("", [])

doAssert splitJapaneseSentences("一つ。二つ。") == @["一つ。", "二つ。"]
doAssert documentFromText("Hello. World.", "test.txt", parse = true).lines ==
  @["Hello.", "World."]
