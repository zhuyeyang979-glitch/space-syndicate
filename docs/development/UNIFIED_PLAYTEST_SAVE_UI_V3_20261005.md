太空辛迪加：统一试玩入口的经济存读 UI 修正（2026-10-05，V3）

本轮仅修经济候选的存档显示、菜单层级、旧版本拒绝与统一入口返回。原标准、仓储、正式 Main 路径、Flow、Owner、Store、费用、隐私及逐事件结算规则未在本轮改写。不是发布、商品化或流畅度验收。

启动与试玩
桌面快捷方式：C:\Users\Administrator\OneDrive\Desktop\太空辛迪加·试玩.lnk
实际目标：D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Local Playtest.cmd
工作目录：D:\ss-v076-generation9-platform-qualification-7a2e10c7-001
快捷方式仍是原 2042 字节，SHA256 7350DD32F9A9A315AC6C9A487A60654B5F3D61BD02EBA39CB2F929B98B393F9C。COM 本次仍返回空属性；直接只读解析现有 LinkInfo 与 Unicode StringData 已核实目标、工作目录，未重建快捷方式。

1. 打开选择页，选择“可续档商品经济候选”。
2. 在经济菜单使用底部“开始商品经济局”，选择真实商品经济。可复现配置为4人、16区、seed900626764、STANDARD地理、BALANCED海陆。
3. 跳过或完成引导，暂停，拖动工业起始工厂到公开排列，选择界面 Region15；确认零工业资产费/一行动。再拖生命起始市场，选择 Region13，确认零生命资产费/一行动。以当前合法目标和提示为准。
4. 点击原“菜单”，在右下保存局面。状态明确显示完成当前Tick后保存并暂停。
5. 在暂停菜单“返回”到开局大厅，再选择“退出游戏”，回到统一选择页。
6. 再进入经济候选，在闲置菜单点击“读取存档”。恢复后保持暂停。使用原锁定提交与速度按钮继续结算；本次实测采用4X，完整一批后再暂停。
标准旧经济、教学关卡与战斗/私技能历史不支持该整局存读；章节解锁进度另存。旧档请保留并使用匹配的候选版本，不应覆盖或猜测转换。

实装变化
经济菜单改为商品经济试玩及准确的同局存读范围；移除无效重复读取按钮。存档面板仅在闲置或现有菜单打开时显示，固定右下，活跃牌桌不再压供牌轨。候选牌桌副标题、开局副标题/模式/持久化提示及菜单工具提示准确区分支持范围。仅候选 UI 使用缓存控件和既有250ms刷新，不增加规则轮询或新弹窗。
统一选择页移除 Godot 主窗口无效 hide()/show()，保留在游戏后方；按钮仍按已有进程回执禁用/恢复，未增加 SetForegroundWindow、周期抢焦点或关闭其他应用。

真实行为与画面验证
1280×800，349：PASS，1395项检查，401条精确关联桥回执，100.099秒；16张真实运行PNG。
1600×960，350：PASS，1390项检查，399条精确关联桥回执，99.093秒；16张真实运行PNG。
上述为隐藏离屏的真实桌面目标CMD→Hub→原经济Main，而非独立demo、fixture、强制注入资源/手牌、直接调用出牌或信号伪造。使用正常鼠标、拖拽、键盘与原费用确认。各自以新独立E测试profile保存，未写玩家canonical档案。
每个案例都保存并恢复同一match/batch/kernel tick、自有队列身份与目标、六色资产、DBG与暂停状态；本案是两张零费Starter。两个已保存动作分别只产生一条配对的公开回执，均真实建成：工业工厂 Region15、生命市场 Region13。原锁批/速度完成一整批后进入第二批submission，原保存文件SHA不变。标准与仓储仅做菜单标题及正常退出返回浅查，未宣称重新跑完它们的整局或五关。
Hub及四个游戏子进程日志全部零ERROR、SCRIPT ERROR、Parse Error。独立视觉审阅两尺寸各6张完整原图，确认标题/范围准确、供牌与目标费用/确认/取消/锁定无遮挡、菜单存档不挡原继续/返回、恢复后无存档覆盖。
这不是帧耗时或军队流畅度测量；静态截图与100秒测试总耗时均不能替代动画验收。

当前来源与旧档
当前116项生产来源清单：res://data/v076/native_run_candidate_sources_ui_v3.json
来源指纹：21d837e97de70a5e1ba1694dcd2232713bcd21f069a1f666c738281d70319554
349独立验收档：1208799字节，SHA F1AF741E9846FC8FB1972EE70CC4E1533298EB0FB3CEB8C91E11127AB0D18146。
350独立验收档：1208479字节，SHA 44355CBF20838D7C42AC1F3977985D6D989998B5C24A907A284DE11FD004D182。
旧116清单与V2清单原字节、旧源码恢复副本、327/328旧存读证据均保留；旧清单是历史来源，不能声称仍与当前修改后的源码闭合。
351当前V3负向组件：327旧档复制到全新QA profile后，Store在任何权威导入前以section_envelope_context_invalid拒绝；旧原件及QA副本SHA均不变。以原旧指纹检查文件格式/上下文仍通过。玩家文案为“存档版本或完整性检查未通过。请保留旧档并使用对应候选版本；当前局面未被替换。”这是组件负向文件输入及文案方法验证，未另做旧档GUI点击验收。

失败记录与修正
旧342/343三路线输入证据成立，但Hub实际日志各有3次Can't change visibility of main window；此前零诊断漏查Hub日志，本轮纠正且未篡改旧报告。
345失败为PS默认只读共享句柄短暂阻止引擎单次响应写入：运行事件确认输入已执行，PS却未得到回执。测试轮询现允许ReadWrite|Delete并完整释放句柄，不重放输入，不扩大超时。
348正常存读与真实结算已发生，但QA对混合商品/终局历史错误读取不存在的anonymous_action_id；后续以存在字段筛选并保留缺字段记录。该次第二冷启还有3条GLES3缓存目录错误，故整项FAIL保留。
348三个既存缓存hash目录长260/258/258；新的GUI验证root u3-349/u3-350缩短到234/232/232。同Godot、渲染器与24项运行配置下，两次冷启对照均零错误。支持长测试目录进入失败的定位，不将所有>260字符文件一律判坏；未搬、删缓存，未改变驱动/权限/渲染器。

证据位置
总根：E:\SpaceSyndicateData\evidence\ae850e00e6a28132\loop-meaning-20261004
349：save-ui-v3-cycle-1280-hidden-349\runtime-gui\save-cycle-gui-report.json
350：save-ui-v3-cycle-1600-hidden-350\runtime-gui\save-cycle-gui-report.json
351：save-ui-v3-old-reject-351\negative\old-version-reject.json
每个runtime-gui中有完整PNG、逐条原命令/回执、自有状态边界、存档路径/SHA、配对公开回执。原子档案目录仅新建E validation\u3-349与u3-350，无玩家文件迁移。
独立视觉：E:\SpaceSyndicateData\development\20261005\save-ui-visual-review\v3-cycle-349-350-final-visual-review.json
166项QA来源前后检查：E:\SpaceSyndicateData\development\20261005\save-ui-menu-only-proposal-r3\current-ui-v3-QA-source166-r1.json
MCP实际write/read完整字节比对原始记录在E combat-experience-20261004任务证据目录，20261005时间戳。

剩余限制
Windows前台自动回到选择页尚未以Normal桌面启动/用户主动退出验证。Hidden下的Surface可见/route returned不等于OS前台；当前只读观测前台为ChatGPT。工具可观测前台，限制是避免干扰并行SW与用户输入，并非工具缺失。目前不保证Windows自动选中Hub，未用定时抢焦点掩盖。
军队严重长帧仍为未通过；本轮没有开展性能扩展。全项目卡牌截断/视觉、完整五关和标准整局未在本轮重新验收。经济整局支持范围仍排除战斗历史，不称通用Save完成。
当前项目及全部已有未提交工作保留；未commit/push/merge/发布/上传，也未改受限本机记忆或scripts/main.gd。
