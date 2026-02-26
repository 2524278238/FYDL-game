# ResourceTemplates.gd - 资源点模板系统
extends Node

# 资源点模板数据
var resource_templates = {
	1001: {  # 岩石矿点
		"id": 1001,
		"name": "岩石",
		"image_path": "res://assets/resource/岩石.png",
		"products": {
			1010: [0.8, 3],  # 石材：80%概率，收获3个
			1011: [0.2, 1]   # 木材：20%概率，收获1个（岩石中偶尔有寄生植物）
		},
		"harvest_difficulty": 3.0,  # 采集时间3秒
		"resource_amount": 5,       # 可采集5次
		"max_spawn_count": 8,       # 地图最多8个
		"respawn_interval": 30.0,   # 30秒刷新一个
		"size": Vector2(32, 32)     # 资源点大小
	},
	1002: {  # 树木资源点
		"id": 1002,
		"name": "树木",
		"image_path": "res://assets/resource/树木.png",
		"products": {
			1011: [0.9, 4],  # 木材：90%概率，收获4个
			1010: [0.1, 1]   # 石材：10%概率，收获1个（根部可能有石块）
		},
		"harvest_difficulty": 2.5,  # 采集时间2.5秒
		"resource_amount": 6,       # 可采集6次
		"max_spawn_count": 10,      # 地图最多10个
		"respawn_interval": 25.0,   # 25秒刷新一个
		"size": Vector2(40, 48)     # 资源点大小
	},
	1003: {  # 生机草资源点
		"id": 1003,
		"name": "生机草",
		"image_path": "res://assets/resource/生机草.png",
		"products": {
			1012: [0.7, 2],  # 生机草：70%概率，收获2个
			1013: [0.3, 1]   # 聚灵草：30%概率，收获1个
		},
		"harvest_difficulty": 1.5,  # 采集时间1.5秒
		"resource_amount": 3,       # 可采集3次
		"max_spawn_count": 12,      # 地图最多12个
		"respawn_interval": 20.0,   # 20秒刷新一个
		"size": Vector2(24, 24)     # 资源点大小
	},
	1004: {  # 聚灵草资源点
		"id": 1004,
		"name": "聚灵草",
		"image_path": "res://assets/resource/聚灵草.png",
		"products": {
			1013: [0.8, 3],  # 聚灵草：80%概率，收获3个
			1012: [0.4, 1]   # 生机草：40%概率，收获1个
		},
		"harvest_difficulty": 2.0,  # 采集时间2秒
		"resource_amount": 4,       # 可采集4次
		"max_spawn_count": 6,       # 地图最多6个（稀有资源）
		"respawn_interval": 45.0,   # 45秒刷新一个
		"size": Vector2(28, 28)     # 资源点大小
	}
}

# 获取资源点模板
func get_resource_template(resource_id: int) -> Dictionary:
	return resource_templates.get(resource_id, {})

# 获取资源点名称
func get_resource_name(resource_id: int) -> String:
	var template = get_resource_template(resource_id)
	return template.get("name", "未知资源")

# 获取所有资源点ID
func get_all_resource_ids() -> Array:
	return resource_templates.keys()

# 检查是否是有效的资源点ID
func is_valid_resource_id(resource_id: int) -> bool:
	return resource_templates.has(resource_id)

# 获取资源点的产物信息
func get_resource_products(resource_id: int) -> Dictionary:
	var template = get_resource_template(resource_id)
	return template.get("products", {}) 