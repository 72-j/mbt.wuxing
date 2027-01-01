// ===== wuxing/sched —— 守恒罐（黑盒；四门正负控成对）=====
// 被测性质表述为守恒律，逐条钉（契约验证律 7）；单一定律盲区处立互补
// 负控（验证律 8）。负控构造 = 绿机底料 + 拷贝更新单变量隔离（字段无
// mut——值语义改刀，不动底料共享形）：
//   S1 过门守恒——绿机恒零 issue（正控底料 = 化@6 卷宗机最小形）
//   S2 单调守恒——逆行臂恒红 / 藏出臂白名单外恒红、白名单内恒静
//   S3 车道守恒——收臂非 human 恒红、decider 非 human 恒拒表
//   S4 良构守恒——外键断 / 词表外 / 格律坏 / 钉版错 / 值域错恒红
//   S5 着色守恒——初态不在册恒红、空态表恒红
//   S6 排序守恒——同错序输入两验，报告序列恒等（回放确定性）
// 黑盒件引用本包型一律 @sched. 限定（[0025]）。

///|
/// 状态表底料（draft 态 SPO 可注入——S4 槽数负控用）
fn green_states_with_spo(spo : Array[String]?) -> Map[String, @sched.StateSpec] {
  let states : Map[String, @sched.StateSpec] = Map([])
  states.set("draft", {
    phase: @w5.Sheng,
    spo,
    entry: Some("on_enter_draft"),
    hold: Some("on_grow"),
  })
  states.set("growing", {
    phase: @w5.Zhang,
    spo: None,
    entry: None,
    hold: None,
  })
  states.set("reviewing", {
    phase: @w5.Hua,
    spo: None,
    entry: None,
    hold: None,
  })
  states.set("deciding", {
    phase: @w5.Shou,
    spo: None,
    entry: None,
    hold: None,
  })
  states.set("archived", {
    phase: @w5.Cang,
    spo: None,
    entry: None,
    hold: None,
  })
  states
}

///|
/// 绿机底料（化@6 卷宗机最小形：五相位各一态、五臂全历 + 双藏出臂）
fn green_spec() -> @sched.MachineSpec {
  {
    protocol: "w5:1",
    initial: "draft",
    max_open: 3,
    roles: {
      proposer: { lane: @sched.Agent, name: "coder", },
      reviewer: { lane: @sched.Agent, name: "critic", },
      decider: { lane: @sched.Human, name: "jue", },
      archiver: { lane: @sched.Machine, name: "ledger", },
    },
    vocab: {
      events: ["grow", "submit", "round_done", "verdict", "seal", "rebirth"],
      effects: ["dispatch_reviewer", "notify", "emit_pin"],
      predicates: ["enters", "milestone", "round", "verdict", "pins"],
    },
    states: green_states_with_spo(Some(["task", "enters", "review"])),
    phases: {
      sheng: Some({ ac: ["gate_green", "report_filed"], }),
      zhang: Some({ milestone: "free-tick", }),
      hua: Some({
        max_rounds: 3,
        exit_converge: "converge",
        exit_diverge: "round_done",
        budget_tokens: 0,
        budget_wall_ms: 0,
      }),
      shou: Some({ checkpoint: "blocking", lexicon: ["受理", "不收"], }),
      cang: Some({ pin_protocol: "w5:1", archive: ["inputs", "traces"], }),
    },
    arms: [
      {
        from: "draft",
        to: "growing",
        event: "grow",
        lane: @sched.Agent,
        guard_name: Some("payload.is_ready"),
        action: "on_grow",
        effects: [],
      },
      {
        from: "growing",
        to: "reviewing",
        event: "submit",
        lane: @sched.Agent,
        guard_name: None,
        action: "on_submit",
        effects: ["dispatch_reviewer"],
      },
      {
        from: "reviewing",
        to: "deciding",
        event: "verdict",
        lane: @sched.Human,
        guard_name: None,
        action: "on_verdict",
        effects: ["notify"],
      },
      {
        from: "deciding",
        to: "archived",
        event: "seal",
        lane: @sched.Machine,
        guard_name: None,
        action: "on_seal",
        effects: ["emit_pin"],
      },
      {
        from: "archived",
        to: "draft",
        event: "rebirth",
        lane: @sched.Machine,
        guard_name: None,
        action: "on_rebirth",
        effects: [],
      },
      {
        from: "archived",
        to: "archived",
        event: "seal",
        lane: @sched.Machine,
        guard_name: None,
        action: "on_more_cang",
        effects: [],
      },
    ],
  }
}

///|
/// 臂改一刀（Array 槽位可变——单变量隔离构造器）
fn spec_with_arm(
  spec : @sched.MachineSpec,
  index : Int32,
  arm : @sched.ArmSpec,
) -> @sched.MachineSpec {
  spec.arms[index] = arm
  spec
}

///|
/// 常规臂（负控样板——只留可变参）
fn arm_of(
  from : String,
  to : String,
  event : String,
  lane : @sched.Lane,
  guard_name : String?,
  action : String,
) -> @sched.ArmSpec {
  { from, to, event, lane, guard_name, action, effects: [], }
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
fn codes_of(issues : Array[@sched.SpecIssue]) -> Array[String] {
  let codes : Array[String] = []
  for issue in issues {
    codes.push("\{gate_tag(issue.gate)}/\{issue.code}")
  }
  codes
}

///|
test "S1 过门守恒：绿机（化@6 卷宗机最小形）恒零 issue" {
  let issues = @sched.validate(green_spec())
  assert_true(issues.is_empty())
}

///|
test "S2 单调守恒：逆行臂恒红（R-2 图上版）" {
  // 化(reviewing) → 生(draft)：逆行——恰一 issue，明细带两端 CJK 读数
  let bad = spec_with_arm(
    green_spec(),
    1,
    arm_of("reviewing", "draft", "submit", @sched.Agent, None, "on_submit"),
  )
  let issues = @sched.validate(bad)
  assert_eq(codes_of(issues), ["monotone/backward_arm"])
  assert_true(
    issues[0].detail.contains("化") && issues[0].detail.contains("生"),
  )
}

///|
test "S2 单调守恒：藏出臂白名单外恒红；白名单内恒静（S1 已验静）" {
  // 藏(archived) → 化(reviewing)：越白名单（藏出臂只许藏自环 / 生）
  let bad = spec_with_arm(
    green_spec(),
    4,
    arm_of(
      "archived",
      "reviewing",
      "rebirth",
      @sched.Machine,
      None,
      "on_rebirth",
    ),
  )
  let issues = @sched.validate(bad)
  assert_true(codes_of(issues).contains("monotone/cang_exit"))
}

///|
test "S3 车道守恒：收臂非 human 恒红 + decider 非 human 恒拒表（B-4/B-10）" {
  // 收臂 lane=agent
  let bad1 = spec_with_arm(
    green_spec(),
    2,
    arm_of("reviewing", "deciding", "verdict", @sched.Agent, None, "on_verdict"),
  )
  assert_true(
    codes_of(@sched.validate(bad1)).contains("lane/shou_arm_not_human"),
  )
  // decider 绑 machine（拒表红不限 agent——非 human 即拒）
  let base2 = green_spec()
  let bad2 = {
    ..base2,
    roles: { ..base2.roles, decider: { lane: @sched.Machine, name: "x", }, },
  }
  assert_true(
    codes_of(@sched.validate(bad2)).contains("lane/decider_not_human"),
  )
}

///|
test "S4 良构守恒：外键 / 词表 / 格律 / 钉版 / 值域负控逐条" {
  let b1 = spec_with_arm(
    green_spec(),
    0,
    arm_of("draft", "growing", "explode", @sched.Agent, None, "on_grow"),
  )
  assert_true(
    codes_of(@sched.validate(b1)).contains("wellformed/event_not_in_vocab"),
  )
  // 坏守卫（表达式进表——表内只许查证不许计算）
  let b2 = spec_with_arm(
    green_spec(),
    0,
    arm_of("draft", "growing", "grow", @sched.Agent, Some("a && b"), "on_grow"),
  )
  assert_true(codes_of(@sched.validate(b2)).contains("wellformed/guard_syntax"))
  // 坏回调名（带空格 = 表达式税）
  let b3 = spec_with_arm(
    green_spec(),
    0,
    arm_of("draft", "growing", "grow", @sched.Agent, None, "on grow"),
  )
  assert_true(codes_of(@sched.validate(b3)).contains("wellformed/name_syntax"))
  // 外键断
  let b4 = spec_with_arm(
    green_spec(),
    0,
    arm_of("ghost", "growing", "grow", @sched.Agent, None, "on_grow"),
  )
  assert_true(
    codes_of(@sched.validate(b4)).contains("wellformed/arm_state_unknown"),
  )
  // 钉版错（验证器据此选律）
  let b5 = { ..green_spec(), protocol: "w5:9", }
  assert_true(
    codes_of(@sched.validate(b5)).contains("wellformed/protocol_unknown"),
  )
  // 值域错 + SPO 槽数
  let b6 = { ..green_spec(), max_open: 0, }
  assert_true(
    codes_of(@sched.validate(b6)).contains("wellformed/max_open_range"),
  )
  let b7 = { ..green_spec(), states: green_states_with_spo(Some(["s", "p"])), }
  assert_true(codes_of(@sched.validate(b7)).contains("wellformed/spo_arity"))
}

///|
test "S5 着色守恒：初态不在册恒红 / 空态表恒红" {
  let b1 = { ..green_spec(), initial: "void", }
  assert_true(
    codes_of(@sched.validate(b1)).contains("coloring/initial_unknown"),
  )
  let b2 = { ..green_spec(), states: Map([]), }
  assert_true(codes_of(@sched.validate(b2)).contains("coloring/empty_states"))
}

///|
test "S6 排序守恒：同错序输入两验报告恒等（回放确定性）" {
  let base = green_spec()
  let b1 = {
    ..base,
    protocol: "w5:9",
    max_open: 0,
    roles: { ..base.roles, decider: { lane: @sched.Agent, name: "x", }, },
  }
  let base2 = green_spec()
  let b2 = {
    ..base2,
    max_open: 0,
    protocol: "w5:9",
    roles: { ..base2.roles, decider: { lane: @sched.Agent, name: "x", }, },
  }
  let r1 = @sched.validate(b1)
  let r2 = @sched.validate(b2)
  assert_eq(r1, r2)
  // 序轴 = 门序 → 码 → 明细：良构两条在前，车道在后
  assert_true(r1[0].gate is @sched.WellFormed)
  assert_true(r1[2].gate is @sched.LaneGate)
  assert_true(r1[0].code <= r1[1].code)
}

///|
test "S8 钉版 w5:2 正控（A-2 转正）：良构门识 w5:1/w5:2 两钉" {
  let b = { ..green_spec(), protocol: "w5:2", }
  assert_true(
    !codes_of(@sched.validate(b)).contains("wellformed/protocol_unknown"),
  )
  // 存量 w5:1 表不破（升版温和——方言语义两版无差）
  assert_true(
    !codes_of(@sched.validate(green_spec())).contains(
      "wellformed/protocol_unknown",
    ),
  )
}
