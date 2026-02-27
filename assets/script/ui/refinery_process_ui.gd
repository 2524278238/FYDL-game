# refinery_process_ui.gd
extends Control

# 全部的炼制数据
var refinery_data = {}

# 迷你游戏参数
var current_method_index = 0
var current_step = 0
var total_steps_per_method = 3 # 每种手法3个步骤
var cursor_speed = 300.0
var cursor_direction = 1
var is_playing = false

# UI节点
@onready var title_label = $Panel/VBoxContainer/TitleLabel
@onready var step_info_label = $Panel/VBoxContainer/StepInfoLabel
@onready var progress_bar = $Panel/VBoxContainer/ProgressBar
@onready var target_area = $Panel/VBoxContainer/ProgressBar/TargetArea
@onready var action_button = $Panel/VBoxContainer/ActionButton
@onready var result_label = $Panel/VBoxContainer/ResultLabel
@onready var result_item_container = $Panel/VBoxContainer/ResultItemContainer
@onready var result_icon = $Panel/VBoxContainer/ResultItemContainer/ResultIcon
@onready var result_name = $Panel/VBoxContainer/ResultItemContainer/ResultName
@onready var confirm_close_button = $Panel/VBoxContainer/ConfirmCloseButton

func _ready():
	action_button.pressed.connect(_on_action_button_pressed)
	confirm_close_button.pressed.connect(_on_confirm_close_button_pressed)

func _process(delta):
	if is_playing:
		progress_bar.value += cursor_speed * cursor_direction * delta
		if progress_bar.value >= progress_bar.max_value or progress_bar.value <= 0:
			cursor_direction *= -1

# 从外部设置数据并开始炼制
func start_refining(data: Dictionary):
	self.refinery_data = data
	print("炼制界面收到数据: ", refinery_data)
	start_next_method()

func start_next_method():
	if current_method_index >= refinery_data.methods.size():
		finish_refining()
		return
	
	current_step = 1
	var method_name = refinery_data.methods[current_method_index]
	title_label.text = "炼制中: %s" % method_name
	start_next_step()

func start_next_step():
	var method_name = refinery_data.methods[current_method_index]
	step_info_label.text = "%s - 步骤 %d/%d" % [method_name, current_step, total_steps_per_method]
	result_label.text = "准备..."
	progress_bar.size.x=560
	# 随机化目标区域，确保完全在进度条内
	var bar_width = progress_bar.size.x
	print(progress_bar.size)
	# 目标区域的宽度在进度条宽度的 15% 到 30% 之间
	var min_target_width = bar_width * 0.15 
	var max_target_width = bar_width * 0.30
	
	# 1. 先确定大小
	target_area.size.x = randf_range(min_target_width, max_target_width)
	
	# 2. 再根据大小确定位置范围
	var max_pos_x = bar_width - target_area.size.x
	target_area.position.x = randf_range(0, max_pos_x)
	
	is_playing = true
	action_button.disabled = false

func _on_action_button_pressed():
	is_playing = false
	action_button.disabled = true
	
	var cursor_pos = progress_bar.value * (progress_bar.size.x / progress_bar.max_value)
	var target_start = target_area.position.x
	var target_end = target_area.position.x + target_area.size.x
	
	if cursor_pos >= target_start and cursor_pos <= target_end:
		result_label.text = "成功！"
		current_step += 1
		if current_step > total_steps_per_method:
			current_method_index += 1
			get_tree().create_timer(1.0).timeout.connect(start_next_method)
		else:
			get_tree().create_timer(1.0).timeout.connect(start_next_step)
	else:
		result_label.text = "失败！炼制中断！"
		confirm_close_button.visible = true

func finish_refining():
	title_label.text = "炼制完成"
	step_info_label.visible = false
	progress_bar.visible = false
	action_button.visible = false
	
	var final_item_id = calculate_outcome()
	if final_item_id == -1:
		result_label.text = "炼制失败，一无所获..."
	else:
		var item_data = ItemTemplates.get_item_template(final_item_id)
		result_label.text = "恭喜！获得："
		result_name.text = item_data.name
		result_icon.texture = load(item_data.icon_path) if item_data.has("icon_path") else null
		result_item_container.visible = true
		
		# 将物品添加到玩家背包
		# TODO: 应该调用一个全局函数来添加物品
		GameState.add_item_to_bag(final_item_id, 1)

	confirm_close_button.visible = true

func calculate_outcome() -> int:
	var total_properties = {}
	for material in refinery_data.materials:
		if material.has("material_properties"):
			var props = material.material_properties
			for prop_name in props:
				if not total_properties.has(prop_name):
					total_properties[prop_name] = 0
				total_properties[prop_name] += props[prop_name]
	
	var best_match_id = -1
	var min_diff = 99999
	
	var all_recipes = RefineryRecipes.get_all_recipes()
	for item_id_str in all_recipes:
		var recipe = all_recipes[item_id_str]
		var target_props = recipe.target_properties
		
		var current_diff = 0
		for prop_name in target_props:
			var material_value = total_properties.get(prop_name, 0)
			current_diff += abs(target_props[prop_name] - material_value)
		
		if current_diff < min_diff:
			min_diff = current_diff
			best_match_id = int(item_id_str)
			
	# 简化逻辑：差值小于某个阈值就算成功
	if min_diff > 200: # 假设阈值为200
		return -1
	
	return best_match_id

func _on_confirm_close_button_pressed():
	queue_free() 
