# CHANGELOG

## Unreleased

- **协议升钉 w5:2（A-2 转正，mark-01 役）**：单字母族相位标
  （P/M/R/H/A，大小写不敏感）空白分隔剥夺——须 `@刻度` 或冒号
  （`A second pass` 不再误读作藏；`P@1 别名` 刻度后空白不受累）；CJK /
  数字 / 全拼族不受累。L6 罐翻案随律（候裁期钉现状形）；调度器良构门
  识 w5:1 / w5:2 两钉——存量机器表不破（spec v0.5 / const R-9 同笔）。
  ⚠ 消费方可感：依赖单字母空格分隔形的输入在 w5:2 下不再认标——改
  `P: 内容` 或 `P@n 内容` 形。
## 0.0.1（2027-01-01）

- **立仓**：`thy1016/wuxing` 独立成仓（bitbang2 独立区）——w5 五化标记
  协议的机面实现与调度器家族仓；木兰 PSL v2；纯核零依赖。三层定名：
  项目 = wuxing，协议 = w5，版本钉 = w5:x。
- **`w5` 包（协议机面）**：相位词表与四族别名归一（数据面
  `alias_table`，行序 = 最长匹配序）/ 块标解析 `parse_mark`（文法：
  `[相位标] [@刻度] 分隔 内容`，恒全永不报错）/ 继承律扫描 `scan` /
  封卷门 `check`（判据：末卷代已封 ∧ 全卷零违例；违例四形 Backward /
  SealWithoutShou / AfterSeal / VerdictUnknown）。
- **协议卷**：spec v0.1（茗篇精馏入仓：文法 / 四族别名 / 相位契约 /
  刻度语义 / 封卷门；待裁六问 A-1..A-6）+ const v0.1（红线五条）。
- **罐**：九罐即守恒律——归一 ×2 / 文法 / 继承 / 封卷门 ×3 / 全性
  （820 串穷举零 abort）/ 已知误标面钉（A-2）。四后端 4×9 全绿。
- **示例首例**：`examples/consumer_demo`——宿主视角切块喂核、读 Report，
  四例盖全判读面（封而合格 / 封而违例 / 未封而违例 / 收弃回生·多卷
  在途）；纯内存零 IO，四后端 check 绿。
- **协议收封**：w5:1 受理封卷（2026-12-27，用户令「收封」）——受理范围 =
  立仓评审时的现 implementations；A-1/A-3..A-7 裁定现状转正（spec §3.7
  转裁定台账、补 A-7 行），A-2 字母族收紧转 **w5:2 候补**；const 升 v0.2
  增 R-6 裁定记录。机面零改——封的是被评审过的实物。
- **const v0.3 · R-7 役代号编排纪律**（law-01 役）：大役语义代号领题
  （语义字 + 役内序号，每役自 -01 重起、同族追加顺号、序号不跨族比较）；
  入库笔以代号领题；卷务与悬面不入序列；现役序列 seed / demo / seal +
  拍链 lex / step / ledger / wrap / emit / rdf（序列账住本地 todo）。
- **说话者律回灌**（2026-12-27 用户令「回灌到 wuxing/spec.md」）：spec
  v0.1→v0.2 增 §六 车道与说话者——车道按**判权**三分非基板三分（LLM 住
  Agent 车、tool 不入车道住效应面）；**说话者轮换皆 caller，机器恒
  callee——LLM 永远是说话者，不是回执器**（阳面按发起者 / 阴面按执行者
  各贴车道）；Lane 三值闭集即拒表。承 B-15 / 化@5 四权分置；w5:1 协议面
  零改。
- **`sched` + `sched_toml`（lex-01 役）**：调度器方言立形——TOML 真源 →
  strict 适配（拒未知键〔B-12 方言层〕/ 车道闭集拒表〔tool:\* / llm 拒收〕
  / 四族别名归一经 `w5.alias_table`）→ `MachineSpec` 类型化机；验证器四门
  （着色 / 单调〔藏出臂白名单 = 藏自环 / 生〕/ 车道〔收臂恒 human、
  decider 拒表〕/ 良构〔词表成员 + 名引用格律 + 钉版〕）全量报不短路、
  issue 按（门，码，明细）排序恒稳；moon.mod 首笔第三方 import
  （`toml@0.5.0`，只进适配层——`w5` / `sched` 内核零第三方）；15 罐（黄金
  正控 = 化@6 v1 字段全表落回归资产 + 四门负控逐条）。
- **机芯 `step`（step-01 役）**：换相枪机四铁律落码——①纯函数（无 IO /
  无时钟〔HLC `now` 宿主供〕/ 无 LLM，守卫真值宿主纯回调）；②车道核验 =
  第二层拒表（`Ev.lane` 须等于臂 lane，`LaneMismatch`）；③换相臂发射即
  记账——quads 自动产，token 出处三分（相位 + p 恒表供〔目标态 SPO 槽〕/
  s·o 事件供〔注入优先〕/ HLC + lane 机器盖）；④回放确定性（声明序首臂
  命中，同输入同输出）。化轮律（B-17）：换相入化归零、`exit.diverge`
  自环 +1、轮尽拒续轮而收敛出口恒开（`RoundBudget` escape hatch）。良构
  门增腿：SPO 谓词须 ∈ `vocab.predicates`（B-14 增腿 / B-13 五律⑤）。
  拒表五形 `NoArm / LaneMismatch / GuardBlocked / RoundBudget /
  UnknownState`——机器不开口，只报。罐 +7（卷宗评审机 fixture 八臂全历：
  时序全历 / 车道 / 查表 / 守卫 / 轮预算 / token 三分组装 / 回放守恒），
  全仓 31 罐四后端绿。
- **账 `Ledger`（ledger-01 役）**：阴阳两流 append-only——阳流 `quads`
  （机行，`record_quad`）+ 阴流 `outcomes`（宿主装饰器回注，
  `record_outcome`）；**配对不合流**（阴.s = 阳_效应引用 join 键，
  provenance 不糊）；**旁门无枪机**（record_outcome 无机无态参数——物理
  摸不到臂与态）；阴 token = `(HLC, 执行者 lane, 当时相位, s=效应引用,
  p∈注族, o={status, evidence_ref, metrics})`——注族闭集
  executed/failed/skipped/evidenced（B-16 谓词分族）、status 采 USA 四值
  闭集 Ack/Nak/Stall/Snderr（B-18）、骨肉分离（evidence_ref 只携引用）、
  结果 = 主张非真理。派生视图三面：`subject_phase`（状态恒派生——主体
  当前相位 = 末枚阳 token）、`monotone_violations`（per-subject 单调薄
  校，藏→生卷代 carve-out 合法——step 账恒净，手工导入流才需门）、
  `yin_cells`（阴格 = `group_by(阳_ref)`：末阴标终局 / 轮数（执行轮
  1:N 扇形）/ 各轮 lane 留痕——恒派生不落账，聚合落账禁）。罐 +7（step
  全历落账对拍 / 新卷代新主体〔s 注入〕/ 薄校正负控 + carve-out / 旁门
  不扰阳折 + 良构拒因 / 两流不合流 / 阴格扇形换 lane / 视图两折恒等），
  全仓 38 罐四后端绿。
- **拍一封段（wrap-01 役）**：薄壳 `sched_run`（run / run_toml——load →
  step 逐拍 → 阳流入账一次调用；拒不中断逐拍记录；RunOutcome 全等可断
  言 = 回放守恒直传；**零新权**：无 IO / 无时钟 / 无 LLM，阴流不越权代
  回注）+ 范本示例 `examples/dossier_machine`（化@5 时序例全链：TOML 过
  门 → 薄壳走拍〔含轮尽拒 / 人判 / 机钉 / 藏自环 / 卷代回生〕→ 效应
  执行面回注〔RecordingDecorator 模拟：Nak×2 重试扇形 → Ack 终局换
  machine lane〕→ 派生视图〔subject_phase 末枚 / 单调薄校 / 阴格 执行者
  链 agent→agent→machine〕）。**文档封段**：spec v0.2→v0.3 增 §七 调度器
  机面——**B-1..B-18 十八裁入册**（四权分置 / 方言 v1 与四门 / token
  本体 / 阴阳账 / USA 承接 / 裁定台账含码面落点；原血统章顺移 §八）；
  const v0.3→v0.4 增 **R-8 机不自发起 · LLM 不进机芯**（枪机恒在库、
  LLM 两坐皆在 step 外、step 恒纯——回放确定性 = 卷账可信的根）。罐 +4
  （薄壳批量走拍 / 拒不中断 / 一站 Err / RunOutcome 全等），全仓 42 罐
  四后端绿。
- **发射器 `sched_gen`（emit-01 役，拍二）**：表→码之「化」三面——
  `emit_toml`（MachineSpec → 规范 TOML：段序固定 / 状态键**真字典序**
  〔MoonBit 串序长度优先非字典序，手工比码点〕/ lane 恒显式 / 缺席槽
  不发、字节恒稳）、`canonicalize`（String→String 一站规范形，只管形
  不管律）、`emit_code`（gen 面 typed 镜像 = 编译期第二道静态门 + stubs
  面回调骨架独立文件再生不覆写——gen 宪法 3 两界物理分离）。黄金门三钉：
  结构同构（parse∘emit∘parse ≡ parse）/ canonical 字节钉（105 行入册）/
  幂等（canonicalize² ≡ canonicalize）。罐 +6（EG1–EG6：同构 / 字节钉 /
  幂等 / 两面分离 / 发射确定性 / 转义面往返），全仓 48 罐四后端绿。
  〔补记：emit-01 入库笔漏落本条，rdf-01 役同笔补——提交说明与盘面
  对账时勘出。〕
- **TTL 投影 `sched_ttl`（rdf-01 役，拍三·「藏」而出）**：卷账 → 标准
  Turtle 缝（B-11：自持薄发射器 / 缝 = 标准 `.ttl` / 消费归 bitbang8 语义
  网家族——写不欠解析，当 oracle 不当引擎）。`emit_ttl` 纯函数（Ledger →
  String，字节恒稳，零第三方）：命名空间 `urn:w5:1:`（协议钉版即命名
  空间）；**词汇头闭集线序钉**——四列表 phases / lanes / annotations /
  statuses，USA 线序 ack→nak→stall→snderr 钉死在缝上（B-18 收编：
  wuxing 只钉序不释义，echo / 流式不进门）；annotations 自 `@sched`
  数据表投影（词表即数据）。token 节 = RDF 空节点（跨文档零假合并）：
  阳流 Transition + 阴流 Outcome 各一节，六字段守恒（HLC 三槽 ms /
  counter / actor 逐槽——消费方可 ORDER BY 排卷序）；s/p/o 编码为 w5:
  IRI 保 join 面（ASCII 不安全字符 %XX 单射编码，非 ASCII 直落）；骨肉
  分离——evidence / metrics 恒字面量不入 join 面；两流不合流（阳段前
  阴段后，join 键 阴.s 落 IRI 位，配对归消费方 SPARQL）；append 序即
  发射序（追加序是信息，投影不折叠——阴格派生不落账在缝上同律）。
  罐 +6（TT1–TT6：黄金字节钉 35 行 / 确定性 + 空账正形 / 编码面单射 +
  CJK 直落 / 两流形状分离 / 线序钉 + annotations 单源 / append 序），
  全仓 54 罐四后端绿。spec v0.4：§7 台账 B-3 / B-11 / B-18 落码位回填
  ——**B-1..B-18 十八裁码面全落，调度器家族三拍毕**。
