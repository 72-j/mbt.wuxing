// ===== wuxing/sched —— 机芯（step：换相枪机，四铁律）=====
// 四权分置（化@5）：枪机在库（本件——查表/律/车道核验，恒不主动发起）；
// 扳机分车道（Ev 携 lane——AI 报工作、人报判、机报钟与钉）；球场在宿主
// （大循环与效应执行，v1 唯一承诺面）；LLM 管踢球（相位内自由，只在
// 换相点自报）。
// step 四铁律：①纯函数——无 IO / 无时钟（now 宿主供）/ 无 LLM；②车道
// 核验 = 第二层拒表（静态门 B-4/B-10 的运行时姐妹层）；③换相臂发射即
// 记账——quads 由 step 自动产（token 出处三分：相位 + p 恒表供〔目标态
// SPO 槽〕、s/o 事件供〔Ev 注入优先〕、HLC + lane 机器盖）；④回放确
// 定性——同输入同输出，多臂候选取声明序首个命中。
// 单调不重验：已过门机的臂恒单调（静态门辖），运行时零重复计。

///|
/// HLC 时戳（`{ms}-{counter}-{actor}`——时轴 + 作者轴合一）。宿主供、
/// step 只盖章不生时（纯函数律：时钟不入核，宿主每拍供 now）
#derive(Eq, Debug)
pub(all) struct Hlc {
  ms : Int32
  counter : Int32
  actor : String
}

///|
/// 机态（最小工作记忆，非真源——状态恒派生于 token 账，B-13）：当前态
/// id + 化轮计数（B-17：化@n 计数在机态——轮是机的决定）
#derive(Eq, Debug)
pub(all) struct MachineState {
  state : String
  round : Int32 // 换相入化归零；化自环续轮事件（exit.diverge）+1
}

///|
/// 事件（B-14 事件语义槽律）：lane + event 必带（车道报扳机）；s/o 数据
/// 面注入（缺席即语义——无注入则落目标态 SPO 缺省）；block_id / 相位 /
/// p 恒机器与表供（时戳面 / 律面），事件不越权
#derive(Eq, Debug)
pub(all) struct Ev {
  lane : Lane
  event : String
  s : String?
  o : String?
}

///|
/// 迁族 token（B-13 事件本体律：六字段，恒正面原子事实、恒追加、状态
/// 恒派生、per-subject 单调；p ∈ vocab.predicates 律面表供）
#derive(Eq, Debug)
pub(all) struct Token {
  block_id : Hlc
  lane : Lane
  phase : @w5.Phase
  s : String
  p : String
  o : String
}

///|
/// step 受纳：走臂 + 次态 + 换相记账 quads（机行与卷账同笔，铁律③）
#derive(Eq, Debug)
pub(all) struct StepOk {
  arm_index : Int32
  next : MachineState
  quads : Array[Token]
}

///|
/// step 拒表（机器不开口，只报——拒因归宿主处置；静态门的运行时姐妹层）
#derive(Eq, Debug)
pub(all) enum Reject {
  NoArm(state~ : String, event~ : String) // 查表未命中：此态无此事件的过守卫臂
  LaneMismatch(expected~ : Lane, got~ : Lane) // 车道核验第二层拒表（B-10）
  GuardBlocked(guard_name~ : String) // 守卫谓词假（真值宿主供）
  RoundBudget(max_rounds~ : Int32) // 化轮预算尽：续轮事件拒，收敛出口仍开
  UnknownState(state~ : String) // 机态不在表（防御恒全；已过门机不至）
}

///|
/// step 结果：受纳或拒表（恒全不抛）
#derive(Eq, Debug)
pub(all) enum StepResult {
  Stepped(StepOk)
  Rejected(Reject)
}

///|
/// 次态推进（化轮律，B-17）：Some = 次态；None = 续轮过预算（拒）。
/// 化自环续轮事件（exit.diverge）+1；换相入化归零；其余轮随行（出化
/// 后无义）
fn advance(
  spec : MachineSpec,
  cur : MachineState,
  from_phase : @w5.Phase,
  to_phase : @w5.Phase,
  arm : ArmSpec,
) -> MachineState? {
  let is_hua_loop = from_phase is @w5.Hua &&
    to_phase is @w5.Hua &&
    arm.from == arm.to
  if is_hua_loop {
    match spec.phases.hua {
      Some(policy) =>
        if arm.event == policy.exit_diverge && cur.round >= policy.max_rounds {
          None
        } else if arm.event == policy.exit_diverge {
          Some({ state: arm.to, round: cur.round + 1, })
        } else {
          Some({ state: arm.to, round: cur.round, })
        }
      None => Some({ state: arm.to, round: cur.round, })
    }
  } else if to_phase is @w5.Hua && !(from_phase is @w5.Hua) {
    Some({ state: arm.to, round: 0, })
  } else {
    Some({ state: arm.to, round: cur.round, })
  }
}

///|
/// 机芯：`(机, 态, 事件, 时戳, 守卫真值) → 受纳或拒表`。守卫 = 名引用
/// 二值谓词（表内只许查证不许计算），真值由宿主以纯回调供——机不解释
/// 谓词语义，只查表筛臂。
pub fn step(
  spec : MachineSpec,
  cur : MachineState,
  ev : Ev,
  now : Hlc,
  guard_true : (String) -> Bool,
) -> StepResult {
  let from_state = match spec.states.get(cur.state) {
    Some(state) => state
    None => return Rejected(UnknownState(state=cur.state))
  }
  // 查表：from + event 命中，守卫真值筛（声明序首个过守卫者胜）
  let mut chosen : (Int32, ArmSpec)? = None
  let mut blocked : String? = None
  for index, arm in spec.arms {
    if arm.from == cur.state && arm.event == ev.event {
      match arm.guard_name {
        Some(g) =>
          if guard_true(g) {
            chosen = Some((index, arm))
            break
          } else {
            blocked = Some(g)
          }
        None => {
          chosen = Some((index, arm))
          break
        }
      }
    }
  }
  let (arm_index, arm) = match chosen {
    Some(hit) => hit
    None =>
      match blocked {
        Some(g) => return Rejected(GuardBlocked(guard_name=g))
        None => return Rejected(NoArm(state=cur.state, event=ev.event))
      }
  }
  // 车道核验（铁律②：第二层拒表——Ev.lane 须等于臂 lane）
  if arm.lane != ev.lane {
    return Rejected(LaneMismatch(expected=arm.lane, got=ev.lane))
  }
  let to_state = match spec.states.get(arm.to) {
    Some(state) => state
    None => return Rejected(UnknownState(state=arm.to))
  }
  // 次态与化轮（B-17：相位轮是机的决定——化自环续轮 +1 / 换相入化归零）
  let next = match advance(spec, cur, from_state.phase, to_state.phase, arm) {
    Some(next) => next
    None => {
      let max = match spec.phases.hua {
        Some(policy) => policy.max_rounds
        None => 0
      }
      return Rejected(RoundBudget(max_rounds=max)) // 轮尽拒续轮（收敛出口仍开）
    }
  }
  // 换相臂发射即记账（铁律③；体量界：只换相臂 ∧ 目标态有 SPO 槽发 token，
  // 同环臂恒不发——账量由声明事件界定）
  let quads : Array[Token] = []
  if to_state.phase != from_state.phase {
    match to_state.spo {
      Some(spo) =>
        if spo.length() == 3 && spec.vocab.predicates.contains(spo[1]) {
          quads.push({
            block_id: now, // 时戳面机器盖
            lane: ev.lane, // lane 随事件（车道报扳机，机不代报）
            phase: to_state.phase, // 律面表供
            s: match ev.s {
              Some(v) => v // 数据面事件供（注入优先）
              None => spo[0]
            },
            p: spo[1], // p 恒表供——事件不越权
            o: match ev.o {
              Some(v) => v
              None => spo[2]
            },
          })
        }
      None => () // 无槽臂无 token（缺席即语义，B-14）
    }
  }
  Stepped({ arm_index, next, quads, })
}
