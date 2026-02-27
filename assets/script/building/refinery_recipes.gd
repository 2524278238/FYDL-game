 # refinery_recipes.gd - 炼器配方数据库
extends Node

# 炼制物品库
# key: 物品ID
# value: 炼制该物品所需的目标属性字典
var recipes = {
	2003: { # 地爆天星
		"type": "法宝-攻击", # 炼制类型
		"target_properties": {
			"坚硬": 80,
			"蕴能": 120,
			"通灵": 60,
			"稳定": 50,
			"土": 100, # 核心属性
			"金": 30   # 辅助属性
		},
		"required_hands": ["灵力炼制"] # 所需的炼制手法
	}
}

# 根据物品ID获取配方
func get_recipe(item_id: int) -> Dictionary:
	return recipes.get(item_id, {})

# 获取所有可以被炼制的物品配方
func get_all_recipes() -> Dictionary:
	return recipes
