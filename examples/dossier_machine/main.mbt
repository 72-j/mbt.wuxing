// dossier_machine 主件：卷宗评审机（范本机）拍一全链示范。
// 机 = TOML 真源（化@6 v1 字段全表形）；走拍脚本 = 化@5 时序例（长内
// 自由 → 换相自报 → 化内轮 → 轮尽拒 → 收敛 → 人判 → 机钉 → 藏自环 →
// 卷代回生）。效应执行面 = 宿主打印模拟 + RecordingDecorator 回注（阴
// 流旁门）；视图 = 账折叠派生。宿主视角，纯内存零 IO。

///|
/// 卷宗评审机 TOML 真源（五段齐 + 八臂；全拼相位族）
fn machine_toml() -> String {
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
/// 回执状态名（USA 四值闭集）
fn status_name(status : @sched.Status) -> String {
  match status {
    @sched.Ack => "ACK"
    @sched.Nak => "NAK"
    @sched.Stall => "STALL"
    @sched.Snderr => "SNDERR"
  }
}

///|
/// lane 名
fn lane_name(lane : @sched.Lane) -> String {
  match lane {
    @sched.Agent => "agent"
    @sched.Human => "human"
    @sched.Machine => "machine"
  }
}

///|
/// 效应执行面（宿主侧打印模拟 + RecordingDecorator 回注——阴流旁门，
/// 无机无态，只写账）。执行轮 1:N 扇形：Nak 重试预算内重派，终局 Ack。
fn dispatch_with_recording(
  ledger : @sched.Ledger,
  effect : String,
  ms : Int32,
  phase : @w5.Phase,
  retries : Array[@sched.Status],
) -> Unit {
  println("-- 派效应 \{effect}（当时相位 \{phase.cjk()}）")
  let mut clock = ms
  // 重试扇形（各轮留痕——lane / HLC 各自不抹）
  for status in retries {
    clock = clock + 1
    println(
      "   阴 \{effect}#\{ms} 轮@\{clock}: \{status_name(status)}（重试）",
    )
    ignore(
      ledger.record_outcome({
        block_id: { ms: clock, counter: 0, actor: "executor", },
        lane: @sched.Agent,
        phase, // 执行者车道（agent 重试）
        s: "\{effect}#\{ms}",
        p: "failed",
        o: { status, evidence_ref: "ev:\{clock}", metrics: "", },
      }),
    )
  }
  clock = clock + 1
  println("   阴 \{effect}#\{ms} 轮@\{clock}: ACK（终局）")
  ignore(
    ledger.record_outcome({
      block_id: { ms: clock, counter: 0, actor: "executor", },
      lane: @sched.Machine,
      phase, // 终局由机器车道交割
      s: "\{effect}#\{ms}",
      p: "executed",
      o: { status: @sched.Ack, evidence_ref: "ev:\{clock}", metrics: "", },
    }),
  )
}

///|
fn main {
  println("=== ① TOML 真源 → strict 过门（@sched_toml.load） ===")
  // 化@5 时序例脚本：含轮尽拒、人判、机钉、藏自环、卷代回生
  let script = [
    beat(@sched.Agent, "grow", 100),
    beat(@sched.Agent, "submit", 200),
    beat(@sched.Agent, "round_done", 300),
    beat(@sched.Agent, "round_done", 400),
    beat(@sched.Agent, "round_done", 500),
    beat(@sched.Agent, "round_done", 600), // 轮尽——机拒
    beat(@sched.Agent, "converge", 700),
    beat(@sched.Human, "verdict", 800), // 人判（收臂恒 human）
    beat(@sched.Machine, "seal", 900), // 机钉（藏臂）
    beat(@sched.Machine, "cang_more", 1000), // 藏自环
    beat(@sched.Machine, "rebirth", 1100), // 卷代回生
  ]
  let outcome = match @sched_run.run_toml(machine_toml(), script, _ => true) {
    Ok(outcome) => outcome
    Err(issues) => {
      for issue in issues {
        println("过门红：\{issue.code}——\{issue.detail}")
      }
      return
    }
  }
  println("过门净——机受纳（protocol=w5:1 初态=draft）")
  println("")
  println(
    "=== ② 薄壳走拍（@sched_run.run——step 机芯 + 阳流账） ===",
  )
  for line in outcome.trace {
    println("  \{line}")
  }
  println("")
  println(
    "=== ③ 效应执行面回注（宿主装饰器——阴流旁门，无枪机） ===",
  )
  // submit 派评审（Nak×2 重试扇形后 Ack 终局）；seal 派藏钉（一次 Ack）
  dispatch_with_recording(outcome.ledger, "dispatch_reviewer", 200, @w5.Hua, [
    @sched.Nak,
    @sched.Nak,
  ])
  dispatch_with_recording(outcome.ledger, "emit_pin", 900, @w5.Cang, [])
  println("")
  println("=== ④ 派生视图（账折叠——状态恒派生，B-13） ===")
  println(
    "阳流 \{outcome.ledger.quads.length()} 枚 / 阴流 \{outcome.ledger.outcomes.length()} 枚 / 单调薄校违例 \{outcome.ledger.monotone_violations().length()} 主体",
  )
  for subject in outcome.ledger.subjects() {
    let phase = match outcome.ledger.subject_phase(subject) {
      Some(phase) => phase.cjk()
      None => "—"
    }
    println("  主体 \{subject}：当前相位 \{phase}（末枚阳 token）")
  }
  let cells = outcome.ledger.yin_cells()
  let refs : Array[String] = []
  for k in cells.keys() {
    refs.push(k)
  }
  for i in 1..<refs.length() { // 键升序——输出确定
    let key = refs[i]
    let mut j = i - 1
    while j >= 0 && refs[j] > key {
      refs[j + 1] = refs[j]
      j = j - 1
    }
    refs[j + 1] = key
  }
  for yang_ref in refs {
    let cell = cells.get(yang_ref).unwrap()
    let chain = StringBuilder()
    let mut first = true
    for lane in cell.lanes {
      if first {
        first = false
      } else {
        chain.write_object("→")
      }
      chain.write_object(lane_name(lane))
    }
    println(
      "  阴格 \{yang_ref}：轮数=\{cell.count} 终局=\{status_name(cell.last_status)} 受纳=\{cell.ack_count} 执行者链=\{chain}（末阴标终局）",
    )
  }
  println("")
  println(
    "卷代回生后机在 \{outcome.final_state.state}（轮 \{outcome.final_state.round}）——新卷代候令再走。",
  )
}
