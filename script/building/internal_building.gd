# internal_building.gd
extends Area2D

@onready var sprite = $Sprite2D
@onready var collision_shape = $CollisionShape2D

var internal_building_data: Dictionary

signal clicked(data)

# 设置内部建筑
func setup(data: Dictionary):
	self.internal_building_data = data
	
	var building_id = data.get("id", 0)
	var template = BuildingTemplates.get_internal_building_template(building_id)
	
	if template.is_empty():
		return
	
	# 加载图片
	var image_path = template.get("image_path", "")
	if image_path != "":
		sprite.texture = load(image_path)
	
	# 关键修复：直接从加载的纹理中获取真实的尺寸
	var actual_size = sprite.texture.get_size()
	
	# 创建一个全新的Shape资源，并使用图片的真实尺寸
	var new_shape = RectangleShape2D.new()
	new_shape.size = actual_size
	collision_shape.shape = new_shape

# 处理点击事件
func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		emit_signal("clicked", internal_building_data)
