// ===== wuxing/sched_toml —— 守恒罐（strict 层正负控）=====
// 底料 = 化@6 v1 字段全表（设计卷示意表现成回归资产），五态故意分用
// 四族别名（全拼 / 数字 / 字母大写 / CJK）——归一罐与黄金罐同体。
// 负控 = 段级参数化构造（单变量隔离：换一段，余不动）：
//   P1 黄金正控——全表过 strict 解析 + 四门零 issue
//   P2 归一守恒——四族别名五态各落正典相位
//   P3 strict 守恒——未知键恒红（root.model 与 states.draft.prompt，
//      B-5 面：model / prompt 恒不入方言）
//   P4 车道值域守恒——tool:* / llm 恒拒表（spec §六 闭集）
//   P5 归一负控——四族外相位值恒红
//   P6 必填守恒——缺段 / 缺键恒红
//   P7 文法守恒——坏 TOML 恒红不吞错
//   P8 两层两律——归一层净而四门红（load 一站合并，B-12 分立证）

///|
/// [lifecycle] / [roles] / [vocab] / 五相位段——黄金共用段（#| 多行形）
fn lifecycle_toml() -> String {
  let text =
    #|[lifecycle]
    #|protocol = "w5:1"
    #|initial  = "draft"
    #|max_open = 3
    #|
  text
}

///|
fn roles_toml() -> String {
  let text =
    #|[roles]
    #|proposer = "agent:coder"
    #|reviewer = "agent:critic"
    #|decider  = "human:jue"
    #|archiver = "machine:ledger"
    #|
  text
}

///|
fn vocab_toml() -> String {
  let text =
    #|[vocab]
    #|events     = ["submit", "round_done", "converge", "verdict", "tick", "seal"]
    #|effects    = ["dispatch_reviewer", "notify", "emit_pin"]
    #|predicates = ["enters", "milestone", "round", "verdict", "pins"]
    #|
  text
}

///|
fn phases_toml() -> String {
  let text =
    #|[phase.sheng]
    #|ac = ["gate_green", "reading_backfilled", "report_filed"]
    #|[phase.zhang]
    #|milestone = "free-tick"
    #|[phase.hua]
    #|max_rounds    = 3
    #|exit.converge = "converge"
    #|exit.diverge  = "round_done"
    #|budget = { tokens = 0, wall_ms = 0 }
    #|[phase.shou]
    #|checkpoint = "blocking"
    #|lexicon    = ["受理", "不收"]
    #|[phase.cang]
    #|pin     = { protocol = "w5:x" }
    #|archive = ["inputs", "traces", "verdicts"]
    #|
  text
}

///|
/// 单态段（参数化——负控换态用）
fn state_block(id : String, phase : String) -> String {
  "[states." + id + "]\nphase = \"" + phase + "\"\n\n"
}

///|
/// draft 态全行（SPO 注释层 + 回调名）
fn state_draft(phase : String) -> String {
  "[states.draft]\nphase = \"" +
  phase +
  "\"\nspo = [\"task\", \"enters\", \"review\"]\nentry = \"on_enter_draft\"\nhold = \"on_grow\"\n\n"
}

///|
/// 状态表（五态分用四族别名：sheng 全拼 / 2 数字 / hua 全拼 / H 字母大写 / 藏 CJK）
fn states_toml() -> String {
  state_draft("sheng") +
  state_block("growing", "2") +
  state_block("reviewing", "hua") +
  state_block("deciding", "H") +
  state_block("archived", "藏")
}

///|
/// 提交臂（参数化 lane——负控换车道用）
fn arm_submit(lane : String) -> String {
  "[[arms]]\nfrom = \"draft\"\nto = \"reviewing\"\nevent = \"submit\"\nlane = \"" +
  lane +
  "\"\nguard = \"payload.is_ready\"\naction = \"on_submit\"\neffects = [\"dispatch_reviewer\"]\n\n"
}

///|
/// 封卷臂（deciding → archived，机车道报钉）
fn arm_seal() -> String {
  let text =
    #|[[arms]]
    #|from    = "deciding"
    #|to      = "archived"
    #|event   = "seal"
    #|lane    = "machine"
    #|action  = "on_seal"
    #|effects = ["emit_pin"]
    #|
  text
}

///|
/// 黄金全文 = 化@6 v1 字段全表（五段齐 + 五态四族 + 双臂）
fn golden_toml() -> String {
  lifecycle_toml() +
  roles_toml() +
  vocab_toml() +
  states_toml() +
  phases_toml() +
  arm_submit("agent") +
  arm_seal()
}

///|
fn gate_tag(gate : @sched.Gate) -> String {
  match gate {
    @sched.WellFormed => "wellformed"
    @sched.Coloring => "coloring"
    @sched.Monotone => "monotone"
    @sched.LaneGate => "lane"
  }
}

///|
/// 解析层 issue 码快照（Ok = 空清单）
fn parse_codes(text : String) -> Array[String] {
  match @sched_toml.parse_spec(text) {
    Ok(_) => []
    Err(issues) => {
      let codes : Array[String] = []
      for issue in issues {
        codes.push("\{gate_tag(issue.gate)}/\{issue.code}")
      }
      codes
    }
  }
}

///|
/// 一站门 issue 码快照
fn load_codes(text : String) -> Array[String] {
  match @sched_toml.load(text) {
    Ok(_) => []
    Err(issues) => {
      let codes : Array[String] = []
      for issue in issues {
        codes.push("\{gate_tag(issue.gate)}/\{issue.code}")
      }
      codes
    }
  }
}

///|
/// Err 明细含串否（定位面断言用）
fn has_detail(text : String, needle : String) -> Bool {
  match @sched_toml.parse_spec(text) {
    Ok(_) => false
    Err(issues) => {
      let mut hit = false
      for issue in issues {
        if issue.detail.contains(needle) {
          hit = true
        }
      }
      hit
    }
  }
}

///|
test "P1 黄金正控：化@6 全表过 strict 解析 + 四门零 issue" {
  match @sched_toml.load(golden_toml()) {
    Ok(spec) => {
      // 机头
      assert_eq(spec.protocol, "w5:1")
      assert_eq(spec.initial, "draft")
      assert_eq(spec.max_open, 3)
      // 角色四槽
      assert_true(spec.roles.decider.lane is @sched.Human)
      assert_eq(spec.roles.decider.name, "jue")
      assert_true(spec.roles.archiver.lane is @sched.Machine)
      // 词表
      assert_eq(spec.vocab.events.length(), 6)
      assert_eq(spec.vocab.predicates.length(), 5)
      // 状态读数（draft 全行）
      assert_eq(spec.states.length(), 5)
      let draft = spec.states.get("draft").unwrap()
      assert_eq(draft.spo.unwrap().length(), 3)
      assert_eq(draft.entry.unwrap(), "on_enter_draft")
      assert_eq(draft.hold.unwrap(), "on_grow")
      // 五相位策略段
      assert_eq(spec.phases.sheng.unwrap().ac.length(), 3)
      assert_eq(spec.phases.zhang.unwrap().milestone, "free-tick")
      let hua = spec.phases.hua.unwrap()
      assert_eq(hua.max_rounds, 3)
      assert_eq(hua.exit_converge, "converge")
      assert_eq(hua.exit_diverge, "round_done")
      assert_eq(hua.budget_tokens, 0)
      assert_eq(hua.budget_wall_ms, 0)
      let shou = spec.phases.shou.unwrap()
      assert_eq(shou.checkpoint, "blocking")
      assert_eq(shou.lexicon, ["受理", "不收"])
      assert_eq(spec.phases.cang.unwrap().pin_protocol, "w5:x")
      // 臂读数
      assert_eq(spec.arms.length(), 2)
      let arm0 = spec.arms[0]
      assert_true(arm0.lane is @sched.Agent)
      assert_eq(arm0.guard_name.unwrap(), "payload.is_ready")
      assert_eq(arm0.effects, ["dispatch_reviewer"])
      assert_true(spec.arms[1].lane is @sched.Machine)
      // 四门零 issue（load 已含 validate——此处直证双门皆空）
      assert_true(@sched.validate(spec).is_empty())
    }
    Err(issues) => {
      for issue in issues {
        println("unexpected: \{issue.code}——\{issue.detail}")
      }
      assert_true(false)
    }
  }
}

///|
test "P2 归一守恒：四族别名五态各落正典相位（经 @w5.alias_table）" {
  match @sched_toml.parse_spec(golden_toml()) {
    Ok(spec) => {
      assert_true(spec.states.get("draft").unwrap().phase is @w5.Sheng) // 全拼
      assert_true(spec.states.get("growing").unwrap().phase is @w5.Zhang) // 数字 2
      assert_true(spec.states.get("reviewing").unwrap().phase is @w5.Hua) // 全拼
      assert_true(spec.states.get("deciding").unwrap().phase is @w5.Shou) // 字母大写折小
      assert_true(spec.states.get("archived").unwrap().phase is @w5.Cang) // CJK 正典
    }
    Err(_) => assert_true(false)
  }
}

///|
test "P3 strict 守恒：未知键恒红（B-12 方言层早红早便宜）" {
  // root 级 model 键（B-5 面：model 恒不入方言——前置裸键合法 TOML）
  let t1 = "model = \"any-model\"\n\n" + golden_toml()
  assert_true(parse_codes(t1).contains("wellformed/unknown_key"))
  assert_true(has_detail(t1, "root.model"))
  // states.draft 内 prompt 键
  let t2 = lifecycle_toml() +
    roles_toml() +
    vocab_toml() +
    "[states.draft]\nphase = \"sheng\"\nprompt = \"你是评审\"\n\n" +
    state_block("growing", "2") +
    state_block("reviewing", "hua") +
    state_block("deciding", "H") +
    state_block("archived", "藏") +
    phases_toml() +
    arm_submit("agent") +
    arm_seal()
  assert_true(parse_codes(t2).contains("wellformed/unknown_key"))
  assert_true(has_detail(t2, "states.draft.prompt"))
}

///|
test "P4 车道值域守恒：tool / llm 恒拒表（spec §六 闭集即拒表）" {
  // 角色槽 tool:fs
  let t1 = lifecycle_toml() +
    "[roles]\nproposer = \"tool:fs\"\nreviewer = \"agent:critic\"\ndecider  = \"human:jue\"\narchiver = \"machine:ledger\"\n\n" +
    vocab_toml() +
    states_toml() +
    phases_toml() +
    arm_submit("agent") +
    arm_seal()
  assert_true(parse_codes(t1).contains("wellformed/lane_unknown"))
  assert_true(has_detail(t1, "roles.proposer"))
  // 臂车道 llm
  let t2 = lifecycle_toml() +
    roles_toml() +
    vocab_toml() +
    states_toml() +
    phases_toml() +
    arm_submit("llm") +
    arm_seal()
  assert_true(parse_codes(t2).contains("wellformed/lane_unknown"))
  assert_true(has_detail(t2, "arms[0].lane"))
}

///|
test "P5 归一负控：四族外相位值恒红（着色门值域）" {
  let t = lifecycle_toml() +
    roles_toml() +
    vocab_toml() +
    state_draft("banana") +
    state_block("growing", "2") +
    state_block("reviewing", "hua") +
    state_block("deciding", "H") +
    state_block("archived", "藏") +
    phases_toml() +
    arm_submit("agent") +
    arm_seal()
  assert_true(parse_codes(t).contains("coloring/phase_unknown"))
  assert_true(has_detail(t, "states.draft.phase"))
}

///|
test "P6 必填守恒：缺段 / 缺键恒红" {
  // 缺 initial
  let t1 = "[lifecycle]\nprotocol = \"w5:1\"\nmax_open = 3\n\n" +
    roles_toml() +
    vocab_toml() +
    states_toml() +
    phases_toml() +
    arm_submit("agent") +
    arm_seal()
  assert_true(parse_codes(t1).contains("wellformed/missing_key"))
  assert_true(has_detail(t1, "lifecycle.initial"))
  // 整段缺席（states）
  let t2 = lifecycle_toml() +
    roles_toml() +
    vocab_toml() +
    phases_toml() +
    arm_submit("agent") +
    arm_seal()
  assert_true(has_detail(t2, "root 缺 states"))
}

///|
test "P7 文法守恒：坏 TOML 恒红不吞错" {
  assert_eq(parse_codes("not = [unclosed"), ["wellformed/toml_syntax"])
}

///|
test "P8 两层两律：归一层净而四门红（B-12 分立证——load 一站合并）" {
  // archived 相位改 hua：deciding(收) → archived(化) 逆行——TOML 合法、
  // strict 净、四门红
  let t = lifecycle_toml() +
    roles_toml() +
    vocab_toml() +
    state_draft("sheng") +
    state_block("growing", "2") +
    state_block("reviewing", "hua") +
    state_block("deciding", "H") +
    state_block("archived", "hua") +
    phases_toml() +
    arm_submit("agent") +
    arm_seal()
  assert_true(parse_codes(t).is_empty()) // 归一层净
  assert_eq(load_codes(t), ["monotone/backward_arm"]) // 四门红，恰一
}
