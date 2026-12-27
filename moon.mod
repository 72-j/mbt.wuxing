// MoonBit module manifest — wuxing
// 定位：w5 五化标记协议的机面实现与调度器家族仓——纯文本块前缀把流程
// 相位编码进工件本体（生/长/化/收/藏 ↔ propose/grow/review/human/
// archive，过程即数据）；纯核零依赖（import 面空是纪律不是巧合）；
// 块切分归宿主，本仓只吃块文本序列。协议契约见 spec.md（w5:1 草案），
// 红线见 const.md。
// 血统：五行文化五化（生长化收藏，《素问》五运）↔ RLCR 循环；思想自家
// 沉淀（clean-room），协议草卷 = moonlineage 茗篇
// wuxing_semantic_protocol_ming（本地粗料，精馏入本仓 spec）。
// 三层定名：项目/仓 = wuxing；协议 = w5（五化标记协议）；版本钉 = w5:x。
// 安放：bitbang2 独立区（2026-12-27 用户令立仓）；remote = mbt.wuxing
// （候用户建）；首个消费方 = moonlineage（协作块编辑器）。

name = "thy1016/wuxing"

version = "0.0.1"

repository = "https://www.gitlink.org.cn/thy7/mbt.wuxing"

license = "MulanPSL-2.0"

keywords = [
  "protocol",
  "workflow",
  "lifecycle",
  "wuxing",
  "w5",
  "text",
  "state-machine",
]

description = "wuxing - the w5 five-phase markup protocol for MoonBit: process-as-data block prefixes (sheng/zhang/hua/shou/cang for propose/grow/review/decide/archive), phase scanning with inheritance, and a seal gate for document lifecycle validation."

readme = "README.md"

// 首笔第三方 import（lex-01 役）：toml 只进 sched_toml 适配层——方言核
// sched 与协议核 w5 恒零第三方依赖（R-5 纪律；六边形：核立类型，adapter
// 住解析）。钉 0.5.0 = 家族标准（moonspace / bitbang 现役同版）。
import {
  "moonbit-community/toml@0.5.0",
}
