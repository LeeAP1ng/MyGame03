# MyGame03 · 像素海岛农场（Godot 4.7.2）

基于 **Godot 4.7.2** 打造的像素风 2.5D 群岛经营与冒险游戏，灵感结合《潜水员戴夫》高像素视觉质感、《星露谷物语》种田/挖矿/钓鱼与《卡通农场》牧场养成/工坊订单。

## 核心玩法与特性
- **80×52 连续弯曲海岛群岛**：主岛农场/牧场/矿区与 6 座外海矿石岛屿通过有向距离场（SDF）与世界空间 Shader（`island_terrain.gdshader`、`tropical_ocean.gdshader`、`shoreline_foam.gdshader`）实现弯曲自然沙滩与分层海浪。
- **完整养成闭环**：开垦翻土、播种（小麦/胡萝卜/草莓）、浇水、多阶段生长摇曳与收获；饲养小鸡/奶牛产蛋产奶；矿石采集与工坊加工；村民高价订单板、商店扩建、仓储出售与昼夜/天气变化。
- **工具切换与动作交互**：人物、动物、作物与果树均配备多帧动画与粒子反馈，支持底部 `1-7` 快捷栏手持切换与分工具操作动画（挥锄、水壶泼水、撒种、采矿、海边蓄力抛竿与拉扯钓鱼、划船出海登岛）。

## 目录结构
- `scenes/Main.tscn`：主入口场景
- `scripts/core/`：`iso_math.gd`、`item_catalog.gd`、`farm_state.gd`
- `scripts/world/`：`farm_world.gd`、`sprite_loader.gd` 及角色/动物节点脚本
- `scripts/ui/`：`farm_hud.gd`（木纹像素 HUD、订单/商店/工坊/仓库弹窗与群岛小地图）
- `assets/`：高像素精灵图集、工具图标、地形砖与世界空间 Shader
- `scripts/tests/verify_farm.gd`：核心逻辑与主场景无头回归校验

## 本地运行与测试
```bash
/Users/liaping/Downloads/Godot.app/Contents/MacOS/Godot --headless --path /Users/liaping/Documents/MyProjects/MyGame03 --script res://scripts/tests/verify_farm.gd
```
