# BuildingTemplates.gd - 建筑模板数据
extends Node

# 建筑模板字典
var building_templates = {
	1001: {
		"id": 1001,
		"name": "青松村", 
		"type": "聚居点-村庄",
		"owner":null,
		"population": 150,
		"max_population": 200,
		"internal_buildings": [
			{"id": 2001, "position": Vector2(500, 100)}, # 良田
			{"id": 2002, "position": Vector2(220, 150)}, # 磨坊
			{"id": 2003, "position": Vector2(450, 450)}, # 房屋
			{"id": 2004, "position": Vector2(300, 300)}, # 商店
		],
		"wealth": 500,
		"food": 300,
		"area_size":20,
		"warehouse": [  # 建筑仓库，格式类似玩家背包
			{"item_id": 1003, "count": 10}, # 水晶 x10
			{"item_id": 1004, "count": 5},  # 陨铁 x5
			{"item_id": 1001, "count": 20}, # 小血瓶 x20
		],
		"image_path": "res://assets/buildings/村庄.png",
		"size": Vector2(64, 64)  # 建筑在地图上的显示大小
	},
	1002: {
		"id": 1002,
		"name": "石桥村",
		"type": "聚居点-村庄", 
		"owner":null,
		"population": 200,
		"max_population": 200,
		"internal_buildings": [
			{"id": 2001, "position": Vector2(500, 100)}, # 良田
			{"id": 2002, "position": Vector2(220, 150)}, # 磨坊
			{"id": 2003, "position": Vector2(450, 450)}, # 房屋
		],
		"wealth": 750,
		"food": 450,
		"area_size":20,
		"warehouse": [  # 建筑仓库
			{"item_id": 1002, "count": 8},  # 血核 x8
			{"item_id": 1005, "count": 15}, # 灵力药水 x15
			{"item_id": 2001, "count": 2},  # 铁剑 x2
		],
		"image_path": "res://assets/buildings/村庄.png",
		"size": Vector2(64, 64)
	},
	1003: {
		"id": 1003,
		"name": "长安城",
		"type": "聚居点-城镇",
		"owner":null,
		"population": 2000,
		"max_population": 2000,
		"internal_buildings": [
			{"id": 2004, "position": Vector2(400, 200)}, # 商店
			{"id": 2005, "position": Vector2(600, 300)} # 炼器坊
		],
		"wealth": 5000,
		"food": 3000,
		"area_size":100,
		"warehouse": [  # 建筑仓库
			{"item_id": 1003, "count": 50}, # 水晶 x50
			{"item_id": 1004, "count": 30}, # 陨铁 x30
			{"item_id": 1007, "count": 5},  # 永久体质丹 x5
			{"item_id": 2002, "count": 3},  # 灵能枪 x3
			{"item_id": 3002, "count": 2},  # 板甲 x2
		],
		"image_path": "res://assets/buildings/城镇.png", 
		"size": Vector2(96, 96)  # 城镇比村庄大一些
	},
	1004: {
		"id": 1004,
		"name": "洛阳城",
		"type": "聚居点-城镇",
		"owner":null,
		"population": 1800,
		"max_population": 2000,
		"internal_buildings": [], # 城镇暂时为空，改为空数组
		"wealth": 4500,
		"food": 2700,
		"area_size":100,
		"warehouse": [  # 建筑仓库
			{"item_id": 1006, "count": 20}, # 力量药剂 x20
			{"item_id": 1001, "count": 100}, # 小血瓶 x100
			{"item_id": 3001, "count": 5},  # 战盔 x5
			{"item_id": 3003, "count": 3},  # 领主靴 x3
		],
		"image_path": "res://assets/buildings/城镇.png",
		"size": Vector2(96, 96)
	}
}

# 内部建筑模板字典
var internal_building_templates = {
	2001: {
		"id": 2001,
		"name": "良田",
		"description": "生产粮食的基础设施，保障聚居点的食物供应。",
		"area_size": 4,
		"image_path": "res://assets/buildings/良田.png",
		"size": Vector2(48, 48),
		"max_man":50, #表示每块田最多可供多少人耕种
		"effects": {
			"food_production": 1  # 假设每块良田每周期生产1单位粮食
		}
	},
	2002: {
		"id": 2002,
		"name": "磨坊",
		"description": "将谷物加工成面粉，提升粮食的利用效率。",
		"area_size": 2,
		"image_path": "res://assets/buildings/磨坊.png",
		"size": Vector2(32, 32),
		"effects": {
			"food_modifier": 0.1 # 提升10%的粮食产出
		}
	},
	2003: {
		"id": 2003,
		"name": "房屋",
		"description": "为居民提供住所，是增加人口上限的基础。",
		"area_size": 1,
		"image_path": "res://assets/buildings/房屋.png",
		"size": Vector2(24, 24),
		"effects": {
			"population_capacity": 5 # 每间房屋增加5人口上限
		}
	},
	2004: {
		"id": 2004,
		"name": "商店",
		"description": "商人的交易场所，玩家可以在这里购买和出售各种物品。",
		"area_size": 3,
		"image_path": "res://assets/buildings/房屋.png",
		"size": Vector2(40, 40),
		"effects": {
			"trade_enabled": true  # 启用交易功能
		}
	},
	2005: {
		"id": 2005,
		"name": "炼器坊",
		"description": "炼制法宝、兵器、机械的核心建筑。",
		"area_size": 5,
		"image_path": "res://assets/buildings/炼器坊.png",
		"size": Vector2(40, 40),
		"effects": {
			"refining_enabled": true  # 启用炼器功能
		}
	}
}

# 获取建筑模板
func get_building_template(building_id: int) -> Dictionary:
	return building_templates.get(building_id, {})

# 获取内部建筑模板
func get_internal_building_template(building_id: int) -> Dictionary:
	return internal_building_templates.get(building_id, {})

# 获取建筑名称
func get_building_name(building_id: int) -> String:
	var template = get_building_template(building_id)
	return template.get("name", "未知建筑")

# 获取建筑类型
func get_building_type(building_id: int) -> String:
	var template = get_building_template(building_id)
	return template.get("type", "未知类型")

# 检查建筑ID是否有效
func is_valid_building_id(building_id: int) -> bool:
	return building_id in building_templates

# 获取所有建筑ID列表
func get_all_building_ids() -> Array:
	return building_templates.keys()

# 根据类型过滤建筑
func get_buildings_by_type(building_type: String) -> Array:
	var result = []
	for building_id in building_templates:
		var template = building_templates[building_id]
		if template.get("type", "") == building_type:
			result.append(building_id)
	return result

# 获取村庄建筑
func get_village_buildings() -> Array:
	return get_buildings_by_type("聚居点-村庄")

# 获取城镇建筑  
func get_town_buildings() -> Array:
	return get_buildings_by_type("聚居点-城镇") 