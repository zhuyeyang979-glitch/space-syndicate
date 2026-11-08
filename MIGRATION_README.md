# 太空辛迪加 / Space Syndicate — 2026-10-24 源工程迁移检查点

这是当前工作树的源码、场景、资源和必要非秘密配置快照，包含未提交工作。它不是发布版、不是已验成品，也不是全部历史证据的备份。原目录未移动或删除。

## 新设备打开
1. 解压整个目录，保持相对路径；保留所有 `.gd.uid` 和资产导入侧车。另行安装 Godot 4.7 或兼容的更新版本；包内没有引擎。
2. 初次检查未知来源的迁移包时，仍建议先用 Godot 的 **Edit in recovery mode**，或 `godot --editor --recovery-mode --path "解压目录"`。此模式禁用编辑器插件、tool scripts、GDExtension 和运行项目，适合先检查源码。当前根目录 `Launch Space Syndicate.cmd` 已是相对路径玩家入口；完成来源检查后可正常使用，不再把它标成旧机禁用入口。
3. 本工程保留了原始 `project.godot` 和插件源码，没有为打包偷偷改安全或玩法配置。新设备必须重新配置本地存储路径、MCP认证和实际项目身份；本机令牌和连接配置没有迁移。不要在无认证状态下启用MCP服务。
4. 2026-10-24 已把 Windows 开发入口适配为迁移主机布局：`tools/invoke_local_development.ps1` 默认使用工程内 `.local-development`，也可通过 `-StorageRoot` 或 `SPACE_SYNDICATE_STORAGE_ROOT` 指定绝对本机目录；不再依赖旧机 D:/E: 或外部 `D:/DevStorage/StorageGuard.psm1`。相对路径、网络路径、越界路径、ADS、reparse point、磁盘余量不足仍失败关闭，不静默切换到别的根。历史 D:/E: 证据引用保持原样。若包内附有host_reference，它只是源码参考，不是自动安装。
   `-StorageRoot C:\SSDev` 仍是本机隔离验收/开发 profile 的短路径示例；同时，根目录玩家启动器现在默认把其 Godot 子进程限定到 `C:\SSDev\player\{r,l,t}`，避免深层 Vulkan shader-cache 路径。该覆盖只存在于启动器进程生命周期内，不复制、删除或覆盖系统 `%APPDATA%\Godot` 旧 profile；显式 `SPACE_SYNDICATE_STORAGE_ROOT` 仍须通过绝对本地路径、ADS、reparse point、容量和 240 字符投影门。开发者若运行隐藏窗口/录制/大量证据任务，可继续显式选择受守卫短根；安全检查不变。
5. 正常主场景为 `scenes/main.tscn`，当前源码组合V075 runtime与游戏屏幕。当前哈希已在新设备 Godot 4.7 完成正常UI自然整局验收。历史连续性HOLD仍约束正式来源证明、旧证据继承、发布与切换，不再被解释成“本地玩家入口不能运行”。

恢复模式说明：https://docs.godotengine.org/en/latest/tutorials/editor/project_manager.html#recovery-mode

## 当前已验与未验
- 新设备 Godot 4.7 `RefreshImport`：原生退出码0、runner 0、0条诊断、有效class cache。
- 新设备正式商业壳层测试：Headless 65/65通过；使用全新短根 `C:\SSDev` 的 Windows隐藏窗口模式也65/65通过，包含正式 `scenes/main.tscn`、菜单、新游戏、牌桌、暂停/继续、自然终局呈现、回到大厅和第二局场景替换。两次均命中 `V076_COMMERCIAL_SHELL_REACHABILITY_TEST|status=PASS`，无残留Godot进程。
- 新设备三席自然 PVE 正常UI整局通过：1 local + 2 AI、17次购买、15次目标出牌、3次维护、自然 FinalSettlement、返回菜单并开始第二局；不是 Human Green。
- 新设备八席自然多战斗整局通过：run `20261024-162534-020-v076_natural_loop_playability_capture-2cc1a670`，8批、8维护、7次购买、40次目标出牌、328条公开结算、4个真实战斗窗口；Dock、前后切换、PopOut、暂停、Close/Reopen、目标弹窗、结算、问卷、终局菜单和第二局清零均走正常输入。runner exit 0，脚本/诊断0，最终Godot进程0。证据根：`C:\SSDev\evidence\8ca1e57da1f4998b\natural-multi-combat\20261024-162533-649-a3c8908f`。
- 工程内长配置根的窗口模式曾完成65/65，但Godot渲染器保存Vulkan shader cache时报1条 `f.is_null()`，严格runner因此正确返回127；短根干净首启消除此诊断。不得把该失败改贴为通过。
- 2026-10-24三份连续性工具补丁经实际MCP写入、完整字节读回和独立静态审阅；见 MIGRATION_STATUS.json 的后像哈希。
- CPU源码套件 Development173：288项、3项失败、原生退出码1；新增30项路由用例通过。真实lane仍报 `CONTINUATION_EVIDENCE_DRIFT:scenes/main.tscn`。这不是Godot游戏运行结果。
- 上述新设备运行是新的迁移验收证据，不会替代旧设备的历史MCP、Git或D:/E:证据。
- Registry/预期哈希/历史记录未改，正式来源/发布HOLD仍在。旧021的78个绑定中19个版本变化；4744项旧输入和旧20项运行不能改贴为今日通过。W1/当前有效绑定消费者修复尚未完成。该HOLD不撤销上述当前哈希的本机可玩验收。
- 当前保存冷恢复、refund、公开投影专项正向隐私、非零elapsed-debt、宏观性能与人工乐趣仍各自未证；不得由自然整局PASS、旧PASS或OFF/ON相等推断。

## 排除内容与恢复依赖
- 排除 .git工作树指针/历史、.godot缓存、本机MCP与用户数据、令牌/私钥/凭据、引擎/导出缓存和可能含屏幕私密信息的运行捕获。完整排除清单随包提供。
- Git历史及 E:/SpaceSyndicateData 的外部证据没有并入本源工程包；原件保留在旧设备。部分冻结验证器因此在新设备不能直接运行。保留其原始路径/失败，不改历史引用伪造可用。
- 发布PCK和默认发布通道没有切换。根目录当前 `Launch Space Syndicate.cmd` 是新设备相对路径玩家入口；其他带 Candidate/Playtest 名称的专项启动器仍只用于各自历史或开发范围，不作为默认玩家入口。
- 文件清单、ZIP校验和解压比对只证明传输内容完整，不证明游戏已可玩。

## 已完成的自动化玩家验收与剩余边界
本版已用正常菜单和正式 `scenes/main.tscn` 完成三席及八席自然 PVE：地图/手牌/共享轨、真实购买与合法出牌、跨多次自然维护、AI行动、自然终局和第二局均有当前哈希证据；八席局另覆盖真实多战斗窗口生命周期。全过程未注入胜负、跳时或写权威状态。

这仍是自动化正常UI验收，不是人工试玩、Human Green、发布资格或性能绿灯。后续人工试玩应重点评价信息层级、连续移动可读性、即时军事干预和共享市场价格解释；首个卡死、重复扣费/结算或隐私泄露仍应保留证据，不能用测试总数代替人工判断。
