# Space Syndicate 输入状态修复 — 2026-10-27

## 正式采用的输入生命周期

- 私密怪兽技能与军务直接行动各自持有精确 intent ID 的本地 pending 租约；重复真实输入不再二次入队。只有 owner、intent ID 与 action kind 全部匹配的同步 owner-private final、缓冲 ACK／取消或对应作用域 reset 才能释放，错误 owner／ID／kind 不会误清另一条租约。
- 共享轨输入先从当前 viewer 的 own-segment 投影重新解析 canonical item；stale、foreign 或空 ID 不再清除正在进行的手牌目标，合法输入才以 canonical 的公开／私密安全字段清理旧绑定并单次提交。
- 最早一处畸形私密技能 preflight 拒绝已改走既有 owner-only／redacted 拒绝通道；普通意图仍走通用回执。
- 本批没有扩展或改变玩法规则、价格／费用、FIFO、权威 owner、持久化或隐私可见范围。

## 写入与运行证据

- 修改文件均经 Godot 4.7 Funplay MCP 写入、完整读回并为 0 diagnostics；正式 `scenes/main.tscn` 经 MCP 启动后控制台 0 error，随后正常停止。
- 私密 exact-once：`20261027-130045-043-v076_pending_private_skill_exact_once_actual-042c3f34` — PASS。
- Screen wrapper：`20261027-125620-719-v075_sample_game_screen_wrapper_test-7c06d063` — PASS 51/51。
- Player action：`20261027-125815-592-v076_player_action_feedback_ui_test-dc7b81eb` — PASS 64/64。
- Owner-private privacy：`20261027-125444-035-v075_application_private_skill_receipt_privacy_test-6d5bc921` — PASS。
- Application composition：`20261027-130153-409-v075_application_composition_test-386dfe6d` — PASS。
- 上述 PASS 均为 exit／runner 0、脚本错误／diagnostics 0，runner 记录的残留项目 PID 为空。

## 明确边界

- `v076_alpha07_human_playability_readiness_test` 仍因迁移树中的旧节点路径、旧卡面与隐藏按钮断言失败；这是保留的 legacy／stale gate 红债务，不是本批 acceptance，也未据此回退当前 UI。
- 本批未重跑冻结的正式自然局，不是 Human Green、发布或用户验收。
