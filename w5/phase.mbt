// ===== wuxing/w5 —— 五化标记协议机面：相位词表 + 相位标别名归一 =====
// 协议 = w5（五化标记协议；版本钉 w5:x，契约全文见 ../spec.md）：文本块
// 前缀编码流程相位——生/长/化/收/藏 ↔ propose/grow/review/human/archive。
// 过程即数据：不引 schema/JSON/frontmatter，纯文本前缀，任何编辑器可读。
// 本包 = 协议机面：词表归一（本件）/ 块标解析与继承（mark.mbt）/ 封卷门
// （gate.mbt）。纯核零依赖；解析恒全（未知前缀 = 无相内容，永不报错）。
// 块切分归宿主（编辑器块 / 段落 / 行），本包只吃块文本序列。

///|
/// 相位（声明序 = 恒序轴；生长化收藏 ↔ 木火土金水之五化）
#derive(Eq, Debug)
pub(all) enum Phase {
  Sheng // 生——提案萌发（疏泄生发；propose）
  Zhang // 长——过程本体（里程碑 @n 为其内刻度；grow）
  Hua // 化——循环中枢（评审轮次 @n，可多轮；review）
  Shou // 收——治节决断（受理/不收二值；human，人唯笔）
  Cang // 藏——藏精封固（归档钉 + 卷封；archive）
}

///|
/// 相位序号（恒序轴 1..5——封卷门「恒序无逆」的判据底座）
pub fn Phase::ordinal(self : Phase) -> Int32 {
  match self {
    Sheng => 1
    Zhang => 2
    Hua => 3
    Shou => 4
    Cang => 5
  }
}

///|
/// 相位 CJK 单字正典名（展示/发射用；四族别名见 alias_table）
pub fn Phase::cjk(self : Phase) -> String {
  match self {
    Sheng => "生"
    Zhang => "长"
    Hua => "化"
    Shou => "收"
    Cang => "藏"
  }
}

///|
/// 相位标别名表（数据面：词表即数据——增删别名 = 改表零码）。行序 =
/// 匹配序（最长匹配：全拼先于单字母，`hua:` 不取 `h`）。四族：
///   CJK 单字（正典）/ 数字 1–5（ASCII 场正典）/ 字母 P M R H A
///   （大小写不敏感）/ 中文全拼（大小写不敏感；长双读 zhang·chang
///   兼收，zhang 为正典读——本义生长 zhǎng 非 cháng）。
/// 别名集 = 兼容面不是推荐面。
pub let alias_table : Array[(String, Phase)] = [
  ("sheng", Sheng),
  ("zhang", Zhang),
  ("chang", Zhang),
  ("shou", Shou),
  ("cang", Cang),
  ("hua", Hua),
  ("生", Sheng),
  ("长", Zhang),
  ("化", Hua),
  ("收", Shou),
  ("藏", Cang),
  ("1", Sheng),
  ("2", Zhang),
  ("3", Hua),
  ("4", Shou),
  ("5", Cang),
  ("p", Sheng),
  ("m", Zhang),
  ("r", Hua),
  ("h", Shou),
  ("a", Cang),
]
