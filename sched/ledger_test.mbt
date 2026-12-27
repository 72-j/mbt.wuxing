// ===== wuxing/sched —— 账与视图守恒罐（B-16 / B-17 / B-13 fold）=====
// fixture 复用卷宗评审机（step_test.mbt 同包共享）+ 阴流手工面（装饰器
// 模拟）。罐面：
//   LG1 阳流入账——step 全历 walk 的 quads 落账，主体/相位读数对拍
//   LG2 状态恒派生——主体当前相位 = 末枚；新卷代新主体（s 注入）
//   LG3 单调薄校——step 账恒净；手工导入逆序恒报；藏→生 carve-out 合法
//   LG4 旁门无枪机——record_outcome 只写阴流不扰阳折；注族良构拒因两形
//   LG5 阴阳配对不合流——两流永不相并（引用相连非合并）
//   LG6 阴格视图——group_by(阳_ref) 派生：末阴标终局 / 轮数 / 各轮 lane
//   LG7 视图恒派生——yin_cells 两折恒等、折叠不改账
// 黑盒件引用本包型一律 @sched. 限定（[0025]）。

///|
/// 阳 token 快造（fold / 薄校用——手工导入流形）
fn quad(
  ms : Int32,
  lane : @sched.Lane,
  phase : @w5.Phase,
  s : String,
  p : String,
  o : String,
) -> @sched.Token {
  { block_id: { ms, counter: 0, actor: "host", }, lane, phase, s, p, o, }
}

///|
/// 阴 token 快造（装饰器模拟——宿主回注形）
fn outcome(
  ms : Int32,
  lane : @sched.Lane,
  phase : @w5.Phase,
  s : String,
  p : String,
  status : @sched.Status,
) -> @sched.OutcomeToken {
  {
    block_id: { ms, counter: 0, actor: "executor", },
    lane,
    phase,
    s,
    p,
    o: { status, evidence_ref: "ev:\{ms}", metrics: "", },
  }
}

///|
test "LG1 阳流入账：step 全历 quads 落账，主体 / 相位读数对拍" {
  let spec = dossier_spec()
  let ledger = @sched.Ledger::new()
  let script : Array[(@sched.Lane, String, Int32)] = [
    (@sched.Agent, "grow", 100),
    (@sched.Agent, "submit", 200),
    (@sched.Agent, "round_done", 300),
    (@sched.Agent, "round_done", 400),
    (@sched.Agent, "converge", 500),
    (@sched.Human, "verdict", 600),
    (@sched.Machine, "seal", 700),
  ]
  let mut cur : @sched.MachineState = { state: "draft", round: 0, }
  for entry in script {
    let (lane, event, ms) = entry
    match
      @sched.step(
        spec,
        cur,
        { lane, event, s: None, o: None, },
        { ms, counter: 0, actor: "host", },
        _ => true,
      ) {
      @sched.Stepped(ok) => {
        cur = ok.next
        for token in ok.quads {
          ledger.record_quad(token) // 机行入账
        }
      }
      @sched.Rejected(_) => assert_true(false) // 此脚本应全受纳
    }
  }
  // 四枚换相 token：milestone(长) / enters(化) / verdict(收) / pins(藏)
  assert_eq(ledger.quads.length(), 4)
  assert_eq(ledger.subjects(), ["task", "doc"]) // 首现序
  assert_true(ledger.subject_phase("task") is Some(@w5.Shou)) // 末枚 = verdict
  assert_true(ledger.subject_phase("doc") is Some(@w5.Cang)) // pins
  assert_true(ledger.subject_phase("ghost") is None) // 未知主体
  assert_true(ledger.monotone_violations().is_empty()) // step 账恒净
}

///|
test "LG2 状态恒派生：末枚胜 + 新卷代新主体（s 注入——B-14 数据面）" {
  let spec = dossier_spec()
  let ledger = @sched.Ledger::new()
  // 第一卷代：task 全历至 seal；第二卷代：rebirth 后 s 注入 task-2
  let script : Array[(@sched.Lane, String, Int32, String?)] = [
    (@sched.Agent, "grow", 100, None),
    (@sched.Agent, "submit", 200, None),
    (@sched.Agent, "converge", 250, None),
    (@sched.Human, "verdict", 300, None),
    (@sched.Machine, "seal", 400, None),
    (@sched.Machine, "rebirth", 500, None),
    (@sched.Agent, "grow", 600, Some("task-2")), // 新卷代新主体
    (@sched.Agent, "submit", 700, Some("task-2")),
  ]
  let mut cur : @sched.MachineState = { state: "draft", round: 0, }
  for entry in script {
    let (lane, event, ms, subject) = entry
    match
      @sched.step(
        spec,
        cur,
        { lane, event, s: subject, o: None, },
        { ms, counter: 0, actor: "host", },
        _ => true,
      ) {
      @sched.Stepped(ok) => {
        cur = ok.next
        for token in ok.quads {
          ledger.record_quad(token)
        }
      }
      @sched.Rejected(_) => assert_true(false)
    }
  }
  assert_eq(ledger.subjects(), ["task", "doc", "task-2"])
  // 主体互不串：task 末枚仍收（verdict），task-2 末枚化（enters）
  assert_true(ledger.subject_phase("task") is Some(@w5.Shou))
  assert_true(ledger.subject_phase("task-2") is Some(@w5.Hua))
  // 全账薄校净——新卷代以新主体承，不破 per-subject 单调
  assert_true(ledger.monotone_violations().is_empty())
}

///|
test "LG3 单调薄校：手工导入逆序恒报；藏→生 carve-out 合法" {
  // 合法流：生→长→化→收→藏→生（卷代形）→长
  let good = @sched.Ledger::new()
  good.record_quad(quad(1, @sched.Agent, @w5.Sheng, "t", "enters", "x"))
  good.record_quad(quad(2, @sched.Agent, @w5.Zhang, "t", "milestone", "x"))
  good.record_quad(quad(3, @sched.Agent, @w5.Hua, "t", "enters", "x"))
  good.record_quad(quad(4, @sched.Agent, @w5.Shou, "t", "verdict", "x"))
  good.record_quad(quad(5, @sched.Agent, @w5.Cang, "t", "pins", "x"))
  good.record_quad(quad(6, @sched.Agent, @w5.Sheng, "t", "enters", "x")) // carve-out
  good.record_quad(quad(7, @sched.Agent, @w5.Zhang, "t", "milestone", "x"))
  assert_true(good.monotone_violations().is_empty())
  // 逆序：化→长（无藏过渡）恒报
  let bad1 = @sched.Ledger::new()
  bad1.record_quad(quad(1, @sched.Agent, @w5.Hua, "t", "enters", "x"))
  bad1.record_quad(quad(2, @sched.Agent, @w5.Zhang, "t", "milestone", "x"))
  assert_eq(bad1.monotone_violations(), ["t"])
  // 藏→长（越白名单回落）恒报
  let bad2 = @sched.Ledger::new()
  bad2.record_quad(quad(1, @sched.Agent, @w5.Cang, "t", "pins", "x"))
  bad2.record_quad(quad(2, @sched.Agent, @w5.Zhang, "t", "milestone", "x"))
  assert_eq(bad2.monotone_violations(), ["t"])
  // 多主体：违例逐主体显形
  let bad3 = @sched.Ledger::new()
  bad3.record_quad(quad(1, @sched.Agent, @w5.Sheng, "a", "enters", "x"))
  bad3.record_quad(quad(2, @sched.Agent, @w5.Zhang, "a", "milestone", "x"))
  bad3.record_quad(quad(3, @sched.Agent, @w5.Sheng, "b", "enters", "x"))
  bad3.record_quad(quad(4, @sched.Agent, @w5.Hua, "b", "enters", "x"))
  bad3.record_quad(quad(5, @sched.Agent, @w5.Sheng, "a", "enters", "x")) // a 逆（2→1 无藏过渡）
  assert_eq(bad3.monotone_violations(), ["a"]) // b 净
}

///|
test "LG4 旁门无枪机：record_outcome 只写阴流不扰阳折；良构拒因两形" {
  let spec = dossier_spec()
  let ledger = @sched.Ledger::new()
  // 阳面：一拍 walk
  match
    @sched.step(
      spec,
      { state: "growing", round: 0, },
      { lane: @sched.Agent, event: "submit", s: None, o: None, },
      { ms: 1, counter: 0, actor: "host", },
      _ => true,
    ) {
    @sched.Stepped(ok) =>
      for token in ok.quads {
        ledger.record_quad(token)
      }
    @sched.Rejected(_) => assert_true(false)
  }
  let quads_before = ledger.quads.length()
  let phase_before = ledger.subject_phase("task")
  // 阴面回注（装饰器形）：执行者 machine 车道、当时相位化
  match
    ledger.record_outcome(
      outcome(
        2,
        @sched.Machine,
        @w5.Hua,
        "dispatch_reviewer#1",
        "executed",
        @sched.Ack,
      ),
    ) {
    Ok(_) => ()
    Err(_) => assert_true(false)
  }
  // 旁门无枪机：阳折不动（quads 数 / 派生相位 / 薄校全不变）
  assert_eq(ledger.quads.length(), quads_before)
  assert_eq(ledger.subject_phase("task"), phase_before)
  assert_true(ledger.monotone_violations().is_empty())
  // 良构拒因：谓词越注族 / 引用断链
  match
    ledger.record_outcome(
      outcome(3, @sched.Machine, @w5.Hua, "ref#1", "enters", @sched.Ack),
    ) {
    Ok(_) => assert_true(false) // enters 是迁族——注族外必拒
    Err(@sched.PredicateNotAnnotation(p~)) => assert_eq(p, "enters")
    _ => assert_true(false)
  }
  match
    ledger.record_outcome(
      outcome(4, @sched.Machine, @w5.Hua, "", "executed", @sched.Ack),
    ) {
    Ok(_) => assert_true(false)
    Err(@sched.EmptyCorrelation) => ()
    _ => assert_true(false)
  }
  assert_eq(ledger.outcomes.length(), 1) // 两拒皆未入账
}

///|
test "LG5 阴阳配对不合流：两流永不相并（引用相连非合并）" {
  let ledger = @sched.Ledger::new()
  ledger.record_quad(quad(1, @sched.Agent, @w5.Hua, "task", "enters", "review"))
  ignore(
    ledger.record_outcome(
      outcome(
        2,
        @sched.Machine,
        @w5.Hua,
        "dispatch_reviewer#1",
        "executed",
        @sched.Ack,
      ),
    ),
  )
  // 配对键 = 阴.s（效应引用）——阳流无此键合并形，两流各自独立
  assert_eq(ledger.quads.length(), 1)
  assert_eq(ledger.outcomes.length(), 1)
  assert_true(ledger.subject_phase("task") is Some(@w5.Hua)) // 阳折不含阴
  assert_true(ledger.yin_cells().length() == 1) // 阴折不含阳
}

///|
test "LG6 阴格视图：group_by(阳_ref)——末阴标终局 / 轮数 / 各轮 lane" {
  let ledger = @sched.Ledger::new()
  // 一阳 N 阴（执行轮扇形：Nak 重试 ×2 → Ack 终局；第二轮换 reviewer）
  ignore(
    ledger.record_outcome(
      outcome(
        1,
        @sched.Agent,
        @w5.Hua,
        "dispatch_reviewer#1",
        "failed",
        @sched.Nak,
      ),
    ),
  )
  ignore(
    ledger.record_outcome(
      outcome(
        2,
        @sched.Agent,
        @w5.Hua,
        "dispatch_reviewer#1",
        "failed",
        @sched.Nak,
      ),
    ),
  )
  ignore(
    ledger.record_outcome(
      outcome(
        3,
        @sched.Agent,
        @w5.Hua,
        "dispatch_reviewer#1",
        "executed",
        @sched.Stall,
      ),
    ),
  )
  ignore(
    ledger.record_outcome(
      outcome(
        4,
        @sched.Human,
        @w5.Hua,
        "dispatch_reviewer#1",
        "executed",
        @sched.Ack,
      ),
    ),
  )
  // 另一阳（独立扇形）
  ignore(
    ledger.record_outcome(
      outcome(5, @sched.Machine, @w5.Cang, "emit_pin#9", "executed", @sched.Ack),
    ),
  )
  let cells = ledger.yin_cells()
  assert_eq(cells.length(), 2)
  let cell = cells.get("dispatch_reviewer#1").unwrap()
  assert_eq(cell.yang_ref, "dispatch_reviewer#1")
  assert_eq(cell.count, 4) // 轮数 = 阴枚数（1:N 扇形）
  assert_true(cell.last_status is @sched.Ack) // 终局 = 末阴 status
  assert_eq(cell.ack_count, 1)
  assert_eq(cell.lanes.length(), 4) // 各轮 lane 留痕（末轮 human——换人可见）
  assert_true(cell.lanes[3] is @sched.Human)
  let pin = cells.get("emit_pin#9").unwrap()
  assert_eq(pin.count, 1)
  assert_true(pin.last_status is @sched.Ack)
}

///|
test "LG7 视图恒派生：yin_cells 两折恒等、折叠不改账" {
  let ledger = @sched.Ledger::new()
  ledger.record_quad(quad(1, @sched.Agent, @w5.Sheng, "task", "enters", "x"))
  ignore(
    ledger.record_outcome(
      outcome(2, @sched.Machine, @w5.Sheng, "notify#1", "executed", @sched.Ack),
    ),
  )
  let c1 = ledger.yin_cells()
  let c2 = ledger.yin_cells()
  // Map 无结构性 Eq——逐键读数对拍（派生恒等的可见面）
  assert_eq(c1.length(), c2.length())
  assert_eq(c1.get("notify#1"), c2.get("notify#1"))
  assert_eq(ledger.outcomes.length(), 1) // 折叠不改账
  assert_eq(ledger.quads.length(), 1)
}
