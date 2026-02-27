# Building.gd - 建筑节点脚本
extends Area2D

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D

# 建筑数据
var building_id: int = 0
var building_data: Dictionary = {}

# 动态演变状态（会覆盖模板中的静态数据）
var evolution_state: Dictionary = {}

# 交互状态
var player_in_range: bool = false
var current_player: Node = null

# 信号：建筑被点击
signal building_clicked(building: Node)

func _ready():
	# 连接输入事件
	input_event.connect(_on_input_event)
	
	# 连接进入和离开区域的信号
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# 添加到建筑组
	add_to_group("buildings")
	
	# 确保Area2D的监听开启
	monitoring = true
	monitorable = true

# 玩家进入建筑范围
func _on_body_entered(body):
	if body.is_in_group("player"):
		player_in_range = true
		current_player = body
		# 可以在这里添加UI提示

# 玩家离开建筑范围
func _on_body_exited(body):
	if body.is_in_group("player"):
		player_in_range = false
		current_player = null

# 初始化建筑
func setup_building(id: int, position: Vector2):
	building_id = id
	building_data = BuildingTemplates.get_building_template(id)
	
	if building_data.is_empty():
		return
	
	# 设置位置
	global_position = position
	
	# 加载建筑图片
	load_building_sprite()
	
	# 设置碰撞区域
	setup_collision()
	
	# 延迟检查玩家是否已经在范围内
	await get_tree().process_frame
	check_player_in_range()

# 检查玩家是否在范围内（用于调试）
func check_player_in_range():
	var bodies = get_overlapping_bodies()
	for body in bodies:
		if body.is_in_group("player"):
			if not player_in_range:
				player_in_range = true
				current_player = body

# 加载建筑精灵
func load_building_sprite():
	var image_path = building_data.get("image_path", "")
	if image_path != "" and ResourceLoader.exists(image_path):
		sprite.texture = load(image_path)
		
		# 设置建筑大小
		var size = building_data.get("size", Vector2(64, 64))
		if sprite.texture:
			var texture_size = Vector2(sprite.texture.get_width(), sprite.texture.get_height())
			sprite.scale = size / texture_size
	else:
		create_placeholder_sprite()

# 创建占位符精灵
func create_placeholder_sprite():
	var size = building_data.get("size", Vector2(64, 64))
	var image = Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
	
	# 根据建筑类型设置颜色
	var building_type = building_data.get("type", "")
	var color = Color.GRAY
	if "村庄" in building_type:
		color = Color.BROWN
	elif "城镇" in building_type:
		color = Color.DARK_GRAY
	
	image.fill(color)
	var texture = ImageTexture.new()
	texture.set_image(image)
	sprite.texture = texture

# 设置碰撞区域
func setup_collision():
	var size = building_data.get("size", Vector2(64, 64))
	var shape = RectangleShape2D.new()
	shape.size = size
	collision.shape = shape

# 处理输入事件
func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			# 重新检查一次玩家状态（调试用）
			check_player_in_range()
			
			# 只有玩家在范围内才允许点击交互
			if player_in_range:
				building_clicked.emit(self)


# 获取建筑信息
func get_building_name() -> String:
	return building_data.get("name", "未知建筑")

func get_building_type() -> String:
	return building_data.get("type", "未知类型")

func get_population() -> int:
	# 优先使用演变状态，如果没有则使用模板默认值
	return evolution_state.get("population", building_data.get("population", 0))

func get_wealth() -> int:
	return evolution_state.get("wealth", building_data.get("wealth", 0))

func get_food() -> int:
	# 优先使用演变状态，如果没有则使用模板默认值
	return evolution_state.get("food", building_data.get("food", 0))

func get_internal_buildings() -> Array:
	var internal_buildings = building_data.get("internal_buildings", [])
	# 确保返回的是数组类型，如果是字典则转换为空数组
	if internal_buildings is Dictionary:
		return []
	elif internal_buildings is Array:
		return internal_buildings
	else:
		return []

# 获取建筑仓库数据
func get_warehouse() -> Array:
	# 优先使用演变状态，如果没有则使用模板默认值
	return evolution_state.get("warehouse", building_data.get("warehouse", []))

# 获取仓库总价值
func get_warehouse_total_value() -> int:
	var warehouse = get_warehouse()
	return ItemTemplates.get_total_value(warehouse)

# 添加物品到仓库
func add_item_to_warehouse(item_id: int, count: int) -> bool:
	var warehouse = get_warehouse()
	
	# 查找是否已有此物品
	for item in warehouse:
		if item.get("item_id", 0) == item_id:
			item["count"] += count
			_update_warehouse_in_evolution_state(warehouse)
			return true
	
	# 没有此物品，添加新条目
	warehouse.append({"item_id": item_id, "count": count})
	_update_warehouse_in_evolution_state(warehouse)
	return true

# 从仓库移除物品
func remove_item_from_warehouse(item_id: int, count: int) -> bool:
	var warehouse = get_warehouse()
	
	# 查找物品
	for i in range(warehouse.size()):
		var item = warehouse[i]
		if item.get("item_id", 0) == item_id:
			var current_count = item.get("count", 0)
			if current_count >= count:
				item["count"] -= count
				if item["count"] <= 0:
					warehouse.remove_at(i)  # 如果数量为0，移除条目
				_update_warehouse_in_evolution_state(warehouse)
				return true
			else:
				return false
	
	return false

# 检查仓库中是否有足够的物品
func has_item_in_warehouse(item_id: int, count: int) -> bool:
	var warehouse = get_warehouse()
	for item in warehouse:
		if item.get("item_id", 0) == item_id:
			return item.get("count", 0) >= count
	return false

# 获取仓库中特定物品的数量
func get_item_count_in_warehouse(item_id: int) -> int:
	var warehouse = get_warehouse()
	for item in warehouse:
		if item.get("item_id", 0) == item_id:
			return item.get("count", 0)
	return 0

# 更新演变状态中的仓库数据
func _update_warehouse_in_evolution_state(warehouse: Array):
	evolution_state["warehouse"] = warehouse.duplicate(true)

# 获取完整建筑数据（优先从全局建筑系统获取最新数据）
func get_building_info() -> Dictionary:
	# 首先尝试从全局建筑系统获取最新数据
	var global_info = GameState.get_building_info(building_id, global_position)
	
	if not global_info.is_empty():
		# 如果全局系统有数据，使用全局数据（包含最新的演变状态）
		return global_info
	else:
		# 如果全局系统没有数据，使用本地数据（合并演变状态）
		return {
			"id": building_id,
			"name": get_building_name(),
			"type": get_building_type(),
			"owner": building_data.get("owner", null),
			"population": get_population(),
			"max_population": building_data.get("max_population", 0),
			"area_size": building_data.get("area_size", 20),
			"wealth": get_wealth(),
			"food": get_food(),
			"internal_buildings": get_internal_buildings(),
			"warehouse": get_warehouse(),
			"warehouse_value": get_warehouse_total_value(),
			"evolution_state": evolution_state.duplicate(true)
		}

# 获取建筑存档数据
func get_building_save_data() -> Dictionary:
	return {
		"id": building_id,
		"position": global_position,
		"state": {
			# 这里可以保存建筑的特殊状态，比如升级等级、资源变化等
			"population": get_population(),
			"wealth": get_wealth(),
			"food": get_food()
		}
	}

# 进入建筑（传送到建筑内部区域而不是切换场景）
func enter_building():
	print("进入建筑: %s (ID: %d)" % [get_building_name(), building_id])
	
	# 从全局建筑系统获取最新的建筑信息
	var latest_building_info = GameState.get_building_info(building_id, global_position)
	if latest_building_info.is_empty():
		latest_building_info = get_building_info()
	
	# 保存当前建筑信息到GameState，供建筑内部UI使用
	GameState.current_building_data = latest_building_info.duplicate(true)
	GameState.current_building_data["exit_position"] = global_position
	
	# 获取建筑内部位置
	var interior_position = AreaManager.get_building_interior_position(building_id)
	
	# 传送玩家到建筑内部区域
	if AreaManager.teleport_player_to(interior_position, AreaManager.AreaType.BUILDING_INTERIOR):
		print("玩家已传送到建筑内部: %s" % interior_position)
		
		# 生成建筑内部内容
		create_building_interior()
	else:
		print("传送失败")

# 创建建筑内部内容
func create_building_interior():
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return
	
	# 获取建筑内部位置
	var interior_position = AreaManager.get_building_interior_position(building_id)
	
	# 只生成内部建筑，UI和出口由区域指示器处理
	create_internal_buildings(main_scene, interior_position)

# 创建内部建筑
func create_internal_buildings(main_scene: Node, interior_position: Vector2):
	var building_data = GameState.current_building_data
	var internal_buildings = building_data.get("internal_buildings", [])
	
	if internal_buildings is Array and not internal_buildings.is_empty():
		for i in range(internal_buildings.size()):
			var building_info = internal_buildings[i]
			var building_id = building_info.get("id")
			var template = BuildingTemplates.get_internal_building_template(building_id)
			var combined_data = template.duplicate(true)
			combined_data.merge(building_info)
			
			var internal_building: Node
			
			# 检查是否是商店建筑
			if building_id == 2004:  # 商店ID
				# 加载商店建筑场景
				var shop_building_scene = load("res://scence/building/shop_building.tscn")
				internal_building = shop_building_scene.instantiate()
			else:
				# 加载普通内部建筑场景
				var internal_building_scene = load("res://scence/building/internal_building.tscn")
				internal_building = internal_building_scene.instantiate()
			
			# 1. 立即将节点添加到场景树，这样@onready变量就会被初始化
			main_scene.add_child(internal_building)
			
			# 2. 设置位置（在建筑内部区域内排列）
			var offset = Vector2(i * 200, 100)
			internal_building.position = interior_position + offset
			
			# 3. 现在可以安全地调用setup函数
			internal_building.setup(combined_data)
			
			# 4. 连接信号
			if building_id == 2004:  # 商店建筑
				internal_building.shop_interaction_requested.connect(_on_shop_interaction_requested)
				print("生成商店建筑: %s 在位置 %s" % [combined_data.get("name"), internal_building.position])
			else:
				internal_building.clicked.connect(_on_internal_building_clicked)
				print("生成内部建筑: %s 在位置 %s" % [combined_data.get("name"), internal_building.position])

# 处理内部建筑点击事件
func _on_internal_building_clicked(data: Dictionary):
	print("点击内部建筑: %s" % data.get("name", ""))
	
	# 先清理所有现有的详情面板
	cleanup_all_internal_building_panels()
	
	# 等待一帧确保清理完成
	await get_tree().process_frame
	
	# 创建内部建筑详情面板
	create_internal_building_info_panel(data)

# 清理所有内部建筑详情面板
func cleanup_all_internal_building_panels():
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return
	
	var player = main_scene.get_node_or_null("Player")
	if not player:
		return
	
	# 查找并清理所有名为InternalBuildingInfoPanel的节点
	var panels_to_remove = []
	for child in player.get_children():
		if child.name == "InternalBuildingInfoPanel":
			panels_to_remove.append(child)
	
	# 立即删除所有找到的面板
	for panel in panels_to_remove:
		print("清理现有的内部建筑详情面板: %s" % panel.name)
		panel.queue_free()
	
	print("清理了 %d 个内部建筑详情面板" % panels_to_remove.size())

# 创建内部建筑详情面板
func create_internal_building_info_panel(data: Dictionary):
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return
	
	var player = main_scene.get_node_or_null("Player")
	if not player:
		print("错误: 无法找到玩家节点")
		return
	
	# 创建详情面板 - 挂在玩家节点上
	var panel_container = Control.new()
	panel_container.name = "InternalBuildingInfoPanel"
	
	# 创建背景面板 - 使用屏幕坐标
	var panel = Panel.new()
	panel.size = Vector2(400, 300)
	panel.position = Vector2(-200, -200)  # 屏幕左侧位置
	panel.z_index = 999
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	
	# 标题
	var title_label = Label.new()
	title_label.text = data.get("name", "未知建筑")
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", Color.WHITE)
	
	# 描述
	var desc_label = Label.new()
	desc_label.text = data.get("description", "没有描述")
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_color_override("font_color", Color.LIGHT_GRAY)
	
	# 功能信息
	var function_label = Label.new()
	var function_text = "功能: %s\n区域占用: %d" % [
		data.get("function", "无"),
		data.get("area_size", 0)
	]
	function_label.text = function_text
	function_label.add_theme_color_override("font_color", Color.YELLOW)
	
	# 按钮容器
	var button_container = HBoxContainer.new()
	button_container.add_theme_constant_override("separation", 10)
	
	# 关闭按钮
	var close_button = Button.new()
	close_button.text = "关闭"
	close_button.custom_minimum_size = Vector2(80, 30)
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.pressed.connect(_on_internal_building_info_closed.bind(panel_container))
	
	button_container.add_child(close_button)
	
	# 如果是炼器坊（ID 2005），添加炼制按钮
	if data.get("id", 0) == 2005:
		var refinery_button = Button.new()
		refinery_button.text = "开始炼制"
		refinery_button.custom_minimum_size = Vector2(80, 30)
		refinery_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		refinery_button.pressed.connect(self._on_refinery_button_pressed.bind(panel_container))
		button_container.add_child(refinery_button)
	
	vbox.add_child(title_label)
	vbox.add_child(desc_label)
	vbox.add_child(function_label)
	vbox.add_child(button_container)
	panel.add_child(vbox)
	panel_container.add_child(panel)
	
	# 挂在玩家节点上
	player.add_child(panel_container)
	
	print("创建内部建筑详情面板: %s" % data.get("name", "未知建筑"))

# 关闭内部建筑详情面板
func _on_internal_building_info_closed(panel_container: Control):
	if is_instance_valid(panel_container):
		panel_container.queue_free()

# 炼制按钮处理函数
func _on_refinery_button_pressed(panel_container: Control):
	print("玩家点击了开始炼制按钮")
	
	# 关闭建筑详情面板
	if is_instance_valid(panel_container):
		panel_container.queue_free()
	
	# 打开炼器UI
	var refinery_ui_scene = load("res://scence/ui/refinery_ui.tscn")
	var refinery_ui_instance = refinery_ui_scene.instantiate()
	refinery_ui_instance.name = "RefineryUI"
	
	# 获取主场景的UI层
	var main_scene = get_tree().get_root().get_node_or_null("MainScene")
	if main_scene and main_scene.has_node("UI"):
		main_scene.get_node("UI").add_child(refinery_ui_instance)
	else:
		# 如果主场景或UI层找不到，作为备用方案添加到根节点
		get_tree().get_root().add_child(refinery_ui_instance)

# 处理商店交互事件
func _on_shop_interaction_requested(shop_data: Dictionary):
	print("玩家要求与商店交互: %s" % shop_data.get("name", ""))
	
	# 获取信号发送者（商店建筑节点）
	var shop_building = null
	
	# 通过信号连接查找商店节点
	var main_scene = get_node_or_null("/root/MainScene")
	if main_scene:
		for child in main_scene.get_children():
			if child.has_method("get_internal_building_data"):
				var data = child.get_internal_building_data()
				if data.get("id", 0) == shop_data.get("id", 0):
					shop_building = child
					break
	
	if shop_building:
		# 创建商店UI
		create_shop_ui(shop_building)
	else:
		print("错误: 无法找到商店建筑节点")
		# 尝试调试信息
		print("查找商店ID: %d" % shop_data.get("id", 0))
		print("商店数据: %s" % shop_data)
		if main_scene:
			print("主场景子节点数量: %d" % main_scene.get_child_count())
			for child in main_scene.get_children():
				if child.has_method("get_internal_building_data"):
					var data = child.get_internal_building_data()
					print("找到内部建筑节点 ID: %d, 名称: %s" % [data.get("id", 0), data.get("name", "")])

# 查找商店建筑节点（改进版本）
func _find_shop_building_by_data(shop_data: Dictionary) -> Node:
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return null
	
	# 通过建筑ID查找，不依赖位置
	var building_id = shop_data.get("id", 0)
	
	# 遍历所有子节点查找商店
	for child in main_scene.get_children():
		if child.has_method("get_internal_building_data"):
			var data = child.get_internal_building_data()
			if data.get("id", 0) == building_id:
				return child
	
	return null

# 创建商店UI
func create_shop_ui(shop_building: Node):
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return
	
	var player = main_scene.get_node_or_null("Player")
	if not player:
		print("错误: 无法找到玩家节点")
		return
	
	# 清理所有现有的商店UI（可能有多个）
	var shop_uis_to_remove = []
	for child in player.get_children():
		if child.name == "ShopUI":
			shop_uis_to_remove.append(child)
	
	for shop_ui in shop_uis_to_remove:
		print("清理现有的商店UI: %s" % shop_ui.name)
		shop_ui.queue_free()
	
	# 等待一帧确保清理完成
	await get_tree().process_frame
	
	# 加载商店UI场景
	var shop_ui_scene = load("res://scence/trade/ShopUI.tscn")
	var shop_ui = shop_ui_scene.instantiate()
	shop_ui.name = "ShopUI"
	
	# 设置商店UI位置 - 使用屏幕坐标，居中显示
	shop_ui.position = Vector2(0,0)  # 屏幕中央偏左
	shop_ui.z_index = 999
	# 挂在玩家节点上
	player.add_child(shop_ui)
	
	# 显示商店
	if shop_ui.has_method("show_shop"):
		shop_ui.show_shop(shop_building)
	else:
		print("错误: 商店UI没有show_shop方法")
	
	print("创建商店UI完成")

# 清理建筑内部内容（简化版本，只清理内部建筑）
func cleanup_building_interior():
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return
	
	print("开始清理建筑内部内容...")
	
	# 清理主场景中的内部建筑
	var cleaned_count = 0
	for child in main_scene.get_children():
		# 检查是否是内部建筑（通过脚本类型判断）
		if child.has_method("get_internal_building_data"):
			print("清理内部建筑: %s" % child.name)
			child.queue_free()
			cleaned_count += 1
	
	# 清理挂在玩家节点上的UI
	var player = main_scene.get_node_or_null("Player")
	if player:
		# 清理所有商店UI（可能有多个）
		var shop_uis_to_remove = []
		for child in player.get_children():
			if child.name == "ShopUI":
				shop_uis_to_remove.append(child)
		
		for shop_ui in shop_uis_to_remove:
			print("清理玩家节点上的商店UI: %s" % shop_ui.name)
			shop_ui.queue_free()
			cleaned_count += 1
		
		# 清理所有内部建筑详情面板（可能有多个）
		var panels_to_remove = []
		for child in player.get_children():
			if child.name == "InternalBuildingInfoPanel":
				panels_to_remove.append(child)
		
		for panel in panels_to_remove:
			print("清理玩家节点上的内部建筑详情面板: %s" % panel.name)
			panel.queue_free()
			cleaned_count += 1
	
	print("建筑内部内容已清理，共清理 %d 个对象" % cleaned_count)

# 更新演变状态（由演变系统调用）
func update_evolution_state(new_population: int, new_food: int):
	evolution_state["population"] = new_population
	evolution_state["food"] = new_food

# 获取演变状态（用于存档）
func get_evolution_state() -> Dictionary:
	return evolution_state.duplicate()

# 设置演变状态（用于读档）
func set_evolution_state(state: Dictionary):
	evolution_state = state.duplicate() 
