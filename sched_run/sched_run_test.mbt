// ===== wuxing/sched_run —— 薄壳守恒罐 =====
//   RA1 批量走拍——trace / 末态 / 账 / 拒码读数对拍（卷宗机 TOML 全历）
//   RA2 拒不中断——坏事件 / 坏车道逐拍记录，脚本走完交全卷
//   RA3 一站 run_toml——坏 TOML 恒 Err；好 TOML 恒 Ok
//   RA4 回放守恒——同输入两 run，RunOutcome 全等
// 黑盒件引用外包型一律限定（[0025]）。

///|
/// 卷宗评审机 TOML（全拼相位族——五段齐 + 八臂）
fn dossier_toml() -> String {
  let text =
    #|[lifecycle]
    #|protocol = "w5:1"
    #|initial  = "draft"
    #|max_open = 1
    #|[roles]
    #|proposer = "agent:coder"
    #|reviewer = "agent:critic"
    #|decider  = "human:jue"
    #|archiver = "machine:ledger"
    #|[vocab]
    #|events     = ["grow", "submit", "round_done", "converge", "verdict", "seal", "rebirth", "cang_more"]
    #|effects    = ["dispatch_reviewer", "notify", "emit_pin"]
    #|predicates = ["enters", "milestone", "round", "verdict", "pins"]
    #|[states.draft]
    #|phase = "sheng"
    #|[states.growing]
    #|phase = "zhang"
    #|spo   = ["task", "milestone", "grown"]
    #|[states.reviewing]
    #|phase = "hua"
    #|spo   = ["task", "enters", "review"]
    #|[states.awaiting]
    #|phase = "hua"
    #|[states.deciding]
    #|phase = "shou"
    #|spo   = ["task", "verdict", "pending"]
    #|[states.archived]
    #|phase = "cang"
    #|spo   = ["doc", "pins", "w5:1"]
    #|[phase.hua]
    #|max_rounds    = 3
    #|exit.converge = "converge"
    #|exit.diverge  = "round_done"
    #|budget = { tokens = 0, wall_ms = 0 }
    #|[[arms]]
    #|from   = "draft"
    #|to     = "growing"
    #|event  = "grow"
    #|guard  = "payload.is_ready"
    #|action = "on_grow"
    #|[[arms]]
    #|from    = "growing"
    #|to      = "reviewing"
    #|event   = "submit"
    #|action  = "on_submit"
    #|effects = ["dispatch_reviewer"]
    #|[[arms]]
    #|from   = "reviewing"
    #|to     = "reviewing"
    #|event  = "round_done"
    #|action = "on_round"
    #|[[arms]]
    #|from    = "reviewing"
    #|to      = "awaiting"
    #|event   = "converge"
    #|action  = "on_converge"
    #|effects = ["notify"]
    #|[[arms]]
    #|from   = "awaiting"
    #|to     = "deciding"
    #|event  = "verdict"
    #|lane   = "human"
    #|action = "on_verdict"
    #|[[arms]]
    #|from    = "deciding"
    #|to      = "archived"
    #|event   = "seal"
    #|lane    = "machine"
    #|action  = "on_seal"
    #|effects = ["emit_pin"]
    #|[[arms]]
    #|from   = "archived"
    #|to     = "archived"
    #|event  = "cang_more"
    #|lane   = "machine"
    #|action = "on_more_cang"
    #|[[arms]]
    #|from   = "archived"
    #|to     = "draft"
    #|event  = "rebirth"
    #|lane   = "machine"
    #|action = "on_rebirth"
  text
}

///|
fn beat(
  lane : @sched.Lane,
  event : String,
  ms : Int32,
) -> (@sched.Ev, @sched.Hlc) {
  ({ lane, event, s: None, o: None, }, { ms, counter: 0, actor: "host", })
}

///|
/// 化@5 时序例脚本（含轮尽拒 + 人判 + 机钉 + 藏自环 + 卷代回生）
fn script() -> Array[(@sched.Ev, @sched.Hlc)] {
  [
    beat(@sched.Agent, "grow", 100),
    beat(@sched.Agent, "submit", 200),
    beat(@sched.Agent, "round_done", 300),
    beat(@sched.Agent, "round_done", 400),
    beat(@sched.Agent, "round_done", 500),
    beat(@sched.Agent, "round_done", 600), // 轮尽——拒
    beat(@sched.Agent, "converge", 700),
    beat(@sched.Human, "verdict", 800),
    beat(@sched.Machine, "seal", 900),
    beat(@sched.Machine, "cang_more", 1000),
    beat(@sched.Machine, "rebirth", 1100),
  ]
}

///|
test "RA1 批量走拍：trace / 末态 / 账 / 拒码读数对拍" {
  match @sched_run.run_toml(dossier_toml(), script(), _ => true) {
    Ok(outcome) => {
      assert_eq(outcome.trace.length(), 12) // init + 11 拍
      assert_eq(outcome.trace[6], "round_done:reject:RoundBudget")
      assert_eq(outcome.final_state.state, "draft") // 回生后归 draft
      assert_eq(outcome.final_state.round, 3)
      assert_eq(outcome.rejects, ["RoundBudget"])
      assert_eq(outcome.ledger.quads.length(), 4) // milestone/enters/verdict/pins
      assert_true(outcome.ledger.monotone_violations().is_empty())
    }
    Err(_) => assert_true(false)
  }
}

///|
test "RA2 拒不中断：坏事件与坏车道逐拍记录，脚本走完交全卷" {
  let script = [
    beat(@sched.Agent, "grow", 100),
    beat(@sched.Agent, "explode", 200), // NoArm
    beat(@sched.Human, "submit", 300), // LaneMismatch（臂缺省 agent）
    beat(@sched.Agent, "submit", 400), // 仍受纳——拒不留账不拦后拍
  ]
  match @sched_run.run_toml(dossier_toml(), script, _ => true) {
    Ok(outcome) => {
      assert_eq(outcome.rejects, ["NoArm", "LaneMismatch"])
      assert_eq(outcome.final_state.state, "reviewing")
      assert_eq(outcome.ledger.quads.length(), 2) // grow + submit 各一枚
    }
    Err(_) => assert_true(false)
  }
}

///|
test "RA3 一站 run_toml：坏 TOML 恒 Err（两层 issue 全量）" {
  let bad = "[lifecycle]\nmodel = \"any-model\"\n"
  match @sched_run.run_toml(bad, [], _ => true) {
    Ok(_) => assert_true(false)
    Err(issues) => assert_true(!issues.is_empty())
  }
}

///|
test "RA4 回放守恒：同输入两 run，RunOutcome 全等" {
  let r1 = @sched_run.run_toml(dossier_toml(), script(), _ => true)
  let r2 = @sched_run.run_toml(dossier_toml(), script(), _ => true)
  assert_eq(r1, r2)
}
