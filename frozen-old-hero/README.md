# 老主角/老敌人模型冻结目录（Hao 2026-12-24 定版）

老主角模型冻结、暂时全部禁用，改用 Hao 人物包新模型。
本目录保留可回滚，不删除；已移出 Godot 工程（godot-25d/assets/），
不会被导入/导出/加载。

## 内容（assets/，938 文件含 .import）
- bt-hero-* / bt2-hero-*：旧战斗主角帧（程序化扁平蓝围巾模型）
- bt-enemy-* / bt2-enemy-*：旧战斗敌人帧
- hero-0..7：旧走路帧（新走路 hero2-*）
- hero2-eye-*：旧眼罩层（已停用）
- ui-sil-*：旧 UI 剪影（已用新帧轮廓重生成同名文件回工程）

## 代码护栏
- main.gd load_tex / battle_group.gd _tex：引用上述前缀直接
  push_error("FROZEN_OLD_MODEL_BLOCKED ...") 并返回 null，不静默回退。
- 旧三拍 _bt_pose_name 已映射到 btp-* 新帧。
- 缺新帧的动作列清单报 Hao，不用老帧顶。

## 回滚
把 assets/ 文件复制回 godot-25d/assets/ 并移除护栏即可（须 Hao 发话）。
