# MainScene.gd
extends Node2D

@onready var attr_window = $UI/AttributeWindow
@onready var inventory_window = $UI/InventoryWindow
@onready var equipment_window = $UI/EquipmentWindow
@onready var skill_window = $UI/SkillWindow
@onready var status_bar = $UI/StatusBar
@onready var player = $Player

# 设置窗口
var settings_window: Panel

# 建筑系统
var building_system: Node
var building_info_ui: Control

# 建筑演变系统现在是自动加载的，不需要在这里声明

@export var enemy_scene: PackedScene

var rng = RandomNumberGenerator.new()
var spawn_timer: float = 0.0
var spawn_interval: float = 5.0  # 每5秒判定一次
var enemy_counts: Dictionary = {}  # 记录每种怪物的当前数量

# 地图边界信息
const MAP_SIZE_TILES = 64
const TILE_SIZE = 16
const MAP_SIZE_PIXELS = MAP_SIZE_TILES * TILE_SIZE  # 1024

# 扩展地图大小以支持建筑内部区域
const EXTENDED_MAP_WIDTH = 4000  # 扩展到4000像素宽度
const EXTENDED_MAP_HEIGHT = 1024  # 保持1024像素高度

# 区域定义
const MAIN_WORLD_AREA = Rect2(0, 0, 1024, 1024)
const BUILDING_INTERIOR_AREA = Rect2(2000, 0, 1000, 1000)

func _ready():
	# 添加到主场景组，供其他脚本查找
	add_to_group("main_scene")
	
	# 停止之前的音乐，播放主场景背景音乐
	if AudioManager:
		AudioManager.stop_music()
		await get_tree().process_frame
		AudioManager.play_music("main_scene_music", true)
	
	# 初始化建筑系统（必须在其他系统之前）
	setup_building_system()
	
	# 初始化区域指示器UI
	setup_area_indicator()
	
	# 初始化资源点系统
	setup_resource_system()
	
	# 创建设置窗口
	setup_settings_window()
	
	# 初始化状态栏
	if status_bar:
		status_bar.refresh()
	
	# 连接UI按钮
	$UI/UIContainer/btn_attributes.pressed.connect(_on_attr_pressed)
	$UI/UIContainer/btn_inventory.pressed.connect(_on_inventory_pressed)
	$UI/UIContainer/btn_equipment.pressed.connect(_on_equipment_pressed)
	$UI/UIContainer/btn_skills.pressed.connect(_on_skills_pressed)
	$UI/UIContainer/btn_save.pressed.connect(_on_save_pressed)
	$UI/UIContainer/btn_quit.pressed.connect(_on_quit_pressed)

	# 添加设置按钮
	add_settings_button()

	# 设置角色位置
	if GameState.player_data.has("position"):
		player.global_position = GameState.player_data["position"]
		print("设置玩家位置为存档位置: %s" % player.global_position)
	else:
		player.global_position = Vector2(512, 512)
		print("设置玩家位置为默认位置: %s" % player.global_position)
	
	# 初始化玩家生命值等状态
	player.current_health = GameState.player_data.get("HP", 100)
	player.max_health = GameState.player_data.get("HPmax", 100)
	
	# 初始化怪物计数字典
	var autoload_node = get_node("/root/Autoload")
	var templates = null
	if autoload_node:
		templates = autoload_node.get_enemy_templates()
	
	if templates:
		for template_name in templates.enemy_templates.keys():
			enemy_counts[template_name] = 0
	
	# 检查是否有存档数据
	if GameState.is_new_game:
		# 新游戏：生成默认建筑和怪物
		generate_buildings_for_new_game()
		generate_resources_for_new_game()
		# 标记新游戏初始化完成
		GameState.mark_new_game_initialized()
	else:
		# 从存档加载建筑和怪物
		load_buildings_from_save()
		load_resources_from_save()
		load_enemies_from_save()
		
		# 检查玩家是否在建筑内部，如果是则重新生成建筑内部内容
		call_deferred("check_and_restore_building_interior")
	
	# 同步全局建筑系统（如果需要）
	sync_global_building_system()
	
	# 启动怪物生成定时器
	spawn_timer = 0.0

	# 创建一个好战者NPC
	var npc = load("res://script/npc_ai.gd").new("好战者", {
		"AGGRESSIVENESS": 80,
		"ALTRUISM": -20,
		"GREED": 30,
		"CAUTIOUSNESS": -40,
		"LAWFULNESS": -30
	})
	add_child(npc)
	npc.position = Vector2(600, 400)  # 设置NPC位置

func _process(delta):
	# 检查快捷键输入
	if Input.is_action_just_pressed("open_skill_window"):
		_on_skills_pressed()
	
	# 测试建筑内部位置分配的快捷键
	if Input.is_key_pressed(KEY_F9):
		test_building_interior_positions()
	
	if Input.is_key_pressed(KEY_F10):
		if AreaManager:
			AreaManager.reset_interior_positions()
			print("建筑内部位置分配已重置，按F9重新测试")
	
	spawn_timer += delta
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0
		try_spawn_enemies()
	
	# 更新消耗品buff效果
	ConsumableSystem.update_buffs(delta)

func try_spawn_enemies():
	var autoload_node = get_node("/root/Autoload")
	var templates = null
	if autoload_node:
		templates = autoload_node.get_enemy_templates()
	
	if not templates:
		return
		
	# 遍历所有怪物模板
	for template_name in templates.enemy_templates.keys():
		var template = templates.get_enemy_template(template_name)
		var current_count = enemy_counts.get(template_name, 0)
		var max_count = template.get('max_nums', 0)
		var appear_prob = template.get('appear_prob', 0.0)
		
		# 检查是否达到最大数量
		if current_count >= max_count:
			continue
			
		# 概率判定
		if rng.randf() <= appear_prob:
			spawn_enemy(template_name)

func spawn_enemy(template_name: String):
	var enemy = enemy_scene.instantiate()
	enemy.template_name = template_name
	add_child(enemy)
	
	# 确保怪物只在主世界区域生成
	var spawn_x = rng.randf_range(MAIN_WORLD_AREA.position.x + 50, MAIN_WORLD_AREA.position.x + MAIN_WORLD_AREA.size.x - 50)
	var spawn_y = rng.randf_range(MAIN_WORLD_AREA.position.y + 50, MAIN_WORLD_AREA.position.y + MAIN_WORLD_AREA.size.y - 50)
	var spawn_pos = Vector2(spawn_x, spawn_y)
	
	# 生成巡逻点（在生成位置周围，但限制在主世界区域内）
	var patrol_points = []
	var patrol_radius = 100.0  # 巡逻半径
	
	for i in range(3):  # 3个巡逻点
		var angle = rng.randf_range(0, TAU)
		var distance = rng.randf_range(30, patrol_radius)
		var patrol_point = spawn_pos + Vector2(cos(angle), sin(angle)) * distance
		
		# 确保巡逻点在主世界区域内
		patrol_point.x = clamp(patrol_point.x, MAIN_WORLD_AREA.position.x, MAIN_WORLD_AREA.position.x + MAIN_WORLD_AREA.size.x)
		patrol_point.y = clamp(patrol_point.y, MAIN_WORLD_AREA.position.y, MAIN_WORLD_AREA.position.y + MAIN_WORLD_AREA.size.y)
		patrol_points.append(patrol_point)
	
	enemy.patrol_points = patrol_points
	enemy.position = spawn_pos
	
	# 连接怪物死亡信号
	enemy.connect("tree_exited", _on_enemy_died.bind(template_name))
	
	# 更新计数
	enemy_counts[template_name] += 1

func _on_enemy_died(template_name: String):
	# 怪物死亡时减少计数
	if enemy_counts.has(template_name):
		enemy_counts[template_name] = max(0, enemy_counts[template_name] - 1)

# 新游戏生成建筑
func generate_buildings_for_new_game():
	building_system.generate_default_buildings(self)

# 从存档加载建筑
func load_buildings_from_save():
	var buildings_data = GameState.get_buildings_data()
	if buildings_data.size() > 0:
		building_system.load_buildings_from_save_data(buildings_data, self)
	else:
		# 如果没有建筑数据，生成默认建筑
		generate_buildings_for_new_game()

# 从存档加载怪物
func load_enemies_from_save():
	var enemies_data = GameState.get_enemies_data()
	for enemy_data in enemies_data:
		# 使用新的完整状态恢复方法
		spawn_enemy_from_complete_save_data(enemy_data)

# 从存档数据生成怪物
func spawn_enemy_from_save_data(template_name: String, position: Vector2, patrol_points: Array):
	var enemy = enemy_scene.instantiate()
	enemy.template_name = template_name
	add_child(enemy)
	
	enemy.position = position
	enemy.patrol_points = patrol_points
	
	# 连接怪物死亡信号
	enemy.connect("tree_exited", _on_enemy_died.bind(template_name))
	
	# 更新计数
	enemy_counts[template_name] += 1

# 从存档数据生成怪物（新版本，支持完整状态恢复）
func spawn_enemy_from_complete_save_data(save_data: Dictionary):
	if save_data.is_empty():
		return
	
	var template_name = save_data.get("template_name", "")
	if template_name == "":
		return
	
	var enemy = enemy_scene.instantiate()
	enemy.template_name = template_name
	add_child(enemy)
	
	# 使用怪物的load_from_save_data方法恢复完整状态
	enemy.load_from_save_data(save_data)
	
	# 连接怪物死亡信号
	enemy.connect("tree_exited", _on_enemy_died.bind(template_name))
	
	# 更新计数
	enemy_counts[template_name] += 1

# 获取怪物存档数据
func get_enemies_save_data() -> Array:
	var enemies_data = []
	
	# 获取所有怪物节点
	for child in get_children():
		if child.has_method("get_enemy_save_data"):
			enemies_data.append(child.get_enemy_save_data())
	
	return enemies_data

func _on_attr_pressed():
	attr_window.visible = not attr_window.visible

func _on_inventory_pressed():
	inventory_window.player = GameState.player_data
	inventory_window.show_inventory()

func _on_equipment_pressed():
	var eq_window = get_node_or_null("UI/EquipmentWindow")
	if eq_window:
		eq_window.show_equipment()
	else:
		print("装备窗口未找到！路径: UI/EquipmentWindow")

func _on_skills_pressed():
	skill_window.show_skill_window()

func _on_save_pressed():
	if GameState.save_game():
		print("游戏已保存！")
	else:
		print("保存游戏失败！")

func _on_quit_pressed():
	get_tree().quit()

func setup_settings_window():
	# 创建设置窗口
	var settings_script = load("res://script/settings.gd")
	settings_window = Panel.new()
	settings_window.set_script(settings_script)
	settings_window.visible = false
	$UI.add_child(settings_window)

func add_settings_button():
	# 在UI容器中添加设置按钮
	var ui_container = $UI/UIContainer
	var settings_btn = Button.new()
	settings_btn.text = "设置"
	settings_btn.custom_minimum_size = Vector2(80, 30)
	settings_btn.pressed.connect(_on_settings_pressed)
	ui_container.add_child(settings_btn)

func _on_settings_pressed():
	settings_window.visible = not settings_window.visible

# 初始化建筑系统
func setup_building_system():
	# 创建建筑系统实例
	var building_system_script = load("res://script/building/building_system.gd")
	building_system = Node.new()
	building_system.set_script(building_system_script)
	building_system.name = "BuildingSystem"
	add_child(building_system)
	
	# 创建建筑信息UI实例
	var building_info_ui_scene = load("res://scence/building/building_info_ui.tscn")
	building_info_ui = building_info_ui_scene.instantiate()
	$UI.add_child(building_info_ui)
	
	# 将建筑信息UI设置给建筑系统
	building_system.set_building_info_ui(building_info_ui)

# 初始化区域指示器UI
func setup_area_indicator():
	var area_indicator_script = load("res://script/area_indicator_ui.gd")
	var area_indicator = Control.new()
	area_indicator.set_script(area_indicator_script)
	area_indicator.name = "AreaIndicator"
	$UI.add_child(area_indicator)

# 同步全局建筑系统
func sync_global_building_system():
	if not building_system:
		return
	
	var global_buildings = GameState.get_all_buildings()
	
	# 检查是否是新游戏或者全局系统确实为空
	if global_buildings.is_empty() and GameState.is_new_game_session():
		# 只有在新游戏且全局系统为空时，才从建筑系统同步到全局系统
		building_system.sync_to_global_buildings()
	elif not global_buildings.is_empty():
		# 如果全局系统有数据，从全局系统同步到建筑系统
		building_system.sync_from_global_buildings()
	else:
		# 存档游戏但全局系统为空，可能是旧存档，需要重新生成全局数据
		building_system.sync_to_global_buildings()

func _exit_tree():
	# 主场景退出时，保存当前怪物状态到GameState
	var enemies_data = get_enemies_save_data()
	GameState.map_enemies_data = enemies_data

# 根据建筑ID和位置查找建筑（用于商店系统等）
func get_building_by_id_and_position(building_id: int, position: Vector2) -> Node:
	if not building_system:
		return null
	
	# 从建筑系统中查找建筑
	for building in building_system.map_buildings:
		if is_instance_valid(building) and building.building_id == building_id:
			# 检查位置是否匹配（允许一定的误差）
			if building.global_position.distance_to(position) < 10:
				return building
	
	return null

# 获取建筑系统引用（供建筑演变系统等使用）
func get_building_system() -> Node:
	if building_system and is_instance_valid(building_system):
		return building_system
	else:
		return null

# 初始化资源点系统
func setup_resource_system():
	if ResourceSystem:
		ResourceSystem.set_parent_scene(self)

# 新游戏生成资源点
func generate_resources_for_new_game():
	if ResourceSystem:
		ResourceSystem.initialize_resources()

# 从存档加载资源点
func load_resources_from_save():
	var resources_data = GameState.get_resources_data()
	if resources_data.size() > 0 and ResourceSystem:
		ResourceSystem.load_resources_data(resources_data)
	else:
		# 如果没有资源点数据，生成默认资源点
		generate_resources_for_new_game()

# 调试函数：测试传送系统
func test_teleport_system():
	if not AreaManager:
		print("AreaManager未找到")
		return
	
	var current_area = AreaManager.get_current_area()
	print("当前区域: %s" % AreaManager.get_area_name(current_area))
	
	if current_area == AreaManager.AreaType.MAIN_WORLD:
		# 从主世界传送到建筑内部区域
		var test_position = Vector2(2100, 500)
		print("测试传送到建筑内部区域: %s" % test_position)
		AreaManager.teleport_player_to(test_position, AreaManager.AreaType.BUILDING_INTERIOR)
	else:
		# 从建筑内部传送回主世界
		var test_position = Vector2(512, 512)
		print("测试传送回主世界: %s" % test_position)
		AreaManager.teleport_player_to(test_position, AreaManager.AreaType.MAIN_WORLD)

# 调试函数：测试建筑内部位置分配
func test_building_interior_positions():
	if not AreaManager:
		print("AreaManager未找到")
		return
	
	print("\n=== 测试建筑内部位置分配 ===")
	
	# 测试分配几个建筑的内部位置
	var test_building_ids = [1001, 1002, 1003, 2001, 2004]
	
	for building_id in test_building_ids:
		var pos = AreaManager.get_building_interior_position(building_id)
		print("建筑 %d 分配位置: %s" % [building_id, pos])
	
	# 显示所有分配的位置
	AreaManager.debug_show_interior_positions()
	
	# 验证距离
	print("=== 验证建筑间距离 ===")
	var positions = []
	for building_id in test_building_ids:
		positions.append(AreaManager.get_building_interior_position(building_id))
	
	for i in range(positions.size()):
		for j in range(i + 1, positions.size()):
			var distance = positions[i].distance_to(positions[j])
			print("建筑 %d 与建筑 %d 距离: %.0f" % [
				test_building_ids[i], 
				test_building_ids[j], 
				distance
			])
	
	print("===============================\n")

# 检查玩家是否在建筑内部，如果是则重新生成建筑内部内容
func check_and_restore_building_interior():
	if not AreaManager:
		return
	
	# 检查当前区域是否是建筑内部
	var current_area = AreaManager.get_current_area()
	if current_area != AreaManager.AreaType.BUILDING_INTERIOR:
		return
	
	# 检查是否有当前建筑数据
	if GameState.current_building_data.is_empty():
		print("警告: 玩家在建筑内部但没有建筑数据，传送回主世界")
		AreaManager.teleport_player_to(Vector2(512, 512), AreaManager.AreaType.MAIN_WORLD)
		return
	
	print("检测到玩家在建筑内部，正在恢复建筑内部状态...")
	
	# 获取建筑ID和内部位置
	var building_id = GameState.current_building_data.get("id", 0)
	if building_id == 0:
		print("错误: 无效的建筑ID")
		AreaManager.teleport_player_to(Vector2(512, 512), AreaManager.AreaType.MAIN_WORLD)
		return
	
	# 获取建筑内部位置
	var interior_position = AreaManager.get_building_interior_position(building_id)
	
	# 重新生成建筑内部内容
	create_building_interior_from_save_data(interior_position)
	
	print("建筑内部状态恢复完成")

# 从存档数据创建建筑内部内容
func create_building_interior_from_save_data(interior_position: Vector2):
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
			
			# 1. 立即将节点添加到场景树
			add_child(internal_building)
			
			# 2. 设置位置（在建筑内部区域内排列）
			var offset = Vector2(i * 200, 100)
			internal_building.position = interior_position + offset
			
			# 3. 现在可以安全地调用setup函数
			internal_building.setup(combined_data)
			
			# 4. 连接信号（直接在主场景中处理）
			if building_id == 2004:  # 商店建筑
				internal_building.shop_interaction_requested.connect(_on_shop_interaction_requested)
				print("恢复商店建筑: %s 在位置 %s" % [combined_data.get("name"), internal_building.position])
			else:
				internal_building.clicked.connect(_on_internal_building_clicked)
				print("恢复内部建筑: %s 在位置 %s" % [combined_data.get("name"), internal_building.position])

# 处理内部建筑点击事件（主场景版本）
func _on_internal_building_clicked(data: Dictionary):
	print("主场景：点击内部建筑: %s" % data.get("name", ""))
	
	# 先清理所有现有的详情面板
	cleanup_all_internal_building_panels()
	
	# 等待一帧确保清理完成
	await get_tree().process_frame
	
	# 创建内部建筑详情面板
	create_internal_building_info_panel(data)

# 处理商店交互事件（主场景版本）
func _on_shop_interaction_requested(shop_data: Dictionary):
	print("主场景：玩家要求与商店交互: %s" % shop_data.get("name", ""))
	
	# 查找商店建筑节点
	var shop_building = find_shop_building_by_data(shop_data)
	if shop_building:
		# 创建商店UI
		create_shop_ui(shop_building)
	else:
		print("错误: 无法找到商店建筑节点")

# 清理所有内部建筑详情面板（主场景版本）
func cleanup_all_internal_building_panels():
	var player = get_node_or_null("Player")
	if not player:
		return
	
	# 查找并清理所有名为InternalBuildingInfoPanel的节点
	var panels_to_remove = []
	for child in player.get_children():
		if child.name == "InternalBuildingInfoPanel":
			panels_to_remove.append(child)
	
	# 立即删除所有找到的面板
	for panel in panels_to_remove:
		print("主场景：清理现有的内部建筑详情面板: %s" % panel.name)
		panel.queue_free()
	
	print("主场景：清理了 %d 个内部建筑详情面板" % panels_to_remove.size())

# 创建内部建筑详情面板（主场景版本）
func create_internal_building_info_panel(data: Dictionary):
	var player = get_node_or_null("Player")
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
	
	# 关闭按钮
	var close_button = Button.new()
	close_button.text = "关闭"
	close_button.custom_minimum_size = Vector2(80, 30)
	close_button.pressed.connect(_on_internal_building_info_closed.bind(panel_container))
	
	vbox.add_child(title_label)
	vbox.add_child(desc_label)
	vbox.add_child(function_label)
	vbox.add_child(close_button)
	panel.add_child(vbox)
	panel_container.add_child(panel)
	
	# 挂在玩家节点上
	player.add_child(panel_container)
	
	print("主场景：创建内部建筑详情面板: %s" % data.get("name", "未知建筑"))

# 关闭内部建筑详情面板（主场景版本）
func _on_internal_building_info_closed(panel_container: Control):
	if is_instance_valid(panel_container):
		panel_container.queue_free()

# 查找商店建筑节点（主场景版本）
func find_shop_building_by_data(shop_data: Dictionary) -> Node:
	# 通过建筑ID查找，不依赖位置
	var building_id = shop_data.get("id", 0)
	
	# 遍历所有子节点查找商店
	for child in get_children():
		if child.has_method("get_internal_building_data"):
			var data = child.get_internal_building_data()
			if data.get("id", 0) == building_id:
				return child
	
	return null

# 创建商店UI（主场景版本）
func create_shop_ui(shop_building: Node):
	var player = get_node_or_null("Player")
	if not player:
		print("错误: 无法找到玩家节点")
		return
	
	# 清理所有现有的商店UI（可能有多个）
	var shop_uis_to_remove = []
	for child in player.get_children():
		if child.name == "ShopUI":
			shop_uis_to_remove.append(child)
	
	for shop_ui in shop_uis_to_remove:
		print("主场景：清理现有的商店UI: %s" % shop_ui.name)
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
	
	print("主场景：创建商店UI完成")
