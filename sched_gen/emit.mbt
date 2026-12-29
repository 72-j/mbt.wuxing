// ===== wuxing/sched_gen —— 发射器（表→码之「化」）=====
// canon 一面（emit_toml / canonicalize）+ 代码一面（emit_code）。发射
// 恒确定：段序固定（lifecycle → roles → vocab → states 键升序 → phase
// 五段 → arms 声明序）、缺席槽不发射（缺席即语义）、lane 恒显式（canonical
// 补全缺省——结构同构不破，parse 再入即归位）。

///|
/// 表→码发射产物（两文物理分离——gen 宪法 3）
#derive(Eq, Debug)
pub(all) struct EmitCode {
  gen : String // 生成面：<prefix>_gen.mbt（纯生成输出，DO NOT EDIT）
  stubs : String // 填充面：<prefix>_stubs.mbt（用户领地，再生不覆写）
}

// ===== 小工具 =====

///|
/// TOML 字符串字面量（最小转义：反斜杠与双引号）
fn toml_str(s : String) -> String {
  let out : Array[Char] = ['"']
  for ch in s.to_array() {
    if ch == '\\' || ch == '"' {
      out.push('\\')
    }
    out.push(ch)
  }
  out.push('"')
  String::from_array(out)
}

///|
/// MoonBit 字符串字面量（同转义面）
fn code_str(s : String) -> String {
  toml_str(s)
}

///|
fn join(parts : Array[String], sep : String) -> String {
  let buf = StringBuilder()
  let mut first = true
  for part in parts {
    if first {
      first = false
    } else {
      buf.write_object(sep)
    }
    buf.write_object(part)
  }
  buf.to_string()
}

///|
/// TOML 字符串数组：["a", "b"]
fn str_array_toml(items : Array[String]) -> String {
  let parts : Array[String] = []
  for item in items {
    parts.push(toml_str(item))
  }
  "[" + join(parts, ", ") + "]"
}

///|
/// MoonBit 字符串数组：同形
fn str_array_code(items : Array[String]) -> String {
  str_array_toml(items)
}

///|
/// 车道 TOML 值（canonical 恒显式）
fn lane_str(lane : @sched.Lane) -> String {
  match lane {
    @sched.Agent => "agent"
    @sched.Human => "human"
    @sched.Machine => "machine"
  }
}

///|
/// 车道 MoonBit 构造子
fn lane_code(lane : @sched.Lane) -> String {
  match lane {
    @sched.Agent => "@sched.Agent"
    @sched.Human => "@sched.Human"
    @sched.Machine => "@sched.Machine"
  }
}

///|
/// 相位全拼正典（TOML 值形；四族别名归一后发射恒正典）
fn phase_pinyin(phase : @w5.Phase) -> String {
  match phase {
    @w5.Sheng => "sheng"
    @w5.Zhang => "zhang"
    @w5.Hua => "hua"
    @w5.Shou => "shou"
    @w5.Cang => "cang"
  }
}

///|
/// 相位 MoonBit 构造子
fn phase_code(phase : @w5.Phase) -> String {
  match phase {
    @w5.Sheng => "@w5.Sheng"
    @w5.Zhang => "@w5.Zhang"
    @w5.Hua => "@w5.Hua"
    @w5.Shou => "@w5.Shou"
    @w5.Cang => "@w5.Cang"
  }
}

///|
/// 字典序比较（MoonBit 串序 = 长度优先非字典序——canonical 人读序
/// 用真字典序，手工比码点）
fn lex_less(a : String, b : String) -> Bool {
  let xs = a.to_array()
  let ys = b.to_array()
  let n = if xs.length() < ys.length() { xs.length() } else { ys.length() }
  for i in 0..<n {
    if xs[i] != ys[i] {
      return xs[i] < ys[i]
    }
  }
  xs.length() < ys.length()
}

///|
/// 状态表键字典序快照（发射确定性——Map 迭代序未指明，排序后与
/// 迭代序无关）
fn sorted_state_ids(spec : @sched.MachineSpec) -> Array[String] {
  let ids : Array[String] = []
  for id in spec.states.keys() {
    ids.push(id)
  }
  for i in 1..<ids.length() {
    let key = ids[i]
    let mut j = i - 1
    while j >= 0 && lex_less(key, ids[j]) {
      ids[j + 1] = ids[j]
      j = j - 1
    }
    ids[j + 1] = key
  }
  ids
}

///|
/// Option[String] 发射行（缺席即语义——不发此行）
fn opt_str_line(key : String, value : String?) -> String? {
  match value {
    Some(v) => Some("\{key} = \{toml_str(v)}\n")
    None => None
  }
}

// ===== canon 一面 =====

///|
/// 规范 TOML 发射（machine-emitted 面）：MachineSpec → 文本。字节恒稳
/// ——同 spec 两次发射逐字节等（罐钉）。段序 / 键升序 / lane 恒显式。
pub fn emit_toml(spec : @sched.MachineSpec) -> String {
  let buf = StringBuilder()
  // [lifecycle]
  buf.write_object("[lifecycle]\n")
  buf.write_object("protocol = \{toml_str(spec.protocol)}\n")
  buf.write_object("initial = \{toml_str(spec.initial)}\n")
  buf.write_object("max_open = \{spec.max_open}\n\n")
  // [roles]
  buf.write_object("[roles]\n")
  buf.write_object("proposer = \{role_line(spec.roles.proposer)}\n")
  buf.write_object("reviewer = \{role_line(spec.roles.reviewer)}\n")
  buf.write_object("decider = \{role_line(spec.roles.decider)}\n")
  buf.write_object("archiver = \{role_line(spec.roles.archiver)}\n\n")
  // [vocab]
  buf.write_object("[vocab]\n")
  buf.write_object("events = \{str_array_toml(spec.vocab.events)}\n")
  buf.write_object("effects = \{str_array_toml(spec.vocab.effects)}\n")
  buf.write_object("predicates = \{str_array_toml(spec.vocab.predicates)}\n\n")
  // [states.<id>]（键升序）
  for id in sorted_state_ids(spec) {
    let state = spec.states.get(id).unwrap()
    buf.write_object("[states.\{id}]\n")
    buf.write_object("phase = \"\{phase_pinyin(state.phase)}\"\n")
    match state.spo {
      Some(spo) => buf.write_object("spo = \{str_array_toml(spo)}\n")
      None => ()
    }
    match opt_str_line("entry", state.entry) {
      Some(line) => buf.write_object(line)
      None => ()
    }
    match opt_str_line("hold", state.hold) {
      Some(line) => buf.write_object(line)
      None => ()
    }
    buf.write_object("\n")
  }
  // [phase.*]（五段序，缺席整段不发）
  match spec.phases.sheng {
    Some(p) =>
      buf.write_object("[phase.sheng]\nac = \{str_array_toml(p.ac)}\n\n")
    None => ()
  }
  match spec.phases.zhang {
    Some(p) =>
      buf.write_object(
        "[phase.zhang]\nmilestone = \{toml_str(p.milestone)}\n\n",
      )
    None => ()
  }
  match spec.phases.hua {
    Some(p) =>
      buf.write_object(
        "[phase.hua]\nmax_rounds = \{p.max_rounds}\nexit.converge = \{toml_str(p.exit_converge)}\nexit.diverge = \{toml_str(p.exit_diverge)}\nbudget = { tokens = \{p.budget_tokens}, wall_ms = \{p.budget_wall_ms} }\n\n",
      )
    None => ()
  }
  match spec.phases.shou {
    Some(p) =>
      buf.write_object(
        "[phase.shou]\ncheckpoint = \{toml_str(p.checkpoint)}\nlexicon = \{str_array_toml(p.lexicon)}\n\n",
      )
    None => ()
  }
  match spec.phases.cang {
    Some(p) =>
      buf.write_object(
        "[phase.cang]\npin = { protocol = \{toml_str(p.pin_protocol)} }\narchive = \{str_array_toml(p.archive)}\n\n",
      )
    None => ()
  }
  // [[arms]]（声明序）
  for arm in spec.arms {
    buf.write_object("[[arms]]\n")
    buf.write_object("from = \{toml_str(arm.from)}\n")
    buf.write_object("to = \{toml_str(arm.to)}\n")
    buf.write_object("event = \{toml_str(arm.event)}\n")
    buf.write_object("lane = \"\{lane_str(arm.lane)}\"\n")
    match opt_str_line("guard", arm.guard_name) {
      Some(line) => buf.write_object(line)
      None => ()
    }
    buf.write_object("action = \{toml_str(arm.action)}\n")
    if !arm.effects.is_empty() {
      buf.write_object("effects = \{str_array_toml(arm.effects)}\n")
    }
    buf.write_object("\n")
  }
  buf.to_string()
}

///|
/// 角色行：lane:name
fn role_line(role : @sched.Role) -> String {
  toml_str("\{lane_str(role.lane)}:\{role.name}")
}

///|
/// String→String 一站规范形：真源文本 → canonical（parse → emit）。
/// 只管形不管律——判据仍在 @sched_toml.load（strict 过门是消费方正门）
pub fn canonicalize(text : String) -> Result[String, Array[@sched.SpecIssue]] {
  match @sched_toml.parse_spec(text) {
    Err(issues) => Err(issues)
    Ok(spec) => Ok(emit_toml(spec))
  }
}

// ===== 代码一面（表→码之「化」）=====

///|
/// 表→码发射：MachineSpec → MoonBit 源两文。gen 面 = typed 镜像（编译
/// 期即第二道静态门——发射码过 moon check 即过律）；stubs 面 = 用户
/// 填充点（action / entry / hold 回调骨架，签名约定 (机态, 事件) → Unit）。
/// 落盘后过 moon fmt（发射器不代 fmt）。
pub fn emit_code(spec : @sched.MachineSpec, prefix : String) -> EmitCode {
  { gen: gen_text(spec, prefix), stubs: stubs_text(spec, prefix), }
}

///|
/// 生成面文本
fn gen_text(spec : @sched.MachineSpec, prefix : String) -> String {
  let buf = StringBuilder()
  buf.write_object("// GENERATED by wuxing/sched_gen — DO NOT EDIT\n")
  buf.write_object(
    "// 源表 = \{prefix}.toml；漂移 = 改源重跑再生（gen 宪法 4：手工修补即违宪）。\n",
  )
  buf.write_object(
    "// stubs 面（用户填充点）住独立文件 \{prefix}_stubs.mbt，再生不覆写（宪法 3）。\n",
  )
  buf.write_object(
    "// 依赖面：本件所在包 import { \"thy1016/wuxing/sched\", \"thy1016/wuxing/w5\" }。\n",
  )
  buf.write_object("// 落盘后过 moon fmt（发射器不代 fmt）。\n\n")
  buf.write_object("///|\n")
  buf.write_object(
    "/// \{prefix} 机（表驱动生成——typed 镜像：编译期即第二道静态门）\n",
  )
  buf.write_object("pub fn \{prefix}_spec() -> @sched.MachineSpec {\n")
  buf.write_object("  let states : Map[String, @sched.StateSpec] = Map([])\n")
  for id in sorted_state_ids(spec) {
    let state = spec.states.get(id).unwrap()
    let spo = match state.spo {
      Some(spo) => "Some(\{str_array_code(spo)})"
      None => "None"
    }
    let entry = match state.entry {
      Some(v) => "Some(\{code_str(v)})"
      None => "None"
    }
    let hold = match state.hold {
      Some(v) => "Some(\{code_str(v)})"
      None => "None"
    }
    buf.write_object(
      "  states.set(\{code_str(id)}, { phase: \{phase_code(state.phase)}, spo: \{spo}, entry: \{entry}, hold: \{hold} })\n",
    )
  }
  buf.write_object("  {\n")
  buf.write_object("    protocol: \{code_str(spec.protocol)},\n")
  buf.write_object("    initial: \{code_str(spec.initial)},\n")
  buf.write_object("    max_open: \{spec.max_open},\n")
  buf.write_object("    roles: {\n")
  buf.write_object("      proposer: \{role_code(spec.roles.proposer)},\n")
  buf.write_object("      reviewer: \{role_code(spec.roles.reviewer)},\n")
  buf.write_object("      decider: \{role_code(spec.roles.decider)},\n")
  buf.write_object("      archiver: \{role_code(spec.roles.archiver)},\n")
  buf.write_object("    },\n")
  buf.write_object("    vocab: {\n")
  buf.write_object("      events: \{str_array_code(spec.vocab.events)},\n")
  buf.write_object("      effects: \{str_array_code(spec.vocab.effects)},\n")
  buf.write_object(
    "      predicates: \{str_array_code(spec.vocab.predicates)},\n",
  )
  buf.write_object("    },\n")
  buf.write_object("    states,\n")
  buf.write_object("    phases: {\n")
  let sheng = match spec.phases.sheng {
    Some(p) => "Some({ ac: \{str_array_code(p.ac)} })"
    None => "None"
  }
  buf.write_object("      sheng: \{sheng},\n")
  let zhang = match spec.phases.zhang {
    Some(p) => "Some({ milestone: \{code_str(p.milestone)} })"
    None => "None"
  }
  buf.write_object("      zhang: \{zhang},\n")
  let hua = match spec.phases.hua {
    Some(p) =>
      "Some({ max_rounds: \{p.max_rounds}, exit_converge: \{code_str(p.exit_converge)}, exit_diverge: \{code_str(p.exit_diverge)}, budget_tokens: \{p.budget_tokens}, budget_wall_ms: \{p.budget_wall_ms} })"
    None => "None"
  }
  buf.write_object("      hua: \{hua},\n")
  let shou = match spec.phases.shou {
    Some(p) =>
      "Some({ checkpoint: \{code_str(p.checkpoint)}, lexicon: \{str_array_code(p.lexicon)} })"
    None => "None"
  }
  buf.write_object("      shou: \{shou},\n")
  let cang = match spec.phases.cang {
    Some(p) =>
      "Some({ pin_protocol: \{code_str(p.pin_protocol)}, archive: \{str_array_code(p.archive)} })"
    None => "None"
  }
  buf.write_object("      cang: \{cang},\n")
  buf.write_object("    },\n")
  buf.write_object("    arms: [\n")
  for arm in spec.arms {
    let guard_expr = match arm.guard_name {
      Some(g) => "Some(\{code_str(g)})"
      None => "None"
    }
    buf.write_object(
      "      { from: \{code_str(arm.from)}, to: \{code_str(arm.to)}, event: \{code_str(arm.event)}, lane: \{lane_code(arm.lane)}, guard_name: \{guard_expr}, action: \{code_str(arm.action)}, effects: \{str_array_code(arm.effects)} },\n",
    )
  }
  buf.write_object("    ],\n")
  buf.write_object("  }\n")
  buf.write_object("}\n")
  buf.to_string()
}

///|
/// 角色 MoonBit 字面量
fn role_code(role : @sched.Role) -> String {
  "{ lane: \{lane_code(role.lane)}, name: \{code_str(role.name)} }"
}

///|
/// 填充面文本（回调骨架——用户领地）
fn stubs_text(spec : @sched.MachineSpec, prefix : String) -> String {
  let buf = StringBuilder()
  buf.write_object(
    "// stubs 面——用户填充点（独立于生成面 \{prefix}_gen.mbt；本件再生不覆写，\n",
  )
  buf.write_object(
    "// gen 宪法 3：两界物理分离，永不串联进同一文件）。\n",
  )
  buf.write_object(
    "// 接线律：机不调用回调——宿主大循环解释 action / entry / hold 时接线\n",
  )
  buf.write_object(
    "// （四权分置：枪机在库，球场在宿主）。签名约定：(机态, 事件) -> Unit。\n\n",
  )
  // 回调名收集：action（臂序）→ entry → hold（态键升序），全局去重
  let names : Array[String] = []
  for arm in spec.arms {
    if !names.contains(arm.action) {
      names.push(arm.action)
    }
  }
  for id in sorted_state_ids(spec) {
    let state = spec.states.get(id).unwrap()
    match state.entry {
      Some(v) => if !names.contains(v) { names.push(v) }
      None => ()
    }
  }
  for id in sorted_state_ids(spec) {
    let state = spec.states.get(id).unwrap()
    match state.hold {
      Some(v) => if !names.contains(v) { names.push(v) }
      None => ()
    }
  }
  for name in names {
    buf.write_object("///|\n")
    buf.write_object("/// 回调填充点 \{name}（\{prefix} 机）\n")
    buf.write_object(
      "pub fn \{name}(cur : @sched.MachineState, ev : @sched.Ev) -> Unit {\n",
    )
    buf.write_object("  ignore(cur)\n")
    buf.write_object("  ignore(ev)\n")
    buf.write_object("  // TODO 宿主填充（当前为空实现）\n")
    buf.write_object("}\n\n")
  }
  buf.to_string()
}
