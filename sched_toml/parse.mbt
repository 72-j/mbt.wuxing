// ===== wuxing/sched_toml —— 方言 TOML 适配（strict 层）=====
// B-12 两层两律的方言层：strict 拒未知键（表层错 = 编译期错，早红早
// 便宜）；协议层 w5 文卷恒容不拒（R-4）——两层不串门。相位值四族别名
// 经 @w5.alias_table 归一（复用协议核数据面，不重写）；车道值域闭集
// 拒表（tool:* / llm:* strict 拒收——spec §六）。走读次序恒定（表键
// 升序 + 数组原序），issue 序确定；全量报不短路，Err = issue 清单。

///|
/// TOML 真源 → 类型化机（strict 方言层）。Err = issue 清单（空 = 过门）
pub fn parse_spec(
  text : String,
) -> Result[@sched.MachineSpec, Array[@sched.SpecIssue]] {
  let issues : Array[@sched.SpecIssue] = []
  let built : @sched.MachineSpec? = try {
    match @toml.parse(text) {
      TomlTable(root) => Some(build_spec(root, issues))
      other => {
        issues.push({
          gate: @sched.WellFormed,
          code: "type_mismatch",
          detail: "root 须表(table)，实得 \{other.type_name()}",
        })
        None
      }
    }
  } catch {
    _ => {
      issues.push({
        gate: @sched.WellFormed,
        code: "toml_syntax",
        detail: "TOML 文法错——解析失败（适配层不吞错）",
      })
      None
    }
  }
  if issues.is_empty() {
    Ok(built.unwrap())
  } else {
    Err(issues)
  }
}

///|
/// 一站门：parse + validate 合并（消费方正门——Err 含两层 issue）
pub fn load(
  text : String,
) -> Result[@sched.MachineSpec, Array[@sched.SpecIssue]] {
  match parse_spec(text) {
    Err(issues) => Err(issues)
    Ok(spec) => {
      let issues = @sched.validate(spec)
      if issues.is_empty() {
        Ok(spec)
      } else {
        Err(issues)
      }
    }
  }
}

///|
fn build_spec(
  root : Map[String, @toml.TomlValue],
  issues : Array[@sched.SpecIssue],
) -> @sched.MachineSpec {
  check_known_keys(
    root,
    ["lifecycle", "roles", "vocab", "states", "phase", "arms"],
    "root",
    issues,
  )
  // 机头
  let lifecycle = req_table(root, "lifecycle", "root", issues)
  let protocol = req_str(lifecycle, "protocol", "lifecycle", issues, "")
  let initial = req_str(lifecycle, "initial", "lifecycle", issues, "")
  let max_open = opt_int_or(lifecycle, "max_open", "lifecycle", issues, 1)
  // 角色四槽
  let roles_t = req_table(root, "roles", "root", issues)
  let proposer = parse_role(roles_t, "proposer", issues)
  let reviewer = parse_role(roles_t, "reviewer", issues)
  let decider = parse_role(roles_t, "decider", issues)
  let archiver = parse_role(roles_t, "archiver", issues)
  // 词表三闭集
  let vocab_t = req_table(root, "vocab", "root", issues)
  let events = req_str_array(vocab_t, "events", "vocab", issues)
  let effects = req_str_array(vocab_t, "effects", "vocab", issues)
  let predicates = match opt_str_array(vocab_t, "predicates", "vocab", issues) {
    Some(list) => list
    None => [] // 拍三才消费——缺席即空
  }
  {
    protocol,
    initial,
    max_open,
    roles: { proposer, reviewer, decider, archiver, },
    vocab: { events, effects, predicates, },
    states: parse_states(root, issues),
    phases: parse_phases(root, issues),
    arms: parse_arms(root, issues),
  }
}

///|
/// 状态表：键升序走读（报告确定性）；phase 必填、四族别名归一
fn parse_states(
  root : Map[String, @toml.TomlValue],
  issues : Array[@sched.SpecIssue],
) -> Map[String, @sched.StateSpec] {
  let states : Map[String, @sched.StateSpec] = Map([])
  match root.get("states") {
    Some(TomlTable(table)) =>
      for id in sorted_keys(table) {
        let path = "states.\{id}"
        match table.get(id) {
          Some(TomlTable(inner)) => {
            check_known_keys(
              inner,
              ["phase", "spo", "entry", "hold"],
              path,
              issues,
            )
            match opt_str(inner, "phase", path, issues) {
              Some(raw) =>
                match normalize_phase(raw) {
                  Some(phase) =>
                    states.set(id, {
                      phase,
                      spo: opt_str_array(inner, "spo", path, issues),
                      entry: opt_str(inner, "entry", path, issues),
                      hold: opt_str(inner, "hold", path, issues),
                    })
                  None =>
                    issues.push({
                      gate: @sched.Coloring,
                      code: "phase_unknown",
                      detail: "\{path}.phase = \"\{raw}\"——四族别名（CJK 单字 / 数字 / 字母 / 全拼）外不识，归一经 @w5.alias_table（着色门值域）",
                    })
                }
              None => () // missing_key 已报
            }
          }
          Some(other) =>
            issues.push({
              gate: @sched.WellFormed,
              code: "type_mismatch",
              detail: "\{path} 须表(table)，实得 \{other.type_name()}",
            })
          None => ()
        }
      }
    Some(other) =>
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "states 须表(table)，实得 \{other.type_name()}",
      })
    None =>
      issues.push({
        gate: @sched.WellFormed,
        code: "missing_key",
        detail: "root 缺 states——五大段（lifecycle/roles/vocab/states/arms）皆必填",
      })
  }
  states
}

///|
/// 五相位策略段：整段可缺席（缺席即语义）；段内核心键必填
fn parse_phases(
  root : Map[String, @toml.TomlValue],
  issues : Array[@sched.SpecIssue],
) -> @sched.PhasePolicies {
  let mut sheng : @sched.ShengPolicy? = None
  let mut zhang : @sched.ZhangPolicy? = None
  let mut hua : @sched.HuaPolicy? = None
  let mut shou : @sched.ShouPolicy? = None
  let mut cang : @sched.CangPolicy? = None
  match root.get("phase") {
    Some(TomlTable(table)) => {
      check_known_keys(
        table,
        ["sheng", "zhang", "hua", "shou", "cang"],
        "phase",
        issues,
      )
      match opt_table(table, "sheng", "phase", issues) {
        Some(t) => {
          check_known_keys(t, ["ac"], "phase.sheng", issues)
          sheng = Some({ ac: req_str_array(t, "ac", "phase.sheng", issues), })
        }
        None => ()
      }
      match opt_table(table, "zhang", "phase", issues) {
        Some(t) => {
          check_known_keys(t, ["milestone"], "phase.zhang", issues)
          zhang = Some({
            milestone: req_str(t, "milestone", "phase.zhang", issues, ""),
          })
        }
        None => ()
      }
      match opt_table(table, "hua", "phase", issues) {
        Some(t) => {
          check_known_keys(
            t,
            ["max_rounds", "exit", "budget"],
            "phase.hua",
            issues,
          )
          let exit_t = req_table(t, "exit", "phase.hua", issues)
          check_known_keys(
            exit_t,
            ["converge", "diverge"],
            "phase.hua.exit",
            issues,
          )
          let budget_tokens = match
            opt_table(t, "budget", "phase.hua", issues) {
            Some(bt) => {
              check_known_keys(
                bt,
                ["tokens", "wall_ms"],
                "phase.hua.budget",
                issues,
              )
              opt_int_or(bt, "tokens", "phase.hua.budget", issues, 0)
            }
            None => 0 // 0 = 缺席（宿主填数）
          }
          let budget_wall_ms = match
            opt_table(t, "budget", "phase.hua", issues) {
            Some(bt) => opt_int_or(bt, "wall_ms", "phase.hua.budget", issues, 0)
            None => 0
          }
          hua = Some({
            max_rounds: opt_int_or(t, "max_rounds", "phase.hua", issues, 0),
            exit_converge: req_str(
              exit_t, "converge", "phase.hua.exit", issues, "",
            ),
            exit_diverge: req_str(
              exit_t, "diverge", "phase.hua.exit", issues, "",
            ),
            budget_tokens,
            budget_wall_ms,
          })
        }
        None => ()
      }
      match opt_table(table, "shou", "phase", issues) {
        Some(t) => {
          check_known_keys(t, ["checkpoint", "lexicon"], "phase.shou", issues)
          shou = Some({
            checkpoint: req_str(t, "checkpoint", "phase.shou", issues, ""),
            lexicon: req_str_array(t, "lexicon", "phase.shou", issues),
          })
        }
        None => ()
      }
      match opt_table(table, "cang", "phase", issues) {
        Some(t) => {
          check_known_keys(t, ["pin", "archive"], "phase.cang", issues)
          let pin_protocol = match opt_table(t, "pin", "phase.cang", issues) {
            Some(pt) => {
              check_known_keys(pt, ["protocol"], "phase.cang.pin", issues)
              req_str(pt, "protocol", "phase.cang.pin", issues, "")
            }
            None => ""
          }
          cang = Some({
            pin_protocol,
            archive: req_str_array(t, "archive", "phase.cang", issues),
          })
        }
        None => ()
      }
    }
    Some(other) =>
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "phase 须表(table)，实得 \{other.type_name()}",
      })
    None => () // 整段缺席即语义（五策略全 None）
  }
  { sheng, zhang, hua, shou, cang, }
}

///|
/// 臂表：数组原序走读；lane 缺省 agent（化@6），guard 落 guard_name
/// （保留字避让——TOML 键名原样）
fn parse_arms(
  root : Map[String, @toml.TomlValue],
  issues : Array[@sched.SpecIssue],
) -> Array[@sched.ArmSpec] {
  let arms : Array[@sched.ArmSpec] = []
  match root.get("arms") {
    Some(TomlArray(items)) =>
      for index, item in items {
        let path = "arms[\{index}]"
        match item {
          TomlTable(row) => {
            check_known_keys(
              row,
              ["from", "to", "event", "lane", "guard", "action", "effects"],
              path,
              issues,
            )
            let lane : @sched.Lane = match opt_str(row, "lane", path, issues) {
              Some(raw) =>
                match parse_lane(raw) {
                  Some(lane) => lane
                  None => {
                    issues.push({
                      gate: @sched.WellFormed,
                      code: "lane_unknown",
                      detail: "\{path}.lane = \"\{raw}\"——闭集 {agent, human, machine} 外 strict 拒收（spec §六：判权三分非基板三分）",
                    })
                    @sched.Agent
                  }
                }
              None => @sched.Agent
            } // 缺省 agent
            let effects = match opt_str_array(row, "effects", path, issues) {
              Some(list) => list
              None => []
            }
            arms.push({
              from: req_str(row, "from", path, issues, ""),
              to: req_str(row, "to", path, issues, ""),
              event: req_str(row, "event", path, issues, ""),
              lane,
              guard_name: opt_str(row, "guard", path, issues),
              action: req_str(row, "action", path, issues, ""),
              effects,
            })
          }
          other =>
            issues.push({
              gate: @sched.WellFormed,
              code: "type_mismatch",
              detail: "\{path} 须表(table)，实得 \{other.type_name()}",
            })
        }
      }
    Some(other) =>
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "arms 须表数组(array of tables)，实得 \{other.type_name()}",
      })
    None =>
      issues.push({
        gate: @sched.WellFormed,
        code: "missing_key",
        detail: "root 缺 arms——五大段（lifecycle/roles/vocab/states/arms）皆必填",
      })
  }
  arms
}

///|
/// 角色行：`lane:name` 两段（车道槽是律，名字槽是散文）
fn parse_role(
  table : Map[String, @toml.TomlValue],
  key : String,
  issues : Array[@sched.SpecIssue],
) -> @sched.Role {
  let path = "roles.\{key}"
  match table.get(key) {
    Some(TomlString(value)) => {
      let chars = value.to_array()
      let mut colon = -1
      for i, ch in chars {
        if ch == ':' {
          colon = i
          break
        }
      }
      if colon < 0 {
        issues.push({
          gate: @sched.WellFormed,
          code: "role_form",
          detail: "\{path} = \"\{value}\"——须 lane:name 两段（agent:coder 形）",
        })
        placeholder_role()
      } else {
        let lane_str = String::from_array(chars[0:colon])
        let name = String::from_array(chars[colon + 1:])
        match parse_lane(lane_str) {
          Some(lane) => { lane, name, }
          None => {
            issues.push({
              gate: @sched.WellFormed,
              code: "lane_unknown",
              detail: "\{path} 车道 \"\{lane_str}\"——闭集 {agent, human, machine} 外 strict 拒收（spec §六：LLM 住 Agent 车，tool 不入车道）",
            })
            placeholder_role()
          }
        }
      }
    }
    Some(other) => {
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "\{path} 须字符串(string)，实得 \{other.type_name()}",
      })
      placeholder_role()
    }
    None => {
      issues.push({
        gate: @sched.WellFormed,
        code: "missing_key",
        detail: "缺 \{path}——四槽（proposer/reviewer/decider/archiver）皆必填",
      })
      placeholder_role()
    }
  }
}

///|
fn placeholder_role() -> @sched.Role {
  { lane: @sched.Agent, name: "", } // 名字槽空——良构门 role_name_red 再报
}

///|
/// 车道值域闭集（spec §六）
fn parse_lane(s : String) -> @sched.Lane? {
  if s == "agent" {
    Some(@sched.Agent)
  } else if s == "human" {
    Some(@sched.Human)
  } else if s == "machine" {
    Some(@sched.Machine)
  } else {
    None
  }
}

///|
/// 相位归一：ASCII 大写折小写（同 w5/mark.mbt 手法）后整值匹配
/// @w5.alias_table（四族别名 → 正典相位；长双读 zhang/chang 兼收随表）
fn normalize_phase(value : String) -> @w5.Phase? {
  let chars = value.to_array()
  let lowered : Array[Char] = []
  for ch in chars {
    if ch.is_ascii_uppercase() {
      lowered.push(ch.to_ascii_lowercase())
    } else {
      lowered.push(ch)
    }
  }
  let head = String::from_array(lowered)
  for entry in @w5.alias_table {
    let (token, phase) = entry
    if head == token {
      return Some(phase)
    }
  }
  None
}

// ===== 取值小工具（非 raise——全量积累，issue 即数据）=====

///|
fn opt_table(
  table : Map[String, @toml.TomlValue],
  key : String,
  path : String,
  issues : Array[@sched.SpecIssue],
) -> Map[String, @toml.TomlValue]? {
  match table.get(key) {
    Some(TomlTable(inner)) => Some(inner)
    Some(other) => {
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "\{path}.\{key} 须表(table)，实得 \{other.type_name()}",
      })
      None
    }
    None => None
  }
}

///|
fn req_table(
  table : Map[String, @toml.TomlValue],
  key : String,
  path : String,
  issues : Array[@sched.SpecIssue],
) -> Map[String, @toml.TomlValue] {
  match opt_table(table, key, path, issues) {
    Some(inner) => inner
    None => {
      if !table.contains(key) {
        issues.push({
          gate: @sched.WellFormed,
          code: "missing_key",
          detail: "缺 \{path}.\{key}",
        })
      }
      Map([])
    }
  }
}

///|
fn opt_str(
  table : Map[String, @toml.TomlValue],
  key : String,
  path : String,
  issues : Array[@sched.SpecIssue],
) -> String? {
  match table.get(key) {
    Some(TomlString(value)) => Some(value)
    Some(other) => {
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "\{path}.\{key} 须字符串(string)，实得 \{other.type_name()}",
      })
      None
    }
    None => None
  }
}

///|
fn req_str(
  table : Map[String, @toml.TomlValue],
  key : String,
  path : String,
  issues : Array[@sched.SpecIssue],
  default : String,
) -> String {
  match opt_str(table, key, path, issues) {
    Some(value) => value
    None => {
      if !table.contains(key) {
        issues.push({
          gate: @sched.WellFormed,
          code: "missing_key",
          detail: "缺 \{path}.\{key}",
        })
      }
      default
    }
  }
}

///|
fn opt_int_or(
  table : Map[String, @toml.TomlValue],
  key : String,
  path : String,
  issues : Array[@sched.SpecIssue],
  default : Int32,
) -> Int32 {
  match table.get(key) {
    Some(TomlInteger(value)) => value.to_int()
    Some(other) => {
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "\{path}.\{key} 须整数(integer)，实得 \{other.type_name()}",
      })
      default
    }
    None => default
  }
}

///|
fn opt_str_array(
  table : Map[String, @toml.TomlValue],
  key : String,
  path : String,
  issues : Array[@sched.SpecIssue],
) -> Array[String]? {
  match table.get(key) {
    Some(TomlArray(items)) => {
      let values : Array[String] = []
      for index, item in items {
        match item {
          TomlString(value) => values.push(value)
          other =>
            issues.push({
              gate: @sched.WellFormed,
              code: "type_mismatch",
              detail: "\{path}.\{key}[\{index}] 须字符串(string)，实得 \{other.type_name()}",
            })
        }
      }
      Some(values)
    }
    Some(other) => {
      issues.push({
        gate: @sched.WellFormed,
        code: "type_mismatch",
        detail: "\{path}.\{key} 须字符串数组(array)，实得 \{other.type_name()}",
      })
      None
    }
    None => None
  }
}

///|
fn req_str_array(
  table : Map[String, @toml.TomlValue],
  key : String,
  path : String,
  issues : Array[@sched.SpecIssue],
) -> Array[String] {
  match opt_str_array(table, key, path, issues) {
    Some(list) => list
    None => {
      if !table.contains(key) {
        issues.push({
          gate: @sched.WellFormed,
          code: "missing_key",
          detail: "缺 \{path}.\{key}",
        })
      }
      []
    }
  }
}

///|
/// strict 拒未知键（B-12 方言层——表层错早红早便宜）
fn check_known_keys(
  table : Map[String, @toml.TomlValue],
  known : Array[String],
  path : String,
  issues : Array[@sched.SpecIssue],
) -> Unit {
  for key in sorted_keys(table) {
    if !known.contains(key) {
      issues.push({
        gate: @sched.WellFormed,
        code: "unknown_key",
        detail: "\{path}.\{key}——方言 v1 无此键（strict 拒未知键，B-12；B-5：model / prompt 恒不入方言）",
      })
    }
  }
}

///|
/// Map 键升序快照（迭代序未指明——适配层自定序，报告确定性）
fn sorted_keys(map : Map[String, @toml.TomlValue]) -> Array[String] {
  let keys : Array[String] = []
  for k in map.keys() {
    keys.push(k)
  }
  for i in 1..<keys.length() {
    let key = keys[i]
    let mut j = i - 1
    while j >= 0 && keys[j] > key {
      keys[j + 1] = keys[j]
      j = j - 1
    }
    keys[j + 1] = key
  }
  keys
}
