# 《夜莺》v41 完整项目包（文本源码 + 必需资产）

- 仓库：https://github.com/qqyoucan/nightingale （公开）
- 版本：**v41**（2026-12-26 托管实载验证，加载约 174.2MB，iPad 需横屏；真机帧率/触屏/出声未测）
- Godot 版本：**4.8 stable**（GL Compatibility），主场景 `godot-25d/main.tscn`
- 本批内容：v35 全批 + 远端 `6add3c2`/`57d9753`/`60fcd6c`/`4a70b35`（交互、经济任务、移动校准、义肢跑步帧）+ 鼠标悬浮高亮单击直达 + 43 张新卡面与战斗 UI 克制收拢 + 家具编辑器修复（撤销全部/关闭、点选高亮、餐桌可移、保存必固定）+ 拖尸动画修复 + 诊所/杂货/维修家具回包 + 剧情 NPC 路人避让 + 厨房扩房删无功能互动点默认跑步。施工记录见 `docs/39`–`docs/49`。

## 安装

仓库内为文本源码；游戏必需资产（图片/音频/模型/字体/剧情 JSON 及全部 `.import`，**不含任何游戏截图/录像/预览图**）以 5 个分卷随 Release 提供：

```bash
git clone https://github.com/qqyoucan/nightingale
cd nightingale
cat nightingale-assets.zip.part00 nightingale-assets.zip.part01 nightingale-assets.zip.part02 nightingale-assets.zip.part03 nightingale-assets.zip.part04 > nightingale-assets.zip
sha256sum nightingale-assets.zip   # 应为 5baae9a0cfeecdff71fa47b3eefa4f712b1cb23465d7be16de97a8191372f67a
unzip nightingale-assets.zip       # 解压到仓库根目录，内含 godot-25d/ 前缀
godot --headless --path godot-25d --import
godot --path godot-25d
```

## 素材包

- `nightingale-assets.zip`：85,276,128 字节，15094 文件，sha256 `5baae9a0cfeecdff71fa47b3eefa4f712b1cb23465d7be16de97a8191372f67a`
  - part00：18,874,368 字节，sha256 `f8f12611b2dd49eb60674f9e87d47f80725c585828fa6104bd787bcc6a387afa`
  - part01：18,874,368 字节，sha256 `023270135c5c8b2eefe1825fe6ad1e31f072d5336ca3a038cd7e5db75292b111`
  - part02：18,874,368 字节，sha256 `8418f2afe095607979e3c77132fe05efea1f3780a165af57600d4bbdb33fdb96`
  - part03：18,874,368 字节，sha256 `4189a2b9e9ff540ad2e6a7f47ff77ec047f76d82c493aeb88ecd4cb2818abb6a`
  - part04：9,778,656 字节，sha256 `55b06e8dfa9892049a8a67b252c84e9c6cbaee69eadf51307088f6d7485e1e11`
- 内容（仅游戏必需资产）：`godot-25d/assets/`（人物帧/43 张卡面/音频 OGG 含 8 首 BGM/字体/剧情与注册表 JSON）、`assets_p0/`（GLB 家具车辆/PBR）、`nightingale_interiors_v1/`、`nightingale_clinic_basement_v1/`、`nightingale_office_B1_1F_v1/`、`nightingale_office_2F_v1/`、`nightingale_office_3F_v1/`、`nightingale_ch01_assault_v1/`、`nightingale_master_audio_v1/`，含全部 `.import` 与授权说明（game-icons CC BY 3.0、Noto 字体、音频许可）。
- 未包含：游戏截图/GIF/录像/布局预览图、`.godot/` 导入缓存、`export/` 导出包、`capture/`、备份、个人存档、令牌密钥。
- 资产清单：仓库内 `ASSETS_SHA256.txt`（15094 行，与本包一一对应）；Release 附件另附同一清单。

## 测试

运行：`godot --headless --path godot-25d -- --<参数>`，预期输出含 `<NAME>TEST PASS`。
各批回归见 `docs/39`–`docs/49`（mousetest/cardtest/furntest/openingtest/clinictest/exttest/apttest/clicktest 等 PASS）。
注：程序自测 PASS 不等于实玩验收通过；真机帧率/触屏/出声/手感未测。干净存档完整实玩到 E02 尚未跑通（武器耐久与维修治疗经济卡点），不得宣称第一章完整验证。

| 参数 | 用途 |
|---|---|
| --cardtest / --grouptest / --battletest | 生死牌局/车轮战/战斗基础 |
| --openingtest / --clicktest / --mousetest | 开篇流程/点击互动/鼠标悬浮单击直达 |
| --officetest / --c3test | 办公楼四层/第一章闭环 |
| --growtest / --geartest / --prostest | 成长/装备差异化/义肢 |
| --p5ctest / --p5dtest | 牌局扩展/经济防刷 |
| --schedtest / --dyntest / --soctest / --ordtest | 作息/动态事件/社会记忆/公共秩序 |
| --bartest / --clinictest / --alitest / --reptest | 四店铺室内与支线 |
| --apttest / --looptest / --exttest | 安全屋/街区闭环/扩展内容 |
| --chattertest / --furntest / --menutest | 闲聊/家具编辑/开机菜单 |
| --audiotest / --chartest / --p14test / --p2fixtest | 音频/角色卡/旧流程/战斗修复 |

## 已知缺口

- 干净存档完整实玩未跑通 E02（耐久/维修经济）；战斗体力僵局、睡眠连睡刷生命等待实玩调
- 义肢/缺臂战斗专属帧、开篇三缺帧、家中设施动画帧、衣柜整套帧待供包
- 店员清洁帧、公交车本体、推搡/追赶等事件专属帧缺失（现顶替，未冒充）
- 数值待实玩调；包体约 174MB 加载，瘦身未定
