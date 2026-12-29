// ===== wuxing/sched_gen —— 发射器守恒罐（黄金门三钉）=====
//   EG1 结构同构（宪法 1）：parse∘emit∘parse ≡ parse——machine-emitted
//        与手写 TOML 结构同构由对照测试钉死，漂移即红
//   EG2 canonical 字节钉：emit 输出对拍入册黄金（字节级——发射格式即
//        契约，改动须显式过此门）
//   EG3 幂等：canonicalize∘canonicalize ≡ canonicalize；坏文恒 Err
//   EG4 表→码两面分离：gen 面 DO-NOT-EDIT / stubs 面用户领地（宪法 3），
//        回调骨架齐、两界不串联
//   EG5 发射确定性：两次发射逐字节等
//   EG6 转义面：引号 / 反斜杠往返不破
// 黑盒件引用外包型一律限定（[0025]）。

///|
/// 卷宗评审机 TOML（黄金真源——全拼相位族）
fn golden_toml() -> String {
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
/// 黄金机的已过门形
fn golden_spec() -> @sched.MachineSpec {
  match @sched_toml.parse_spec(golden_toml()) {
    Ok(spec) => spec
    Err(_) => abort("黄金真源应过 strict 门")
  }
}

///|
test "EG1 结构同构：parse∘emit∘parse ≡ parse（宪法 1 对照测试）" {
  let spec1 = golden_spec()
  let emitted = @sched_gen.emit_toml(spec1)
  match @sched_toml.parse_spec(emitted) {
    Ok(spec2) => assert_eq(spec2, spec1)
    Err(issues) => {
      for issue in issues {
        println("reparse 红：\{issue.code}")
      }
      assert_true(false)
    }
  }
}

///|
fn canonical_golden() -> String {
  let text =
    #|[lifecycle]
    #|protocol = "w5:1"
    #|initial = "draft"
    #|max_open = 1
    #|
    #|[roles]
    #|proposer = "agent:coder"
    #|reviewer = "agent:critic"
    #|decider = "human:jue"
    #|archiver = "machine:ledger"
    #|
    #|[vocab]
    #|events = ["grow", "submit", "round_done", "converge", "verdict", "seal", "rebirth", "cang_more"]
    #|effects = ["dispatch_reviewer", "notify", "emit_pin"]
    #|predicates = ["enters", "milestone", "round", "verdict", "pins"]
    #|
    #|[states.archived]
    #|phase = "cang"
    #|spo = ["doc", "pins", "w5:1"]
    #|
    #|[states.awaiting]
    #|phase = "hua"
    #|
    #|[states.deciding]
    #|phase = "shou"
    #|spo = ["task", "verdict", "pending"]
    #|
    #|[states.draft]
    #|phase = "sheng"
    #|
    #|[states.growing]
    #|phase = "zhang"
    #|spo = ["task", "milestone", "grown"]
    #|
    #|[states.reviewing]
    #|phase = "hua"
    #|spo = ["task", "enters", "review"]
    #|
    #|[phase.hua]
    #|max_rounds = 3
    #|exit.converge = "converge"
    #|exit.diverge = "round_done"
    #|budget = { tokens = 0, wall_ms = 0 }
    #|
    #|[[arms]]
    #|from = "draft"
    #|to = "growing"
    #|event = "grow"
    #|lane = "agent"
    #|guard = "payload.is_ready"
    #|action = "on_grow"
    #|
    #|[[arms]]
    #|from = "growing"
    #|to = "reviewing"
    #|event = "submit"
    #|lane = "agent"
    #|action = "on_submit"
    #|effects = ["dispatch_reviewer"]
    #|
    #|[[arms]]
    #|from = "reviewing"
    #|to = "reviewing"
    #|event = "round_done"
    #|lane = "agent"
    #|action = "on_round"
    #|
    #|[[arms]]
    #|from = "reviewing"
    #|to = "awaiting"
    #|event = "converge"
    #|lane = "agent"
    #|action = "on_converge"
    #|effects = ["notify"]
    #|
    #|[[arms]]
    #|from = "awaiting"
    #|to = "deciding"
    #|event = "verdict"
    #|lane = "human"
    #|action = "on_verdict"
    #|
    #|[[arms]]
    #|from = "deciding"
    #|to = "archived"
    #|event = "seal"
    #|lane = "machine"
    #|action = "on_seal"
    #|effects = ["emit_pin"]
    #|
    #|[[arms]]
    #|from = "archived"
    #|to = "archived"
    #|event = "cang_more"
    #|lane = "machine"
    #|action = "on_more_cang"
    #|
    #|[[arms]]
    #|from = "archived"
    #|to = "draft"
    #|event = "rebirth"
    #|lane = "machine"
    #|action = "on_rebirth"
    #|
    #|
  text
}

///|
test "EG2 canonical 字节钉：emit 输出对拍入册黄金" {
  assert_eq(@sched_gen.emit_toml(golden_spec()), canonical_golden())
}

///|
test "EG3 幂等：canonicalize∘canonicalize ≡ canonicalize；坏文恒 Err" {
  match @sched_gen.canonicalize(golden_toml()) {
    Ok(c1) =>
      match @sched_gen.canonicalize(c1) {
        Ok(c2) => assert_eq(c2, c1)
        Err(_) => assert_true(false)
      }
    Err(_) => assert_true(false)
  }
  match @sched_gen.canonicalize("not = [unclosed") {
    Ok(_) => assert_true(false)
    Err(_) => ()
  }
}

///|
test "EG4 表→码两面分离：gen 面 DO-NOT-EDIT / stubs 面用户领地" {
  let code = @sched_gen.emit_code(golden_spec(), "dossier")
  // gen 面：头注 + typed 镜像 fn + states 装配
  assert_true(code.gen.contains("DO NOT EDIT"))
  assert_true(
    code.gen.contains("pub fn dossier_spec() -> @sched.MachineSpec {"),
  )
  assert_true(code.gen.contains("states.set(\"draft\""))
  assert_true(code.gen.contains("guard_name: Some(\"payload.is_ready\")"))
  assert_true(code.gen.contains("lane: @sched.Human"))
  assert_true(!code.gen.contains("TODO")) // 生成面无填充点
  // stubs 面：用户领地——再生不覆写注记 + 八回调骨架齐
  assert_true(code.stubs.contains("再生不覆写"))
  assert_true(!code.stubs.contains("DO NOT EDIT")) // 两界不串联
  let actions = [
    "on_grow", "on_submit", "on_round", "on_converge", "on_verdict", "on_seal", "on_more_cang",
    "on_rebirth",
  ]
  for action in actions {
    assert_true(
      code.stubs.contains(
        "pub fn \{action}(cur : @sched.MachineState, ev : @sched.Ev) -> Unit {",
      ),
    )
  }
}

///|
test "EG5 发射确定性：两次发射逐字节等（canon 与 code 两面）" {
  let spec = golden_spec()
  assert_eq(@sched_gen.emit_toml(spec), @sched_gen.emit_toml(spec))
  assert_eq(
    @sched_gen.emit_code(spec, "dossier"),
    @sched_gen.emit_code(spec, "dossier"),
  )
}

///|
test "EG6 转义面：引号 / 反斜杠往返不破" {
  let text = "[lifecycle]\nprotocol = \"w5:1\"\ninitial = \"a\\\"b\\\\c\"\nmax_open = 1\n" +
    "[roles]\nproposer = \"agent:x\"\nreviewer = \"agent:y\"\ndecider = \"human:z\"\narchiver = \"machine:w\"\n" +
    "[vocab]\nevents = [\"go\"]\neffects = []\npredicates = [\"enters\"]\n" +
    "[states.s]\nphase = \"sheng\"\n" +
    "[[arms]]\nfrom = \"s\"\nto = \"s\"\nevent = \"go\"\naction = \"noop\"\n"
  let spec1 = match @sched_toml.parse_spec(text) {
    Ok(spec) => spec
    Err(_) => abort("转义面源应过门")
  }
  assert_eq(spec1.initial, "a\"b\\c")
  let emitted = @sched_gen.emit_toml(spec1)
  assert_true(emitted.contains("initial = \"a\\\"b\\\\c\""))
  match @sched_toml.parse_spec(emitted) {
    Ok(spec2) => assert_eq(spec2, spec1)
    Err(_) => assert_true(false)
  }
}
