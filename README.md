# wuxing

`thy1016/wuxing` 是 **w5 五化标记协议**的 MoonBit 实现：以纯文本块前缀把
流程相位编码进工件本体——**过程即数据**，工件自身就是账本。不引 schema、
JSON 或 frontmatter，任何编辑器可读。

> wuxing · the w5 five-phase document lifecycle protocol
> (Propose → Grow → Review → Decide → Archive)

> **状态**：协议 w5:1 受理封卷（2026-12-27）→ **w5:2**（2027-01-01，
> A-2 转正；裁定台账见 [spec.md](spec.md) §3.7）；本仓 0.0.1 已上册
> （[mooncakes.io](https://mooncakes.io/docs/thy1016/wuxing/)）。

## 相位

五个相位标取自五化（生长化收藏），对位 RLCR 循环：

| 相位标 | 数字 | 全拼 | 相位 | 语义 | 谁写 |
|---|---|---|---|---|---|
| 生 | 1 | sheng | Sheng | 提案萌发 | AI 为主 |
| 长 | 2 | zhang（chang 兼容） | Zhang | 展开过程；`@n` = 里程碑 | AI 为主 |
| 化 | 3 | hua | Hua | 评审循环（可多轮） | AI ↔ 人往复 |
| 收 | 4 | shou | Shou | 受理 / 不收 | **人唯笔** |
| 藏 | 5 | cang | Cang | 归档钉 + 卷封 | 机器为主 |

CJK 单字为正典，数字为 ASCII 场正典；字母（P/M/R/H/A）与全拼是兼容面，
大小写不敏感。字母族（w5:2）须 `@刻度` 或冒号——`A second pass` 不认标。

## 包结构

| 包 | 职责 | 入口 |
|---|---|---|
| `w5/` | 协议机面：相位词表与别名归一、块标解析（继承律）、封卷门 | `@w5.parse_mark` / `@w5.scan` / `@w5.check` |
| `sched/` | 调度器方言核：`MachineSpec` 类型系 + 验证器四门 + 机芯 `step`（纯函数换相枪机）+ 账 `Ledger`（append-only 阴阳两流 + 派生视图） | `@sched.validate` / `@sched.step` / `@sched.Ledger` |
| `sched_toml/` | 方言 TOML 适配：strict 解析（拒未知键 / 车道闭集 / 别名归一）→ `MachineSpec` | `@sched_toml.load` |
| `sched_run/` | 薄壳：load → step 逐拍 → 入账，一次调用 | `@sched_run.run_toml` |
| `sched_gen/` | 发射器：`emit_toml` 规范发射 / `canonicalize` / `emit_code` 表→码 gen+stubs 两面 | `@sched_gen.emit_toml` / `@sched_gen.emit_code` |
| `sched_ttl/` | TTL 投影：卷账 → 标准 Turtle（闭集线序钉 + 阳阴两流 token 节） | `@sched_ttl.emit_ttl` |
| `examples/consumer_demo/` | 消费示范：四例盖全判读面 | `moon run examples/consumer_demo --target native` |
| `examples/dossier_machine/` | 范本机全链：过门 → 走拍 → 效应回注 → 派生视图 | `moon run examples/dossier_machine --target native` |

依赖面：`w5` 与 `sched` 零第三方；`toml@0.5.0` 只进 `sched_toml` 适配层。

## 安装

```
moon add thy1016/wuxing
```

## 快速上手

每个块：`相位标 [@刻度] 分隔 内容`。无标块继承最近显式相位。

```moonbit
let blocks = [
  "生 本卷目标",
  "长@1 铺层",
  "R@1 评审",
  "化@2 二轮",
  "收 受理",
  "藏 w5:2 · doc:d1",
]
let report = @w5.check(blocks)
assert_true(report.qualified()) // 已封 ∧ 零违例
```

封卷合格判据：**末卷代已封（藏块在场）∧ 全卷零违例**。违例四形：相位逆行、
藏前无收、藏后追加非藏块、收块判词越出二值。

可跑示例：`moon run examples/consumer_demo --target native`。

## API 总览

| 名 | 形 | 义 |
|---|---|---|
| `Phase` | 枚举 | 五相位；`ordinal` = 恒序轴 1..5 |
| `parse_mark` / `scan` | 函数 | 单块标解析（无匹配 = `None` 永不报错）/ 块序列扫描（继承律） |
| `check` / `Report` | 函数 / 只读视图 | 封卷门：标注 + 违例清单 + `qualified()` |
| `Violation` | 枚举 | `Backward` / `SealWithoutShou` / `AfterSeal` / `VerdictUnknown` |
| `@sched.validate` | 函数 | 方言验证器四门（良构 / 着色 / 单调 / 车道），全量报不短路 |
| `@sched.step` | 函数 | 机芯（纯函数）：查表选臂 + 车道核验 + 化轮预算门 + 换相发射 quads |
| `@sched_toml.load` | 函数 | 一站门：strict 解析 + 四门 → `Result[MachineSpec, Array[SpecIssue]]` |
| `Ev` / `Token` | 结构 | 事件（lane + event + s/o 注入）/ 迁族 token（HLC + lane + phase + s/p/o） |
| `@sched.Ledger` | 结构 | 阴阳两流 append-only 账 + `yin_cells` 阴格派生视图 |
| `Status` | 枚举 | 回执四值闭集 `Ack` / `Nak` / `Stall` / `Snderr` |
| `@sched_gen.emit_toml` / `emit_code` | 函数 | 规范 TOML 发射（字节恒稳）/ 表→码 gen+stubs 两面 |
| `@sched_ttl.emit_ttl` | 函数 | 卷账 TTL 投影（标准 Turtle，append 序守恒） |

## 设计边界

- **块切分归宿主**：编辑器块、段落或行由宿主决定，本仓只吃块文本序列。
- **门只报违例不拦写**：拒收处置归宿主。
- **解析恒全**：未知前缀 = 无相内容，永不报错。
- **纯核零依赖**：不引 async、正则或第三方包；时间不入核（HLC 宿主供）。
- **人唯笔在文本层不可验**：协议无作者位，作者信号由宿主供给。

## 测试门

```
moon check --deny-warn && moon test     # 缺省后端（native）
moon test --target wasm-gc              # 其余后端同形（wasm / js）
```

四后端全绿，55 项测试。

## 演进位

- **协议**：w5:1 封卷 → **w5:2**（2027-01-01，A-2 字母族收紧转正；裁定台账见 [spec.md](spec.md) §3.7）。
- **调度器**：方言核、机芯、账、薄壳、发射器、TTL 投影全链已落；
  裁定台账 B-1..B-18 见 [spec.md](spec.md) §7.6。
- **编辑器**：相位升格块 attr 与 ledger 钉导出（moonlineage 为首个消费方）。

机制契约详见 [spec.md](spec.md)，红线见 [const.md](const.md)。

## 许可证

MulanPSL-2.0
