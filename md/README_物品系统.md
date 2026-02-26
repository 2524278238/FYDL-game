# 风云大陆 - 物品系统说明

## 概述
新的物品系统使用ID-模板的方式管理游戏中的所有物品，提供了更好的可扩展性和维护性。

## 系统架构

### 1. 物品模板系统 (`script/item_templates.gd`)
- 包含所有物品的基础信息模板
- 每个物品有唯一的ID编号
- 物品属性包括：
  - `id`: 物品编号
  - `category`: 物品类别（消耗品、武器、防具、材料等）
  - `image_path`: 图片路径
  - `name`: 物品名称
  - `description`: 物品详情描述

### 2. 背包系统
- 玩家背包现在存储物品ID和数量，而不是直接存储物品信息
- 背包数据结构：`{"item_id": 1001, "count": 5}`
- 通过ID查找对应的物品模板获取显示信息

### 3. 物品分类
当前支持的物品类别：
- **消耗品**: 可以使用的物品（如血瓶、药水）
- **武器**: 装备类武器
- **防具**: 装备类防具
- **材料**: 制作材料

## 当前物品列表

| ID   | 名称   | 类别   | 描述                                    |
|------|--------|--------|-----------------------------------------|
| 1001 | 小血瓶 | 消耗品 | 恢复少量生命值的药水，可以在战斗中使用  |
| 1002 | 血核   | 消耗品 | 蕴含强大生命力的神秘血核，可以大幅恢复生命值 |
| 1003 | 水晶   | 材料   | 纯净的魔法水晶，可用于制作装备或法术道具 |
| 1004 | 陨铁   | 材料   | 从天而降的神秘金属，是锻造高级武器的珍贵材料 |
| 2001 | 铁剑   | 武器   | 普通的铁制长剑，锋利耐用，是冒险者的基础武器 |
| 3001 | 战盔   | 防具   | 坚固的战斗头盔，能够有效保护头部免受攻击 |
| 3002 | 板甲   | 防具   | 厚重的板式盔甲，提供优秀的防护能力      |
| 3003 | 领主靴 | 防具   | 贵族专用的精美靴子，不仅美观还能提供一定的防护 |

## 背包操作

### 基本操作
- **左键点击**: 查看物品详情
- **右键点击**: 打开操作菜单
  - 消耗品：使用/丢弃
  - 其他物品：查看详情/丢弃

### 物品使用效果
- **小血瓶 (1001)**: 恢复30点生命值
- **血核 (1002)**: 恢复100点生命值

## API 接口

### ItemTemplates 全局函数
```gdscript
# 获取物品模板
ItemTemplates.get_item_template(item_id: int) -> Dictionary

# 获取物品名称
ItemTemplates.get_item_name(item_id: int) -> String

# 获取物品图片路径
ItemTemplates.get_item_image_path(item_id: int) -> String

# 获取物品描述
ItemTemplates.get_item_description(item_id: int) -> String

# 获取物品类别
ItemTemplates.get_item_category(item_id: int) -> String

# 根据类别获取物品列表
ItemTemplates.get_items_by_category(category: String) -> Array
```

### GameState 背包管理函数
```gdscript
# 添加物品到背包
GameState.add_item_to_bag(item_id: int, count: int = 1)

# 从背包移除物品
GameState.remove_item_from_bag(item_id: int, count: int = 1) -> bool

# 检查背包中是否有指定物品
GameState.has_item_in_bag(item_id: int, count: int = 1) -> bool

# 获取背包中指定物品的数量
GameState.get_item_count_in_bag(item_id: int) -> int
```

## 扩展指南

### 添加新物品
1. 在 `script/item_templates.gd` 中添加新的物品模板
2. 将物品图片放入 `res://assets/items/` 目录
3. 如果是消耗品，在背包窗口的 `use_item()` 函数中添加使用逻辑

### 添加新物品类别
1. 在物品模板中使用新的 `category` 值
2. 在背包窗口的右键菜单逻辑中处理新类别
3. 根据需要添加特定的使用逻辑

## 文件结构
```
script/
├── item_templates.gd      # 物品模板系统
├── GameState.gd          # 游戏状态和背包管理
├── inventory_window.gd   # 背包窗口逻辑
└── main_scene.gd         # 主场景（包含测试代码）

assets/items/             # 物品图片资源
├── 小血瓶.png
├── 血核.png
├── 水晶.png
├── 陨铁.png
├── 铁剑.png
├── 战盔.png
├── 板甲.png
└── 领主靴.png
```

## 装备属性词条系统

### 概述
装备现在支持属性词条功能，每件装备可以提供多种属性加成，包括基础属性和战斗属性的提升。

### 属性词条格式
装备的属性词条以字典格式存储在物品模板中：
```gdscript
"attributes": {
    "attack": 15,      # 攻击力 +15
    "defense": 8,      # 防御力 +8
    "HPmax": 20,       # 生命上限 +20
    "Agi": 3,          # 敏捷 +3
    "sb": -10          # 闪避率 -10% (负面效果)
}
```

### 支持的属性类型

#### 基础属性
- `Str`: 膂力
- `Agi`: 敏捷
- `Int`: 智慧
- `Sta`: 根骨
- `Cha`: 魅力

#### 战斗属性
- `HPmax`: 生命上限
- `LLmax`: 灵力上限
- `NLmax`: 内力上限
- `attack`: 攻击力
- `defense`: 防御力
- `bj`: 暴击率
- `mz`: 命中率
- `bs`: 暴击倍率
- `sb`: 闪避率

### 当前装备属性

| 装备ID | 装备名称 | 属性词条 |
|--------|----------|----------|
| 2001 | 铁剑 | 攻击力+15, 暴击率+5% |
| 3001 | 战盔 | 防御力+8, 生命上限+20 |
| 3002 | 板甲 | 防御力+25, 生命上限+50, 闪避率-10% |
| 3003 | 领主靴 | 防御力+5, 闪避率+15%, 敏捷+3 |

### 属性加成机制

#### 装备时
- 自动将装备的属性词条加到角色属性上
- 生命上限增加时，按比例增加当前生命值
- 其他上限属性增加时，当前值保持不变

#### 卸下时
- 自动从角色属性中减去装备的属性词条
- 生命上限减少时，确保当前生命值不超过新上限
- 其他上限属性减少时，确保当前值不超过新上限

### 界面显示

#### 物品提示
装备类物品的提示信息会显示：
- 物品名称和描述
- 属性加成列表（格式：属性名 +数值）

#### 属性窗口
- 有装备加成的属性显示为：`基础值+装备加成=总值`
- 有装备加成的属性文字显示为浅绿色
- 百分比属性会自动添加%符号

#### 装备窗口
- 已装备物品的提示信息包含属性词条
- 支持右键卸下装备

### API 接口

#### ItemTemplates 新增函数
```gdscript
# 获取装备属性词条
ItemTemplates.get_item_attributes(item_id: int) -> Dictionary

# 获取装备属性描述文本
ItemTemplates.get_attributes_description(item_id: int) -> String

# 获取属性显示名称
ItemTemplates.get_attribute_display_name(attr_name: String) -> String
```

#### GameState 新增函数
```gdscript
# 应用装备属性加成
GameState.apply_equipment_attributes(item_id: int, is_equip: bool)

# 计算总装备属性加成
GameState.get_total_equipment_attributes() -> Dictionary

# 获取基础属性值（不包含装备加成）
GameState.get_base_attribute(attr_name: String) -> int
```

### 扩展指南

#### 添加新属性类型
1. 在 `ItemTemplates.get_attribute_display_name()` 中添加新属性的显示名称
2. 在装备模板中使用新属性名作为键
3. 确保 `GameState.player_data` 中包含对应的属性字段

#### 添加特殊效果
可以在 `GameState.apply_equipment_attributes()` 中为特定属性添加特殊处理逻辑，如：
- 属性上限变化时的特殊处理
- 负面效果的限制检查
- 属性间的相互影响

### 注意事项
- 装备属性加成是实时计算的，装备/卸下时立即生效
- 负数属性词条表示负面效果（如重甲的闪避率减少）
- 属性词条支持小数，但显示时会转换为整数
- 装备属性不会影响角色的基础成长，只是临时加成 