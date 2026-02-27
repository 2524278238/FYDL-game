# StatusBar.gd - 状态栏UI脚本
extends Control

@onready var spirit_stones_label: Label = $HBoxContainer/SpiritStonesLabel
@onready var spiritual_energy_label: Label = $HBoxContainer/SpiritualEnergyLabel
@onready var cultivation_label: Label = $HBoxContainer/CultivationLabel

# 修炼UI节点引用
@onready var cultivation_button: Button = $HBoxContainer/CultivationButton
@onready var cultivation_panel: Panel = $CultivationPanel
@onready var realm_label: Label = $CultivationPanel/VBoxContainer/RealmLabel
@onready var progress_label: Label = $CultivationPanel/VBoxContainer/ProgressContainer/ProgressLabel
@onready var progress_bar: ProgressBar = $CultivationPanel/VBoxContainer/ProgressContainer/ProgressBar
@onready var next_realm_label: Label = $CultivationPanel/VBoxContainer/NextRealmLabel
@onready var bonus_label: Label = $CultivationPanel/VBoxContainer/BonusLabel
@onready var spiritual_energy_info_label: Label = $CultivationPanel/VBoxContainer/SpiritualEnergyInfoLabel
@onready var efficiency_label: Label = $CultivationPanel/VBoxContainer/EfficiencyLabel
@onready var start_cultivation_button: Button = $CultivationPanel/VBoxContainer/ButtonContainer/StartCultivationButton

# 更新计时器
var update_timer: float = 0.0
const UPDATE_INTERVAL: float = 0.5  # 每0.5秒更新一次

func _ready():
	# 初始化显示
	update_status_bar()
	update_cultivation_info()
	print("状态栏初始化完成")

func _process(delta):
	# 定期更新状态栏
	update_timer += delta
	if update_timer >= UPDATE_INTERVAL:
		update_timer = 0.0
		update_status_bar()
		
		# 如果修炼面板打开，也更新修炼信息
		if cultivation_panel.visible:
			update_cultivation_info()

func update_status_bar():
	# 更新灵石显示
	var spirit_stones = GameState.player_data.get("spirit_stones", 0)
	spirit_stones_label.text = "灵石: %d" % spirit_stones
	
	# 更新灵气显示
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("get_current_spiritual_energy"):
		var current_energy = player.get_current_spiritual_energy()
		var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
		var energy_description = ""
		if map_node and map_node.has_method("get_spiritual_energy_level_description"):
			energy_description = map_node.get_spiritual_energy_level_description(current_energy)
		spiritual_energy_label.text = "灵气: %d (%s)" % [current_energy, energy_description]
	else:
		spiritual_energy_label.text = "灵气: -- (--)"
	
	# 更新修炼状态显示
	var cultivation_system = get_node_or_null("/root/CultivationSystem")
	if cultivation_system and player:
		var cultivation_info = cultivation_system.get_cultivation_info(player)
		var realm_name = cultivation_info.get("realm", "凡人")
		var progress_percent = cultivation_info.get("progress", 0.0) * 100
		var status_text = ""
		if cultivation_info.get("is_cultivating", false):
			status_text = " (修炼中)"
		cultivation_label.text = "境界: %s %.1f%%%s" % [realm_name, progress_percent, status_text]

# 修炼按钮点击事件
func _on_cultivation_button_pressed():
	cultivation_panel.visible = !cultivation_panel.visible
	if cultivation_panel.visible:
		update_cultivation_info()

# 开始修炼按钮点击事件
func _on_start_cultivation_button_pressed():
	var cultivation_system = get_node_or_null("/root/CultivationSystem")
	var player = get_tree().get_first_node_in_group("player")
	if not cultivation_system or not player:
		print("修炼系统或玩家未找到")
		return
	
	var cultivation_info = cultivation_system.get_cultivation_info(player)
	if cultivation_info.get("is_cultivating", false):
		cultivation_system.stop_cultivation(player)
	else:
		cultivation_system.start_cultivation(player)
	
	# 更新按钮文本
	update_start_button_text()

# 关闭按钮点击事件
func _on_close_button_pressed():
	cultivation_panel.visible = false

# 更新修炼信息
func update_cultivation_info():
	var cultivation_system = get_node_or_null("/root/CultivationSystem")
	var player = get_tree().get_first_node_in_group("player")
	if not cultivation_system or not player:
		return
	
	var cultivation_info = cultivation_system.get_cultivation_info(player)
	
	# 更新境界信息
	realm_label.text = "当前境界: %s" % cultivation_info.get("realm", "未知")
	
	# 更新进度信息
	var progress_percent = cultivation_info.get("progress", 0.0) * 100
	progress_label.text = "修炼进度: %.1f%%" % progress_percent
	progress_bar.value = progress_percent
	
	# 更新下一境界信息
	var next_realm_info = get_next_realm_info(cultivation_system)
	next_realm_label.text = "下一境界: %s" % next_realm_info.name
	bonus_label.text = "晋级奖励: %s" % next_realm_info.bonus_text
	
	# 更新灵气信息
	if player:
		var current_energy = player.get_current_spiritual_energy()
		var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
		var energy_description = ""
		if map_node:
			energy_description = map_node.get_spiritual_energy_level_description(current_energy)
		
		spiritual_energy_info_label.text = "当前位置灵气: %d (%s)" % [current_energy, energy_description]
		
		# 计算修炼效率
		var efficiency = calculate_cultivation_efficiency(current_energy)
		var speed_percentage = cultivation_info.get("speed_percentage", 100)
		efficiency_label.text = "修炼效率: %.0f%% | 境界修正: %d%%" % [efficiency * 100, speed_percentage]
	
	# 更新开始修炼按钮文本
	update_start_button_text()

# 更新开始修炼按钮文本
func update_start_button_text():
	var cultivation_system = get_node_or_null("/root/CultivationSystem")
	var player = get_tree().get_first_node_in_group("player")
	if not cultivation_system or not player:
		return
	
	var cultivation_info = cultivation_system.get_cultivation_info(player)
	if cultivation_info.get("is_cultivating", false):
		start_cultivation_button.text = "停止修炼"
	else:
		start_cultivation_button.text = "开始修炼"

# 获取下一境界信息
func get_next_realm_info(cultivation_system) -> Dictionary:
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return {
			"name": "未知",
			"bonus_text": "未知"
		}
	
	var current_realm = player.get_cultivation_data().current_realm
	var next_realm = current_realm + 1
	
	# 检查是否已达到最高境界
	if next_realm >= cultivation_system.CultivationRealm.size():
		return {
			"name": "已达最高境界",
			"bonus_text": "无"
		}
	
	var next_realm_name = cultivation_system.get_realm_name(next_realm)
	var bonus_info = get_realm_bonus_info(next_realm)
	
	return {
		"name": next_realm_name,
		"bonus_text": bonus_info
	}

# 获取境界奖励信息
func get_realm_bonus_info(realm) -> String:
	var bonus_ll = 0  # 灵力上限奖励
	var bonus_hp = 0  # 生命上限奖励
	
	# 根据境界给予不同奖励（与修炼系统保持一致）
	match realm:
		1:  # QI_REFINING_1
			bonus_ll = 100
			bonus_hp = 20
		2:  # QI_REFINING_2
			bonus_ll = 150
			bonus_hp = 30
		3:  # QI_REFINING_3
			bonus_ll = 200
			bonus_hp = 40
		_:
			# 其他境界的奖励
			var level = realm
			bonus_ll = 50 + (level * 50)
			bonus_hp = 10 + (level * 10)
	
	return "灵力上限+%d, 生命上限+%d" % [bonus_ll, bonus_hp]

# 计算修炼效率（与修炼系统保持一致）
func calculate_cultivation_efficiency(spiritual_energy: int) -> float:
	var player_sta = GameState.player_data.get("Sta", 1)  # 根骨属性
	
	# 基础效率基于根骨
	var base_efficiency = 0.5 + (player_sta * 0.1)
	
	# 灵气浓度影响效率
	var energy_bonus = 1.0
	if spiritual_energy >= 80:
		energy_bonus = 2.0
	elif spiritual_energy >= 60:
		energy_bonus = 1.5
	elif spiritual_energy >= 40:
		energy_bonus = 1.2
	elif spiritual_energy >= 20:
		energy_bonus = 1.0
	else:
		energy_bonus = 0.5
	
	return base_efficiency * energy_bonus

# 手动刷新状态栏（当灵石数量变化时调用）
func refresh():
	update_status_bar()
	update_cultivation_info() 
