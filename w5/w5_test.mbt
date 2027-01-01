// ===== wuxing/w5 —— 守恒罐（黑盒）=====
// 被测性质表述为守恒律，逐条钉（契约验证律 7）；单一定律有盲区处立
// 互补负控（验证律 8）：
//   L1 归一守恒——四族相位标恒落五相位；非相位标恒 None（永不报错）
//   L2 文法守恒——刻度 / 分隔 / 内容切分
//   L3 继承守恒——显式标切换、无标块承前、卷首无相
//   L4 封卷门守恒——四条件齐备 ⇔ 合格；缺任一 ⇒ 不合格（负控逐条）
//   L5 全性守恒——解析恒全：小字母表穷举 0..3 长串零 abort
//   L6 已知误标面钉——字母族行首撞英文句（A-2 候裁，钉现状使风险显形）
// 黑盒件引用本包型一律 @w5. 限定（[0025]）。

///|
fn mark_phase(block : String) -> @w5.Phase? {
  match @w5.parse_mark(block) {
    Some(mark) => mark.phase
    None => None
  }
}

///|
test "L1 归一守恒：四族相位标恒落五相位（最长匹配 + 大小写不敏感 + 长双读）" {
  let cases : Array[(String, @w5.Phase)] = [
    ("生 本卷目标", @w5.Sheng),
    ("长@1 铺层定稿", @w5.Zhang),
    ("化@2 二轮", @w5.Hua),
    ("收 受理", @w5.Shou),
    ("藏 w5:1", @w5.Cang),
    ("1 相位=纯文本前缀", @w5.Sheng),
    ("2 里程碑", @w5.Zhang),
    ("3 评审", @w5.Hua),
    ("4 决断", @w5.Shou),
    ("5 归档", @w5.Cang),
    ("P@1 别名", @w5.Sheng),
    ("M@2 里程碑", @w5.Zhang),
    ("R@1 评审", @w5.Hua),
    ("H: 受理", @w5.Shou),
    ("A: w5:1", @w5.Cang),
    ("sheng 全拼", @w5.Sheng),
    ("ZHANG@3 大小写不敏感", @w5.Zhang),
    ("Chang 长双读兼容", @w5.Zhang),
    ("hua: 全拼先于单字母", @w5.Hua),
    ("HUA：全角冒号", @w5.Hua),
    ("Shou 不收", @w5.Shou),
    ("cang 归档", @w5.Cang),
  ]
  for entry in cases {
    let (block, expected) = entry
    assert_eq(mark_phase(block), Some(expected))
  }
}

///|
test "L1 归一守恒：非相位标恒 None（演进键——未知前缀永不报错）" {
  let cases = [
    "", "生长化收藏", "hua", "生", "1. 有序列表", "6 越界数字", "x hua 非行首",
    "h@ 无数字刻度", "@1 无相位标", " 行首空白", "sheng, 分隔守卫",
    "hua,分隔守卫", "pmrha 连写", "A second pass", "h 受理", "P 别名空白",
  ]
  for block in cases {
    assert_true(@w5.parse_mark(block) is None)
  }
}

///|
test "L2 文法守恒：刻度 / 分隔 / 内容切分" {
  let m1 = @w5.parse_mark("长@1 铺层定稿").unwrap()
  assert_eq(m1.phase, Some(@w5.Zhang))
  assert_eq(m1.tick, Some(1))
  assert_eq(m1.content, "铺层定稿")
  assert_true(m1.explicit)
  assert_eq(m1.verdict, None)
  let m2 = @w5.parse_mark("化@2：评审意见").unwrap()
  assert_eq(m2.tick, Some(2))
  assert_eq(m2.content, "评审意见")
  // w5:2：单字母族空白分隔剥夺——多空白折叠断言改冒号形载体
  let m3 = @w5.parse_mark("H:   受理  ").unwrap()
  assert_eq(m3.phase, Some(@w5.Shou))
  assert_eq(m3.tick, None)
  assert_eq(m3.content, "受理")
  assert_eq(m3.verdict, Some(@w5.Accept))
  let m4 = @w5.parse_mark("收 不收——另起一卷").unwrap()
  assert_eq(m4.verdict, Some(@w5.Abandon))
  let m5 = @w5.parse_mark("收 待议").unwrap()
  assert_eq(m5.verdict, Some(@w5.Unknown))
  let m6 = @w5.parse_mark("长 里程碑").unwrap()
  assert_eq(m6.tick, None)
}

///|
test "L3 继承守恒：显式标切换，无标块承前，卷首无相" {
  let blocks = [
    "生 目标", "无标细节", "长@1 铺层", "无标续", "藏 钉",
  ]
  let marks = @w5.scan(blocks)
  assert_eq(marks.map(fn(mark) { mark.phase }), [
    Some(@w5.Sheng),
    Some(@w5.Sheng),
    Some(@w5.Zhang),
    Some(@w5.Zhang),
    Some(@w5.Cang),
  ])
  assert_eq(marks.map(fn(mark) { mark.explicit }), [
    true, false, true, false, true,
  ])
  let lead = @w5.scan(["前言无相", "生 起"])
  assert_eq(lead.map(fn(mark) { mark.phase }), [None, Some(@w5.Sheng)])
}

///|
test "L4 封卷门守恒：四条件齐备 ⇔ 合格" {
  let good = [
    "生 本卷目标", "长@1 铺层", "R@1 评审", "化@2 二轮", "收 受理",
    "藏 w5:1 · doc:d1",
  ]
  let report = @w5.check(good)
  assert_true(report.is_sealed)
  assert_eq(report.violations, [])
  assert_eq(report.cang_blocks, 1)
  assert_eq(report.volumes, 1)
  assert_true(report.qualified())
}

///|
test "L4 封卷门守恒：缺任一条件 ⇒ 不合格（负控逐条）" {
  // ① 缺藏：未封（零违例但不合格）
  let no_seal = @w5.check(["生 x", "收 受理"])
  assert_false(no_seal.is_sealed)
  assert_eq(no_seal.violations, [])
  assert_false(no_seal.qualified())
  // ② 收块不在藏前
  let no_shou = @w5.check(["生 x", "长 y", "藏 钉"])
  assert_eq(no_shou.violations, [@w5.SealWithoutShou(at=2)])
  assert_false(no_shou.qualified())
  // ③ 恒序有逆（化→长）
  let backward = @w5.check(["生 x", "化 y", "长 z", "收 受理", "藏 钉"])
  assert_eq(backward.violations, [
    @w5.Backward(at=2, from=@w5.Hua, to=@w5.Zhang),
  ])
  // ④ 藏后追加非藏块
  let after = @w5.check(["生 x", "收 受理", "藏 钉", "长 追记"])
  assert_eq(after.violations, [@w5.AfterSeal(at=3, phase=@w5.Zhang)])
  assert_false(after.qualified())
  // ⑤ 收块判词越出二值
  let unknown = @w5.check(["生 x", "收 待议", "藏 钉"])
  assert_eq(unknown.violations, [@w5.VerdictUnknown(at=1)])
  assert_false(unknown.qualified())
}

///|
test "L4 封卷门守恒：藏后续藏 + 收弃回生（续卷 v2）+ 旧卷归藏缺位" {
  let appended = @w5.check(["生 x", "收 受理", "藏 钉", "藏@2 勘误"])
  assert_eq(appended.violations, [])
  assert_eq(appended.cang_blocks, 2)
  assert_true(appended.qualified())
  let reborn = @w5.check([
    "生 v1", "化@1 评", "收 不收", "藏 v1 钉", "生 v2", "化@1 评", "收 受理",
    "藏 v2 钉",
  ])
  assert_eq(reborn.violations, [])
  assert_eq(reborn.volumes, 2)
  assert_eq(reborn.cang_blocks, 2)
  assert_true(reborn.qualified())
  // 旧卷归藏缺位：收弃后直接回生 = 收→生逆行显形
  let no_pin = @w5.check(["生 v1", "收 不收", "生 v2"])
  assert_eq(no_pin.violations, [@w5.Backward(at=2, from=@w5.Shou, to=@w5.Sheng)])
  assert_false(no_pin.qualified())
}

///|
test "L5 全性守恒：解析恒全——小字母表穷举 0..3 长串零 abort" {
  let alphabet = ["生", "a", "h", "@", "1", " ", ":", ".", "长"]
  let base = alphabet.length()
  let total = [0]
  for width in 0..<=3 {
    let mut count = 1
    for _i in 0..<width {
      count = count * base
    }
    for n in 0..<count {
      let parts : Array[String] = []
      let mut rest = n
      for _i in 0..<width {
        parts.push(alphabet[rest % base])
        rest = rest / base
      }
      let text = parts.join("")
      let mark = @w5.parse_mark(text)
      assert_true(
        match mark {
          Some(parsed) => parsed.phase is Some(_)
          None => true
        },
      )
      total[0] = total[0] + 1
    }
  }
  assert_eq(total[0], 1 + 9 + 81 + 729)
}

///|
test "L6 翻案（A-2 转正 w5:2）：单字母族空白分隔剥夺" {
  // w5:1 旧律：行首「A 」读作藏相位标——英文句「A second pass」被标为藏
  // （候裁期钉现状使风险显形）。w5:2 收紧（2027-01-01 用户令「继续役」
  // 实施）：单字母族（P/M/R/H/A）空白分隔剥夺，须 @刻度 或冒号。
  assert_eq(mark_phase("A second pass"), None)
  assert_eq(mark_phase("h 受理"), None)
  // 冒号 / @ 形照常认标；全拼 / CJK / 数字不受累
  assert_eq(mark_phase("A: w5:1"), Some(@w5.Cang))
  assert_eq(mark_phase("a:w5:1 小写半角"), Some(@w5.Cang))
  assert_eq(mark_phase("H：受理 全角"), Some(@w5.Shou))
  assert_eq(mark_phase("P@1 别名"), Some(@w5.Sheng))
  assert_eq(mark_phase("sheng 全拼不受累"), Some(@w5.Sheng))
  assert_eq(mark_phase("1 数字族不受累"), Some(@w5.Sheng))
  assert_eq(mark_phase("生 CJK 不受累"), Some(@w5.Sheng))
}
