// ===== wuxing/sched_run —— 薄壳：run adapter（选配统一消费面）=====
// 一次调用 = load（strict 过门）→ step 逐拍（查表 / 车道 / 轮预算 / 换相
// 记账）→ 阳流入账。拒不中断：逐拍记录（机器不开口，薄壳不代处置），
// 走完脚本交全卷——宿主读 RunOutcome 自行决策。
// 确定性：同（机, 起态, 脚本, 守卫）两次 run，RunOutcome 全等（step
// 铁律④直传）。阴流不在此面——record_outcome 旁门归宿主装饰器（B-16），
// 薄壳不越权代回注。

///|
/// run 结果（全卷只读视图）：trace = 逐拍快照（`事件:态/轮/quads 数` 或
/// `事件:reject:拒码`）；final_state = 末态；ledger = 阳流账（阴流由宿主
// 经旁门自记）；rejects = 拒码逐拍（grep 面）
#derive(Eq, Debug)
pub(all) struct RunOutcome {
  trace : Array[String]
  final_state : @sched.MachineState
  ledger : @sched.Ledger
  rejects : Array[String]
}

///|
/// 拒码（grep 面——detail 归 step 的 Reject 枚举）
fn reject_code(rej : @sched.Reject) -> String {
  match rej {
    @sched.NoArm(..) => "NoArm"
    @sched.LaneMismatch(..) => "LaneMismatch"
    @sched.GuardBlocked(..) => "GuardBlocked"
    @sched.RoundBudget(..) => "RoundBudget"
    @sched.UnknownState(..) => "UnknownState"
  }
}

///|
/// 已过门机的批量走拍：step 逐拍 + 阳流入账，拒逐拍记录不中断
pub fn run(
  spec : @sched.MachineSpec,
  start : @sched.MachineState,
  script : Array[(@sched.Ev, @sched.Hlc)],
  guard_true : (String) -> Bool,
) -> RunOutcome {
  let trace : Array[String] = []
  let rejects : Array[String] = []
  let ledger = @sched.Ledger::new()
  let mut cur = start
  trace.push("init:\{cur.state}/\{cur.round}")
  for entry in script {
    let (ev, now) = entry
    match @sched.step(spec, cur, ev, now, guard_true) {
      @sched.Stepped(ok) => {
        cur = ok.next
        for token in ok.quads {
          ledger.record_quad(token) // 机行入账（阳流）
        }
        trace.push(
          "\{ev.event}:\{cur.state}/\{cur.round}/q\{ok.quads.length()}",
        )
      }
      @sched.Rejected(rej) => {
        let code = reject_code(rej)
        rejects.push(code)
        trace.push("\{ev.event}:reject:\{code}")
      }
    }
  }
  { trace, final_state: cur, ledger, rejects, }
}

///|
/// 一站薄壳：TOML 真源 → strict 过门 → run（Err = 两层 issue 全量）
pub fn run_toml(
  text : String,
  script : Array[(@sched.Ev, @sched.Hlc)],
  guard_true : (String) -> Bool,
) -> Result[RunOutcome, Array[@sched.SpecIssue]] {
  match @sched_toml.load(text) {
    Err(issues) => Err(issues)
    Ok(spec) =>
      Ok(run(spec, { state: spec.initial, round: 0, }, script, guard_true))
  }
}
