// ===== wuxing/sched —— 调度器方言核：类型系（化@6 v1 字段表的镜像）=====
// 设计评审卷 B-1..B-18 随拍一落码的类型面：态即相位标签（B-1）、SPO
// 注释层（B-2）、角色四槽（B-4）、循环独居化（B-7）、AC 列（B-8）、
// 车道（B-9/B-10）、缺席即语义（架构律 4——Option 不造空壳）。
// TOML 真源的解析与 strict 拒未知键住 sched_toml 适配层（B-12 两层
// 两律：方言层 strict，协议层恒容）。

///|
/// 车道（spec §六：判权三分，非基板三分）。门不引用的车道就是死车道
/// ——三值各承一句法律话：Agent 会干活会评审恒不判收 / Human 判笔
/// 唯此道 / Machine 报钟与钉。闭集即拒表：tool:* / llm:* 之类车道值
/// 在适配层 strict 拒收（LLM 住 Agent 车，tool 不入车道住效应面）。
#derive(Eq, Debug)
pub(all) enum Lane {
  Agent // agent:coder / agent:critic——LLM 住此车（说话者恒 caller）
  Human // human:jue——判笔（收臂恒此道；R-1 同源）
  Machine // machine:ledger——机报钟与钉（确定性执行）
}

///|
/// 角色（roles 表一行：`lane:name` 两段——车道槽是律，名字槽是散文，
/// 换模型换供应商车道零改）
#derive(Eq, Debug)
pub(all) struct Role {
  lane : Lane
  name : String
}

///|
/// 四槽角色表（B-4 拒表律对象：decider 绑 agent 拒表红——车道门查）
#derive(Eq, Debug)
pub(all) struct Roles {
  proposer : Role // 生/长 主笔（AI 车）
  reviewer : Role // 化 评审（AI ↔ 人往复）
  decider : Role // 收——恒 human
  archiver : Role // 藏——机车道
}

///|
/// 词表（封闭版本化，gen 宪法 〇-0：词表即数据；predicates = SPO p 轴，
/// 拍三才消费——v1 只验封闭不解释）
#derive(Eq, Debug)
pub(all) struct Vocab {
  events : Array[String]
  effects : Array[String]
  predicates : Array[String]
}

///|
/// [phase.sheng]：验收判据列——立于卷首不改（B-8；RLCR Goal Tracker
/// IMMUTABLE 段同构）
#derive(Eq, Debug)
pub(all) struct ShengPolicy {
  ac : Array[String]
}

///|
/// [phase.zhang]：刻度自由打点——`@n` 里程碑，无循环义（B-7）
#derive(Eq, Debug)
pub(all) struct ZhangPolicy {
  milestone : String
}

///|
/// [phase.hua]：唯一真循环——轮预算与双出口（收敛 / 续轮；B-7）。
/// budget 0 = 缺席（宿主填数，缺省即语义）
#derive(Eq, Debug)
pub(all) struct HuaPolicy {
  max_rounds : Int32
  exit_converge : String
  exit_diverge : String
  budget_tokens : Int32
  budget_wall_ms : Int32
}

///|
/// [phase.shou]：pending 单沉降，机侧无轮询；判词二值（A-6 已裁）
#derive(Eq, Debug)
pub(all) struct ShouPolicy {
  checkpoint : String
  lexicon : Array[String]
}

///|
/// [phase.cang]：藏钉协议钉 + 回放全量列（藏而生——R-3 同源）
#derive(Eq, Debug)
pub(all) struct CangPolicy {
  pin_protocol : String
  archive : Array[String]
}

///|
/// 五相位策略段（各 Option——缺席即语义：不声明即不设策略）
#derive(Eq, Debug)
pub(all) struct PhasePolicies {
  sheng : ShengPolicy?
  zhang : ZhangPolicy?
  hua : HuaPolicy?
  shou : ShouPolicy?
  cang : CangPolicy?
}

///|
/// 状态行（B-1：态即相位标签）。phase 恒归一后正典（@w5.Phase——四族
/// 别名归一在适配层，复用 w5 alias_table 数据面不重写）；spo = B-2
/// 注释层（可选三元组，缺席即语义）；entry / hold = 回调名（宿主码）
#derive(Eq, Debug)
pub(all) struct StateSpec {
  phase : @w5.Phase
  spo : Array[String]?
  entry : String?
  hold : String?
}

///|
/// 臂行（扁平关系形，名字外键——禁三层嵌套）。lane 缺省 Agent，
/// 收相位入臂恒 Human（B-10 车道门）；guard = 名引用二值谓词串
/// （`payload.is_ready` 形——表内只许查证不许计算）；action = 回调名
/// （间接层，不是表达式）；effects 须 ⊆ vocab.effects
#derive(Eq, Debug)
pub(all) struct ArmSpec {
  from : String
  to : String
  event : String
  lane : Lane
  guard_name : String?
  action : String
  effects : Array[String]
}

///|
/// 机头：TOML 真源的类型化镜像（已过门才可信）。protocol = 律面钉版
/// （"w5:1"——验证器据此选律，未知钉版良构门红）；max_open = 多卷
/// 在途上限（缺省 1）
#derive(Eq, Debug)
pub(all) struct MachineSpec {
  protocol : String
  initial : String
  max_open : Int32
  roles : Roles
  vocab : Vocab
  states : Map[String, StateSpec]
  phases : PhasePolicies
  arms : Array[ArmSpec]
}

///|
/// 验证器四门（良构 / 着色 / 单调 / 车道；声明序 = 报告排序轴）
#derive(Eq, Debug)
pub(all) enum Gate {
  WellFormed
  Coloring
  Monotone
  LaneGate
}

///|
/// 规格违例（报告形数据：gate + code 可 grep，detail 人读；validate
/// 输出按三门排序恒稳——回放确定性）
#derive(Eq, Debug)
pub(all) struct SpecIssue {
  gate : Gate
  code : String
  detail : String
}
