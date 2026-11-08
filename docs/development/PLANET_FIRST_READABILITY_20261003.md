# 星球优先阅读修复试玩记录（2026-10-03 UTC）

本轮完成正式入口的局部操作、阅读修复。关卡目标、费用、牌效、批次终局和隐私规则保持现行实现；没有扩第六关、角色或素材，也未发布。

## 启动与操作

双击 D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Local Playtest.cmd。
现有桌面快捷方式：C:\Users\Administrator\OneDrive\Desktop\太空辛迪加·试玩.lnk。
正式入口仍为 res://scenes/main.tscn。启动器先用原布局，点击顶栏“星球优先”启用；“原布局”恢复。

菜单→教学关卡→第一章“从零建造”→开始→星球优先。
点击顶部章节名称展开/收起完整目标。自己手牌和当前可见供牌可右键查看全文；滚轮读到底，关闭/Esc返回。详情区限制在手牌区域，避开地图目标与确认按钮。供牌详情分别列出购买现金与打出资产费。
左键购买、选牌、拖到合法目标、确认、锁定提交均沿用原链路。地图缩放到上限后继续滚轮进入聚焦，打开的读卡详情会关闭；Esc或可见返回按钮精确返回原相机。
第一关用免费Starter建造、完成完整批次，结果返回章节后保存进度；第二关继续购买→弃牌→洗牌抽回→付费建造。

## 本轮实装

- 原跨供牌/星球/目标区的300×208教学框改成顶部400×34章节入口；展开最多400×220，复用原目标Label和结束练习按钮。聚焦只隐藏新UI模块，章节Coordinator继续拥有原HUD显隐。模块为可编辑的独立tscn。
- 六资源加中文名14px、可用/上限16px；原六槽、预留锁和刷新提示保留同实例。实际最小高度41px，关闭候选恢复20px。
- 缩手牌名称14px、费用/状态12px。116px尺寸优先显示名称/费用/合法状态，全文通过授权tooltip和16px滚动详情；竖供牌名称14px、费用/状态12px。
- 供牌右键按点击时本玩家own_segment_items重新授权；仅这个可见条目读取现有卡牌玩家文本。匿名公共牌背不通过这个定义查找链，正文不输出source ID。
- 购买现金报价用已有当前玩家授权报价链；权威快照不被UI字段改写。
- 修复TableArea透明背景拦截供牌点击，以及top_level候选详情被底层手牌截走滚轮。
- 详情监听自己的HandScroll可见性；隐藏时只关闭自身，避免旧回调关闭新详情。旧profile不加入这项监听。
- 同值卡面profile只同步标记，避免无意义重建；候选关闭恢复原卡字体、资源节点、章节父节点/样式/位置。
- 启动器显式设置V076_SINGLE_EMBEDDED_PLANET_PAYLOAD=0、V076_BOUNDED_PUBLIC_RAIL_RENDER=0；未验收性能候选保持关闭。星球优先通过按钮主动启用。

## 正式Main最新证据

553（1280×800）：109/109 PASS，runner19.471s，驱动墙钟16938ms。
554（1600×960）：109/109 PASS，runner19.868s，驱动墙钟17380ms。
两次均原96＋新增13，ScriptError/diagnostic均0。各84个选定源码前后一致且两次相同，不代表全代码历史provenance验收。
真实链路：右键查看当前本方供牌/手牌→16px全文滚动到底→关闭→地图正常滚轮聚焦关闭已有详情→Esc/可见返回精确恢复camera与几何→切回原布局恢复资源、字体与HUD→重启当前候选→真实拖牌/合法目标/确认→Starter建造→完整公共批次→E盘进度保存→fresh Main读取进度→章节和正常新局操作恢复。
证据根：E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930。
最终目录：readability-final-1280-553、readability-final-1600-554；每目录有manifest.json、source-before/after.json、原始stdout/stderr/godot日志和6张PNG。
总表：readability-553-554-final-summary-v2.json。v1生成摘要缺result_json引用，保留；v2仅补确切路径。
实际已查看最终聚焦图与手牌详情图，并查看此前552主界面/551目标展开；这只是静态审视，仍保留visual_acceptance=false。
只读66源绑定预检all_matched=true，未启动军队性能回归。

每次各6张真实Hidden viewport静态PNG，包含原布局、星球优先、聚焦、通关结果、手牌详情和目标展开。没有录屏、FPS、完整视觉验收、Human Green或production_green结论。输入是隔离窗口内真实Godot鼠键事件，没有直接游戏指令、状态注入或运行中资源/手牌作弊。

此前5511280/5521600各108/108、ScriptError/diagnostic0、83源码前后一致，属于场景化和聚焦详情边界修复前检查点。
544修改前96/96、545初步实装原96/96保留；546解析失败、547/548透明背景拦截、549详情滚轮拦截、550有界滚动预算不足的失败证据保留，不改写成PASS。
原196608B报告上限保持。仅新增详情滚动日志压缩为首尾与数量/范围；每个实际滚轮仍断言GUI收到一次，原96项证据不删。最终新增13项可读性/聚焦边界。

## 五关覆盖与未完成项

| 关卡 | 历史1600×960 | 历史1280×800 | 覆盖 |
|---|---|---|---|
| 从零建造 | 004：69/69 | 005：69/69 | Starter完整批次、保存、再次通关 |
| 购买与资源建造 | 010：40/40 | 011：40/40 | 购买→弃牌→第3批抽回→第4批支付建造 |
| 孪星兽栏 | 018：60/60 | 019：60/60 | 两家族真实购买/抽回/部署，重试新局、标准模式隔离 |
| 军队与设施攻防 | 051：70/70 | 058：70/70 | 私军队攻击/损伤/撤退，结果后公共行动恢复 |
| 群岛经济与兽栏 | 061：69/69 | 062：69/69 | 跨区设施、同色付费怪兽，结果后公共行动恢复 |

原十个manifest实际存在PASS、failures=[]，合计616。首关独立进程保存回读006为20/20；第四关073/112私军队与非空公共批次重叠各80/80。
这些是历史源码证据，没有当前源码前后SHA矩阵，不能称最新五关统一验收。本轮仅第一章和布局/阅读用最新源码重验。第三至第五关重试新局/保存通过，第二次完整通关未跑。
仓库默认异步5261280/5271600各133/133，优先于旧附件的同步129检查点；仍未证明同起点手动仓库反事实策略。

军队严重卡顿保持FAIL。此前无像素524ON/525OFF实测军队最大draw间隔164.151/165.324ms；公共卡轨局部observer211.798→88.638ms，但私技能最大draw359.520→337.472ms，整体不足以通过流畅度。两边仍各2项窗口生命周期失败，不删除生产必需投影、隐私验证或逐事件结算来换帧数。
本轮不运行性能ON对照，也不宣称阅读修复改善FPS。重复embedded地图候选仍未实测；完整隐藏战斗恢复/窗口固定重开、真实军队选牌、严重长帧、全部牌面人工阅读、第三至第五关再次通关和最新五关统一矩阵继续未完成。

本轮没有新上传或新视频；新画面保留在E盘。旧Library libfile_74cbcfdff8308191a5dfac84902b568f仅含此前试玩指南和六张旧静态画面。
源码通过实际MCP写入、完整字节读回；原有未提交工作保留，未commit/push/merge/deploy。可玩候选不等于商品化或乐趣验收通过。

## 修改文件与保护范围

本轮产品/UI：scripts/CardUI.gd、scripts/ui/v074/v074_asset_pip_group.gd、scripts/ui/v075/v075_sample_game_screen.gd、scripts/ui/v076/v076_expanded_playfield_layout.gd、scripts/ui/v076/v076_vertical_supply_rail_layout.gd、scripts/ui/v076/v076_readable_card_detail.gd、scripts/v076/chapter/v076_chapter_coordinator.gd。
新增布局脚本和可编辑场景：scripts/ui/v076/v076_chapter_goal_readable_layout.gd、scenes/ui/v076/v076_chapter_goal_readable_layout.tscn。
启动/QA：tools/launch_local_playtest.ps1、tests/v076_natural_planet_first_layout_capture.gd。
源码绑定：scripts/ui/v075/v075_public_action_arrangement.gd仅更新Screen自摘要引用；tests/v076_natural_pending_ack_capture.gd、tests/v076_natural_kernel_failfast_diagnostic.gd、tools/run_natural_army_mode_sections_pair.ps1只更新既有固定数量SHA绑定。Batch/Adapter摘要当前未变化，最终刷新未重复写这些文件。
文档：本文件、PLANET_FIRST_PLAYTEST_20261003.md、PLAYTEST_CURRENT_STATUS_20261003.md和development_log.md。原记录追加保留。
D盘既有dirty工程、E盘历史证据和独立玩家存档未回退或清理；MCP仍为原PID53276、23207，实际项目身份17151af3e3831ae9、Main编辑器未在play。所有本轮运行隐藏离屏，未抢桌面鼠键。
