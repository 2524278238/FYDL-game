# refinery_building.gd - 炼器坊内部建筑脚本
extends "res://script/building/internal_building.gd"

# 信号：当玩家与炼器坊交互时发出
signal refinery_interaction_requested(refinery_data)

# 重写setup方法，以确保建筑数据被正确存储
func setup(data: Dictionary):
	super.setup(data) # 调用父类的setup来加载贴图等
	self.internal_building_data = data # 保存建筑数据

# 当玩家点击建筑时，发出交互请求信号
func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		emit_signal("refinery_interaction_requested", internal_building_data) 