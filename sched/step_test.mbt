// ===== wuxing/sched —— 机芯守恒罐（卷宗评审机 fixture）=====
// fixture = 化@5 时序例全形（proposer 长内自由 → grow → submit → 化内
// 轮 → converge 收口 → 人笔 verdict → seal 封卷 → 藏自环 / 收弃回生
// 新卷代），八臂全历：
//   ST1 时序全历——全链走臂 + 每拍 quads 读数（缺席即语义面）
//   ST2 车道守恒——第二层拒表（收判臂只认 human lane）
//   ST3 查表守恒——未命中事件恒拒
//   ST4 守卫守恒——谓词假恒拒、真放行
//   ST5 轮预算守恒——轮尽拒续轮、收敛出口仍开（escape hatch）
//   ST6 token 三分组装——p/相位表供、s/o 事件供优先、HLC/lane 机器盖
//   ST7 回放守恒——同事件序（连同 now 序）重放同轨迹
// 黑盒件引用本包型一律 @sched. 限定（[0025]）。

///|
/// 卷宗评审机 fixture（范本机——B-6：卷宗评审机是本方言的范本域）
fn dossier_spec() -> @sched.MachineSpec {
  let states : Map[String, @sched.StateSpec] = Map([])
  states.set("draft", { phase: @w5.Sheng, spo: None, entry: None, hold: None, })
  states.set("growing", {
    phase: @w5.Zhang,
    spo: Some(["task", "milestone", "grown"]),
    entry: None,
    hold: Some("on_grow"),
  })
  states.set("reviewing", {
    phase: @w5.Hua,
    spo: Some(["task", "enters", "review"]),
    entry: None,
    hold: None,
  })
  states.set("awaiting", { phase: @w5.Hua, spo: None, entry: None, hold: None, }) // 收口驻留（无槽）
  states.set("deciding", {
    phase: @w5.Shou,
    spo: Some(["task", "verdict", "pending"]),
    entry: None,
    hold: None,
  })
  states.set("archived", {
    phase: @w5.Cang,
    spo: Some(["doc", "pins", "w5:1"]),
    entry: None,
    hold: None,
  })
  {
    protocol: "w5:1",
    initial: "draft",
    max_open: 1,
    roles: {
      proposer: { lane: @sched.Agent, name: "coder", },
      reviewer: { lane: @sched.Agent, name: "critic", },
      decider: { lane: @sched.Human, name: "jue", },
      archiver: { lane: @sched.Machine, name: "ledger", },
    },
    vocab: {
      events: [
        "grow", "submit", "round_done", "converge", "verdict", "seal", "rebirth",
        "cang_more",
      ],
      effects: ["dispatch_reviewer", "notify", "emit_pin"],
      predicates: ["enters", "milestone", "round", "verdict", "pins"],
    },
    states,
    phases: {
      sheng: None,
      zhang: None,
      hua: Some({
        max_rounds: 3,
        exit_converge: "converge",
        exit_diverge: "round_done",
        budget_tokens: 0,
        budget_wall_ms: 0,
      }),
      shou: None,
      cang: None,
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
        to: "reviewing",
        event: "round_done",
        lane: @sched.Agent,
        guard_name: None,
        action: "on_round",
        effects: [],
      },
      {
        from: "reviewing",
        to: "awaiting",
        event: "converge",
        lane: @sched.Agent,
        guard_name: None,
        action: "on_converge",
        effects: ["notify"],
      },
      {
        from: "awaiting",
        to: "deciding",
        event: "verdict",
        lane: @sched.Human,
        guard_name: None,
        action: "on_verdict",
        effects: [ // 收臂恒 human（B-10 静态门辖；运行时第二层）
        ],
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
        to: "archived",
        event: "cang_more",
        lane: @sched.Machine,
        guard_name: None,
        action: "on_more_cang",
        effects: [],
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
    ],
  }
}

///|
fn ev(lane : @sched.Lane, event : String) -> @sched.Ev {
  { lane, event, s: None, o: None, }
}

///|
fn hlc(ms : Int32) -> @sched.Hlc {
  { ms, counter: 0, actor: "host", }
}

///|
fn fire(
  spec : @sched.MachineSpec,
  cur : @sched.MachineState,
  lane : @sched.Lane,
  event : String,
  ms : Int32,
) -> @sched.StepResult {
  @sched.step(spec, cur, ev(lane, event), hlc(ms), _ => true)
}

///|
fn stepped(result : @sched.StepResult) -> @sched.StepOk? {
  match result {
    @sched.Stepped(ok) => Some(ok)
    @sched.Rejected(_) => None
  }
}

///|
fn reject_of(result : @sched.StepResult) -> @sched.Reject? {
  match result {
    @sched.Stepped(_) => None
    @sched.Rejected(r) => Some(r)
  }
}

///|
/// 轨迹快照（回放守恒的比对面：态/轮/quads 数或拒码）
fn walk(spec : @sched.MachineSpec) -> Array[String] {
  let trace : Array[String] = []
  let mut cur : @sched.MachineState = { state: spec.initial, round: 0, }
  trace.push("init:\{cur.state}/\{cur.round}")
  // 化@5 时序例：grow → submit → 3 轮 → converge → verdict → seal →
  // cang_more → rebirth → 新卷代 grow → submit
  let script : Array[(@sched.Lane, String, Int32)] = [
    (@sched.Agent, "grow", 100),
    (@sched.Agent, "submit", 200),
    (@sched.Agent, "round_done", 300),
    (@sched.Agent, "round_done", 400),
    (@sched.Agent, "round_done", 500),
    (@sched.Agent, "round_done", 600), // 轮尽——预算拒
    (@sched.Agent, "converge", 700),
    (@sched.Human, "verdict", 800),
    (@sched.Machine, "seal", 900),
    (@sched.Machine, "cang_more", 1000),
    (@sched.Machine, "rebirth", 1100),
    (@sched.Agent, "grow", 1200),
    (@sched.Agent, "submit", 1300),
  ]
  for entry in script {
    let (lane, event, ms) = entry
    match fire(spec, cur, lane, event, ms) {
      @sched.Stepped(ok) => {
        cur = ok.next
        trace.push("\{event}:\{cur.state}/\{cur.round}/q\{ok.quads.length()}")
      }
      @sched.Rejected(_) => trace.push("\{event}:reject")
    }
  }
  trace
}

///|
test "ST1 时序全历：卷宗评审机全链走臂 + 每拍 quads 读数（缺席即语义）" {
  let spec = dossier_spec()
  let trace = walk(spec)
  // 十三拍 + init：恰一预算拒在位
  assert_eq(trace.length(), 14)
  assert_eq(trace[6], "round_done:reject")
  // 逐拍读数
  assert_eq(trace[1], "grow:growing/0/q1") // 入长——milestone token
  assert_eq(trace[2], "submit:reviewing/0/q1") // 入化——enters token
  assert_eq(trace[3], "round_done:reviewing/1/q0") // 化自环——轮+1 无 token
  assert_eq(trace[4], "round_done:reviewing/2/q0")
  assert_eq(trace[5], "round_done:reviewing/3/q0")
  assert_eq(trace[7], "converge:awaiting/3/q0") // 同相移驻——无 token（体量界）
  assert_eq(trace[8], "verdict:deciding/3/q1") // 入收——人笔 verdict token
  assert_eq(trace[9], "seal:archived/3/q1") // 入藏——机笔 pins token
  assert_eq(trace[10], "cang_more:archived/3/q0") // 藏自环——无 token
  assert_eq(trace[11], "rebirth:draft/3/q0") // 卷代回生——draft 无槽无 token
  assert_eq(trace[12], "grow:growing/3/q1")
  assert_eq(trace[13], "submit:reviewing/0/q1") // 换相入化——轮归零
}

///|
test "ST2 车道守恒：第二层拒表（收判臂只认 human lane，B-10）" {
  let spec = dossier_spec()
  let cur : @sched.MachineState = { state: "awaiting", round: 3, }
  // agent 冒判——静态门拦表、运行时拦车道
  let result = fire(spec, cur, @sched.Agent, "verdict", 800)
  match reject_of(result) {
    Some(@sched.LaneMismatch(expected~, got~)) => {
      assert_true(expected is @sched.Human)
      assert_true(got is @sched.Agent)
    }
    _ => assert_true(false)
  }
  // 机冒封卷钉同理
  let cur2 : @sched.MachineState = { state: "deciding", round: 3, }
  assert_true(
    reject_of(fire(spec, cur2, @sched.Agent, "seal", 900))
    is Some(@sched.LaneMismatch(..)),
  )
}

///|
test "ST3 查表守恒：未命中事件恒拒（NoArm）" {
  let spec = dossier_spec()
  let result = fire(
    spec,
    { state: "growing", round: 0, },
    @sched.Agent,
    "explode",
    1,
  )
  match reject_of(result) {
    Some(@sched.NoArm(state~, event~)) => {
      assert_eq(state, "growing")
      assert_eq(event, "explode")
    }
    _ => assert_true(false)
  }
}

///|
test "ST4 守卫守恒：谓词假恒拒、真放行（真值宿主供——机不解释语义）" {
  let spec = dossier_spec()
  let cur : @sched.MachineState = { state: "draft", round: 0, }
  // 谓词假
  let blocked = @sched.step(spec, cur, ev(@sched.Agent, "grow"), hlc(1), _ => {
    false
  })
  match reject_of(blocked) {
    Some(@sched.GuardBlocked(guard_name~)) =>
      assert_eq(guard_name, "payload.is_ready")
    _ => assert_true(false)
  }
  // 谓词真——放行
  let passed = @sched.step(spec, cur, ev(@sched.Agent, "grow"), hlc(1), _ => {
    true
  })
  assert_true(stepped(passed) is Some(_))
}

///|
test "ST5 轮预算守恒：轮尽拒续轮、收敛出口仍开（escape hatch）" {
  let spec = dossier_spec()
  // 轮尽态（round == max_rounds）
  let capped : @sched.MachineState = { state: "reviewing", round: 3, }
  match reject_of(fire(spec, capped, @sched.Agent, "round_done", 1)) {
    Some(@sched.RoundBudget(max_rounds~)) => assert_eq(max_rounds, 3)
    _ => assert_true(false)
  }
  // 收敛出口在轮尽处仍开——预算拦的是循环不是出口
  let escaped = fire(spec, capped, @sched.Agent, "converge", 2)
  match stepped(escaped) {
    Some(ok) => assert_eq(ok.next.state, "awaiting")
    None => assert_true(false)
  }
}

///|
test "ST6 token 三分组装：表供 / 事件供 / 机器盖各安其位（B-14）" {
  let spec = dossier_spec()
  // 提交带数据面注入：s/o 事件供优先，p / 相位恒表供，HLC / lane 机器盖
  let injected : @sched.Ev = {
    lane: @sched.Agent,
    event: "submit",
    s: Some("dossier-42"),
    o: Some("gate-pass-1"),
  }
  let now : @sched.Hlc = { ms: 4242, counter: 7, actor: "clock", }
  let result = @sched.step(
    spec,
    { state: "growing", round: 0, },
    injected,
    now,
    _ => true,
  )
  match stepped(result) {
    Some(ok) => {
      assert_eq(ok.quads.length(), 1)
      assert_eq(
        ok.quads[0],
        {
          block_id: { ms: 4242, counter: 7, actor: "clock", }, // 时戳面机器盖
          lane: @sched.Agent,
          phase: @w5.Hua,
          s: "dossier-42",
          p: "enters",
          o: "gate-pass-1",
        }, // lane 随事件
        // 律面表供
        // 数据面事件供
        // p 恒表供——事件不越权
        // 数据面事件供
      )
    }
    None => assert_true(false)
  }
  // 无注入——落目标态 SPO 缺省
  let plain = fire(
    spec,
    { state: "growing", round: 0, },
    @sched.Agent,
    "submit",
    1,
  )
  match stepped(plain) {
    Some(ok) => {
      assert_eq(ok.quads[0].s, "task")
      assert_eq(ok.quads[0].o, "review")
    }
    None => assert_true(false)
  }
}

///|
test "ST7 回放守恒：同事件序（连同 now 序）重放同轨迹（铁律④）" {
  let spec = dossier_spec()
  let r1 = walk(spec)
  let r2 = walk(spec)
  assert_eq(r1, r2)
}
