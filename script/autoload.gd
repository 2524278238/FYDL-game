extends Node

var enemy_templates_node = null
var building_templates_node = null

func _ready():
	# 注册怪物模板系统
	enemy_templates_node = preload("res://script/enemy_templates.gd").new()
	enemy_templates_node.name = "EnemyTemplates"
	get_tree().root.add_child.call_deferred(enemy_templates_node)
	
	# 注册建筑模板系统
	building_templates_node = preload("res://script/building/building_templates.gd").new()
	building_templates_node.name = "BuildingTemplates"
	get_tree().root.add_child.call_deferred(building_templates_node)

# 提供一个全局访问方法
func get_enemy_templates():
	return enemy_templates_node 

# 提供一个全局访问方法
func get_building_templates():
	return building_templates_node 
