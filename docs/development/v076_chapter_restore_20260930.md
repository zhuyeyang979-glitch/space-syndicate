# 2026-09-30 教学章节接入恢复记录

状态：开发中。当前新增接线已通过实际 Godot MCP 写入和完整字节回读；因用户要求存储维护期间暂停新测试、构建、录制，尚未执行新增脚本解析、首关自然运行或视觉验收。不得将本记录当作五关完成、发布、商品化或 Human Green。

## 保留与修改范围

沿用 D:/ss-v076-generation9-platform-qualification-7a2e10c7-001 的现有脏工作树。未创建平行工程，未回退、清理、移动、push、合并或发布。既有经济完整局及重开结果、桌面快捷方式和历史战斗采样附件保留。

首关新增 Catalog、ObjectiveAdapter、Progress、Coordinator、章节选择 Control/scene 和两个待运行回归脚本；修改正式 scenes/main.tscn 及现有 MenuLifecycleApplicationFlowController。军队自然输入 harness 增加一次有界维护按钮重试及原生按压记录。RuntimeOwner 对明确 facility_action_fizzled 的公开效果标题改成「设施行动未生效」，保留成功建造、升级和修复标题，不改规则结算。

## 首关暂定设计

- 4 人、6 区域、SIMPLE、BALANCED，固定 match/map seed 900626424。沿用标准十二张 Starter、五张普通手牌、六色资产为零、空设施槽、默认电脑及标准卡池。当前未施加卡池过滤、角色奖励、初始设施或资源注入。
- 目标是本人零成本 Starter 真正以 BUILD_NEW 建成至少一个工厂或市场。提交成功、公开动画、别人建成或失效回执均不算完成。
- Coordinator 只在 maintenance 的完整批次已 resolved 时读取现有 Owner 权威 batch；观察器验证 action 与 resolution receipt 的本人身份、绑定、来源、保留资产和 facility_created。公开匿名回执不用于猜出牌者。
- 教学目标独立于标准对局胜负，保留全部本批结算。完成后可继续本局，或明确返回章节选择并创建新的正式 Main 重新挑战。
- 退出当前练习有确认；自由对局的进行中菜单禁用新章节入口。终局后选择章节使用新的正式 Main，不覆盖旧世界状态。
- 完成进度仅保存到 E:/SpaceSyndicateData/profiles 下启动器提供的 user:// 配置；原有/损坏记录不删除、不覆盖。采用新增版本文件及完整回读校验。重复完成不增加 progress revision。失败不授予完成状态。

这些是用户授权下的可回改最小暂案，不称历史已批准角色能力。首关阶段不假教尚未接入的生产消费经济。

## 当前引擎缺口

正式 Main 的设施资产来源仍使用统一占用设施代理 GDP：同色同日照的工厂、市场和仓库贡献相同。Catalog 的工厂产量、市场需求/租金和仓库吞吐尚未接入这条 GDP 桥。普通购卡当前现金桥初始 24、每次成功减 1；不是 Catalog 牌面现金价格结算。商品免费五槽也不直接补六色资产。因此角色修复能力不能宣传成损伤恢复即增收入；军队是一次打击后撤离，未实现驻防护盾。

余下章节及角色能力尚未正式接入。第二关正在准备「买入弃牌→DBG 抽回→支付实际资产→成功建造」目标，要求同一真实卡实例与购买来源关联；不通过提前发牌、注入资产或强牌缩短节奏掩盖旧问题。第三至五关仍按既有五关方向递进，不能据本次 Catalog 只有首关宣称已完成解锁章节。

## 已有运行与本次待验证

- 021 经济完整 loop：235.842 秒、4 批、终局及新的 Main 下一局通过。与新章节无关，不能继承为新增首关通过。
- 022 军队早购对照：214.948 秒完成经济局及重开；军队第 2 批已回手，自动化误监听外层控件，不能称没有抽回。
- 023：102.365 秒停止。维护 Finish 原生 down/up 均 1、pressed 为 0，未产生第二笔 maintenance.finish；未观察到规则拒绝。旧 harness 忽略点击 false 并等待 20 秒，现在补有界正常指针重试，尚未重跑。
- 军队无采集旧对照约 14.902 秒仅 5 个渲染帧；主要瓶颈仍是同步投影/逐次 UI。局部 facility projection 98.825→69.0746ms（30.10%）不等于整段流畅度达标。严重卡顿仍未通过。
- 既有卡牌阅读 109/109、同步 audit debug 复用 132/132 等结果保留；不能替代新增入口、1280/1600 布局或人类乐趣验收。

存储维护结束后最小验证顺序：新增脚本解析→语义/UI 回归→正常 Main 首关开始、合法建造、整批完成、进度落盘、重试及全新 Main 从盘重载→军队正常输入与无采集帧耗时→必要阅读及窗口尺寸检查。暂停期间没有运行这些新增验证。

## 存储与快捷方式

新增代码提案和输出在 E:/SpaceSyndicateData/development/20260930。MCP 原始成功/失败写入及完整回读在 E:/SpaceSyndicateData/evidence/ae850e00e6a28132/combat-animation-20260930。存储维护任务独占 tools/local_storage_policy.psm1 与必要存储入口，主开发任务不编辑这些文件。

快捷方式在系统解析的 C:/Users/Administrator/OneDrive/Desktop/太空辛迪加·试玩.lnk。中文路径的 WScript COM 直接读取为空；相同字节复制到 E 盘 ASCII 路径后正确读出 D 盘 Launch Local Playtest.cmd 和项目工作目录，两份 SHA-256 完全相同。没有重建或启动用户游戏。完整只读记录为 desktop-shortcut-recovery-check-20260930.json。
