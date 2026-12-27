// ===== wuxing/sched —— 账与视图（B-16 阴阳账 / B-17 基数 / B-13 fold）=====
// 账 = 阳流（quads——机行，step 交出）+ 阴流（outcomes——宿主回注，旁门）。
// 两流恒追加（append-only），配对**不合流**——指令与结果是两枚 token、
// 以引用（阴.s = 阳_效应引用）相连，provenance 不糊。
// 旁门无枪机：record_outcome 无机无态参数——物理上摸不到臂与态（账里
// 长不出第二台机）。控制显著性走事件老路（宿主翻译成 Ev，全律辖），
// 审计显著性走旁门。
// 两回放两名两 fold：机回放 = 事件序重放状态轨迹（step 已辖，铁律④）；
// 卷回放 = 全账折叠叙事因果（拍三 rdf-01 消费面）。
// 视图恒派生：阴格 = group_by(阳_ref) 派生视图，恒不落账（聚合落账三
// 失：各轮 HLC / 各轮 lane / 中间态被终局覆盖——B-17）。

///|
/// 注族谓词闭集（B-16 谓词分族：迁族辖 per-subject 单调律，注族不辖、
/// 仅良构）——数据面（词表即数据）
pub let annotation_predicates : Array[String] = [
  "executed", // 已执行
   "failed", // 执行失败（可重试——执行轮 1:N 扇形的 N 来源）
   "skipped", // 跳过
   "evidenced", // 举证
]

///|
/// 回执状态闭集（B-18：阴 token o.status 采 USA 门判四值——ACK 受纳 /
/// NAK 有限重催 / STALL 停滞 / SNDERR 发送端病）
#derive(Eq, Debug)
pub(all) enum Status {
  Ack
  Nak
  Stall
  Snderr
}

///|
/// 阴 token 客体槽——骨肉分离（结果正文机外，evidence_ref 只携引用）；
/// 结果 = 主张非真理（说谎的执行器能记假成功，账不裁真伪，真伪归
/// 宿主信任域——R-1 落点同位）
#derive(Eq, Debug)
pub(all) struct Outcome {
  status : Status
  evidence_ref : String // 证据引用（内容机外）
  metrics : String // 度量摘要（v1 平文本——传骨不传肉）
}

///|
/// 阴 token（B-16）：(HLC, 执行者 lane, 当时相位, s=效应引用, p∈注族,
/// o={status, evidence_ref, metrics})。阴阳各贴各的车道——阳面按发起
/// 者，阴面按执行者（spec §六）
#derive(Eq, Debug)
pub(all) struct OutcomeToken {
  block_id : Hlc
  lane : Lane // 执行者车道
  phase : @w5.Phase // 回注时刻的当时相位
  s : String // 效应引用——阳侧 correlation（配对不合流的 join 键）
  p : String // ∈ 注族（良构门辖）
  o : Outcome
}

///|
/// 阴流记账拒因（旁门只良构不改态）
#derive(Eq, Debug)
pub(all) enum RecordError {
  PredicateNotAnnotation(p~ : String) // 谓词不在注族闭集
  EmptyCorrelation // 效应引用空——correlation 断链
}

///|
/// 账（append-only 两流：阳 quads 机行 / 阴 outcomes 回注）。恒追加
/// 永不删改——勘误 = 新补偿 token（B-13 恒追加律）
#derive(Eq, Debug)
pub(all) struct Ledger {
  quads : Array[Token] // 阳流（step 每拍交出）
  outcomes : Array[OutcomeToken] // 阴流（宿主装饰器回注）
}

///|
/// 空账
pub fn Ledger::new() -> Ledger {
  { quads: [], outcomes: [], }
}

///|
/// 阳流入账（机行）。token 来自 step（天然合法——B-13 五律④：fold 薄校
/// 面向手工导入流）；手工导入同走此口，事后以 monotone_violations 验
pub fn Ledger::record_quad(self : Ledger, token : Token) -> Unit {
  self.quads.push(token)
}

///|
/// 阴流入账（旁门—— RecordingDecorator 回注口）。无机无态参数：不触
/// 臂、不改态、不发音——账里长不出第二台机。只做注族良构与引用核验。
pub fn Ledger::record_outcome(
  self : Ledger,
  token : OutcomeToken,
) -> Result[Unit, RecordError] {
  if !annotation_predicates.contains(token.p) {
    return Err(PredicateNotAnnotation(p=token.p))
  }
  if token.s.is_empty() {
    return Err(EmptyCorrelation)
  }
  self.outcomes.push(token)
  Ok(())
}

///|
/// 主体清单（首现序——账序确定则视图确定）
pub fn Ledger::subjects(self : Ledger) -> Array[String] {
  let seen : Array[String] = []
  for quad in self.quads {
    if !seen.contains(quad.s) {
      seen.push(quad.s)
    }
  }
  seen
}

///|
/// 主体当前相位（状态恒派生，B-13 五律③：主体当前相位 = 其末枚阳
/// token——派生态永不回写，双真源禁令）
pub fn Ledger::subject_phase(self : Ledger, subject : String) -> @w5.Phase? {
  let mut found : @w5.Phase? = None
  for quad in self.quads {
    if quad.s == subject {
      found = Some(quad.phase) // 前推扫描，末枚胜
    }
  }
  found
}

///|
/// per-subject 相位单调薄校（B-13 五律④——文档级恒序律在主体维度的
/// 推广；藏 → 生 = 卷代 carve-out 合法〔A-3/A-4 同律〕，其余回落即报）。
/// 返回违例主体清单（step 发射的账恒空；手工导入流才需此门）
pub fn Ledger::monotone_violations(self : Ledger) -> Array[String] {
  let last : Map[String, Int32] = Map([])
  let bad : Array[String] = []
  for quad in self.quads {
    let mut violated = false
    match last.get(quad.s) {
      Some(prev) => {
        let cur = quad.phase.ordinal()
        // 藏(5) → 生(1) = 收弃回生·新卷代，合法回落；其余回落违例
        if cur < prev && !(prev == 5 && cur == 1) {
          violated = true
        }
      }
      None => ()
    }
    if violated && !bad.contains(quad.s) {
      bad.push(quad.s)
    }
    last.set(quad.s, quad.phase.ordinal())
  }
  bad
}

///|
/// 阴格（派生视图——恒不落账）：终局以末阴 status 标；轮数 = 阴枚数
/// （执行轮 1:N 扇形，N 由重试预算封顶，B-17）；各轮 lane 留痕
/// （第二轮可能换了 reviewer——provenance）
#derive(Eq, Debug)
pub(all) struct YinCell {
  yang_ref : String // 阳引用（效应引用）
  count : Int32 // 阴枚数（执行轮数）
  last_status : Status // 终局 = 末阴 status
  ack_count : Int32 // 受纳数（成败率分子）
  lanes : Array[Lane] // 各轮执行者车道（arrival 序）
}

///|
/// 阴格视图 = group_by(阳_ref)（B-17：一阳领众阴，爻各留痕）。恒派生
/// ——每次调用重折叠，从不落账、不改账
pub fn Ledger::yin_cells(self : Ledger) -> Map[String, YinCell] {
  let cells : Map[String, YinCell] = Map([])
  for outcome in self.outcomes {
    let cell = match cells.get(outcome.s) {
      Some(cell) => cell
      None =>
        {
          yang_ref: outcome.s,
          count: 0,
          last_status: outcome.o.status,
          ack_count: 0,
          lanes: [],
        }
    }
    let lanes : Array[Lane] = []
    for lane in cell.lanes {
      lanes.push(lane)
    }
    lanes.push(outcome.lane)
    cells.set(outcome.s, {
      ..cell,
      count: cell.count + 1,
      last_status: outcome.o.status, // 末阴标终局
      ack_count: if outcome.o.status is Ack {
        cell.ack_count + 1
      } else {
        cell.ack_count
      },
      lanes,
    })
  }
  cells
}
