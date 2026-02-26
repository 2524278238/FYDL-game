# BuildingInfoUI.gd - 建筑信息界面脚本（重写版本）
extends Control

@onready var panel = $Panel
@onready var title_label = $Panel/VBoxContainer/TitleLabel
@onready var type_label = $Panel/VBoxContainer/TypeLabel
@onready var owner_label = $Panel/VBoxContainer/OwnerLabel
@onready var population_label = $Panel/VBoxContainer/PopulationLabel
@onready var area_label = $Panel/VBoxContainer/AreaLabel
@onready var wealth_label = $Panel/VBoxContainer/WealthLabel
@onready var food_label = $Panel/VBoxContainer/FoodLabel
@onready var internal_buildings_label = $Panel/VBoxContainer/InternalBuildingsLabel
@onready var internal_buildings_list = $Panel/VBoxContainer/InternalBuildingsList
@onready var close_button = $Panel/VBoxContainer/ButtonContainer/CloseButton
@onready var enter_button = $Panel/VBoxContainer/ButtonContainer/EnterButton

# 当前建筑信息
var current_building_node: Node = null
var current_building_key: String = ""

# 刷新计时器
var refresh_timer: float = 0.0
const REFRESH_INTERVAL: float = 1.0

func _ready():
	visible = false
	close_button.pressed.connect(_on_close_pressed)
	enter_button.pressed.connect(_on_enter_pressed)
	z_index = 100

func _process(delta):
	if visible and current_building_key != "":
		refresh_timer += delta
		if refresh_timer >= REFRESH_INTERVAL:
			refresh_timer = 0.0
			update_display_from_global_data()

# 显示建筑信息（完全重写）
func show_building_info(building_node: Node):
	
	if not building_node:
		return
	
	current_building_node = building_node
	
	# 获取建筑基础信息
	var building_id = building_node.building_id
	var building_pos = building_node.global_position
	var building_name = building_node.get_building_name()
	
	
	# 生成全局建筑系统的key
	current_building_key = GameState.get_building_key(building_id, building_pos)
	
	# 检查全局建筑系统
	var all_global_buildings = GameState.get_all_buildings()
	
	if all_global_buildings.size() > 0:
		for key in all_global_buildings.keys():
			var data = all_global_buildings[key]
	
	# 尝试获取当前建筑的全局数据
	var global_data = all_global_buildings.get(current_building_key, {})
	
	if global_data.is_empty():
		
		# 从建筑节点获取完整信息并注册
		var building_info = building_node.get_building_info()
		
		GameState.register_building(building_id, building_pos, building_info)
		
		# 重新获取
		global_data = GameState.get_building_info(building_id, building_pos)
	
	if not global_data.is_empty():
		display_building_data(global_data)
		visible = true
	else:
		display_error_message()

# 从全局数据更新显示
func update_display_from_global_data():
	if current_building_key == "":
		return
	
	var all_global_buildings = GameState.get_all_buildings()
	var global_data = all_global_buildings.get(current_building_key, {})
	
	if not global_data.is_empty():
		display_building_data(global_data)

# 显示建筑数据
func display_building_data(data: Dictionary):
	
	# 基础信息
	var name = data.get("name", "未知建筑")
	var type = data.get("type", "未知类型")
	var owner = data.get("owner", null)
	
	title_label.text = name
	type_label.text = "类型: %s" % type
	owner_label.text = "所有者: %s" % (owner if owner else "无")
	
	
	# 获取演变状态
	var evolution_state = data.get("evolution_state", {})
	var base_population = data.get("population", 0)
	var base_wealth = data.get("wealth", 0)
	var base_food = data.get("food", 0)
	
	# 使用演变状态的数据（如果有的话）
	var display_population = evolution_state.get("population", base_population)
	var display_wealth = evolution_state.get("wealth", base_wealth)
	var display_food = evolution_state.get("food", base_food)
	
	
	# 更新UI显示
	var max_population = data.get("max_population", 0)
	population_label.text = "人口: %d/%d" % [display_population, max_population]
	wealth_label.text = "财富: %d" % display_wealth
	food_label.text = "粮草: %d" % display_food
	
	# 区域信息
	var internal_buildings = data.get("internal_buildings", [])
	var used_area = calculate_used_area(internal_buildings)
	var total_area = data.get("area_size", 20)
	area_label.text = "区域占用: %d/%d" % [used_area, total_area]
	
	# 内部建筑列表
	update_internal_buildings_display(internal_buildings)
	

# 计算已用区域
func calculate_used_area(internal_buildings: Array) -> int:
	var used = 0
	for building_info in internal_buildings:
		var building_id = building_info.get("id", 0)
		var template = BuildingTemplates.get_internal_building_template(building_id)
		used += template.get("area_size", 0)
	return used

# 更新内部建筑显示
func update_internal_buildings_display(internal_buildings: Array):
	if internal_buildings.size() == 0:
		internal_buildings_label.visible = false
		internal_buildings_list.visible = false
		return
	
	var building_counts = {}
	for building_info in internal_buildings:
		var building_id = building_info.get("id", 0)
		var template = BuildingTemplates.get_internal_building_template(building_id)
		var building_name = template.get("name", "未知建筑")
		
		if building_counts.has(building_name):
			building_counts[building_name] += 1
		else:
			building_counts[building_name] = 1
	
	var display_text = ""
	for building_name in building_counts.keys():
		var count = building_counts[building_name]
		display_text += "• %s x%d\n" % [building_name, count]
	
	internal_buildings_list.text = display_text.strip_edges()
	internal_buildings_label.visible = true
	internal_buildings_list.visible = true

# 显示错误信息
func display_error_message():
	title_label.text = "错误"
	type_label.text = "无法获取建筑数据"
	owner_label.text = ""
	population_label.text = ""
	area_label.text = ""
	wealth_label.text = ""
	food_label.text = ""
	internal_buildings_label.visible = false
	internal_buildings_list.visible = false
	visible = true

# 关闭按钮
func _on_close_pressed():
	hide_ui()

# 进入按钮
func _on_enter_pressed():
	if current_building_node and current_building_node.has_method("enter_building"):
		current_building_node.enter_building()
		hide_ui()

# 隐藏UI
func hide_ui():
	visible = false
	current_building_node = null
	current_building_key = ""
	refresh_timer = 0.0

# 点击外部关闭
func _input(event):
	if not visible:
		return
	
	if event is InputEventMouseButton and event.pressed:
		var panel_rect = panel.get_global_rect()
		var mouse_pos = get_global_mouse_position()
		if not panel_rect.has_point(mouse_pos):
			hide_ui() 