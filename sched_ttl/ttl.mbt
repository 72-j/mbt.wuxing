// ===== wuxing/sched_ttl —— TTL 投影（拍三 rdf-01；B-11 / B-18）=====
// 「藏」而出：卷账 → 标准 Turtle 缝。正形 = emit_ttl 纯函数（化@8 判词：
// 当 oracle 不当引擎——解析与查询归消费方 bitbang8，本仓写不欠解析）。
// 命名空间 `urn:w5:1:`——协议钉版即命名空间（w5:x 升版则随升）。
// 每枚 token 一节（token 节 = RDF 空节点，六字段逐槽落属性——标准
// Turtle 无 RDF-star，语句级 provenance 以节点承；主体/谓词/客体编码为
// w5: IRI 保 join 面，骨肉〔evidence / metrics〕恒字面量——骨肉分离）。

///|
/// 相位词汇项（全拼正典——与 emit_toml 同面）
fn phase_term(phase : @w5.Phase) -> String {
  match phase {
    @w5.Sheng => "sheng"
    @w5.Zhang => "zhang"
    @w5.Hua => "hua"
    @w5.Shou => "shou"
    @w5.Cang => "cang"
  }
}

///|
/// 车道词汇项
fn lane_term(lane : @sched.Lane) -> String {
  match lane {
    @sched.Agent => "agent"
    @sched.Human => "human"
    @sched.Machine => "machine"
  }
}

///|
/// 回执状态词汇项（USA 四值闭集——线序钉在词汇头 statuses 列表，B-18）
fn status_term(status : @sched.Status) -> String {
  match status {
    @sched.Ack => "ack"
    @sched.Nak => "nak"
    @sched.Stall => "stall"
    @sched.Snderr => "snderr"
  }
}

///|
/// 串接（`, ` 分隔的发射小工具族）
fn join(parts : Array[String], sep : String) -> String {
  let buf = StringBuilder()
  let mut first = true
  for part in parts {
    if first {
      first = false
    } else {
      buf.write_object(sep)
    }
    buf.write_object(part)
  }
  buf.to_string()
}

///|
/// IRI 本地部安全字符判定（RFC 3986 unreserved + pchar 子集；非 ASCII
/// 原样过——Turtle IRIREF 容 IRI，CJK 主体可读直落）
fn is_iri_safe(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') ||
  (ch >= 'A' && ch <= 'Z') ||
  (ch >= '0' && ch <= '9') ||
  ch == '-' ||
  ch == '.' ||
  ch == '_' ||
  ch == '~' ||
  ch == ':' ||
  ch == '@' ||
  ch == '!' ||
  ch == '$' ||
  ch == '&' ||
  ch == '\'' ||
  ch == '(' ||
  ch == ')' ||
  ch == '*' ||
  ch == '+' ||
  ch == ',' ||
  ch == ';' ||
  ch == '='
}

///|
/// 十六进制数字
fn hex_digit(n : Int32) -> Char {
  let digits : Array[Char] = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F',
  ]
  digits[n]
}

///|
/// 码点按 UTF-8 百分号编码入 out（%XX 大写十六进制——编码单射，消费方可逆）
fn push_pct(out : Array[Char], cp : Int32) -> Unit {
  let bytes : Array[Int32] = []
  if cp < 0x80 {
    bytes.push(cp)
  } else if cp < 0x800 {
    bytes.push(0xC0 | (cp >> 6))
    bytes.push(0x80 | (cp & 0x3F))
  } else if cp < 0x10000 {
    bytes.push(0xE0 | (cp >> 12))
    bytes.push(0x80 | ((cp >> 6) & 0x3F))
    bytes.push(0x80 | (cp & 0x3F))
  } else {
    bytes.push(0xF0 | (cp >> 18))
    bytes.push(0x80 | ((cp >> 12) & 0x3F))
    bytes.push(0x80 | ((cp >> 6) & 0x3F))
    bytes.push(0x80 | (cp & 0x3F))
  }
  for b in bytes {
    out.push('%')
    out.push(hex_digit((b >> 4) & 0xF))
    out.push(hex_digit(b & 0xF))
  }
}

///|
/// IRI 本地部编码：ASCII 不安全字符（IRIREF 禁字符 / 控制符 / 空白 /
/// '%'——'%' 编码保单射：源串自带 %XX 不被消费方误解码）→ %XX；非
/// ASCII 原样过（Turtle IRIREF 容 IRI，CJK 直落可读）
fn iri_local(s : String) -> String {
  let out : Array[Char] = []
  for ch in s.to_array() {
    let cp = ch.to_int()
    if cp < 0x80 && !is_iri_safe(ch) {
      push_pct(out, cp)
    } else {
      out.push(ch)
    }
  }
  String::from_array(out)
}

///|
/// Turtle 字符串字面量（全转义：\\ \" \n \r \t + 其余控制符 \u00XX 大写）
fn ttl_str(s : String) -> String {
  let out : Array[Char] = ['"']
  for ch in s.to_array() {
    match ch {
      '\\' => {
        out.push('\\')
        out.push('\\')
      }
      '"' => {
        out.push('\\')
        out.push('"')
      }
      '\n' => {
        out.push('\\')
        out.push('n')
      }
      '\r' => {
        out.push('\\')
        out.push('r')
      }
      '\t' => {
        out.push('\\')
        out.push('t')
      }
      _ => {
        let cp = ch.to_int()
        if cp < 0x20 || cp == 0x7F {
          out.push('\\')
          out.push('u')
          out.push('0')
          out.push('0')
          out.push(hex_digit((cp >> 4) & 0xF))
          out.push(hex_digit(cp & 0xF))
        } else {
          out.push(ch)
        }
      }
    }
  }
  out.push('"')
  String::from_array(out)
}

///|
/// HLC 三槽行（时轴 + 作者轴合一的机器盖——ms / counter / actor 逐槽，
/// 消费方可 ORDER BY 排卷序）
fn hlc_lines(buf : StringBuilder, hlc : @sched.Hlc) -> Unit {
  buf.write_object("  w5:ms \{hlc.ms} ;\n")
  buf.write_object("  w5:counter \{hlc.counter} ;\n")
  buf.write_object("  w5:actor \{ttl_str(hlc.actor)} ;\n")
}

///|
/// 词汇头：闭集 + 线序钉（B-18——statuses 列表序 = USA 线序：ack →
/// nak → stall → snderr；wuxing 只钉序不释义，echo / 流式不进门随缝
/// 收编）。annotations 自 @sched 数据表投影——词表即数据，不复制第二份
fn vocab_block() -> String {
  let annotations : Array[String] = []
  for p in @sched.annotation_predicates {
    annotations.push("w5:\{p}")
  }
  "w5:vocab a w5:Vocabulary ;\n" +
  "  w5:phases ( w5:sheng w5:zhang w5:hua w5:shou w5:cang ) ;\n" +
  "  w5:lanes ( w5:agent w5:human w5:machine ) ;\n" +
  "  w5:annotations ( \{join(annotations, " ")} ) ;\n" +
  "  w5:statuses ( w5:ack w5:nak w5:stall w5:snderr ) .\n"
}

///|
/// 卷账 TTL 投影：Ledger → 标准 Turtle 文本（String→String 纯函数，
/// 字节恒稳——同账两投逐字节等）。文档形：前缀声明 + 词汇头（闭集
/// 线序钉）+ 阳流节群（append 序）+ 阴流节群（append 序）。两流不合流
/// ——join 键 阴.s 落 IRI 位，配对归消费方；发射器不代折（阴格恒派生
/// 不落账，缝上同律）。token 节 = 空节点：跨文档零假合并，主体 join
/// 走 w5: IRI。
pub fn emit_ttl(ledger : @sched.Ledger) -> String {
  let buf = StringBuilder()
  buf.write_object("@prefix w5: <urn:w5:1:> .\n\n")
  buf.write_object(vocab_block())
  // 阳流（迁族 token——机行，append 序即发射序）
  for token in ledger.quads {
    buf.write_object("\n[ a w5:Transition ;\n")
    hlc_lines(buf, token.block_id)
    buf.write_object("  w5:lane w5:\{lane_term(token.lane)} ;\n")
    buf.write_object("  w5:phase w5:\{phase_term(token.phase)} ;\n")
    buf.write_object("  w5:s w5:\{iri_local(token.s)} ;\n")
    buf.write_object("  w5:p w5:\{iri_local(token.p)} ;\n")
    buf.write_object("  w5:o w5:\{iri_local(token.o)} ] .\n")
  }
  // 阴流（注族 token——回执，append 序；s = 效应引用 join 键，骨肉分离：
  // evidence / metrics 恒字面量——肉不入 join 面）
  for token in ledger.outcomes {
    buf.write_object("\n[ a w5:Outcome ;\n")
    hlc_lines(buf, token.block_id)
    buf.write_object("  w5:lane w5:\{lane_term(token.lane)} ;\n")
    buf.write_object("  w5:phase w5:\{phase_term(token.phase)} ;\n")
    buf.write_object("  w5:s w5:\{iri_local(token.s)} ;\n")
    buf.write_object("  w5:p w5:\{iri_local(token.p)} ;\n")
    buf.write_object("  w5:status w5:\{status_term(token.o.status)} ;\n")
    buf.write_object("  w5:evidence \{ttl_str(token.o.evidence_ref)} ;\n")
    buf.write_object("  w5:metrics \{ttl_str(token.o.metrics)} ] .\n")
  }
  buf.to_string()
}
