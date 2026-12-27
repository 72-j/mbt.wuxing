// ===== wuxing/w5 —— 封卷门（机验：卷封合格否）=====
// 判据（spec §三 相位契约，逐块单遍）：
//   ① 藏块在场——末卷代须有藏块（is_sealed）
//   ② 收块在藏前——藏块前本卷代须有收块（SealWithoutShou）
//   ③ 恒序无逆——相位序号不回退（Backward）
//   ④ 藏后卷封——藏后只许追加藏块；生 = 新卷代起（收弃回生：续卷
//      v2），其余相位违例（AfterSeal）
// 收弃回生 = 「收(不收) → 藏 → 生」：旧卷归藏后新卷代起；缺藏直接回生
// 显形为 Backward（收→生逆行）。收块判词越出二值显形（VerdictUnknown）。
// 无相块（卷首无标）不判。门只报违例不拦写——宿主决定处置。

///|
/// 封卷门违例（逐块显形；at = 块下标）
#derive(Eq, Debug)
pub(all) enum Violation {
  Backward(at~ : Int32, from~ : Phase, to~ : Phase) // 恒序无逆破：相位逆行
  SealWithoutShou(at~ : Int32) // 藏块前无收块
  AfterSeal(at~ : Int32, phase~ : Phase) // 藏后追加非藏块（卷封破）
  VerdictUnknown(at~ : Int32) // 收块判词越出二值
}

///|
/// 封卷门报告（外包只读视图）：is_sealed = 末卷代已封（藏块在场）；
/// cang_blocks = 藏相位块计数（含续藏与继承块）；volumes = 卷代数
/// （收弃回生计新卷）
pub struct Report {
  marks : Array[Mark]
  violations : Array[Violation]
  is_sealed : Bool
  cang_blocks : Int32
  volumes : Int32
}

///|
/// 封卷合格判（判据一句话：末卷代已封 ∧ 全卷零违例）
pub fn Report::qualified(self : Report) -> Bool {
  self.is_sealed && self.violations.is_empty()
}

///|
/// 封卷门：块文本序列 → 标注 + 违例清单 + 封卷读数
pub fn check(blocks : Array[String]) -> Report {
  let marks = scan(blocks)
  let violations : Array[Violation] = []
  let mut current : Phase? = None
  let mut is_sealed = false
  let mut saw_shou = false
  let mut cang_blocks = 0
  let mut volumes = 1
  for index, mark in marks {
    match mark.phase {
      None => ()
      Some(phase) =>
        if is_sealed {
          // 藏后：续藏 / 新卷代起（生）/ 其余违例
          if phase is Cang {
            cang_blocks = cang_blocks + 1
          } else if phase is Sheng {
            is_sealed = false
            saw_shou = false
            volumes = volumes + 1
          } else {
            violations.push(AfterSeal(at=index, phase~))
          }
          current = Some(phase)
        } else {
          match current {
            Some(previous) =>
              if phase.ordinal() < previous.ordinal() {
                violations.push(Backward(at=index, from=previous, to=phase))
              }
            None => ()
          }
          if phase is Shou {
            saw_shou = true
            if mark.explicit {
              match mark.verdict {
                Some(Accept) | Some(Abandon) => ()
                _ => violations.push(VerdictUnknown(at=index))
              }
            }
          }
          if phase is Cang {
            if !saw_shou {
              violations.push(SealWithoutShou(at=index))
            }
            is_sealed = true
            cang_blocks = cang_blocks + 1
          }
          current = Some(phase)
        }
    }
  }
  { marks, violations, is_sealed, cang_blocks, volumes, }
}
