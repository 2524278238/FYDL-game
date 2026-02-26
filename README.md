# 风云大陆 (FY-game) 🌪️

![Godot 4.3](https://img.shields.io/badge/Godot-4.3-blue?logo=godotengine&logoColor=white)
![Status](https://img.shields.io/badge/Status-In%20Development-orange)

> 一个基于 Godot 4.3 开发的 2D 开放世界 ARPG 游戏，旨在构建一个拥有深度 NPC 交互和动态战斗体验的修仙/奇幻世界。

## 📖 项目简介

**风云大陆** 目前处于早期开发阶段（Alpha）。本项目探索了高级 NPC AI 行为逻辑和流畅的 2D 战斗体验。玩家可以在这个世界中探索、战斗、收集资源、与拥有独特个性的 NPC 互动。

## ✨ 核心特性

### ⚔️ 动态战斗系统 (Combat System)
类似于《泰拉瑞亚》的战斗手感，摆脱传统回合制或简单的碰撞判定。
- **方向判定**: 武器根据角色移动方向进行 90° 扇形挥舞攻击。
- **数值深度**: 完整的伤害计算公式 `(攻击 - 防御) * 暴击倍率`，包含 **闪避**、**暴击** 等机制。
- **多元素支持**: 预设物理、火焰、真实伤害等多种伤害类型。

### 🧠 智能 NPC AI (Utility AI)
告别只会站桩的 NPC！本项目采用了 **效用理论 (Utility AI)** 驱动的决策系统。
- **性格维度**: 每个 NPC 拥有 `好战性`、`利他性`、`贪婪度`、`谨慎度`、`守序性` 5 大性格特征。
- **动态决策**: NPC 会根据环境（血量、敌人、宝物）和自身性格计算每个行为的得分，从而做出完全不同的反应（如贪婪的 NPC 会优先抢战利品，而谨慎的 NPC 会在残血时逃跑）。

### 🎒 物品与库存系统
- **ID-Template 架构**: 物品数据与实例分离，极易扩展。
- **丰富分类**: 支持 `消耗品`、`武器`、`防具`、`材料` 等多种物品类型。
- **交互**: 完整的背包 UI，支持物品的使用、丢弃和装备。

## 🛠️ 技术栈

- **引擎**: Godot Engine 4.3 (Forward Plus)
- **语言**: GDScript
- **美术风格**: 2D Pixel Art (部分素材来自 Mixamo 转 2D)

## 📂 目录结构

```
FY-game/
├── assets/          # 游戏资源（图片、音频、TileSet）
├── scence/          # 场景文件 (.tscn)
│   ├── building/    # 建筑场景
│   ├── trade/       # 交易界面
│   └── ...
├── script/          # 脚本代码 (.gd)
│   ├── combat_system.gd  # 战斗核心逻辑
│   ├── npc_ai.gd         # NPC 智能逻辑
│   ├── item_templates.gd # 物品数据库
│   └── ...
├── md/              # 开发文档和设计笔记
└── project.godot    # Godot 项目配置文件
```

## 🚀 快速开始

1. **环境要求**: 安装 [Godot Engine 4.3](https://godotengine.org/download) 或更高版本。
2. **克隆项目**:
   ```bash
   git clone https://github.com/yourusername/FY-game.git
   ```
3. **导入项目**:
   - 打开 Godot 引擎。
   - 点击 "Import" (导入)。
   - 选择项目根目录下的 `project.godot` 文件。
4. **运行**:
   - 点击编辑器右上角的 "Play" 按钮 (或按 `F5`) 启动主场景。

## 📝 开发计划 (Roadmap)

- [x] 基础移动与动画系统
- [x] 核心战斗框架（近战）
- [x] 基础物品与背包系统
- [x] NPC 效用 AI 框架设计
- [ ] 完善 NPC 行为树与交互对话
- [ ] 添加更多技能与远程武器
- [ ] 完善地图生成与场景切换
- [ ] 存档/读档系统优化

## 📄 许可证

本项目采用 MIT 许可证。详见 [LICENSE](LICENSE) 文件。
