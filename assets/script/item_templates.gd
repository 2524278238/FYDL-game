# item_templates.gd
extends Node

# 物品模板字典
var item_templates = {
	1001: {
		"id": 1001,
		"category": "消耗品",
		"image_path": "res://assets/items/小血瓶.png",
		"name": "小血瓶",
		"description": "恢复少量生命值的药水，可以在战斗中使用。",
		"value": 10, # 灵石价值
		"item_type": "healing",  # 物品类型：healing(治疗), buff(增益), debuff(减益)
		"effect": {
			"HP": 30,  # 恢复30点生命值
		},
		"cooldown": 10.0,  # 使用冷却时间（秒）
		"duration": 0.0,  # 持续时间（0表示即时效果）
		"stackable": true  # 是否可叠加使用
	},
	1002: {
		"id": 1002,
		"category": "消耗品",
		"image_path": "res://assets/items/血核.png",
		"name": "血核",
		"description": "蕴含强大生命力的神秘血核，可以大幅恢复生命值。",
		"value": 50, # 灵石价值
		"item_type": "healing",
		"effect": {
			"HP": 100,  # 恢复100点生命值
		},
		"cooldown": 5.0,  # 使用冷却时间（秒）
		"duration": 0.0,  # 持续时间（0表示即时效果）
		"stackable": true
	},
	1003: {
		"id": 1003,
		"category": "炼器材料",
		"image_path": "res://assets/items/水晶.png",
		"name": "水晶",
		"description": "纯净的魔法水晶，可用于制作装备或法术道具。",
		"value": 25, # 灵石价值
		"material_properties": {
			"蕴能": 20,
			"通灵": 15,
			"稳定": 10,
			"坚硬": 5,
			"水": 10
		}
	},
	1004: {
		"id": 1004,
		"category": "炼器材料",
		"image_path": "res://assets/items/陨铁.png",
		"name": "陨铁",
		"description": "从天而降的神秘金属，是锻造高级武器的珍贵材料。",
		"value": 80, # 灵石价值
		"material_properties": {
			"坚硬": 30,
			"锋锐": 25,
			"蕴能": 10,
			"稳定": 30,
			"金": 15
		}
	},
	1010: {
		"id": 1010,
		"category": "材料",
		"image_path": "res://assets/items/石材.png",
		"name": "石材",
		"description": "普通的石材，却有很多作用。",
		"value": 1 # 灵石价值
	},
	1011: {
		"id": 1011,
		"category": "材料",
		"image_path": "res://assets/items/木材.png",
		"name": "木材",
		"description": "普通的木材，却有很多作用。",
		"value": 1 # 灵石价值
	},
	1012: {
		"id": 1012,
		"category": "材料",
		"image_path": "res://assets/items/生机草.png",
		"name": "生机草",
		"description": "风云大陆上广泛分布的草药，蕴含勃勃生机的力量。",
		"value": 10 # 灵石价值
	},
	1013: {
		"id": 1013,
		"category": "材料",
		"image_path": "res://assets/items/聚灵草.png",
		"name": "聚灵草",
		"description": "普通的杂草，却吸收了天地灵气，变得不再普通。",
		"value": 10 # 灵石价值
	},
	# 新增一些示例消耗品
	1005: {
		"id": 1005,
		"category": "消耗品",
		"image_path": "res://assets/items/灵力药水.png",  # 临时使用水晶图片
		"name": "灵力药水",
		"description": "恢复灵力的神奇药水。",
		"value": 20, # 灵石价值
		"item_type": "healing",
		"effect": {
			"LL": 50,  # 恢复50点灵力
		},
		"cooldown": 3.0,
		"duration": 0.0,
		"stackable": true
	},
	1006: {
		"id": 1006,
		"category": "消耗品",
		"image_path": "res://assets/items/力量药水.png",  # 临时使用陨铁图片
		"name": "力量药剂",
		"description": "暂时大幅提升攻击力的药剂。",
		"value": 35, # 灵石价值
		"item_type": "buff",
		"effect": {
			"attack": 15,  # 增加15点攻击力
		},
		"cooldown": 1.0,
		"duration": 30.0,  # 持续30秒
		"stackable": false  # 增益效果不可叠加
	},
	1007: {
		"id": 1007,
		"category": "消耗品",
		"image_path": "res://assets/items/永久体质丹.png",  # 临时使用水晶图片
		"name": "永久体质丹",
		"description": "永久增加生命上限的珍贵丹药。",
		"value": 200, # 灵石价值
		"item_type": "permanent",
		"effect": {
			"HPmax": 20,  # 永久增加20点生命上限
		},
		"cooldown": 0.0,  # 无冷却
		"duration": -1.0,  # -1表示永久效果
		"stackable": true  # 永久效果可叠加
	},
	2001: {
		"id": 2001,
		"category": "装备-主武器",
		"image_path": "res://assets/items/铁剑.png",
		"name": "铁剑",
		"description": "普通的铁制长剑，锋利耐用，是冒险者的基础武器。",
		"value": 120, # 灵石价值
		"weapon_type": "melee",  # 近战武器
		"attributes": {
			"attack": 150,      # 攻击力 +15
			"bj": 5           # 暴击率 +5%
		}
	},
	2002: {
		"id": 2002,
		"category": "装备-主武器",
		"image_path": "res://assets/items/灵能枪.png",
		"name": "灵能枪",
		"description": "使用灵能驱动的远程武器，射出高能量子弹攻击敌人。",
		"value": 300, # 灵石价值
		"weapon_type": "ranged",  # 远程武器
		"attributes": {
			"base_damage": 125,    # 基础伤害（不受玩家攻击力影响）
			"fire_rate": 0.8,     # 射速（秒/发）
			"range": 300,         # 射程（像素）
			"bullet_speed": 400,  # 子弹速度（像素/秒）
			"bj": 8              # 暴击率 +8%
		}
	},
	2003: {
		"id": 2003,
		"category": "装备-法宝",
		"image_path": "res://assets/items/地爆天星.png",
		"name": "地爆天星",
		"description": "传闻中足以毁灭城池的禁术法宝，引动岩与土的力量。",
		"value": 5000,
		"grants_skill": 1004, # 装备时授予的技能ID
		"attributes": {
			"神通": 100, # 假设一个法宝伤害的属性
			"范围": 50
		}
	},
	3001: {
		"id": 3001,
		"category": "装备-头盔",
		"image_path": "res://assets/items/战盔.png",
		"name": "战盔",
		"description": "坚固的战斗头盔，能够有效保护头部免受攻击。",
		"value": 80, # 灵石价值
		"attributes": {
			"defense": 8,     # 防御力 +8
			"HPmax": 20       # 生命上限 +20
		}
	},
	3002: {
		"id": 3002,
		"category": "装备-身甲",
		"image_path": "res://assets/items/板甲.png",
		"name": "板甲",
		"description": "厚重的板式盔甲，提供优秀的防护能力。",
		"value": 250, # 灵石价值
		"attributes": {
			"defense": 25,    # 防御力 +25
			"HPmax": 50,      # 生命上限 +50
			"sb": -10         # 闪避率 -10% (重甲的缺点)
		}
	},
	3003: {
		"id": 3003,
		"category": "装备-鞋子",
		"image_path": "res://assets/items/领主靴.png",
		"name": "领主靴",
		"description": "贵族专用的精美靴子，不仅美观还能提供一定的防护。",
		"value": 150, # 灵石价值
		"attributes": {
			"defense": 5,     # 防御力 +5
			"sb": 15,         # 闪避率 +15%
			"Agi": 3          # 敏捷 +3
		}
	}
}

# 根据物品ID获取物品模板
func get_item_template(item_id: int) -> Dictionary:
	if item_templates.has(item_id):
		return item_templates[item_id].duplicate(true)  # 返回深拷贝
	return {}

# 根据物品ID获取物品名称
func get_item_name(item_id: int) -> String:
	var template = get_item_template(item_id)
	return template.get("name", "未知物品")

# 根据物品ID获取物品图片路径
func get_item_image_path(item_id: int) -> String:
	var template = get_item_template(item_id)
	return template.get("image_path", "")

# 根据物品ID获取物品描述
func get_item_description(item_id: int) -> String:
	var template = get_item_template(item_id)
	return template.get("description", "")

# 根据物品ID获取物品类别
func get_item_category(item_id: int) -> String:
	var template = get_item_template(item_id)
	return template.get("category", "")

# 获取所有物品模板
func get_all_item_templates() -> Dictionary:
	return item_templates

# 根据类别获取物品列表
func get_items_by_category(category: String) -> Array:
	var items = []
	for item_id in item_templates.keys():
		var template = item_templates[item_id]
		if template.get("category", "") == category:
			items.append(template)
	return items

# 根据物品ID获取装备属性词条
func get_item_attributes(item_id: int) -> Dictionary:
	var template = get_item_template(item_id)
	return template.get("attributes", {})

# 获取装备属性描述文本
func get_attributes_description(item_id: int) -> String:
	var attributes = get_item_attributes(item_id)
	if attributes.is_empty():
		return ""
	
	var desc_parts = []
	for attr_name in attributes.keys():
		var value = attributes[attr_name]
		var display_name = get_attribute_display_name(attr_name)
		var sign = "+" if value >= 0 else ""
		desc_parts.append("%s %s%s" % [display_name, sign, value])
	
	return "\n属性加成:\n" + "\n".join(desc_parts)

# 获取属性的显示名称
func get_attribute_display_name(attr_name: String) -> String:
	var display_names = {
		"Str": "膂力",
		"Agi": "敏捷", 
		"Int": "智慧",
		"Sta": "根骨",
		"Cha": "魅力",
		"HPmax": "生命上限",
		"LLmax": "灵力上限",
		"NLmax": "内力上限",
		"attack": "攻击力",
		"defense": "防御力",
		"bj": "暴击率",
		"mz": "命中率",
		"bs": "暴击倍率",
		"sb": "闪避率",
		"base_damage": "基础伤害",
		"fire_rate": "射速",
		"range": "射程",
		"bullet_speed": "弹速"
	}
	return display_names.get(attr_name, attr_name)

# 检查武器是否为远程武器
func is_ranged_weapon(item_id: int) -> bool:
	var template = get_item_template(item_id)
	return template.get("weapon_type", "") == "ranged"

# 检查武器是否为近战武器
func is_melee_weapon(item_id: int) -> bool:
	var template = get_item_template(item_id)
	return template.get("weapon_type", "") == "melee"

# 检查物品是否为消耗品
func is_consumable_item(item_id: int) -> bool:
	var template = get_item_template(item_id)
	return template.get("category", "") == "消耗品"

# 获取消耗品的效果
func get_item_effect(item_id: int) -> Dictionary:
	var template = get_item_template(item_id)
	return template.get("effect", {})

# 获取消耗品的类型
func get_item_type(item_id: int) -> String:
	var template = get_item_template(item_id)
	return template.get("item_type", "")

# 获取消耗品的冷却时间
func get_item_cooldown(item_id: int) -> float:
	var template = get_item_template(item_id)
	return template.get("cooldown", 0.0)

# 获取消耗品的持续时间
func get_item_duration(item_id: int) -> float:
	var template = get_item_template(item_id)
	return template.get("duration", 0.0)

# 检查消耗品效果是否可叠加
func is_item_stackable(item_id: int) -> bool:
	var template = get_item_template(item_id)
	return template.get("stackable", false)

# 检查物品是否为治疗类消耗品
func is_healing_item(item_id: int) -> bool:
	return get_item_type(item_id) == "healing"

# 检查物品是否为增益类消耗品
func is_buff_item(item_id: int) -> bool:
	return get_item_type(item_id) == "buff"

# 检查物品是否为永久增强类消耗品
func is_permanent_item(item_id: int) -> bool:
	return get_item_type(item_id) == "permanent"

# 获取消耗品的详细描述（包含效果信息）
func get_consumable_description(item_id: int) -> String:
	var template = get_item_template(item_id)
	if not is_consumable_item(item_id):
		return template.get("description", "")
	
	var desc = template.get("description", "")
	var effect = get_item_effect(item_id)
	var item_type = get_item_type(item_id)
	var duration = get_item_duration(item_id)
	var cooldown = get_item_cooldown(item_id)
	
	if not effect.is_empty():
		desc += "\n\n效果："
		for attr_name in effect.keys():
			var value = effect[attr_name]
			var attr_display = get_attribute_display_name(attr_name)
			
			if item_type == "healing":
				desc += "\n• 恢复 %d 点%s" % [value, attr_display]
			elif item_type == "buff":
				desc += "\n• 增加 %d 点%s" % [value, attr_display]
			elif item_type == "permanent":
				desc += "\n• 永久增加 %d 点%s" % [value, attr_display]
		
		# 添加持续时间信息
		if duration > 0:
			desc += "\n• 持续时间：%.1f秒" % duration
		elif duration == -1:
			desc += "\n• 效果：永久"
		
		# 添加冷却时间信息
		if cooldown > 0:
			desc += "\n• 冷却时间：%.1f秒" % cooldown
	
	return desc 

# 获取所有消耗品
func get_consumable_items() -> Array:
	return get_items_by_category("消耗品")

# 获取所有装备物品
func get_equipment_items() -> Array:
	var equipment_items = []
	for item_id in item_templates.keys():
		var template = item_templates[item_id]
		var category = template.get("category", "")
		if category.begins_with("装备-"):
			equipment_items.append(template)
	return equipment_items

# 获取特定装备槽位的物品
func get_equipment_by_slot(slot: String) -> Array:
	var slot_items = []
	var target_category = "装备-" + slot
	for item_id in item_templates.keys():
		var template = item_templates[item_id]
		if template.get("category", "") == target_category:
			slot_items.append(template)
	return slot_items 

# 根据物品ID获取物品价值
func get_item_value(item_id: int) -> int:
	var template = get_item_template(item_id)
	return template.get("value", 0)

# 获取装备总价值
func get_total_value(items: Array) -> int:
	var total_value = 0
	for item in items:
		var item_id = item.get("item_id", 0)
		var count = item.get("count", 1)
		total_value += get_item_value(item_id) * count
	return total_value 
