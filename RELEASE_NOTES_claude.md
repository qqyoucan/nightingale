# 《夜莺》v35 完整项目包（文本源码 + 必需资产）

- 仓库：https://github.com/qqyoucan/nightingale （公开）
- 版本：**v35**（2026-12-25，P3–P5 全批：第一章闭环、封面 V2、8 首 BGM、废楼四层美术、新闻 6 条精修、作息/动态事件/社会记忆/公共秩序/闲聊联动、装备差异化/义肢/牌局扩展/经济防刷）
- Godot 版本：**4.8 stable**（GL Compatibility），主场景 `godot-25d/main.tscn`
- 状态：**项目暂缓**。Hao 试玩判定交互差、第一个任务无法继续、多处待修复；恢复时先修交互与首个任务流程。真机帧率/触屏/出声未测。

## 安装

仓库内为文本源码；游戏必需资产（图片/音频/模型/字体/剧情 JSON 及全部 `.import`，**不含任何游戏截图/录像**）以 5 个分卷随 Release 提供：

```bash
git clone https://github.com/qqyoucan/nightingale
cd nightingale
# 把 Release 下载的 5 个分卷放到仓库根目录后拼接：
cat nightingale-assets.zip.part00 nightingale-assets.zip.part01 nightingale-assets.zip.part02 nightingale-assets.zip.part03 nightingale-assets.zip.part04 > nightingale-assets.zip
# Windows PowerShell：cmd /c copy /b nightingale-assets.zip.part00+nightingale-assets.zip.part01+nightingale-assets.zip.part02+nightingale-assets.zip.part03+nightingale-assets.zip.part04 nightingale-assets.zip
sha256sum nightingale-assets.zip   # 应为 888621965cd2c5fe5d75cda59618d00ffc0326be498a749df403602719b91506
unzip nightingale-assets.zip       # 解压到仓库根目录，内含 godot-25d/ 前缀
godot --headless --path godot-25d --import
godot --path godot-25d
```

## 素材包

- `nightingale-assets.zip`：93,500,039 字节，15009 文件，sha256 `888621965cd2c5fe5d75cda59618d00ffc0326be498a749df403602719b91506`
  - part00：18,874,368 字节，sha256 `7762d566f6ad3294b186a88a777ee5cbd0d67f393cb518d2d3b09e48376c17b3`
  - part01：18,874,368 字节，sha256 `4939c2537b215782a92ffa54fc7edbb882d3474406f36256747e5e8d28596147`
  - part02：18,874,368 字节，sha256 `b6cac4153aa0b547b5b54efb4b5206e22bfcbada2e5df7406f0e18ef3e3ac56f`
  - part03：18,874,368 字节，sha256 `c3b8ea33b33ab8f4163800bfadc9d15ea0f8e2e5a31703ead1cfd39c21c89f97`
  - part04：18,002,567 字节，sha256 `b011eea7ddb040325076a0c3e7164360c99b9c6fe052ac266e68cafe74daaaaa`
- 内容（仅游戏必需资产）：`godot-25d/assets/`（人物帧/音频 OGG 含 8 首 BGM/字体/剧情与注册表 JSON）、`assets_p0/`（GLB 家具车辆/PBR）、`nightingale_interiors_v1/`、`nightingale_clinic_basement_v1/`、`nightingale_office_B1_1F_v1/`、`nightingale_office_2F_v1/`、`nightingale_office_3F_v1/`、`nightingale_ch01_assault_v1/`、`nightingale_master_audio_v1/`，含全部 `.import` 与音频授权说明。
- 未包含：游戏截图/GIF/录像、`.godot/` 导入缓存、`export/` 导出包、`capture/`、备份、个人存档、令牌密钥。
- 资产清单：仓库内 `ASSETS_SHA256.txt`（15009 行，与本包一一对应）；Release 附件另附同一清单。

## 测试

运行：`godot --headless --path godot-25d -- --<参数>`，预期输出含 `<NAME>TEST PASS`。
v35 全套 30 项 PASS：card/group/click/opening/office/grow/audio/char/bar/clinic/ali/rep/apt/loop/ext/chatter/furn/menu/c3/sched/dyn/soc/ord/gear/pros/p5c/p5d/battle/p14/p2fix。
注：程序自测 PASS 不等于实玩验收通过——Hao 实玩第一个任务无法继续，为当前首要待修项。干净克隆复验（2026-12-26）：import exit 0（14819 导入文件）、MENUTEST/AUDIOTEST（missing_bgm=0）PASS；CARDTEST 1 项 FAIL env-wound-hammer，原工程同存档状态下同样复现，为存档装备状态相关的既有断言问题，非克隆缺文件。

| 参数 | 用途 |
|---|---|
| --cardtest / --grouptest / --battletest | 生死牌局/车轮战/战斗基础 |
| --openingtest / --clicktest | 开篇流程/点击互动 |
| --officetest / --c3test | 办公楼四层/第一章闭环 |
| --growtest / --geartest / --prostest | 成长/装备差异化/义肢 |
| --p5ctest / --p5dtest | 牌局扩展/经济防刷 |
| --schedtest / --dyntest / --soctest / --ordtest | 作息/动态事件/社会记忆/公共秩序 |
| --bartest / --clinictest / --alitest / --reptest | 四店铺室内与支线 |
| --apttest / --looptest / --exttest | 安全屋/街区闭环/扩展内容 |
| --chattertest / --furntest / --menutest | 闲聊/家具编辑/开机菜单 |
| --audiotest / --chartest / --p14test / --p2fixtest | 音频/角色卡/旧流程/战斗修复 |

## 已知缺口

- 第一个任务实玩无法继续、交互体验差（暂缓原因，恢复先修）
- 义肢/缺臂战斗专属帧、开篇三缺帧、家中设施动画帧、衣柜整套帧待供包
- 店员清洁帧、公交车本体、推搡/追赶等事件专属帧缺失（现顶替，未冒充）
- 数值（装备/义肢/牌型/日租）待实玩调；包体约 173MB 加载，瘦身未定
