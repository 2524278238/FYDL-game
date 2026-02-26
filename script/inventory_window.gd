extends Panel

@export var player: Dictionary = {}  # 连接 Player

@onready var grid = $VBoxContainer/ItemGrid

func _ready():
	$VBoxContainer/CloseButton.pressed.connect(_on_close_pressed)

func show_inventory():
	if player == null:
		return
	# 清空旧内容
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	
	for item in player.bag:
		var item_id = item.get("item_id", 0)
		var count = item.get("count", 0)
		
		# 从ItemTemplates获取物品信息
		var item_template = ItemTemplates.get_item_template(item_id)
		if item_template.is_empty():
			continue  # 如果找不到物品模板，跳过
		
		var btn = Button.new()
		btn.size = Vector2(32, 32)
		
		# 根据物品ID加载对应的图片
		var image_path = item_template.get("image_path", "")
		if image_path != "":
			btn.icon = load(image_path)
		
		# 设置提示信息，包含物品名称和描述
		var item_name = item_template.get("name", "未知物品")
		var item_description = item_template.get("description", "")
		var item_category = item_template.get("category", "")
		
		# 为装备添加属性词条信息
		var attributes_desc = ""
		if item_category.begins_with("装备-"):
			attributes_desc = ItemTemplates.get_attributes_description(item_id)
		
		btn.tooltip_text = "%s\n类别: %s\n%s%s\n\n右键: 操作菜单" % [item_name, item_category, item_description, attributes_desc]
		
		btn.focus_mode = Control.FOCUS_NONE
		
		# 右键点击 - 显示使用菜单
		btn.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				show_item_menu(item_id, item_name, btn.global_position)
		)
		
		grid.add_child(btn)
		
		# 添加数量标签
		var count_label = Label.new()
		count_label.text = str(count)
		count_label.anchor_right = 1
		count_label.anchor_bottom = 1
		count_label.offset_right = -4
		count_label.offset_bottom = -4
		count_label.add_theme_font_size_override("font_size", 10)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		count_label.set("theme_override_colors/font_color", Color.WHITE)
		btn.add_child(count_label)
	
	visible = true

func show_item_menu(item_id: int, item_name: String, position: Vector2):
	var popup = PopupMenu.new()
	add_child(popup)
	
	# 根据物品类别添加不同的选项
	var item_template = ItemTemplates.get_item_template(item_id)
	var category = item_template.get("category", "")
	
	if category == "消耗品":
		popup.add_item("使用")
		popup.add_item("丢弃")
		popup.id_pressed.connect(func(id):
			match id:
				0:  # 使用
					use_item(item_id, item_name)
				1:  # 丢弃
					drop_item(item_id, item_name)
			popup.queue_free()
		)
	elif category.begins_with("装备-"):
		popup.add_item("装备")
		popup.add_item("丢弃")
		popup.id_pressed.connect(func(id):
			match id:
				0:  # 装备
					equip_item(item_id, item_name)
				1:  # 丢弃
					drop_item(item_id, item_name)
			popup.queue_free()
		)
	else:
		popup.add_item("丢弃")
		popup.id_pressed.connect(func(id):
			match id:
				0:  # 丢弃
					drop_item(item_id, item_name)
			popup.queue_free()
		)
	
	popup.position = position
	popup.popup()

func use_item(item_id: int, item_name: String):
	# 检查是否是消耗品
	if not ItemTemplates.is_consumable_item(item_id):
		print("物品 %s 不是消耗品" % item_name)
		return
	
	# 获取玩家节点
	var player_node = get_node_or_null("/root/MainScene/Player")
	if not player_node:
		print("找不到玩家节点")
		return
	
	# 使用统一的消耗品系统
	if ConsumableSystem.use_item(item_id, player_node):
		print("成功使用了 %s" % item_name)
		show_inventory()  # 刷新背包显示
	else:
		print("无法使用 %s" % item_name)

func drop_item(item_id: int, item_name: String):
	if GameState.remove_item_from_bag(item_id, 1):
		print("丢弃了 ", item_name)
		show_inventory()  # 刷新背包显示
	else:
		print("无法丢弃 ", item_name)

func equip_item(item_id: int, item_name: String):
	if GameState.equip_item(item_id):
		print("装备了 ", item_name)
		show_inventory()  # 刷新背包显示
		# 通知装备界面刷新
		var equipment_window = get_node("../EquipmentWindow")
		if equipment_window and equipment_window.visible:
			equipment_window.refresh_equipment_display()
	else:
		print("无法装备 ", item_name)

func _on_close_pressed():
	visible = false
