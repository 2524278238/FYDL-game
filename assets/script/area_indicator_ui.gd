# script/area_indicator_ui.gd
extends Control

@onready var area_label: Label
@onready var position_label: Label
@onready var building_info_container: VBoxContainer
@onready var building_name_label: Label
@onready var building_details_label: Label
@onready var exit_building_button: Button

func _ready():
	# 创建UI元素
	setup_ui()
	
	# 连接区域管理器信号（延迟到下一帧，确保AreaManager已初始化）
	call_deferred("connect_area_manager")
	
	# 初始更新
	update_display()

func setup_ui():
	# 设置控件属性
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	size = Vector2(150, 150)  # 增大尺寸以容纳建筑信息
	position.x -= 170  # 从右边缘向左偏移
	position.y += 10   # 从顶部向下偏移
	
	# 创建背景面板
	var panel = Panel.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.modulate = Color(0, 0, 0, 0.7)  # 半透明黑色背景
	add_child(panel)
	
	# 创建垂直布局容器
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 5)
	add_child(vbox)
	
	# 创建区域标签
	area_label = Label.new()
	area_label.text = "区域: 主世界"
	area_label.add_theme_font_size_override("font_size", 14)
	area_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(area_label)
	
	# 创建位置标签
	position_label = Label.new()
	position_label.text = "位置: (0, 0)"
	position_label.add_theme_font_size_override("font_size", 12)
	position_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(position_label)
	
	# 创建建筑信息容器（初始隐藏）
	building_info_container = VBoxContainer.new()
	building_info_container.add_theme_constant_override("separation", 3)
	building_info_container.visible = false
	vbox.add_child(building_info_container)
	
	# 分隔线
	var separator = HSeparator.new()
	building_info_container.add_child(separator)
	
	# 建筑名称标签
	building_name_label = Label.new()
	building_name_label.add_theme_font_size_override("font_size", 14)
	building_name_label.add_theme_color_override("font_color", Color.YELLOW)
	building_info_container.add_child(building_name_label)
	
	# 建筑详情标签
	building_details_label = Label.new()
	building_details_label.add_theme_font_size_override("font_size", 11)
	building_details_label.add_theme_color_override("font_color", Color.LIGHT_GRAY)
	building_details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	building_info_container.add_child(building_details_label)
	
	# 离开建筑按钮
	exit_building_button = Button.new()
	exit_building_button.text = "离开建筑"
	exit_building_button.custom_minimum_size = Vector2(100, 30)
	exit_building_button.pressed.connect(_on_exit_building_pressed)
	building_info_container.add_child(exit_building_button)

func _process(delta):
	# 定期更新位置显示
	update_position_display()

func update_display():
	# 安全检查AreaManager是否存在且有效
	if not is_instance_valid(AreaManager):
		# 如果AreaManager不存在，显示默认信息
		if area_label:
			area_label.text = "区域: 主世界"
		hide_building_info()
		return
	
	var current_area = AreaManager.get_current_area()
	var area_name = AreaManager.get_area_name(current_area)
	
	if area_label:
		area_label.text = "区域: %s" % area_name
	
	# 根据当前区域显示或隐藏建筑信息
	if current_area == AreaManager.AreaType.BUILDING_INTERIOR:
		show_building_info()
	else:
		hide_building_info()
	
	update_position_display()

func show_building_info():
	if not building_info_container:
		return
	
	# 获取当前建筑数据
	var building_data = GameState.current_building_data
	if building_data.is_empty():
		building_info_container.visible = false
		return
	
	# 更新建筑信息显示
	if building_name_label:
		building_name_label.text = building_data.get("name", "未知建筑")
	
	if building_details_label:
		var details_text = "%s\n人口: %d/%d\n财富: %d\n粮草: %d" % [
			building_data.get("type", ""),
			building_data.get("population", 0),
			building_data.get("max_population", 0),
			building_data.get("wealth", 0),
			building_data.get("food", 0)
		]
		building_details_label.text = details_text
	
	building_info_container.visible = true

func hide_building_info():
	if building_info_container:
		building_info_container.visible = false

func update_position_display():
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return
	
	var player = main_scene.get_node_or_null("Player")
	if not player:
		return
	
	if position_label:
		var pos = player.global_position
		position_label.text = "位置: (%d, %d)" % [int(pos.x), int(pos.y)]

func _on_area_changed(from_area: AreaManager.AreaType, to_area: AreaManager.AreaType):
	# 安全检查AreaManager
	if not is_instance_valid(AreaManager):
		print("区域指示器：AreaManager未找到，无法处理区域变化")
		return
	
	print("区域指示器：区域变化 %s -> %s" % [AreaManager.get_area_name(from_area), AreaManager.get_area_name(to_area)])
	update_display()

func _on_player_teleported(new_position: Vector2):
	print("区域指示器：玩家传送到 %s" % new_position)
	update_display()

func _on_exit_building_pressed():
	print("区域指示器：玩家点击离开建筑")
	
	# 检查AreaManager是否存在
	if not is_instance_valid(AreaManager):
		print("错误: AreaManager未找到")
		return
	
	# 获取当前建筑的出口位置
	var building_data = GameState.current_building_data
	if building_data.is_empty():
		print("错误: 无法获取建筑数据")
		return
	
	var exit_position = building_data.get("exit_position", Vector2.ZERO)
	if exit_position == Vector2.ZERO:
		print("错误: 无法获取建筑出口位置")
		return
	
	# 获取建筑出口位置
	var final_exit_position = AreaManager.get_building_exit_position(exit_position)
	
	# 传送玩家回主世界
	if AreaManager.teleport_player_to(final_exit_position, AreaManager.AreaType.MAIN_WORLD):
		
		# 清理建筑内部内容
		cleanup_building_interior()
		
		# 清空当前建筑数据
		GameState.current_building_data.clear()
	else:
		print("从区域指示器传送回主世界失败")

# 清理建筑内部内容的函数
func cleanup_building_interior():
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		return
	
	print("区域指示器：开始清理建筑内部内容...")
	
	var cleaned_count = 0
	
	# 清理主场景中的内部建筑
	for child in main_scene.get_children():
		# 检查是否是内部建筑（通过脚本类型判断）
		if child.has_method("get_internal_building_data"):
			print("清理内部建筑: %s" % child.name)
			child.queue_free()
			cleaned_count += 1
		elif child.name.begins_with("ExitPortal_"):
			print("清理出口传送点: %s" % child.name)
			child.queue_free()
			cleaned_count += 1
	
	# 清理挂在玩家节点上的UI
	var player = main_scene.get_node_or_null("Player")
	if player:
		# 清理商店UI
		var shop_ui = player.get_node_or_null("ShopUI")
		if shop_ui:
			print("清理玩家节点上的商店UI")
			shop_ui.queue_free()
			cleaned_count += 1
		
		# 清理内部建筑详情面板
		var info_panel = player.get_node_or_null("InternalBuildingInfoPanel")
		if info_panel:
			print("清理玩家节点上的内部建筑详情面板")
			info_panel.queue_free()
			cleaned_count += 1

# 延迟连接AreaManager信号
func connect_area_manager():
	# 检查AreaManager是否存在且有效
	if is_instance_valid(AreaManager):
		AreaManager.area_changed.connect(_on_area_changed)
		AreaManager.player_teleported.connect(_on_player_teleported)
		print("区域指示器：成功连接AreaManager信号")
	else:
		print("区域指示器：AreaManager未找到，将在update_display中重试") 