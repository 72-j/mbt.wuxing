// ===== wuxing/sched —— 验证器四门（化@6 封定；R-2 的图上版本）=====
// 门只报不拦（R-5 同律）：全量报不短路，issue 按（门，码，明细）排序
// 恒稳——同一错序输入两次验，报告序列恒等（回放确定性先立于验证层）。
//   ① 良构：外键在册 / 词表成员 / 名引用格律 / 值域与钉版
//   ② 着色：初态恰一且在册、态表非空（「每状态恰一相位」由类型系构造
//      保证——phase 住 @w5.Phase 恒正典；四族别名归一在适配层）
//   ③ 单调：跨相位臂只许同环或向前；藏态出臂只许藏自环 / 生（收弃
//      回生·卷代形，A-3/A-4 同律）
//   ④ 车道：收相位入臂恒 Human；decider 绑 agent 拒表红（B-4/B-10）

///|
/// 门序号（报告排序轴：良构 < 着色 < 单调 < 车道）
pub fn Gate::ordinal(self : Gate) -> Int32 {
  match self {
    WellFormed => 1
    Coloring => 2
    Monotone => 3
    LaneGate => 4
  }
}

///|
/// 单名格律（action / entry / hold 回调名）：ident = [A-Za-z_][A-Za-z0-9_]*
/// ——手工扫描零正则（纯核纪律，R-5 同源）
fn is_ident(s : String) -> Bool {
  let chars = s.to_array()
  if chars.is_empty() {
    return false
  }
  if !is_ident_head(chars[0]) {
    return false
  }
  for i in 1..<chars.length() {
    let ch = chars[i]
    if !(is_ident_head(ch) || ch.is_ascii_digit()) {
      return false
    }
  }
  true
}

///|
fn is_ident_head(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || ch == '_'
}

///|
/// 名引用格律（guard 守卫串）：ident ('.' ident)*——点分路径，段间不空
/// 不拖尾；表内只许查证不许计算（表达式 / 运算符即红）
fn is_dotted_name(s : String) -> Bool {
  let chars = s.to_array()
  if chars.is_empty() {
    return false
  }
  let mut segment_head = true // 段首须 ident 头字符；点后即段首
  for ch in chars {
    if ch == '.' {
      if segment_head {
        return false // 连点（..）或以点起头
      }
      segment_head = true
    } else if is_ident_head(ch) || ch.is_ascii_digit() {
      if segment_head && ch.is_ascii_digit() {
        return false // 段首不许数字
      }
      segment_head = false
    } else {
      return false // 表达式字符（运算符 / 空白 / 括号）即红
    }
  }
  !segment_head // 拖尾点即红
}

///|
/// 四门总入口：全量报不短路；空数组 = 过门（机可信）
pub fn validate(spec : MachineSpec) -> Array[SpecIssue] {
  let issues : Array[SpecIssue] = []
  gate_wellformed(spec, issues)
  gate_coloring(spec, issues)
  gate_monotone(spec, issues)
  gate_lane(spec, issues)
  sort_issues(issues)
  issues
}

///|
/// ① 良构门：钉版 / 外键 / 词表成员 / 名引用格律 / 值域
fn gate_wellformed(spec : MachineSpec, issues : Array[SpecIssue]) -> Unit {
  // 机头：律面钉版（验证器据此选律——v2 识 w5:1/w5:2 两钉，存量表不破；
  // w5:2 = A-2 字母族收紧，只改块标解析，调度器方言语义两版无差）
  if spec.protocol != "w5:1" && spec.protocol != "w5:2" {
    issues.push({
      gate: WellFormed,
      code: "protocol_unknown",
      detail: "lifecycle.protocol = \"\{spec.protocol}\"——识 w5:1/w5:2",
    })
  }
  if spec.max_open < 1 {
    issues.push({
      gate: WellFormed,
      code: "max_open_range",
      detail: "lifecycle.max_open = \{spec.max_open}——多卷在途上限须 ≥ 1",
    })
  }
  // 角色槽：名字槽非空（车道槽住类型恒合法；值域在适配层拒）
  for
    entry in [
      ("proposer", spec.roles.proposer),
      ("reviewer", spec.roles.reviewer),
      ("decider", spec.roles.decider),
      ("archiver", spec.roles.archiver),
    ] {
    let (slot, role) = entry
    if role.name.is_empty() {
      issues.push({
        gate: WellFormed,
        code: "role_name_empty",
        detail: "roles.\{slot} 名字槽空——车道槽是律，名字槽是散文，两者皆须",
      })
    }
  }
  // 状态行：SPO 三元（B-2 注释层恰三槽）+ 回调名格律
  for id in sorted_keys(spec.states) { // 键序恒稳——报告确定性
    let state = spec.states.get(id).unwrap()
    match state.spo {
      Some(spo) => {
        if spo.length() != 3 {
          issues.push({
            gate: WellFormed,
            code: "spo_arity",
            detail: "states.\{id}.spo 槽数 \{spo.length()}——SPO 注释层恰三槽（s/p/o）",
          })
        }
        // 机面 p 词表 strict（B-13 五律⑤：token 谓词必须 ∈ vocab.predicates）
        if spo.length() == 3 && !spec.vocab.predicates.contains(spo[1]) {
          issues.push({
            gate: WellFormed,
            code: "spo_p_not_in_vocab",
            detail: "states.\{id}.spo 谓词 \"\{spo[1]}\"——不在 vocab.predicates（换相臂记账的 p 恒表供，词表两层两律）",
          })
        }
      }
      None => ()
    }
    check_callback_name(issues, "states.\{id}.entry", state.entry)
    check_callback_name(issues, "states.\{id}.hold", state.hold)
  }
  // 臂行：外键在册 / 词表成员 / 名引用格律
  let events = spec.vocab.events
  let effects = spec.vocab.effects
  for index, arm in spec.arms {
    let here = "arms[\{index}]"
    if !spec.states.contains(arm.from) {
      issues.push({
        gate: WellFormed,
        code: "arm_state_unknown",
        detail: "\{here}.from = \"\{arm.from}\"——不在 states 表（名字外键断）",
      })
    }
    if !spec.states.contains(arm.to) {
      issues.push({
        gate: WellFormed,
        code: "arm_state_unknown",
        detail: "\{here}.to = \"\{arm.to}\"——不在 states 表（名字外键断）",
      })
    }
    if !events.contains(arm.event) {
      issues.push({
        gate: WellFormed,
        code: "event_not_in_vocab",
        detail: "\{here}.event = \"\{arm.event}\"——不在 vocab.events 封闭词表",
      })
    }
    for effect in arm.effects {
      if !effects.contains(effect) {
        issues.push({
          gate: WellFormed,
          code: "effect_not_in_vocab",
          detail: "\{here}.effects 含 \"\{effect}\"——不在 vocab.effects 封闭词表",
        })
      }
    }
    match arm.guard_name {
      Some(g) =>
        if !is_dotted_name(g) {
          issues.push({
            gate: WellFormed,
            code: "guard_syntax",
            detail: "\{here}.guard = \"\{g}\"——只许名引用格律（payload.is_ready 形；表内只许查证不许计算）",
          })
        }
      None => ()
    }
    if !is_ident(arm.action) {
      issues.push({
        gate: WellFormed,
        code: "name_syntax",
        detail: "\{here}.action = \"\{arm.action}\"——须单名格律（回调名是间接层，不是表达式）",
      })
    }
  }
}

///|
fn check_callback_name(
  issues : Array[SpecIssue],
  where_ : String,
  name : String?,
) -> Unit {
  match name {
    Some(value) =>
      if !is_ident(value) {
        issues.push({
          gate: WellFormed,
          code: "name_syntax",
          detail: "\{where_} = \"\{value}\"——须单名格律",
        })
      }
    None => ()
  }
}

///|
/// ② 着色门：态表非空、初态在册（恰一由单槽构造保证；归一在适配层）
fn gate_coloring(spec : MachineSpec, issues : Array[SpecIssue]) -> Unit {
  if spec.states.length() == 0 {
    issues.push({
      gate: Coloring,
      code: "empty_states",
      detail: "states 空表——无态即无机（初态亦无所指）",
    })
    return
  }
  if !spec.states.contains(spec.initial) {
    issues.push({
      gate: Coloring,
      code: "initial_unknown",
      detail: "lifecycle.initial = \"\{spec.initial}\"——不在 states 表（初态恰一并须在册）",
    })
  }
}

///|
/// ③ 单调门：跨相位臂同环或向前（Phase::ordinal 判）；藏态出臂只许
/// 藏自环 / 生（卷代形——藏 → 生 = 收弃回生，新卷代起）
fn gate_monotone(spec : MachineSpec, issues : Array[SpecIssue]) -> Unit {
  for index, arm in spec.arms {
    let from_phase = match spec.states.get(arm.from) {
      Some(state) => state.phase
      None => continue // 外键断由良构门报，此处不重复计
    }
    let to_phase = match spec.states.get(arm.to) {
      Some(state) => state.phase
      None => continue
    }
    let here = "arms[\{index}] \{arm.from}(\{from_phase.cjk()}) → \{arm.to}(\{to_phase.cjk()})"
    if from_phase is @w5.Cang {
      // 藏出臂白名单：藏自环（续藏）或生（卷代形）
      if !(to_phase is @w5.Cang || to_phase is @w5.Sheng) {
        issues.push({
          gate: Monotone,
          code: "cang_exit",
          detail: "\{here}——藏态出臂只许藏自环 / 生（藏而生，A-4 同律）",
        })
      }
    } else if to_phase.ordinal() < from_phase.ordinal() {
      issues.push({
        gate: Monotone,
        code: "backward_arm",
        detail: "\{here}——跨相位臂逆行（恒序生 → 长 → 化 → 收 → 藏，R-2 图上版）",
      })
    }
  }
}

///|
/// ④ 车道门：收相位入臂恒 Human（B-10）；decider 绑 agent 拒表红（B-4）
fn gate_lane(spec : MachineSpec, issues : Array[SpecIssue]) -> Unit {
  if !(spec.roles.decider.lane is Human) {
    issues.push({
      gate: LaneGate,
      code: "decider_not_human",
      detail: "roles.decider 车道非 human——收判笔人唯（B-4 拒表律：绑 agent 拒表红）",
    })
  }
  for index, arm in spec.arms {
    let to_phase = match spec.states.get(arm.to) {
      Some(state) => state.phase
      None => continue
    }
    if to_phase is @w5.Shou && !(arm.lane is Human) {
      issues.push({
        gate: LaneGate,
        code: "shou_arm_not_human",
        detail: "arms[\{index}] 入 \{arm.to}（收）而 lane 非 human——收臂恒 human（B-10 车道门）",
      })
    }
  }
}

///|
/// 报告排序（门序 → 码 → 明细；插入排序件小，零 API 依赖，序恒稳）
fn sort_issues(issues : Array[SpecIssue]) -> Unit {
  for i in 1..<issues.length() {
    let key = issues[i]
    let mut j = i - 1
    while j >= 0 && issue_before(key, issues[j]) {
      issues[j + 1] = issues[j]
      j = j - 1
    }
    issues[j + 1] = key
  }
}

///|
/// Map 键升序快照（迭代序未指明——验证层须自己定序，回放确定性）
fn sorted_keys(map : Map[String, StateSpec]) -> Array[String] {
  let keys : Array[String] = []
  for k in map.keys() {
    keys.push(k)
  }
  for i in 1..<keys.length() {
    let key = keys[i]
    let mut j = i - 1
    while j >= 0 && keys[j] > key {
      keys[j + 1] = keys[j]
      j = j - 1
    }
    keys[j + 1] = key
  }
  keys
}

///|
fn issue_before(a : SpecIssue, b : SpecIssue) -> Bool {
  let ga = a.gate.ordinal()
  let gb = b.gate.ordinal()
  if ga != gb {
    return ga < gb
  }
  if a.code != b.code {
    return a.code < b.code
  }
  a.detail < b.detail
}
