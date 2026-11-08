# 标准局真实商品经济候选 · 本机交付记录（2026-10-04）

这是同一可玩工程中的显式新局选项，未替换默认标准经济，也不表示发布、商品化完成或玩家乐趣已经验收。教学五关及既有标准规则保留。此记录区分当前源验证与冻结历史结果。

## 启动与操作

工程：D:\ss-v076-generation9-platform-qualification-7a2e10c7-001。
正式主场景：res://scenes/main.tscn（V075RuntimeComposition + V075SampleGameScreen）。
启动器：同目录 Launch Local Playtest.cmd；桌面快捷方式为 C:\Users\Administrator\OneDrive\Desktop\太空辛迪加·试玩.lnk。

从菜单选择“标准局·真实商品经济（候选）”，或在新局设置的经济模式中显式选择候选模式。普通新局默认仍为旧标准经济。可复现配置为6人、16区、STANDARD、BALANCED、seed 900626764；正常初始现金24、资产0。候选不支持中途存档、读取或继续，相关入口隐藏/禁用。

先领取可见商品，在同区域建立匹配行业的Starter工厂/市场并配置商品，观察实际生产、库存和消费销售。普通牌现金购买后进入弃牌堆，需经DBG抽回手牌，再按原费用和合法目标出牌。右键详情可用滚轮读全文；详情覆盖部分手牌，关闭后继续行动。不要把GDP看作现金或直接判胜分数。

本轮真实对局购买仓库的时间链是：第1批现金购买→第2批DBG抽回→第3批手牌可见→后续合法支付资产/行动槽建造。实际收货但未形成仓库销售，是保留的策略反例，不据此称仓库净利润、优势或全功能已证明。

终局仍由原标准规则在完整大轮后重验。本配置阈值12，胜者按设施、资产、座位比较。关闭结果、返回正常菜单、选择普通新局后重新开始；实际重开验证通过正常种子输入选了900626765，并确认新Main/Flow/Owner及Legacy经济无旧Native Core、会话或DTO。没有声称同种子重开的match id唯一性。

## 实装与规则边界

新增显式候选请求合同，并在既有Application Flow / Runtime Owner接入现有Native商品Core、Profile、WorldTick和AI路径。默认缺省/legacy路径保持；候选与chapter参数混用被拒绝。内部setup使用封闭且类型验证的三字段合同；不能把它宣称为全部标准局参数的封闭schema。

玩家商品反馈仅显示自己的合法DTO，按有界刷新更新。卡牌详情使用Profile真实产销速率（候选60/120/180，旧标准显示10），完整内容滚动可读；匿名、未知身份及私有载荷不因预览公开。没有修改卡效、仓库倍率、经济速度、卡池、AI策略或胜利阈值。

正常演出路径原先被过期源码绑定值拒绝，本轮只更新Screen及Public Action Arrangement的受保护绑定元数据。原并行能力、逐事件顺序、FIFO/ACK、费用、隐私、演出时长和终局等待规则均保留。新进程实际源码与磁盘一致，不能用仍缓存旧Script.source_code的编辑器对象证明当前源码。

测试驱动另修复了正常结算关闭动作：等待真实900ms进场Tween结束及同按钮稳定真实hover，然后调用原Input.parse_input_event点击。250记录实际mouse down/up各1、pressed 1；没有调用按钮回调、强制结束Tween或注入玩法状态。

生产修改路径（8个）：
- scripts/v076/economy/v076_standard_commodity_candidate_contract.gd
- scripts/v075_runtime/v075_application_flow.gd
- scripts/v075_runtime/v075_runtime_owner.gd
- scripts/ui/v075/v075_sample_game_screen.gd
- scripts/runtime/menu_lifecycle_application_flow_controller.gd
- scenes/ui/v075/V075SampleGameScreen.tscn
- scripts/ui/v076/v076_candidate_commodity_player_text.gd
- scripts/ui/v075/v075_public_action_arrangement.gd

## 当前实测

证据根目录：E:\SpaceSyndicateData\evidence\ae850e00e6a28132\loop-meaning-20261004。

- 250：standard-native-natural-r8-r7-6p-seed900626764-terminal-ready-250。真实Main新局、合法商品/牌获取、生产销售、仓库支付、6个完整批次、标准终局、正常菜单重开。103/103，282.737秒（driver280065ms），0脚本错误/诊断。scope=production_sales_payment_terminal_with_warehouse_counterexample；fullCandidate=false。无像素采集、无直接玩法命令、无状态注入。
- 251/252：standard-mode-gui-r6-current241-1280x800-251 与 standard-mode-gui-r6-current241-1600x960-252。各139/139，19.774/19.901秒，0诊断；共6张真实尺寸PNG，无重采样。验证入口、模式隔离、自己可见商品名称/正文滚动/关闭及Legacy显示。root实际查看两张详情图；正文下部需滚轮，详情仍覆盖部分手牌。
- 244：standard-native-program-binding-scene-marker-corrected-244。160/160组件项，原并行演出绑定、同区域/多区域、精确一次及负面隐私/篡改拒绝。fixture，不是自然对局/FPS。
- 237：standard-native-writer-component-actual235-237。14/14，仅实际证据封套和严格计数/损坏拒绝组件，非玩法。
- 249：standard-native-r8-r7-parse-249。当前驱动解析通过，0诊断。

250的own-readings.json是原UTF8 JSON的无损zlib-deflate-base64封套，38314B，展开311192B、上限1MiB；完整逐字节读回匹配，13数组计数保存。封套SHA256=6679307F957E7192EFAC48A0B421323415013A41E65B9C6CB569AE144A11FD45，展开SHA256=43940626AB4877FBE146E2D2EEE9A6F95DD00B5B6D3A71BDC3CCCFFB578A78ED。没有以裁剪掉旧行的证据规避输出上限。

生产选定100文件向量：E:\SpaceSyndicateData\development\20261004\standard-commodity-candidate\standard-native-binding-repair-production-source100-241.json，SHA256=80DED4947ABB3CD4A2E95E5590226257F2C7D268849B6F8D34ADC83DFED9B2AE。
250完整108路径验证向量SHA256=2703A7C05641E7BBBB26C580C5488B9A03636CA6FEC31665AF6793A5DDB5423C；251/252完整105路径向量SHA256=6F18DA86D03289EC268F280ACA33C8E6B79C9FDE7C0092E665C19A68133AF9A2。各次前后无源漂移；选定切片不代表整个仓库或资产来源证明。

235/243/246的FAIL及更早指针/输出上限FAIL均保留，不改写成PASS。246已出现真实终局窗口，但在进场Tween内点击未派发；250修正的只是测试等待，不将其当作新的游戏规则。

## 五关覆盖与尚未通过

冻结的97源五关在1600/1280均有真实教学目标、重试及E盘进度读回：C1 109/109，C2 195/193，C3 91/91，C4 98/98，C5 94/94，共1172项。C2–5的教学目标不等于标准胜负；C4军队设施破坏/撤退不等于所有单位对怪兽战斗。当前100源包含后续共享文件改动，这1172项不继承为当前源绿色，也没有重跑全章节。

军队流畅度仍未通过。冻结8人seed900626424无像素采集对照131/137：最长帧100.021→79.765ms，>33.334ms帧33→21，区间4020.742/4003.540ms。局部数据不能证明原12秒/5帧问题全部消除，不能转为FPS/视觉验收PASS。当前绑定修复和103/278组件结果也不是新帧耗时证据。本轮未启动新的性能实验或大录屏/构建。

未完项：仓库出库销售及净收益场景、完整跨实例Save/Load、流畅度、战斗窗口/阅读遮挡的全面QA、全部当前五关重验、用户主观乐趣、可分发构建/完整商业许可验收。未增新素材或费用，未上传、公开发布、push、merge或部署。所有测试使用存储门禁Small/0.25GiB、独立E盘profile与证据，隐藏离屏运行，不抢占用户输入。

Git保留同一分支及既有脏工作；HEAD c74093a01092a991562cca0d5ee89c12e364e9cf。没有reset/stash/clean/add/commit。本文件仅本机开发交付记录，不升级历史生产/人类验收状态。