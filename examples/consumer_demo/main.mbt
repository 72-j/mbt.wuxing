// consumer_demo 主件:宿主把文档切成块（约定：块 = 非空行），喂给 @w5.check。
// 输入约定在宿主侧——核只见 Array[String]，零 IO、零依赖。

///|
fn show_report(title : String, blocks : Array[String]) -> Unit {
  let r = @w5.check(blocks)
  println("== \{title} ==")
  println(
    "块数=\{r.marks.length()} 卷代=\{r.volumes} 已封=\{r.is_sealed} 违例=\{r.violations.length()} 合格=\{r.qualified()}",
  )
  for m in r.marks {
    let ph = match m.phase {
      Some(p) => p.cjk()
      None => "·"
    }
    let tk = match m.tick {
      Some(n) => "@\{n}"
      None => "—"
    }
    println("  [\{ph}] explicit=\{m.explicit} tick=\{tk} 「\{m.content}」")
  }
  for v in r.violations {
    match v {
      @w5.Violation::Backward(at~, from~, to~) =>
        println(
          "  违例 Backward：第\{at + 1}块 \{from.cjk()}→\{to.cjk()}（恒序不可逆）",
        )
      @w5.Violation::SealWithoutShou(at~) =>
        println(
          "  违例 SealWithoutShou：第\{at + 1}块 直接入藏、藏前无收",
        )
      @w5.Violation::AfterSeal(at~, phase~) =>
        println(
          "  违例 AfterSeal：第\{at + 1}块 藏后出\{phase.cjk()}（藏后卷封）",
        )
      @w5.Violation::VerdictUnknown(at~) =>
        println(
          "  违例 VerdictUnknown：第\{at + 1}块 收判词非「受理/不收」",
        )
    }
  }
  println("")
}

///|
fn main {
  // 例A 完整封卷：生 → 长 → 化@1 → 收(受理) → 藏。判读：已封 ∧ 零违例 ⇒ 合格。
  show_report("例A 完整封卷", [
    "生 本卷目标：钉 w5 首版词面", "长 铺三面：正门 / 别名表 / 封卷门",
    "化@1 评审：契约对照二十一条", "收 受理 2026-12-27", "藏 w5:1 · doc:d1",
  ])

  // 例B 逆序违例：化之后退回长——恒序不可逆（已封但违例 ⇒ 不合格）。
  show_report("例B 逆序违例", [
    "生 目标", "化@1 评审", "长 补铺层", "收 受理", "藏 w5:1",
  ])

  // 例C 判词不明 + 未封：收块首词不是「受理/不收」。
  show_report("例C 判词不明", ["生 目标", "长 铺", "收 待定再说"])

  // 例D 收弃回生：收(不收) → 藏 → 生——旧卷归档、新卷代开卷；末卷未封。
  show_report("例D 收弃回生·两卷代", [
    "生 目标A", "长 铺A", "收 不收 弃", "藏 w5:1", "生 目标B", "长 铺B",
  ])
}
