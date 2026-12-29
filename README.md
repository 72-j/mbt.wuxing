# wuxing

`thy1016/wuxing` 是 **w5 五化标记协议**的 MoonBit 机面实现：以纯文本块前缀
把流程相位编码进工件本体——**过程即数据**，工件自身就是账本。不引 schema、
JSON 或 frontmatter，任何编辑器可读。

> wuxing · the w5 five-phase document lifecycle protocol
> (Propose → Grow → Review → Decide → Archive)

> **状态**：协议 w5:1 **受理封卷**（2026-12-27；A-1..A-7 裁定随卷见
> [spec.md](spec.md) §3.7，A-2 收紧候 w5:2）；本仓 0.0.1 未上册。

## 定位与血统

五个相位标取自五化（生长化收藏），对位 RLCR 循环：生 = 提案萌发，长 = 展开
过程，化 = 评审循环（居中枢，可多轮），收 = 人的决断（**人唯笔**），藏 = 归档
封固。思想自家沉淀（clean-room）。

| 相位标 | 数字 | 字母 | 全拼 | 相位 | 本义 | 谁写 |
|---|---|---|---|---|---|---|
| 生 | 1 | P / p | sheng | Sheng | 提案萌发 | AI 为主 |
| 长 | 2 | M / m | zhang（chang 兼容） | Zhang | 展开过程；`@n` = 里程碑 | AI 为主 |
| 化 | 3 | R / r | hua | Hua | 评审循环；`@n` = 轮次 | AI ↔ 人往复 |
| 收 | 4 | H / h | shou | Shou | 受理 / 不收 | **人唯笔** |
| 藏 | 5 | A / a | cang | Cang | 归档钉 + 卷封 | 机器为主 |

CJK 单字为正典，数字为 ASCII 场正典；字母与全拼是兼容面（大小写不敏感），
不是推荐面。

## 包结构

| 包 | 职责 | 入口 | 依赖 |
|---|---|---|---|
| `w5/` | 协议机面：相位词表与别名归一、块标解析（继承律）、封卷门 | `@w5.parse_mark` / `@w5.scan` / `@w5.check` | 无（纯核） |
| `sched/` | 调度器方言核：`MachineSpec` 类型系 + 验证器四门（着色 / 单调 / 车道 / 良构）+ 机芯 `step`（换相枪机）+ 账 `Ledger`（阴阳两流 append-only + 派生视图） | `@sched.validate` / `@sched.step` / `@sched.Ledger` | `w5`（家法；零第三方） |
| `sched_toml/` | 方言 TOML 适配：strict 拒未知键 + 车道闭集拒表 + 四族别名归一（经 `w5.alias_table`）→ `MachineSpec` | `@sched_toml.load` | `toml@0.5.0`（唯一第三方面）+ `sched` + `w5` |
| `sched_run/` | 薄壳：load → step 逐拍 → 阳流入账 一次调用（选配统一消费面，零新权） | `@sched_run.run_toml` | `sched` + `sched_toml` |
| `sched_gen/` | 发射器（表→码之「化」，B-3 同仓闭环）：`emit_toml` 规范发射 / `canonicalize` String→String / `emit_code` gen+stubs 两面 | `@sched_gen.emit_toml` / `@sched_gen.emit_code` | `sched` + `sched_toml` + `w5` |
| `sched_ttl/` | TTL 投影（「藏」而出，B-11 薄发射器）：卷账 → 标准 Turtle 缝（词汇头闭集线序钉 + 阳阴两流 token 节），消费归 bitbang8 语义网家族 | `@sched_ttl.emit_ttl` | `sched` + `w5`（零第三方） |
| `examples/consumer_demo/` | 消费示范：宿主切块喂核、读 Report——四例盖全判读面 | `moon run examples/consumer_demo --target native` | 无（模内 `w5`） |
| `examples/dossier_machine/` | 范本机全链：TOML 过门 → 薄壳走拍 → 效应回注（RecordingDecorator 模拟）→ 派生视图 | `moon run examples/dossier_machine --target native` | 模内 `sched` 家族 |

## 安装

未上册，候发版。届时 `moon add thy1016/wuxing`；现可源码依赖。

## 快速上手

每个块：`相位标 [@刻度] 分隔 内容`。无标块继承最近显式相位。

```moonbit
let blocks = [
  "生 本卷目标",
  "长@1 铺层",
  "R@1 评审",
  "化@2 二轮",
  "收 受理",
  "藏 w5:1 · doc:d1",
]
let report = @w5.check(blocks)
assert_true(report.qualified()) // 已封 ∧ 零违例
```

封卷合格的判据一句话：**末卷代已封（藏块在场）∧ 全卷零违例**。违例四形：
相位逆行、藏前无收、藏后追加非藏块、收块判词越出二值。

可跑示例：`moon run examples/consumer_demo --target native`——四例盖
全判读面（封而合格 / 封而违例 / 未封而违例 / 未封而合法〔收弃回生、
多卷在途〕）。

## API 总览

| 名 | 形 | 义 |
|---|---|---|
| `Phase` | 枚举 | 五相位；`ordinal` = 恒序轴 1..5，`cjk` = 正典单字名 |
| `alias_table` | 数据表 | 相位标别名 → 正典相位（行序 = 最长匹配序） |
| `parse_mark` | `String -> Mark?` | 单块显式相位标解析；无匹配 = `None`，永不报错 |
| `scan` | `Array[String] -> Array[Mark]` | 块序列扫描（继承律） |
| `check` | `Array[String] -> Report` | 封卷门：标注 + 违例清单 + 封卷读数 |
| `Report` | 只读视图 | `is_sealed` / `violations` / `cang_blocks` / `volumes` / `qualified()` |
| `Violation` | 枚举 | `Backward` / `SealWithoutShou` / `AfterSeal` / `VerdictUnknown` |
| `Verdict` | 枚举 | `Accept` / `Abandon` / `Unknown` |
| `@sched.validate` | `MachineSpec -> Array[SpecIssue]` | 方言验证器四门：良构 / 着色 / 单调 / 车道——全量报不短路，issue 序恒稳 |
| `@sched.step` | `(MachineSpec, MachineState, Ev, Hlc, 守卫回调) -> StepResult` | 机芯（纯函数）：查表选臂 + 车道核验（第二层拒表）+ 化轮推进（预算门）+ 换相臂发射 quads |
| `@sched_toml.load` | `String -> Result[MachineSpec, Array[SpecIssue]]` | 一站门：strict 解析（拒未知键 / 车道闭集 / 四族归一）+ 四门 |
| `Ev` | 结构 | `{lane, event, s?, o?}`——车道报扳机；s/o 数据面注入 |
| `Token` | 结构 | `{block_id: Hlc, lane, phase, s, p, o}`——迁族 token（恒追加账） |
| `StepResult` | 枚举 | `Stepped{arm_index, next, quads}` / `Rejected{NoArm·LaneMismatch·GuardBlocked·RoundBudget·UnknownState}` |
| `@sched.Ledger` | 结构 | 阴阳两流 append-only 账：`record_quad`（阳·机行）/ `record_outcome`（阴·旁门回注，无机无态参数——无枪机） |
| `@sched.Ledger::yin_cells` | `Ledger -> Map[String, YinCell]` | 阴格视图 = `group_by(阳_ref)` 派生（末阴标终局 / 轮数 / 各轮 lane），恒不落账 |
| `OutcomeToken` / `Status` | 结构 / 枚举 | 阴 token（p ∈ 注族；o = {status, evidence_ref, metrics}——骨肉分离）；status 采 USA 四值闭集 |
| `@sched_ttl.emit_ttl` | `Ledger -> String` | 卷账 TTL 投影（纯函数，字节恒稳）：标准 Turtle——词汇头闭集线序钉（USA 线序 B-18）+ 阳流 / 阴流 token 节群（append 序，六字段守恒，join 键落 IRI 位） |

## 设计边界

- **块切分归宿主**：编辑器块、段落或行由宿主决定；本仓只吃块文本序列。
- **门只报违例不拦写**：拒收处置（标记 / 撤销 / 忽略）归宿主。
- **解析恒全**：未知前缀 = 无相内容，永不报错（演进键）。
- **收的人唯笔在文本层不可验**：协议无作者位，机检须宿主供作者信号；
  本仓不代判作者。
- **纯核零依赖**：不引 async、正则或第三方包；时间不入核。

## 测试门

```
moon check --deny-warn && moon test     # 缺省后端（native）
moon test --target wasm-gc              # 其余后端同形（wasm / js）
```

四后端全绿（2026-12-27 实测：立仓 4×9 → 拍一封段 42 罐 → 拍二 48 罐 →
拍三 54 罐）。罐即守恒律：w5 九罐（归一 / 文法 / 继承 / 封卷门×3 / 全性 /
误标面钉）+ 调度器罐（四门正负控 / strict / token 三分组装 / 回放 / 阴阳
账 / 阴格 / 薄壳 / 发射器 / TTL 投影）。

## 演进位

- **协议演进**：w5:1 已受理封卷（2026-12-27）；A-2 字母族收紧等候补走
  w5:2——[spec.md](spec.md) §3.7 为裁定 / 候补台账。
- **编辑器落点**：相位升格为块 attr 供着色 / 大纲过滤；导出面把收 / 藏映射为
  ledger 钉（moonlineage 为首个消费方）。
- **调度器**：**拍一封段**（lex / step / ledger / wrap 四役毕，2026-12-27）
  ——方言核 + 机芯 + 阴阳账 + 薄壳 + 范本示例全链；B-1..B-18 入册见
  [spec.md](spec.md) §7.6。拍二 emit-01 已落（发射器三面：canonical 规范
  TOML / canonicalize 一站 / emit_code 表→码 gen+stubs 两面——黄金门三钉
  结构同构·字节钉·幂等）。拍三 rdf-01 已落（TTL 投影 + USA 缝收编，
  2026-12-29）——`sched_ttl.emit_ttl` 卷账 → 标准 Turtle，词汇头闭集线序
  钉（B-18），消费归 bitbang8 语义网家族。**调度器家族三拍毕。**

机制契约详见 [spec.md](spec.md)，红线见 [const.md](const.md)。

## 许可证

MulanPSL-2.0
