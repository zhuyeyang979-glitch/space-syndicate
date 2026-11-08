# 本机经济整局存档候选：327 / 328 实际续局验收

2026-10-05 UTC。有限本机候选通过；不是默认模式切换、通用存档、性能或发布验收。

已实际完成：6人、16区、BALANCED / STANDARD、seed 900626764、1280×800、Compatibility/OpenGL3。继承正式 Main 的候选用真实菜单、购买、DBG抽回、支付与商品操作完成五批，在第六批本人未锁定处点击“保存局面”，正常退出进程。另一独立进程用原 Task profile 点击“读取存档”，原队列锁定并完整结算第六批，完成原标准终局，正常新局进入原 scenes/main.tscn / Legacy 经济。

- Capture327：94/94，197.573秒，PID 39576；Reader328：29/29，73.664秒，PID 38472。两轮退出0、completion marker真实出现、脚本与运行诊断均0。
- 保存与恢复时 Owner 20区段均 typed_bytes_equal，Kernel、Flow一致；库存1541 quanta、现金23、已完成工业GDP 13100 milli、原本人队列3条一致。Kernel tick677与Core world tick494分别保留，不混用。
- 续批28行动/28回执原序一一匹配，每身份唯一；包括按规则失效/等待的结果，并非声称28行动全部成功。资产刷新1次，终局 settlement/presentation/public log各1次，正常新局重新生成Main/Flow/Owner、无Native Core/Bridge/Session。
- 原存档5,012,784字节，SHA256 0971699E126BE9396F0646CF283F7AD38952294192608F76F6BB3317EFFEA41F；读取前后相同，未复制或重置profile。
- 普通证据不包含原始bundle或对手私有权威。Reader的暂停捕获仅增加1个非财务checkpoint capability cache记录，已显式声明；费用、时间、本人队列与DBG无变化。

启动与操作：

1. 本机双击 D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Native Save Candidate.cmd。它打开独立的 res://scenes/candidates/V076NativeEconomicSaveMain.tscn，继承正式 Main；未给默认入口或桌面快捷方式替换目标。
2. 新局选择“商品链候选”；可按上述6人、16区、种子试玩。继续使用原Starter、免费领商品、生产/消费和购买规则。普通仓库仍现金买入弃牌堆，经DBG抽回后支付资产建造，不送手牌或资源。本次真实链为买入第1批、抽回第2批、第3批首次可见、支付建造第5批，随后存档。
3. 尚未锁定的行动阶段点右上“保存局面”。安全Tick结束后保存并暂停；等待中文成功提示再关闭。
4. 重新打开同一候选入口，尚未开新局时点“读取存档”。读取校验成功后自动返回牌桌并保持暂停；已排的行动、已锁AI、费用/GDP快照与目标保留，不必重新购买或排队。
5. 使用原“锁定”和速度按钮继续。终局后的普通“新局”返回默认标准Main；若再次需要候选存档功能，关闭并重启单独候选入口。
6. 玩家候选的持续profile为 E:\SpaceSyndicateData\profiles\ae850e00e6a28132\native-save-candidate-playtest\roaming\Godot\app_userdata\太空辛迪加\native_run_candidate\run-v1.save。验收存档在独立 validation profile；不会自动复制到玩家profile。入口按原存储门禁检查，不降低阈值。

实现和修复依据：

- Native/Acquisition/Install/Combat/Owner/Flow/FileStore/SourceGuard各自闭合保存范围。保留原锁定目标、安装预约、资产/GDP快照、隐藏顺序、DBG/RNG、AI队列、库存、设施、时钟与原终局待重验条件；不取消AI预约、不自动改靶/改模式。
- 旧整型规则Codec仍保持。Solar原生有限浮点值通过专属object-disabled、有界封装保存，保留原类型/位值及Native校验。
- deck_lifecycle_receipt_ids只有原Owner创建的固定 presentation.card_lifecycle.<64hex> → 64hex指纹映射在脱离式验证视图里合法；原状态字节与顺序不变。其他位置或不合格式仍拒绝，不放宽通用隐私约束。
- 本次实际入口缺陷：新Screen的StartOverlay默认显示；普通新局回执负责隐藏，但恢复不能重放该回执。旧Controller只关根菜单，导致锁定没有鼠标派发。候选Controller复用原StartOverlayClose的纯显示处理，在同同步栈验本体隐藏、暂停状态字节不变、速度0，再显牌桌。默认Screen未改。
- QA修正与产品修正分开记录：新局专属first_playable见证不能代替恢复完成；恢复门禁按原R3允许submission/resolving/maintenance，保留pending/FIFO/publication/隐私/遮挡/控件检查；终局仍委托冻结R8。最终Reader只检查遮罩，由产品关闭，未模拟或替用户关闭它。

当前来源：

生产manifest116（不含tests或自身）：data/v076/native_run_candidate_sources.json
SHA256 8685BA7BAD1BD5D28E7708BBCACA735DA37C8B4216520538CF7E3F96B5F4C1D3。
本次变动运行文件：scripts/v076/save/v076_native_run_save_candidate_controller.gd（4E6261051BBAB8D2BE913A187B3E65A7473CDF66F15B038614771FE87367F584）。
Reader QA：tests/v076_natural_native_whole_run_restore_settlement_candidate.gd（639E6946DF30CAFAFF8442ADF0A16EEB700CA3523C0490DA4DC2A15F04AD96D1）。
完整QA141：E:\SpaceSyndicateData\development\20261004\standard-commodity-candidate\root-native-whole-actual-QA-source141-326.json（A8915F34F4CB69D7B4D4118BD91D706F6378C0FD783576B48EB126DEFAE0D578）。
默认100生产源与原108测试父链均逐文件不变，原启动器/正式Main/桌面快捷方式保持；运行来源变化后旧317档仍按指纹拒绝，未降门禁兼容。保留所有旧FAIL与原证据，不继承为本轮PASS。

证据入口：

E:\SpaceSyndicateData\evidence\ae850e00e6a28132\loop-meaning-20261004\native-whole-run-save-qualified-327-328.json
索引SHA256 6F0955DE3DB88BE61A2D79988E7CFE95036FE7BC379BBC84AA4248DA734D2D4B。
Capture327\natural\manifest.json SHA 58B4638B32007B3D784C6BA561DF5114BFE5460DF16166C4DDE1C94BEF0CFC3C；
Reader328\natural\manifest.json SHA FB57E1F2C32B5FBE7ED03C80A3F4BB875F7598EB19FAEE29A626E7FD70313A4C。
路径完整值及guard/results/source-before-after/inputs/receipts见索引与各实际run目录。
正常GUI输入是各隐藏窗口自己的 Input.parse_input_event 路线，没有直接玩法命令、状态注入、OS鼠标键盘抢占或像素采集。

独立保留的覆盖与未完项：

五关97生产源170-v6的1600/1280两尺寸矩阵10运行、20真实完整教学目标，L1 109/109，L2 195/193，L3 91/91，L4 98/98，L5 94/94，总1172。各关包括正常重试、进度save/reload与标准模式隔离；不能继承为当前100/116来源。冻结简报 E:\SpaceSyndicateData\development\20261004\current-loop-chapters\chapter3-5\coverage\五关冻结覆盖简报_170v6_20261004.txt。

本次只验1280经济整局续档；1600当前续档、人类视觉/交互验收、通用教学/战斗/私技能历史保存、本人已锁/结算中/终局导入、同种子标准重局唯一性、仓库盈利、全卡池/24角色与乐趣均未通过。含战斗的局仍可正常玩，但候选存档拒绝超出范围；源码变动或损坏也拒绝导入，不覆盖活跃局。战斗严重卡顿/FPS仍FAIL；性能代码本轮冻结，无新改善或动态证据声明。未做新大录屏/构建、上传、外部素材、公开发布、push、merge或部署。
