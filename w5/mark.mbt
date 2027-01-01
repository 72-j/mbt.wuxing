// ===== wuxing/w5 —— 块标解析（文法）+ 块序列扫描（继承律）=====
// 文法（spec §三）：块 ::= [相位标] [@刻度] 分隔 内容；分隔 = 空白 |
// 冒号（半/全角），正典 = 单空格；刻度 = @数字。w5:2 收紧（A-2）：单
// 字母族（P/M/R/H/A）空白分隔剥夺——须 @刻度 或冒号（防英文句撞标）。
// 解析细则：行首最长匹配（全拼先于单字母）；令牌后须紧跟 @刻度 或分隔，
// 否则不作相位标（内容词误标防线）；无匹配 = 承前或无相，永不报错。
// 继承律：显式相位标 = 相位切换；无标块承前（继承最近显式相位）；
// 作用域 = 块末。

///|
/// 收块判词（二值；越出二值 = Unknown，显形不猜）
#derive(Eq, Debug)
pub(all) enum Verdict {
  Accept // 受理
  Abandon // 不收
  Unknown // 判词越出二值（封卷门显形位）
}

///|
/// 块标注结果（外包只读视图）：phase = 相位（无相块 None）；tick =
/// 相位内序刻度 @n；explicit = 显式相位标（false = 承前继承块）；
/// content = 去两端空白的内容；verdict 仅显式收块带值
pub struct Mark {
  phase : Phase?
  tick : Int32?
  explicit : Bool
  content : String
  verdict : Verdict?
}

///|
/// 显式相位标解析。恒全：无匹配 = None，永不报错（演进键：未知前缀 =
/// 无相内容）。
pub fn parse_mark(block : String) -> Mark? {
  let chars = block.to_array()
  if chars.is_empty() {
    return None
  }
  // 解析归一面：ASCII 大写折小写（CJK 不动）——字母/全拼族大小写不敏感
  let lowered : Array[Char] = []
  for ch in chars {
    if ch.is_ascii_uppercase() {
      lowered.push(ch.to_ascii_lowercase())
    } else {
      lowered.push(ch)
    }
  }
  let head = String::from_array(lowered)
  let mut hit : (Int32, Phase)? = None
  for entry in alias_table {
    let (token, phase) = entry
    if head.has_prefix(token) {
      hit = Some((token.to_array().length(), phase))
      break
    }
  }
  let (width, phase) = match hit {
    Some(found) => found
    None => return None
  }
  // A-2 收紧（w5:2）：单字母族令牌（P/M/R/H/A）行首撞英文句防线——空白
  // 分隔剥夺，只认 @刻度 或冒号；CJK / 数字 / 全拼族不受累（全拼非英文
  // 词，CJK/数字无撞句面）。判据在令牌宽 1 且首字符是 ASCII 字母。
  let single_letter = width == 1 && lowered[0] >= 'a' && lowered[0] <= 'z'
  let mut cursor = width
  let mut tick : Int32? = None
  // 刻度：@ + 1..9 位数字（@ 后无数字 = 非相位标；超 9 位防溢出同拒）
  if cursor < chars.length() && chars[cursor] == '@' {
    cursor = cursor + 1
    let digit_start = cursor
    let mut value = 0
    while cursor < chars.length() && chars[cursor].is_ascii_digit() {
      if cursor - digit_start >= 9 {
        return None
      }
      value = value * 10 + (chars[cursor].to_int() - '0'.to_int())
      cursor = cursor + 1
    }
    if cursor == digit_start {
      return None
    }
    tick = Some(value)
  }
  // 分隔守卫：令牌（或刻度）后须紧跟分隔。w5:2 单字母族的空白剥夺只辖
  // 「令牌直后」（撞句面）；@刻度后的空白是合法分隔（P@1 别名 形不受累）
  if cursor >= chars.length() {
    return None
  }
  let separator = chars[cursor]
  let space_ok = if single_letter && tick is None {
    false
  } else {
    separator.is_whitespace()
  }
  if !(space_ok || separator == ':' || separator == '\u{FF1A}') {
    return None
  }
  cursor = cursor + 1
  while cursor < chars.length() && chars[cursor].is_whitespace() {
    cursor = cursor + 1
  }
  let content = String::from_array(chars[cursor:]).trim().to_owned()
  let verdict = if phase is Shou { Some(parse_verdict(content)) } else { None }
  Some({ phase: Some(phase), tick, explicit: true, content, verdict, })
}

///|
/// 收块判词解析（二值：受理 / 不收；越出二值 = Unknown，不猜）
fn parse_verdict(content : String) -> Verdict {
  if content.has_prefix("受理") {
    Accept
  } else if content.has_prefix("不收") {
    Abandon
  } else {
    Unknown
  }
}

///|
/// 块序列扫描（继承律：显式相位标 = 相位切换；无标块承前——继承最近
/// 显式相位；卷首无标块无相）
pub fn scan(blocks : Array[String]) -> Array[Mark] {
  let marks : Array[Mark] = []
  let mut current : Phase? = None
  for block in blocks {
    match parse_mark(block) {
      Some(mark) => {
        current = mark.phase
        marks.push(mark)
      }
      None =>
        marks.push({
          phase: current,
          tick: None,
          explicit: false,
          content: block.trim().to_owned(),
          verdict: None,
        })
    }
  }
  marks
}
