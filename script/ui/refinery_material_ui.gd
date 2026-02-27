# refinery_material_ui.gd
extends Control

# 选型数据（从上一步骤传入）
var refinery_selection = {}

# 已选材料
var selected_materials = []

# UI 节点引用
@onready var inventory_grid = $Panel/MainContainer/LeftPanel/InventoryScroll/InventoryGrid
@onready var selected_grid = $Panel/MainContainer/RightPanel/SelectedScroll/SelectedGrid
@onready var spirit_stone_input = $Panel/MainContainer/RightPanel/SpiritStoneInput
@onready var properties_text = $Panel/MainContainer/RightPanel/PropertiesScroll/PropertiesText
@onready var back_button = $Panel/ButtonContainer/BackButton
@onready var confirm_button = $Panel/ButtonContainer/ConfirmButton

# 预加载炼制过程UI
var process_ui_scene = preload("res://scence/ui/refinery_process_ui.tscn")

signal back_to_selection
signal start_refining(data)

func _ready():
	back_button.pressed.connect(_on_back_button_pressed)
	confirm_button.pressed.connect(_on_confirm_button_pressed)
	
	# 初始化界面，加载玩家背包中的材料
	populate_inventory()
	# 更新总属性显示
	update_total_properties()

# 公开方法，用于从外部设置选型数据
func set_selection_data(data: Dictionary):
	self.refinery_selection = data
	print("选材界面已接收选型数据: ", refinery_selection)

func _on_back_button_pressed():
	# 发射返回信号
	back_to_selection.emit()
	# 关闭自己
	queue_free()

func _on_confirm_button_pressed():
	# 收集选材数据
	var material_data = {
		"materials": selected_materials,
		"spirit_stones": int(spirit_stone_input.text) if spirit_stone_input.text.is_valid_int() else 0
	}
	
	# 合并选型和选材数据
	var final_data = refinery_selection.duplicate(true)
	final_data.merge(material_data)

	# 隐藏自己
	self.visible = false
	
	# 创建并显示炼制过程界面
	var process_ui = process_ui_scene.instantiate()
	get_parent().add_child(process_ui)
	process_ui.start_refining(final_data)
	
	# 当炼制过程结束后，整个炼器流程结束，关闭选材界面
	process_ui.tree_exited.connect(queue_free)

# 从玩家背包加载材料并显示
func populate_inventory():
	# 清空现有内容
	for child in inventory_grid.get_children():
		child.queue_free()
	
	if GameState.player_data and GameState.player_data.has("bag"):
		var inventory = GameState.player_data.bag
		for item in inventory:
			var item_data = ItemTemplates.get_item_template(int(item['item_id']))
			var quantity = item['count']
			# 检查是否是炼器材料（拥有material_properties）
			if item_data and item_data.has("material_properties"):
				var item_button = Button.new()
				item_button.text = "%s x%d" % [item_data.name, quantity]
				item_button.icon = load(item_data.icon_path) if item_data.has("icon_path") else null
				item_button.custom_minimum_size = Vector2(120, 40)
				item_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
				
				# 连接点击信号，并传递物品数据
				item_button.pressed.connect(_on_inventory_item_selected.bind(item_data))
				
				inventory_grid.add_child(item_button)

# 获取玩家背包中特定物品的数量
func get_player_item_count(item_id: int) -> int:
	if GameState.player_data and GameState.player_data.has("bag"):
		for item in GameState.player_data.bag:
			if int(item['item_id']) == item_id:
				return item['count']
	return 0

# 当背包中的材料被选择时调用
func _on_inventory_item_selected(item_data: Dictionary):
	# 检查玩家是否还有该材料
	var player_quantity = get_player_item_count(item_data.id)
	
	var selected_count = 0
	for mat in selected_materials:
		if mat.id == item_data.id:
			selected_count += 1
	
	if selected_count < player_quantity:
		selected_materials.append(item_data)
		update_selected_materials()
		update_total_properties()
		print("添加了材料: %s" % item_data.name)
	else:
		print("材料 %s 数量不足，无法添加！" % item_data.name)

# 更新已选材料列表
func update_selected_materials():
	# 清空现有内容
	for child in selected_grid.get_children():
		child.queue_free()
	
	var material_counts = {}
	for material in selected_materials:
		var mat_id = material.id
		if not material_counts.has(mat_id):
			material_counts[mat_id] = {"data": material, "count": 0}
		material_counts[mat_id].count += 1
		
	for mat_id in material_counts:
		var item_info = material_counts[mat_id]
		var item_data = item_info.data
		var count = item_info.count
		
		var item_button = Button.new()
		item_button.text = "%s x%d" % [item_data.name, count]
		item_button.icon = load(item_data.icon_path) if item_data.has("icon_path") else null
		item_button.custom_minimum_size = Vector2(100, 35)
		item_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT

		# 右键点击移除一个
		item_button.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
				_on_selected_item_removed(item_data)
		)

		selected_grid.add_child(item_button)

# 从已选列表中移除材料
func _on_selected_item_removed(item_data: Dictionary):
	for i in range(selected_materials.size() - 1, -1, -1):
		if selected_materials[i].id == item_data.id:
			selected_materials.remove_at(i)
			break # 只移除一个
	
	update_selected_materials()
	update_total_properties()
	print("移除了材料: ", item_data.name)


# 更新总属性预览
func update_total_properties():
	var total_properties = {}
	
	for material in selected_materials:
		if material.has("material_properties"):
			var props = material.material_properties
			for prop_name in props:
				if not total_properties.has(prop_name):
					total_properties[prop_name] = 0
				total_properties[prop_name] += props[prop_name]
	
	var text = ""
	var sorted_keys = total_properties.keys()
	sorted_keys.sort()
	
	for prop_name in sorted_keys:
		text += "%s: %s\n" % [prop_name, total_properties[prop_name]]
	
	if text.is_empty():
		text = "请选择材料..."
	
	properties_text.text = text

func _on_close_button_pressed():
	queue_free()
