extends Panel

@onready var close_button = $VBoxContainer/CloseButton
@onready var equipment_grid = $VBoxContainer/EquipmentGrid

# 装备槽位按钮的引用
var slot_buttons = {}

func _ready():
	close_button.pressed.connect(_on_close_pressed)
	setup_equipment_slots()

func setup_equipment_slots():
	# 清空现有内容
	for child in equipment_grid.get_children():
		child.queue_free()
	
	# 装备槽位列表
	var slots = ["主武器", "副武器", "头盔", "身甲", "鞋子", "法宝", "坐骑"]
	
	# 设置网格列数
	equipment_grid.columns = 3
	
	for slot in slots:
		# 创建槽位容器
		var slot_container = VBoxContainer.new()
		slot_container.custom_minimum_size = Vector2(80, 100)
		
		# 创建槽位标签
		var label = Label.new()
		label.text = slot
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 12)
		slot_container.add_child(label)
		
		# 创建装备槽位按钮
		var slot_button = Button.new()
		slot_button.custom_minimum_size = Vector2(64, 64)
		slot_button.focus_mode = Control.FOCUS_NONE
		
		# 设置按钮样式
		slot_button.add_theme_stylebox_override("normal", create_slot_style(Color.GRAY))
		slot_button.add_theme_stylebox_override("hover", create_slot_style(Color.LIGHT_GRAY))
		
		# 连接点击事件
		slot_button.pressed.connect(_on_slot_clicked.bind(slot))
		slot_button.gui_input.connect(_on_slot_input.bind(slot))
		
		slot_container.add_child(slot_button)
		equipment_grid.add_child(slot_container)
		
		# 保存按钮引用
		slot_buttons[slot] = slot_button
	
	# 刷新装备显示
	refresh_equipment_display()

func create_slot_style(color: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color.BLACK
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	return style

func refresh_equipment_display():
	for slot in slot_buttons.keys():
		var button = slot_buttons[slot]
		var equipment_id = GameState.get_equipped_item(slot)
		
		if equipment_id != 0:
			# 有装备，显示装备图标
			var image_path = ItemTemplates.get_item_image_path(equipment_id)
			if image_path != "":
				button.icon = load(image_path)
			
			var item_name = ItemTemplates.get_item_name(equipment_id)
			var item_description = ItemTemplates.get_item_description(equipment_id)
			var attributes_desc = ItemTemplates.get_attributes_description(equipment_id)
			button.tooltip_text = "%s\n%s%s\n\n右键: 卸下装备" % [item_name, item_description, attributes_desc]
		else:
			# 无装备，清空图标
			button.icon = null
			button.tooltip_text = "%s槽位\n\n从背包拖拽装备到此处" % slot

func _on_slot_clicked(slot: String):
	# 左键点击暂时不做处理，可以后续添加功能
	pass

func _on_slot_input(event: InputEvent, slot: String):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		# 右键点击卸下装备
		var equipment_id = GameState.get_equipped_item(slot)
		if equipment_id != 0:
			if GameState.unequip_item(slot):
				refresh_equipment_display()
				# 通知背包界面刷新
				var inventory_window = get_node("../InventoryWindow")
				if inventory_window and inventory_window.visible:
					inventory_window.show_inventory()

func show_equipment():
	refresh_equipment_display()
	visible = true

func _on_close_pressed():
	visible = false 
