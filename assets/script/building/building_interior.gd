# BuildingInterior.gd - 建筑内部场景脚本（基于MainScene.gd）
extends Node2D

@onready var attr_window = $UI/AttributeWindow
@onready var inventory_window = $UI/InventoryWindow
@onready var equipment_window = $UI/EquipmentWindow
@onready var skill_window = $UI/SkillWindow
@onready var status_bar = $UI/StatusBar
@onready var player = $Player

# 建筑信息面板
@onready var building_info_panel = $UI/BuildingInfo
@onready var title_label = $UI/BuildingInfo/VBoxContainer/TitleLabel
@onready var info_label = $UI/BuildingInfo/VBoxContainer/InfoLabel

# 新增：内部建筑详情面板
@onready var internal_building_info_panel = $UI/InternalBuildingInfo
@onready var internal_building_title = $UI/InternalBuildingInfo/VBox/Title
@onready var internal_building_desc = $UI/InternalBuildingInfo/VBox/Description
@onready var refinery_button = $UI/InternalBuildingInfo/VBox/ButtonContainer/RefineryButton

# 新增：商店UI引用
@onready var shop_ui = $UI/ShopUI

# 设置窗口
var settings_window: Panel

# 预加载内部建筑场景
var internal_building_scene = preload("res://scence/building/internal_building.tscn")

# 预加载商店建筑场景
var shop_building_scene = preload("res://scence/building/shop_building.tscn")

# 预加载炼器坊建筑场景
var refinery_building_scene = preload("res://scence/building/refinery_building.tscn")

# 预加载炼器坊UI场景
var refinery_ui_scene = preload("res://scence/ui/refinery_ui.tscn")

# 建筑信息刷新计时器
var info_refresh_timer: float = 0.0
const INFO_REFRESH_INTERVAL: float = 2.0  # 每2秒刷新一次建筑信息

# 当前建筑引用（用于获取最新状态）
var current_building_reference: Node = null

func _ready():
	# 停止之前的音乐，播放主场景背景音乐
	if AudioManager:
		AudioManager.stop_music()  # 先停止之前的音乐
		await get_tree().process_frame  # 等待一帧
		AudioManager.play_music("main_scene_music", true)
	
	# 创建设置窗口
	setup_settings_window()
	
	# 初始化状态栏
	if status_bar:
		status_bar.refresh()
		print("建筑内部状态栏初始化完成")
	
	# 连接UI按钮
	$UI/UIContainer/btn_attributes.pressed.connect(_on_attr_pressed)
	$UI/UIContainer/btn_inventory.pressed.connect(_on_inventory_pressed)
	$UI/UIContainer/btn_equipment.pressed.connect(_on_equipment_pressed)
	$UI/UIContainer/btn_skills.pressed.connect(_on_skills_pressed)
	$UI/UIContainer/btn_save.pressed.connect(_on_save_pressed)
	$UI/UIContainer/btn_exit.pressed.connect(_on_exit_pressed)

	# 添加设置按钮
	add_settings_button()

	# 设置角色位置
	player.global_position = Vector2(512, 512)
	
	# 显示建筑信息
	display_building_info()
	
	# 初始化玩家状态
	initialize_player()
	
	# 生成内部建筑
	setup_internal_buildings()

func _process(delta):
	# 检查快捷键输入
	if Input.is_action_just_pressed("open_skill_window"):
		_on_skills_pressed()
	
	# 更新消耗品buff效果
	ConsumableSystem.update_buffs(delta)

	# 定期刷新建筑信息（从全局系统获取最新数据）
	info_refresh_timer += delta
	if info_refresh_timer >= INFO_REFRESH_INTERVAL:
		info_refresh_timer = 0.0
		refresh_building_info()

# 显示建筑信息（完全基于全局建筑信息系统）
func display_building_info():
	print("\n========== 建筑内部UI显示开始 ==========")
	
	var building_data = GameState.current_building_data
	
	if building_data.is_empty():
		print("错误：current_building_data为空")
		title_label.text = "未知建筑"
		info_label.text = "建筑信息加载失败"
		return
	
	# 获取建筑基础信息
	var building_id = building_data.get("id", 0)
	var building_position = building_data.get("exit_position", Vector2.ZERO)
	
	print("建筑内部显示信息：")
	print("  建筑ID: %d" % building_id)
	print("  建筑位置: %s" % building_position)
	
	# 生成全局建筑系统的key
	var building_key = GameState.get_building_key(building_id, building_position)
	print("  全局系统Key: %s" % building_key)
	
	# 直接从全局建筑系统获取最新数据
	var all_global_buildings = GameState.get_all_buildings()
	print("  全局建筑总数: %d" % all_global_buildings.size())
	
	var latest_info = all_global_buildings.get(building_key, {})
	print("  找到全局数据: %s" % (not latest_info.is_empty()))
	
	if latest_info.is_empty():
		print("  警告：全局系统中没有该建筑数据，使用current_building_data")
		display_building_info_from_data(building_data)
	else:
		print("  成功从全局系统获取建筑数据: %s" % latest_info.get("name", ""))
		display_building_info_from_data(latest_info)
	
	print("========== 建筑内部UI显示结束 ==========\n")


# 通用的建筑信息显示方法（重写版本）
func display_building_info_from_data(building_data: Dictionary):
	print("\n--- 建筑内部显示数据 ---")
	
	var building_name = building_data.get("name", "未知建筑")
	var building_type = building_data.get("type", "未知类型")
	var owner = building_data.get("owner", null)
	var max_population = building_data.get("max_population", 0)
	var area_size = building_data.get("area_size", 20)
	
	print("基础信息: %s (%s)" % [building_name, building_type])
	
	# 获取演变状态
	var evolution_state = building_data.get("evolution_state", {})
	var base_population = building_data.get("population", 0)
	var base_wealth = building_data.get("wealth", 0)
	var base_food = building_data.get("food", 0)
	
	# 使用演变状态的数据（如果有的话）
	var display_population = evolution_state.get("population", base_population)
	var display_wealth = evolution_state.get("wealth", base_wealth)
	var display_food = evolution_state.get("food", base_food)
	
	print("人口数据: 基础=%d, 演变=%s, 显示=%d" % [
		base_population, 
		evolution_state.get("population", "无"),
		display_population
	])
	print("财富数据: 基础=%d, 演变=%s, 显示=%d" % [
		base_wealth,
		evolution_state.get("wealth", "无"),
		display_wealth
	])
	print("粮草数据: 基础=%d, 演变=%s, 显示=%d" % [
		base_food,
		evolution_state.get("food", "无"),
		display_food
	])
	
	# 计算已使用的区域
	var internal_buildings = building_data.get("internal_buildings", [])
	var used_area = 0
	if internal_buildings is Array:
		for building_info in internal_buildings:
			var building_id = building_info.get("id", 0)
			var template = BuildingTemplates.get_internal_building_template(building_id)
			used_area += template.get("area_size", 0)
	
	title_label.text = building_name
	
	var owner_text = owner if owner else "无"
	var info_text = "%s\n所有者: %s\n人口: %d/%d\n区域占用: %d/%d\n财富: %d\n粮草: %d" % [
		building_type, 
		owner_text,
		display_population,  # 使用演变后的数据
		max_population,
		used_area,
		area_size,
		display_wealth,      # 使用演变后的数据
		display_food         # 使用演变后的数据
	]
	
	info_label.text = info_text
	print("--- 建筑内部显示完成 ---\n")

# 查找当前建筑的实际引用
func find_current_building():
	var building_data = GameState.current_building_data
	if building_data.is_empty():
		return
	
	var building_id = building_data.get("id", 0)
	var building_position = building_data.get("exit_position", Vector2.ZERO)
	
	# 通过主场景的建筑系统查找建筑
	var main_scene = get_tree().get_first_node_in_group("main_scene")
	if main_scene and main_scene.has_method("get_building_by_id_and_position"):
		current_building_reference = main_scene.get_building_by_id_and_position(building_id, building_position)
	else:
		# 备用方法：遍历所有建筑节点查找
		var all_buildings = get_tree().get_nodes_in_group("buildings")
		for building in all_buildings:
			if building.building_id == building_id and building.global_position.distance_to(building_position) < 10:
				current_building_reference = building
				break

# 初始化玩家状态
func initialize_player():
	# 初始化玩家生命值等状态
	player.current_health = GameState.player_data.get("HP", 100)
	player.max_health = GameState.player_data.get("HPmax", 100)
	
	# 调试玩家显示状态
	var anim_sprite = player.get_node("AnimatedSprite2D")
	print("=== 玩家调试信息 ===")
	print("玩家位置: %s" % player.global_position)
	print("玩家可见: %s" % player.visible)
	print("动画精灵可见: %s" % anim_sprite.visible)
	print("动画精灵缩放: %s" % anim_sprite.scale)
	print("动画精灵位置: %s" % anim_sprite.position)
	print("精灵帧资源: %s" % anim_sprite.sprite_frames)
	print("当前动画: %s" % anim_sprite.animation)
	print("动画是否播放: %s" % anim_sprite.is_playing())
	
	# 强制设置动画并播放（使用walk_down作为默认动画）
	if anim_sprite.sprite_frames != null:
		anim_sprite.animation = "walk_down"
		anim_sprite.play()
		print("强制播放walk_down动画")
	else:
		print("错误: 精灵帧资源为null!")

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
	# 保存游戏时更新玩家位置为建筑外的位置
	var building_data = GameState.current_building_data
	if building_data.has("exit_position"):
		var exit_pos = building_data["exit_position"]
		GameState.player_data["position"] = Vector2(exit_pos.x + 80, exit_pos.y)
	
	if GameState.save_game():
		print("游戏已保存！")
	else:
		print("保存游戏失败！")

func _on_exit_pressed():
	print("离开建筑，返回主场景")
	
	# 先获取玩家离开位置（在清空数据之前）
	var building_data = GameState.current_building_data
	if building_data.has("exit_position"):
		var exit_pos = building_data["exit_position"]
		GameState.player_data["position"] = Vector2(exit_pos.x + 80, exit_pos.y)
		print("设置玩家离开位置: %s" % GameState.player_data["position"])
	
	# 清空当前建筑数据（全局建筑信息系统会保持数据）
	GameState.current_building_data.clear()
	
	# 返回主场景
	get_tree().change_scene_to_file("res://scence/MainScene.tscn")

# 同步建筑演变数据回主场景（现在不需要了，因为使用全局系统）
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

# 生成内部建筑
func setup_internal_buildings():
	var building_data = GameState.current_building_data
	var internal_buildings = building_data.get("internal_buildings", [])

	if internal_buildings is Array and not internal_buildings.is_empty():
		for building_info in internal_buildings:
			var building_id = building_info.get("id")
			
			var building_node: Node = null

			# 根据建筑ID实例化对应的场景
			if building_id == 2004: # 商店
				building_node = shop_building_scene.instantiate()
			elif building_id == 2005: # 炼器坊
				building_node = refinery_building_scene.instantiate()
			else: # 其他通用内部建筑
				building_node = internal_building_scene.instantiate()
			
			if building_node:
				add_child(building_node)
				building_node.position = building_info.get("position", Vector2.ZERO)
				# setup函数需要完整的建筑数据，所以我们合并模板和实例数据
				var template = BuildingTemplates.get_internal_building_template(building_id)
				var combined_data = template.duplicate(true)
				combined_data.merge(building_info)
				building_node.setup(combined_data)

				# 根据建筑类型连接信号
				if building_id == 2004:
					if building_node.has_signal("shop_interaction_requested"):
						building_node.shop_interaction_requested.connect(_on_shop_interaction_requested)
				elif building_id == 2005:
					if building_node.has_signal("refinery_interaction_requested"):
						building_node.refinery_interaction_requested.connect(_on_refinery_interaction_requested)
				else:
					if building_node.has_signal("clicked"):
						building_node.clicked.connect(_on_internal_building_clicked)

# 当内部建筑被点击时调用
func _on_internal_building_clicked(data: Dictionary):
	internal_building_title.text = data.get("name", "未知建筑")
	internal_building_desc.text = data.get("description", "没有描述")
	
	# 检查是否是炼器坊（ID 2005），显示或隐藏炼制按钮
	var building_id = data.get("id", 0)
	if refinery_button:
		refinery_button.visible = (building_id == 2005)
	
	internal_building_info_panel.visible = true

# 关闭内部建筑详情面板
func _on_internal_building_info_closed():
	internal_building_info_panel.visible = false

# 炼制按钮处理函数
func _on_refinery_button_pressed():
	print("玩家点击了开始炼制按钮")
	
	# 关闭建筑详情面板
	internal_building_info_panel.visible = false
	
	# 打开炼器UI
	# 检查UI是否已存在，防止重复打开
	if get_tree().get_root().find_child("RefineryUI", true, false) != null:
		return
		
	var refinery_ui_instance = refinery_ui_scene.instantiate()
	refinery_ui_instance.name = "RefineryUI"
	# 将UI添加到场景根节点，确保它显示在最上层
	get_tree().get_root().add_child(refinery_ui_instance) 

# 处理炼器坊交互事件
func _on_refinery_interaction_requested(refinery_data: Dictionary):
	# 检查UI是否已存在，防止重复打开
	if get_tree().get_root().find_child("RefineryUI", true, false) != null:
		return
		
	var refinery_ui_instance = refinery_ui_scene.instantiate()
	refinery_ui_instance.name = "RefineryUI"
	# 将UI添加到场景根节点，确保它显示在最上层
	get_tree().get_root().add_child(refinery_ui_instance)

# 处理商店交互事件
func _on_shop_interaction_requested(shop_data: Dictionary):
	print("玩家要求与商店交互: %s" % shop_data.get("name", ""))
	
	# 查找商店节点
	var shop_building = _find_shop_building_by_data(shop_data)
	if shop_building:
		# 显示商店UI
		if shop_ui:
			shop_ui.show_shop(shop_building)
		else:
			print("错误: 商店UI未找到")
	else:
		print("错误: 无法找到商店建筑节点")

# 查找商店建筑节点
func _find_shop_building_by_data(shop_data: Dictionary) -> Node:
	# 通过建筑ID和位置查找
	var building_id = shop_data.get("id", 0)
	var position = shop_data.get("position", Vector2.ZERO)
	
	# 遍历所有子节点查找商店
	for child in get_children():
		if child.has_method("get_internal_building_data"):
			var data = child.get_internal_building_data()
			if data.get("id", 0) == building_id and child.position.distance_to(position) < 10:
				return child
	
	return null 

# 定期刷新建筑信息（完全重写，直接从全局系统获取）
func refresh_building_info():
	if GameState.current_building_data.is_empty():
		return
	
	var building_id = GameState.current_building_data.get("id", 0)
	var building_position = GameState.current_building_data.get("exit_position", Vector2.ZERO)
	
	# 生成全局建筑系统的key
	var building_key = GameState.get_building_key(building_id, building_position)
	
	# 直接从全局建筑系统获取最新数据
	var all_global_buildings = GameState.get_all_buildings()
	var latest_info = all_global_buildings.get(building_key, {})
	
	if not latest_info.is_empty():
		# 更新current_building_data为最新数据
		GameState.current_building_data = latest_info.duplicate(true)
		GameState.current_building_data["exit_position"] = building_position
		
		# 刷新显示
		display_building_info_from_data(latest_info)
		print("建筑内部UI刷新完成: %s" % latest_info.get("name", ""))
	else:
		print("警告：建筑内部刷新时未找到全局数据") 
