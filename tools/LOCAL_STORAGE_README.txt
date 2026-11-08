开发存储约定与回滚（2026-09-30）

当前项目
D:\ss-v076-generation9-platform-qualification-7a2e10c7-001 保持原位。
E:\SpaceSyndicateData\evidence\ae850e00e6a28132 为证据根；
同一项目的 temp、profiles、builds 分开存放。试玩存档与配置仍使用既有 E 盘 profile。
当前编辑器和已有会话不会被本次设置重启或迁移。

新项目与通用开发
新项目使用：
pwsh -File D:\DevStorage\New-DevProject.ps1 -Name 项目名
默认根 D:\DevProjects。请在 Codex、编辑器或 IDE 中选择这里的项目。
通用预检：
pwsh -File D:\DevStorage\Invoke-GuardedDevelopment.ps1 -Mode Check -ProjectPath 项目绝对路径 -OutputPath 允许的输出绝对路径 -ExpectedWriteGiB 预计新增GiB
通用执行增加 -Mode Run -Executable 可执行文件绝对路径 -CommandArgument 参数数组。
默认构建、临时、证据分别在 D:\DevStorage\builds、temp、evidence，按项目键隔离。
已声明输出可选 D:\DevStorage 或 E:\SpaceSyndicateData；拒绝 C、相对路径、目录穿越、重解析点、备用数据流。
命令自己使用 DEV_OUTPUT_DIR 和 DEV_EVIDENCE_DIR，或工具的显式输出参数。入口无法约束任意程序忽略这些约定后的所有写入。

当前 Godot 项目的统一入口
pwsh -File tools\invoke_local_development.ps1 -Action Check -ExpectedWriteGiB 0.25
Check 为只读，不创建目录或写入探针。
Test/Python/Editor 使用同一入口；预计写入默认 2 GiB，大生成应显式上调 ExpectedWriteGiB。
试玩、角色编辑器和三分辨率捕获入口也接入了容量保护；捕获证据仅允许 E:\SpaceSyndicateData。
历史低层测试脚本与冻结证据没有改写；新运行请使用上述入口。
Python 如需明确解释器，使用 -PythonPath 的实际 python.exe 路径。

容量规则
配置：D:\DevStorage\storage-policy.json。
C 保留 max(10 GiB, 容量5%)，再留 1 GiB 临时增长；本机最低约 11.00 GiB。
每个目标盘保留 max(20 GiB, 容量5%)，另留 预计写入×1.25 +0.25 GiB。
本机 D 固定余量约35.44 GiB，E约46.57 GiB。
小验证预计0.25 GiB时，D需约36.00 GiB、E需约47.14 GiB；C仍需11.00 GiB。
目标盘缺失、不可写、路径不合规或容量不足时退出，不回退C。不得为了某次任务降低保护值。
这是启动前预检。长录制、批量生成需保守估算总新增量，每批开始前重检；未设置后台删除或系统磁盘配额。
配置可提高保护值。需要大批量写入时先归档/转移、调整目标盘或减少批量，不能填写虚假的小估算。

官方缓存设置
NPM_CONFIG_CACHE=D:\DevStorage\caches\npm
PIP_CACHE_DIR=D:\DevStorage\caches\pip
UV_CACHE_DIR=D:\DevStorage\caches\uv
这些用户级环境变量作用于新进程；存储入口同时显式设置子进程变量，现有工具会话无需重启即可通过入口使用D缓存。
TEMP/TMP 仅在开发入口子进程中指向 D/E。Windows 用户级 TEMP/TMP、PATH、Codex 身份、数据库及凭据没有迁移。
官方说明：
https://docs.npmjs.com/cli/v11/using-npm/config#cache
https://pip.pypa.io/en/stable/topics/caching/
https://docs.astral.sh/uv/concepts/cache/

保留与范围
隔离目录 D:\DevStorage\maintenance\20260930-c-drive 下保留两份：verified-copy 为校验副本，originals 为迁出的原件。
三批清单 cache-migration-manifest.json、batch-2\cache-migration-manifest.json、batch-3\cache-migration-manifest.json 提供 Source、MovedOriginal、RecoveryCopy、每个相对文件的大小/SHA256。
不按日期、同名或云标识自动删除；不清空回收站，不创建目录联接，不创建后台任务。
隔离副本、缓存、构建和证据会继续占用 D/E。定期只读查看空间；达到保护余量就停止新批次，人工选择归档或保留策略。
尚未处理 NVIDIA 活跃图形缓存、Unity 唯一项目、旧验证副本的源码/Git/证据、正在使用的 Codex 数据及 Windows Installer缓存。
OneDrive 占位符和链接未递归跟随，未当作安全备份；相关物理占用仍存在未统计范围。
外部游戏、浏览器、Windows 更新、任意直接命令和 Codex 自身仍可能写C；不能承诺所有软件永不占C。

回滚
1. 只读查看配置回滚：
   pwsh -File D:\DevStorage\Restore-StorageConfiguration.ps1
2. 恢复用户级3个缓存变量原值：
   pwsh -File D:\DevStorage\Restore-StorageConfiguration.ps1 -UserCacheEnvironment
3. 恢复项目7个存储文件的本次修改前字节：
   pwsh -File D:\DevStorage\Restore-StorageConfiguration.ps1 -ProjectScripts
   使用同一MCP写入与完整读回；若文件或环境变量之后被其他人修改则拒绝覆盖。编辑器需保持本机MCP可用。
4. 恢复已迁移数据：从对应清单查 Source、MovedOriginal 或 RecoveryCopy；核对SHA256后复制回 Source。
   先确认 Source 尚不存在或与恢复内容无冲突、没有进程在用，并确认C能容纳恢复量且保留保护余量。不要覆盖新建缓存或新用户文件。
   如需安装ASUS离线包，可直接从 batch-3\quarantine\originals\asus-offline-installers\AC Full Package_1.2.4.0 使用整套文件；未安装或运行本包。
原有完整备份、未提交改动、脚本哈希、MCP原始响应和实际迁移结果都保存在 D:\DevStorage\maintenance\20260930-c-drive。

后台首关UI验证接口（2026-09-30最终追加）
统一入口支持 -TestWindowMode Hidden，默认为 Headless。
准确参数：
-Action Test -TestScript res://实际测试驱动.gd -TestWindowMode Hidden -ExpectedWriteGiB 0.25
-EvidenceRoot E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930\first-level-hidden-ui
-IsolatedUserDataRoot E:\SpaceSyndicateData\profiles\ae850e00e6a28132\validation\first-level-hidden-ui-20260930
-GodotPath C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe
EvidenceRoot转发为低层LogRoot，运行器继续生成隔离运行子目录；IsolatedUserDataRoot用于该测试的APPDATA/LOCALAPPDATA，不复用玩家配置。
省略EvidenceRoot时为项目E证据根下godot-tests；省略IsolatedUserDataRoot时为本次E运行目录下isolated-user-data。
Action Check同样接受上述参数，完全只读并回报TestEvidence/TestIsolatedUserDataRoot/TestWindowMode。
路径均须位于E:\SpaceSyndicateData，拒绝链接、C/D输出和文件型目录；门禁阈值与预算不变。
Hidden使用ProcessStartInfo.WindowStyle=Hidden及--windowed --position -32000,-32000 --single-window，不使用--headless、不启用HeadedClientProbe前台截屏握手。
禁止通过TestArgument改写窗口位置/显示驱动/全屏/编辑器等启动选项，禁止Hidden与HeadedClientProbe同时使用。
该模式用于脚本内UI布局和语义验证；脚本不得重新显示或移动窗口。不能用隐藏窗口产生“桌面截屏通过”的证据。
15项启动参数/进程配置模拟及E路径预检/拒绝验证已通过，未启动游戏；真正运行后的窗口/焦点和首关行为由主开发验证。
官方参数说明：https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html
文件交接：本轮完成后释放tools/invoke_local_development.ps1和tools/invoke_godot_test.ps1；修改者先核对最终哈希。后续变更会使配置回滚拒绝覆盖。