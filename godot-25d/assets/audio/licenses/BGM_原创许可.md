《夜莺》原创BGM增补包 V1（8首，独立于此前164 OGG MASTER）

8首实际音频已提供，都是原创程序化合成器编曲，未使用外部音乐、采样、版权音乐旋律或他人录音。作曲和音色源代码可追溯，使用音频不要求运行Python。它们是配乐初版，正式游戏混音前请Hao试听确认。

将 assets/audio/music/ 下八个 OGG 复制进 godot-25d/assets/audio/music/，不要删除原3首音乐、battle_music.ogg 或164个已有MASTER资源。保留现有 audio_registry.json 的77个事件 (SFX/ambience)，另按 music_cues.json 的独立 cue table 绑定现有音乐状态机。music_cues.json是接入数据规范，并非已改好的 Godot 代码。

配乐对应：
01 market_day – 01:36 白昼街区，80 BPM，低调电钢琴及柔节奏
02 market_night – 02:00 夜市，64 BPM，冷调合成层、稀疏琴声
03 bar_noir – 01:47 酒吧，72 BPM，合成爵士琴、拨弦低音及轻打击，空间音源
04 safehouse – 01:36 家中/可选开机画面，60 BPM，稀疏琴声及空气音色
05 meditech – 01:47 办公楼，72 BPM，工业质感及低频悬念
06 combat_normal – 01:11 普通战斗，108 BPM，克制工业电子搏动
07 boss_sixarm – 01:36 E02真实BOSS战，140 BPM，六步重音、失真合成器和打击层
08 chapter1_ending – 01:36 第一章结尾，60 BPM，孤独琴声与弦乐合成层，渐隐非循环

1–7 均 loop=true；08 loop=false。使用对应的 AudioStreamOggVorbis.loop。普通战斗决策期及执行期同一音轨连续播放，可动态音量；严禁每次选牌重播。E02先正常办公室音乐，变身完成后淡入BOSS曲，胜利后停止，切结尾时只触发一次。结尾读档不会无条件重播剧情音乐。

音乐母带已按环境 -19~-21 LUFS、战斗 -15.8~-17 LUFS 定标，真实峰值低于-1 dBTP。建议统一音乐总线初始衰减，避免对白掩盖；不同曲目场景实试听调整，不按旧音轨音量盲目复用。Music 与 Ambience/SFX/Dialogue分离；酒吧使用 DiegeticMusic 和随主角移动的监听器。区间2秒左右交叉渐变，战斗约0.6–1秒渐变，对话适当ducking，允许用户独立关闭BGM。

注意AUDIOTEST现有脚本 hardcoded missing_bgm=8；改为真实文件存在、成功加载、时长、loop与路由断言。保持原164/77回归，另外记录BGM8/8，音频数不要误解为77事件要变85（BGM独立分类）。当前包已独立在Godot 4.8验证8/8资源加载和循环属性，尚未修改游戏仓库或实际接入运行。

验收需真实玩家走不同区域、正常战斗→BOSS变身和完成→结尾，录制音响切换/对白混音以及七首循环接缝。不要只提供静态成功输出；试听确认后再推新素材清单及Release。无新增音乐文件时使用旧音乐fallback，不能把重复曲目计作独立素材。
