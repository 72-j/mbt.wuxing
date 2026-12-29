// ===== wuxing/sched_ttl —— TTL 投影守恒罐 =====
//   TT1 黄金字节钉：emit_ttl 输出对拍入册黄金（35 行——缝格式即契约，
//        改动须显式过此门；USA 线序随卷钉死）
//   TT2 发射确定性 + 空账面：同账两投逐字节等；空账 → 词汇头独存
//        （闭集线序恒在——零 token 亦是正形文档）
//   TT3 编码面：IRI 本地部单射编码（% 空格引号反斜杠禁字符 / CJK 直落）
//        + 字面量全转义（引号反斜杠换行制表控制符）
//   TT4 两流形状：单流账各发各节群；阳节无回执槽、阴节无客体槽
//        ——流分离在缝上不糊
//   TT5 线序钉（B-18）：statuses 列表序 = USA 线序字节钉；annotations
//        行自 @sched 数据表投影对拍（词表即数据——单源）
//   TT6 append 序即发射序：同 token 群异序 → 异文档（追加序是信息，
//        投影不折叠）
// 黑盒件引用外包型一律限定（[0025]）。

///|
/// 样例账：2 阳（task 生入册 → 收判）+ 2 阴（Nak 重试 → Ack 终局——
/// 执行轮 1:N 扇形最小形）
fn sample_ledger() -> @sched.Ledger {
  let ledger = @sched.Ledger::new()
  ledger.record_quad({
    block_id: { ms: 1700000000, counter: 1, actor: "coder", },
    lane: @sched.Agent,
    phase: @w5.Sheng,
    s: "task",
    p: "enters",
    o: "draft",
  })
  ledger.record_quad({
    block_id: { ms: 1700000030, counter: 7, actor: "jue", },
    lane: @sched.Human,
    phase: @w5.Shou,
    s: "task",
    p: "verdict",
    o: "accept",
  })
  ignore(
    ledger.record_outcome({
      block_id: { ms: 1700000010, counter: 2, actor: "decorator", },
      lane: @sched.Agent,
      phase: @w5.Hua,
      s: "dispatch_reviewer",
      p: "failed",
      o: {
        status: @sched.Nak,
        evidence_ref: "log:43",
        metrics: "reason=timeout",
      },
    }),
  )
  ignore(
    ledger.record_outcome({
      block_id: { ms: 1700000012, counter: 3, actor: "decorator", },
      lane: @sched.Agent,
      phase: @w5.Hua,
      s: "dispatch_reviewer",
      p: "executed",
      o: {
        status: @sched.Ack,
        evidence_ref: "log:42",
        metrics: "elapsed_ms=120",
      },
    }),
  )
  ledger
}

///|
/// 黄金 Turtle（入册字节钉——阳段在前阴段在后，append 序）
fn golden_ttl() -> String {
  let text =
    #|@prefix w5: <urn:w5:1:> .
    #|
    #|w5:vocab a w5:Vocabulary ;
    #|  w5:phases ( w5:sheng w5:zhang w5:hua w5:shou w5:cang ) ;
    #|  w5:lanes ( w5:agent w5:human w5:machine ) ;
    #|  w5:annotations ( w5:executed w5:failed w5:skipped w5:evidenced ) ;
    #|  w5:statuses ( w5:ack w5:nak w5:stall w5:snderr ) .
    #|
    #|[ a w5:Transition ;
    #|  w5:ms 1700000000 ;
    #|  w5:counter 1 ;
    #|  w5:actor "coder" ;
    #|  w5:lane w5:agent ;
    #|  w5:phase w5:sheng ;
    #|  w5:s w5:task ;
    #|  w5:p w5:enters ;
    #|  w5:o w5:draft ] .
    #|
    #|[ a w5:Transition ;
    #|  w5:ms 1700000030 ;
    #|  w5:counter 7 ;
    #|  w5:actor "jue" ;
    #|  w5:lane w5:human ;
    #|  w5:phase w5:shou ;
    #|  w5:s w5:task ;
    #|  w5:p w5:verdict ;
    #|  w5:o w5:accept ] .
    #|
    #|[ a w5:Outcome ;
    #|  w5:ms 1700000010 ;
    #|  w5:counter 2 ;
    #|  w5:actor "decorator" ;
    #|  w5:lane w5:agent ;
    #|  w5:phase w5:hua ;
    #|  w5:s w5:dispatch_reviewer ;
    #|  w5:p w5:failed ;
    #|  w5:status w5:nak ;
    #|  w5:evidence "log:43" ;
    #|  w5:metrics "reason=timeout" ] .
    #|
    #|[ a w5:Outcome ;
    #|  w5:ms 1700000012 ;
    #|  w5:counter 3 ;
    #|  w5:actor "decorator" ;
    #|  w5:lane w5:agent ;
    #|  w5:phase w5:hua ;
    #|  w5:s w5:dispatch_reviewer ;
    #|  w5:p w5:executed ;
    #|  w5:status w5:ack ;
    #|  w5:evidence "log:42" ;
    #|  w5:metrics "elapsed_ms=120" ] .
    #|
  text
}

///|
test "TT1 黄金字节钉：emit_ttl 输出对拍入册黄金（35 行）" {
  assert_eq(@sched_ttl.emit_ttl(sample_ledger()), golden_ttl())
}

///|
test "TT2 发射确定性 + 空账面：同账两投逐字节等；空账词汇头独存" {
  let ledger = sample_ledger()
  assert_eq(@sched_ttl.emit_ttl(ledger), @sched_ttl.emit_ttl(ledger))
  let empty = @sched.Ledger::new()
  let text =
    #|@prefix w5: <urn:w5:1:> .
    #|
    #|w5:vocab a w5:Vocabulary ;
    #|  w5:phases ( w5:sheng w5:zhang w5:hua w5:shou w5:cang ) ;
    #|  w5:lanes ( w5:agent w5:human w5:machine ) ;
    #|  w5:annotations ( w5:executed w5:failed w5:skipped w5:evidenced ) ;
    #|  w5:statuses ( w5:ack w5:nak w5:stall w5:snderr ) .
    #|
  assert_eq(@sched_ttl.emit_ttl(empty), text)
}

///|
test "TT3 编码面：IRI 单射编码 + 字面量全转义 + CJK 直落" {
  let ledger = @sched.Ledger::new()
  let hostile : @sched.Token = {
    block_id: { ms: 1, counter: 1, actor: "bo\"x\ny", },
    lane: @sched.Agent,
    phase: @w5.Sheng,
    s: "100%20",
    p: "a b<c>",
    o: "x\"y\\z",
  }
  ledger.record_quad(hostile)
  ignore(
    ledger.record_outcome({
      block_id: { ms: 2, counter: 1, actor: "d", },
      lane: @sched.Machine,
      phase: @w5.Cang,
      s: "eff:任务",
      p: "evidenced",
      o: { status: @sched.Stall, evidence_ref: "e\tf", metrics: "m\u{1}", },
    }),
  )
  let out = @sched_ttl.emit_ttl(ledger)
  // IRI 本地部：'%' 编码保单射（100%20 → 100%2520 消费方不误解码）
  assert_true(out.contains("w5:s w5:100%2520 ;"))
  assert_true(out.contains("w5:p w5:a%20b%3Cc%3E ;"))
  assert_true(out.contains("w5:o w5:x%22y%5Cz ] ."))
  assert_true(out.contains("w5:s w5:eff:任务 ;")) // CJK 直落可读
  // 字面量：引号 / 反斜杠 / 换行 / 制表 / 控制符全转义
  assert_true(out.contains("w5:actor \"bo\\\"x\\ny\" ;"))
  assert_true(out.contains("w5:evidence \"e\\tf\" ;"))
  assert_true(out.contains("w5:metrics \"m\\u0001\" ] ."))
  assert_true(out.contains("w5:status w5:stall ;"))
}

///|
test "TT4 两流形状：单流账各发各节群，流分离在缝上不糊" {
  // 只阳：无 Outcome 节、无回执槽（status/evidence/metrics 只属阴）
  let yang_only = @sched.Ledger::new()
  yang_only.record_quad({
    block_id: { ms: 1, counter: 1, actor: "a", },
    lane: @sched.Agent,
    phase: @w5.Sheng,
    s: "t",
    p: "enters",
    o: "draft",
  })
  let out_y = @sched_ttl.emit_ttl(yang_only)
  assert_true(out_y.contains("a w5:Transition"))
  assert_true(!out_y.contains("a w5:Outcome"))
  assert_true(!out_y.contains("w5:status w5:"))
  assert_true(!out_y.contains("w5:evidence "))
  // 只阴：无 Transition 节、无客体槽（w5:o 只属阳）
  let yin_only = @sched.Ledger::new()
  ignore(
    yin_only.record_outcome({
      block_id: { ms: 2, counter: 1, actor: "d", },
      lane: @sched.Agent,
      phase: @w5.Hua,
      s: "notify",
      p: "executed",
      o: { status: @sched.Ack, evidence_ref: "r", metrics: "", },
    }),
  )
  let out_n = @sched_ttl.emit_ttl(yin_only)
  assert_true(out_n.contains("a w5:Outcome"))
  assert_true(!out_n.contains("a w5:Transition"))
  assert_true(!out_n.contains("w5:o w5:"))
  // 词汇头闭集线序恒在（零 token 亦正形——TT2；单流亦然）
  assert_true(out_y.contains("w5:vocab"))
  assert_true(out_n.contains("w5:vocab"))
}

///|
test "TT5 线序钉（B-18）：statuses 列表序字节钉；annotations 单源投影" {
  // USA 线序住此缝：ack → nak → stall → snderr（只钉序不释义）
  let out = @sched_ttl.emit_ttl(sample_ledger())
  assert_true(
    out.contains("  w5:statuses ( w5:ack w5:nak w5:stall w5:snderr ) ."),
  )
  // annotations 行自 @sched 数据表投影——词表即数据，不复制第二份
  let buf = StringBuilder()
  buf.write_object("  w5:annotations ( ")
  let mut first = true
  for p in @sched.annotation_predicates {
    if first {
      first = false
    } else {
      buf.write_object(" ")
    }
    buf.write_object("w5:\{p}")
  }
  buf.write_object(" ) ;")
  assert_true(out.contains(buf.to_string()))
  // 第四值 snderr 亦在词汇项映射面（穷尽 match 编译期已辖，字节面再钉）
  let ledger = @sched.Ledger::new()
  ignore(
    ledger.record_outcome({
      block_id: { ms: 1, counter: 1, actor: "d", },
      lane: @sched.Agent,
      phase: @w5.Hua,
      s: "emit_pin",
      p: "executed",
      o: { status: @sched.Snderr, evidence_ref: "r", metrics: "", },
    }),
  )
  assert_true(@sched_ttl.emit_ttl(ledger).contains("w5:status w5:snderr ;"))
}

///|
test "TT6 append 序即发射序：同 token 群异序 → 异文档" {
  let a = @sched.Ledger::new()
  a.record_quad({
    block_id: { ms: 1, counter: 1, actor: "a", },
    lane: @sched.Agent,
    phase: @w5.Sheng,
    s: "t",
    p: "enters",
    o: "draft",
  })
  a.record_quad({
    block_id: { ms: 2, counter: 1, actor: "a", },
    lane: @sched.Agent,
    phase: @w5.Zhang,
    s: "t",
    p: "milestone",
    o: "grown",
  })
  let b = @sched.Ledger::new()
  for token in a.quads {
    b.record_quad(token)
  }
  // 倒序装账：同两 token 异 append 序
  let c = @sched.Ledger::new()
  c.record_quad(a.quads[1])
  c.record_quad(a.quads[0])
  assert_true(@sched_ttl.emit_ttl(a) == @sched_ttl.emit_ttl(b))
  assert_true(@sched_ttl.emit_ttl(a) != @sched_ttl.emit_ttl(c))
}
