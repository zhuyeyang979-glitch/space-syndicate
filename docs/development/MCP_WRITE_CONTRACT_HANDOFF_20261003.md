# 三项目开发规范与真实MCP写入通道交接（2026-10-03）

此文为当前Space工程事实及可复用规范，不宣称另两个工程已有该服务。未经授权不push、merge、deploy或公开发布。

## 实际服务与连接

- Server：已有Funplay MCP，Godot编辑器内插件，非安装版Node godot-mcp的13/14工具，也非filesystemMCP。
- 启用：project.godot:24、35；入口addons/funplay_mcp/plugin.gd，server实现addons/funplay_mcp/core/funplay_mcp_server.gd。
- 工具注册：addons/funplay_mcp/core/funplay_tool_registry.gd:315-330；read_file/write_file实现funplay_core_tools.gd:753、775。
- 当前D工程编辑器PID49588、端口23207、full配置。角色连接元数据在.codex-godot/connection.json；认证文件保持本机，不发送其内容。
- 调用器：tools/invoke_role_godot_mcp.ps1。它核验Worktree、PID创建时间、Godot路径、实际命令行--path以及监听端口唯一归属，随后向现有端点发送JSON-RPC tools/call。权威源码落盘由真实server write_file执行，不是shell文件写入后补造MCP记录。
- 服务路径限制为绑定工程内资源；另两个工程不能用Space的23207服务写另一工程。各工程须先验证自身真正可写的MCP服务。

## 最小调用契约

调用形式：

    tools/invoke_role_godot_mcp.ps1 -Worktree <工程绝对路径> -ToolName <名称> -ArgumentsJson <JSON> -RawResponsePath <工程外证据路径>

先调用get_project_info（{}），核实实际project_root、PID/连接和tool_profile。

write_file参数：{"path":"res://scripts/example.gd","content":"完整UTF-8文本"}。

read_file参数：{"path":"res://scripts/example.gd","max_chars":500000}。当前server上限500000字符，不能接受truncated结果。大文件使用已有execute_code工具，以FileAccess.READ每196608字节安全回读完整文件并逐字节拼合；不能用普通磁盘读取替代MCP回读。

每次保留成功/失败原始JSON-RPC响应；完整MCP内容必须与所发文本UTF-8字节匹配，再核对磁盘SHA。未完成回读时不宣称写入验收完成；读回不能补认历史写入凭证。

实际例证（E:/SpaceSyndicateData/evidence/ae850e00e6a28132/combat-animation-20260930）：

- 20261003T052355395-3f0f93-write_file.json/readback.json：自然对局测试驱动。
- 20261003T054057181-8679d9-write_file.json/readback.json：短查询测试修复。
- 20261003T055829752-a92fda-write_file.json/readback.json：Track生产窄修，182588字节，SHA DF0863458E436A49E9A56D69DC2518F8CB376ECC53ABCED68AD2FBF2363964B1。
- 20261003T055830967-51ea9b、055831698-81e75a、055832177-86fbc1：Port、Actor helper、Batch闭包的真实write_file/readback。

此前E候选通过普通文件操作准备，不是MCP落地。已如实披露、停止新候选源码/工具文件普通写入，保留旧差异；不回滚或补造历史MCP凭证。当前D选择必须逐次真实MCP写入、完整回读。

## 可复用强制规范与来源

当前源：D:/ss-v076-generation9-platform-qualification-7a2e10c7-001/AGENTS.md。

- 第7行：代码、测试、工具、CI、行为配置全部实际MCP写入及完整逐字节MCP回读。
- 419-441行：确认分支、入口和未提交改动，保护无关工作；小范围增量实现、验证、记录。
- 308-322、430、554-594行：Godot按窄职责模块、资源和可编辑场景分工；生产场景组合，功能接生产或对应Bench，不把旧总控搬成另一巨型脚本。
- 310-322行：实际场景运行、debug输出及停止结果；组件、视觉、自然游玩和真人体验分别验收。
- 394行：避免逐帧重建大型UI，实时状态与重布局分开；重要性能改动实测前后耗时。
- 15-21行及当前storage入口：声明预计写入，输出与容量门禁失败关闭，不落回C。

可适配候选：能力登记、来源与哈希绑定、继承/替换/退役关系、开发验证与发布验证分离。不能复制Space专属Deck task、PR93、Gen9/10冻结链、游戏规则或bootstrap行数阈值。

当前存储接口：tools/invoke_local_development.ps1；模块D:/DevStorage/StorageGuard.psm1，策略D:/DevStorage/storage-policy.json。Small预算至多0.25GiB，Editor拒绝Small；当前实际容量公式由已安装策略决定。AGENTS第17行旧2GiB/512MiB数值不是当前门槛，不能拿旧交接数字替代或降低实际策略。