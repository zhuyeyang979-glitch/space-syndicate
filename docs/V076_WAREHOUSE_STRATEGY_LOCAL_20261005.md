# 仓库策略：本机实际验证与试玩路线（2026-10-05）

结论：本轮没有找到“库存存在但从不自动卖出”的规则故障。原标准 Native 对局是一生产/一需求，工厂直供已满足需求，仓库不再有可满足的剩余需求。保持默认规则与整局 Save327/Load328 候选；复用已有可选“错峰仓储练习”，获得真实自动入库/出库及同初态 Native 对照。没有新增手动放货按钮、奖励、商品、数值或默认模式变更。

## 启动与操作

本机桌面“太空辛迪加·试玩”仍指向：
D:\ss-v076-generation9-platform-qualification-7a2e10c7-001\Launch Local Playtest.cmd

打开教学章节，完成第一关后，第二关选择“错峰仓储练习”。这是原有显式可选配置 warehouse_pressure_v1，种子900631999、地图种子900626424；零资产、空设施开局，不记录新章节完成，不改变标准自由模式。无需向正常对局注入资源或手牌。

1. 领取五张同款“深海菌毯”商品；商品进入独立五槽。早购生命仓库，花1现金进入普通弃牌堆。
2. 正常出免费的生命 Starter 工厂/市场，使同一地区具备生产与消费设施。本次正式入口实际落在region.004。
3. 安装两张商品为生产、一张为需求，锁定并完成整批；留下两张商品作为以后增加需求的选择。观察生产2/s、需求1/s。
4. 用正常 DBG 出牌循环等仓卡抽回；费用足够时建造同区生命仓库。本次购买第1批、实际抽牌回执第6批、可操作手牌及建造第7批，实际消耗1生命资产和1普通行动槽。资产只按原整批边界刷新，不能用“建造前后余额”代替费用回执。
5. 让过剩生产自动入仓。把保留的两张商品装为需求，完成正常整批，变为生产2/s、需求3/s。市场先用工厂库存，剩余需求才从仓库自动补货。查看详情中的工厂存量、仓库存量、已售和GDP；入库本身不记GDP。
6. “结束练习”后返回章节，原有章节进度保持。也可以选择持有商品暂不增加需求、或不建仓而保留资产；这些选择不会被本练习强制奖励。

## 真实 Main 验证331

通过更新的存储入口 Check→Test，Small预计0.25GiB，Godot4.7/OpenGL兼容、Hidden1280×800，无系统鼠标键盘输入。复用实际取得的第一关进度文件，源/目标SHA相同；没有伪造完成记录或复制游戏资源。

147/147检查，176.343秒；门禁passed，marker_found=true，退出0，脚本错误0、诊断0。真实领取5张、正常购卡→弃牌→抽回→预留支付→完整结算→5次商品消费均唯一，三个关键详情正常滚动和关闭，真实结束练习返回Main，原进度不变。

- 2生产/1需求：WorldTick202→719，实际517tick。仓存791→22333q，净入库21542q，仓售0。工厂直销25850q，对应GDP25850milli。
- 后加两份需求：WorldTick734→1249，实际515tick。仓售0→18166q，末工厂库存0，仓存8084q。该段总销量73616q=GDP73616milli。
- 第一笔真实自动仓售：WorldTick814，41q=41GDPmilli。
- q为1/1000商品单位；GDPmilli为1/1000GDP。GDP不是现金，不能据此宣称现金利润。

证据目录：
E:\SpaceSyndicateData\evidence\ae850e00e6a28132\loop-meaning-20261004\warehouse-real-surplus-demand-native-hidden-331\natural

manifest.json SHA256 FD97DE10D9DCE7CC694BBDB1F198A89219030028436A2F4DB7F62583887DA12F
warehouse-strategy-observation.json SHA256 E9E6329852A82A07FEF5121C748AD53E04CEB875F6D59232FCC7DD1BFD046A56
warehouse-pair-input.variant SHA256 5F36FE27F4649838188B728D4246A285AB7AD10209A3D02AAC2891586C2B5511

三张实际视口图：chapter-pressure_overlay_after_start.png、chapter-pressure_surplus_buffer.png、chapter-pressure_delayed_sale.png。它们仅是实际画面与阅读证据，不是实时录屏或FPS验收。

329路径分隔符测试门禁失败；330游戏146/146且无错误，但Root选错预期marker，外门禁marker_missing。两个失败记录保留，不改写为通过；331是正确门禁的新一轮。

## 严格同初态 Native 对照332

模型输入为331真实建仓前的完整、封闭 NativeSection，config、inventory、stock、GDP与其他玩家冻结事实一致。两个fresh Core通过现有明确import_save_section接收相同S0；不滥用拒绝跨实例的restore_checkpoint。原Main只多了已声明的两次正常checkpoint指纹缓存，不改变权威账本。

S0 CurrentTick346 / WorldTick183 / Kernel346；真实建造后CurrentTick354 / WorldTick183 / Kernel354。两组在同样无仓事实下对齐该Core时钟，再仅Build组通过replace_facts加入实际已建仓库及真实自动路线，Hold组持有仓卡不建。无库存或需求注入。两组在同tick安装原有两张合法未用商品卡，各走500+500个单WorldTick。

| 对照，WorldTick183→1183 | 建仓组 | 持卡不建组 |
|---|---:|---:|
| 前500tick总销量/GDP | 25000q/milli | 25000q/milli |
| 前500tick仓库入库/已售 | 20833q / 0 | 0 / 0 |
| 后500tick总销量/GDP | 71591q/milli | 69900q/milli |
| 1000tick总销量/GDP增量 | 96591q/milli | 94900q/milli |
| 1000tick实际工厂产出增量 | 100000q | 90750q |
| 终末工厂库存 | 0 | 0 |
| 终末仓库存量 | 7559q | 0 |

同钟总销量与lifetime GDP差为1691q/milli，即1.691单位。仓库自身销售17041q，不能把17.041误称为额外收益；额外实际生产9250q，剩余7.559单位库存只是未来机会。首笔模型自动仓售WorldTick775，此为固定模型时序，不能混作GUI331的814。

154检查、4.720秒，外门禁passed，脚本/诊断0；两组物理守恒残差0，真实旧卡reserve/commit同身份且唯一，重复tick不再结算。模型不写实际Main或保存。

本对照只证明Native商品域的同世界/同tick物理因果：仓库使缓冲容量不足时少阻塞生产，之后需求不足供给时自动售出库存。其他Owner的AI、普通DBG、公共批次、费用、胜负不在该模型推进，仓库端口沿用实际提交快照50单位/分钟，未模拟后续太阳变化。两组共同购仓卡现金1与实际抽回前置已记载；建仓组另付1资产/1行动槽，Hold组不付。没有扣假费用配平、没有算整局净ROI、没有声称两个实际Main局严格匹配。真实单局517/515tick不与其他局或模型500/500混比GDP。

模型：
E:\SpaceSyndicateData\evidence\ae850e00e6a28132\loop-meaning-20261004\warehouse-strict-same-source-native-model-332\model\native-warehouse-same-source-causal.json
SHA256 29E15EBE5FD18110FDD66116452C03EECD661610AEB9FBC15D2DF9F310B56FAD

## 何时投入，何时保留

值得考虑：有确定的过剩生产、工厂缓冲接近满、稍后能合法增加同款需求，且留有供货时间；仓库容量与端口限制都要看。目标不是有库存就更好，而是避免阻塞产出并在需要时售出。

不宜自动购买：一生产/一需求、对局将近结束、没有可信的后续同款需求、或仓卡还需很长DBG循环。原6人标准Native样本仓库第5批建造到终点仅37商品tick，工厂尚有9959q且仓库1541q/仓售0；不是缺少手动按钮。该原样本与压力练习不同配置，只作为反例，绝不比较不同tick GDP。

暂定规则保持：工厂20单位缓冲、无需求积压、工厂先于仓库供货以及候选端口/路线限制均沿用现行候选实现。未将这些代码自称历史用户确认；不依据旧V06回滚、不全局加数值。本轮无新设计数值。下一步玩家试玩先比较“等需求/提前装需求/保留建仓资产”，再决定是否调整缓冲或周转节奏。

## 交付范围与剩余事项

新D文件均实际MCP写入和完整字节匹配读回：
tests/v076_natural_warehouse_same_source_capture_r1.gd
tests/v076_natural_warehouse_same_source_capture_r2.gd
tests/v076_native_warehouse_same_source_causal_candidate.gd
tests/v076_native_warehouse_same_source_causal_driver.gd
本说明文件。

100个默认来源、116个整局Save候选来源及默认入口/快捷方式保持。327/328完整Save/Load证据保留，不能将本轮结果扩大成战斗全域存档。没有push、PR、上传或公开发布，无新增外部素材/费用。

仍未通过：军队严重卡顿、实时FPS、完整对手回应/真实整局仓库净ROI、真人乐趣。五关旧170-v6覆盖1172检查/10次双尺寸/20目标仍是97来源冻结证据，不继承给当前100或Save116。图像不是动态流畅度证据。

必要UI欠账：当前提示应写明工厂缓冲先供货，费用/弃牌抽回链路，并使已入库/已售提示优先于“还持有商品”。本轮未改这些默认文件，以保留已交付Save来源与旧档可加载；本试玩说明明确补齐操作解释。后续若改UI，要作为新来源版本重新验证受影响候选，不能继承旧PASS。
