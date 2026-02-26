# CultivationSystem.gd - 修炼系统
extends Node

# 修炼境界定义
enum CultivationRealm {
	MORTAL,           # 凡人
	QI_REFINING_1,    # 练气一层
	QI_REFINING_2,    # 练气二层
	QI_REFINING_3,    # 练气三层
	QI_REFINING_4,    # 练气四层
	QI_REFINING_5,    # 练气五层
	QI_REFINING_6,    # 练气六层
	QI_REFINING_7,    # 练气七层
	QI_REFINING_8,    # 练气八层
	QI_REFINING_9,    # 练气九层
	FOUNDATION_1,     # 筑基一层
	FOUNDATION_2,     # 筑基二层
	FOUNDATION_3      # 筑基三层
}

# 境界名称映射
var realm_names = {
	CultivationRealm.MORTAL: "凡人",
	CultivationRealm.QI_REFINING_1: "练气一层",
	CultivationRealm.QI_REFINING_2: "练气二层",
	CultivationRealm.QI_REFINING_3: "练气三层",
	CultivationRealm.QI_REFINING_4: "练气四层",
	CultivationRealm.QI_REFINING_5: "练气五层",
	CultivationRealm.QI_REFINING_6: "练气六层",
	CultivationRealm.QI_REFINING_7: "练气七层",
	CultivationRealm.QI_REFINING_8: "练气八层",
	CultivationRealm.QI_REFINING_9: "练气九层",
	CultivationRealm.FOUNDATION_1: "筑基一层",
	CultivationRealm.FOUNDATION_2: "筑基二层",
	CultivationRealm.FOUNDATION_3: "筑基三层"
}

# 修炼数据
var cultivation_data = {
	"current_realm": CultivationRealm.MORTAL,
	"cultivation_progress": 0.0,  # 当前境界的修炼进度 (0.0-1.0)
	"total_cultivation_time": 0.0,  # 总修炼时间
	"is_cultivating": false,  # 是否正在修炼
	"cultivation_efficiency": 1.0,  # 修炼效率
	"accumulated_consumption": 0.0  # 累积的灵气消耗（用于处理小数点消耗）
}

# 修炼相关常量
const BASE_CULTIVATION_SPEED = 0.01  # 基础修炼速度
const SPIRITUAL_ENERGY_CONSUMPTION = 1  # 每秒消耗的灵气
const MIN_SPIRITUAL_ENERGY_FOR_CULTIVATION = 10  # 修炼所需的最低灵气

func _ready():
	# 从GameState加载修炼数据
	load_cultivation_data()

func _process(delta):
	if cultivation_data.is_cultivating:
		process_cultivation(delta)

# 开始修炼
func start_cultivation() -> bool:
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return false
	
	# 检查当前位置的灵气
	var current_spiritual_energy = player.get_current_spiritual_energy()
	if current_spiritual_energy < MIN_SPIRITUAL_ENERGY_FOR_CULTIVATION:
		GameState.show_notification("此地灵气不足，无法修炼！")
		return false
	
	cultivation_data.is_cultivating = true
	GameState.show_notification("开始修炼...")
	print("开始修炼，当前境界：%s" % get_current_realm_name())
	return true

# 停止修炼
func stop_cultivation():
	cultivation_data.is_cultivating = false
	cultivation_data.accumulated_consumption = 0.0  # 重置累积消耗
	GameState.show_notification("停止修炼")
	print("停止修炼")

# 处理修炼过程
func process_cultivation(delta: float):
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		stop_cultivation()
		return
	
	# 检查灵气是否足够
	var current_spiritual_energy = player.get_current_spiritual_energy()
	if current_spiritual_energy < MIN_SPIRITUAL_ENERGY_FOR_CULTIVATION:
		GameState.show_notification("灵气不足，修炼中断！")
		stop_cultivation()
		return
	
	# 计算修炼效率
	var efficiency = calculate_cultivation_efficiency(current_spiritual_energy)
	
	# 计算境界修正系数（境界越高，修炼越困难）
	var realm_modifier = calculate_realm_modifier()
	
	# 增加修炼进度（应用境界递减）
	var progress_gain = BASE_CULTIVATION_SPEED * efficiency * realm_modifier * delta
	cultivation_data.cultivation_progress += progress_gain
	cultivation_data.total_cultivation_time += delta
	
    # 累积灵气消耗
	var consumption_this_frame = SPIRITUAL_ENERGY_CONSUMPTION * delta * efficiency
	cultivation_data.accumulated_consumption += consumption_this_frame
	
	# 当累积消耗达到1点或以上时，实际消耗灵气
	var consumption_to_apply = int(cultivation_data.accumulated_consumption)
	if consumption_to_apply > 0:
		var consumed = player.consume_spiritual_energy(consumption_to_apply)
		if consumed:
			cultivation_data.accumulated_consumption -= consumption_to_apply
			# print("修炼消耗灵气: %d 点，剩余累积: %.2f，境界修正: %.2f" % [consumption_to_apply, cultivation_data.accumulated_consumption, realm_modifier])
		else:
			GameState.show_notification("灵气不足，修炼中断！")
			stop_cultivation()
			return

	# 检查是否可以突破
	if cultivation_data.cultivation_progress >= 1.0:
		attempt_breakthrough()

# 计算修炼效率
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

# 计算境界修正系数
func calculate_realm_modifier() -> float:
	var current_realm = cultivation_data.current_realm
	
	# 境界递减公式：每提升一个境界，修炼速度递减
	# 凡人境界：1.0（基础速度）
	# 练气一层：0.8
	# 练气二层：0.65
	# 练气三层：0.5
	# 筑基一层：0.4
	# 筑基二层：0.3
	# 筑基三层：0.25
	
	match current_realm:
		CultivationRealm.MORTAL:
			return 1.0
		CultivationRealm.QI_REFINING_1:
			return 0.8
		CultivationRealm.QI_REFINING_2:
			return 0.65
		CultivationRealm.QI_REFINING_3:
			return 0.5
		CultivationRealm.FOUNDATION_1:
			return 0.4
		CultivationRealm.FOUNDATION_2:
			return 0.3
		CultivationRealm.FOUNDATION_3:
			return 0.25
		_:
			# 对于更高境界，使用递减公式
			var level = current_realm - CultivationRealm.MORTAL
			return max(0.1, 1.0 / (1.0 + level * 0.3))  # 最低不低于0.1

# 尝试突破
func attempt_breakthrough():
	var current_realm = cultivation_data.current_realm
	var next_realm = current_realm + 1
	
	# 检查是否已达到最高境界
	if next_realm >= CultivationRealm.size():
		GameState.show_notification("已达到当前版本最高境界！")
		cultivation_data.cultivation_progress = 1.0
		return
	
	# 突破成功
	cultivation_data.current_realm = next_realm
	cultivation_data.cultivation_progress = 0.0
	
	var realm_name = get_realm_name(next_realm)
	GameState.show_notification("突破成功！晋升至%s" % realm_name)
	print("突破成功！当前境界：%s" % realm_name)
	
	# 提升属性
	apply_realm_bonus(next_realm)

# 应用境界奖励
func apply_realm_bonus(realm: CultivationRealm):
	var bonus_ll = 0  # 灵力上限奖励
	var bonus_hp = 0  # 生命上限奖励
	
	# 根据境界给予不同奖励
	match realm:
		CultivationRealm.QI_REFINING_1:
			bonus_ll = 100
			bonus_hp = 20
		CultivationRealm.QI_REFINING_2:
			bonus_ll = 150
			bonus_hp = 30
		CultivationRealm.QI_REFINING_3:
			bonus_ll = 200
			bonus_hp = 40
		_:
			# 其他境界的奖励
			var level = realm - CultivationRealm.QI_REFINING_1 + 1
			bonus_ll = 50 + (level * 50)
			bonus_hp = 10 + (level * 10)
	
	# 应用奖励
	GameState.player_data["LLmax"] += bonus_ll
	GameState.player_data["LL"] += bonus_ll
	GameState.player_data["HPmax"] += bonus_hp
	GameState.player_data["HP"] += bonus_hp
	
	print("境界奖励：灵力上限 +%d，生命上限 +%d" % [bonus_ll, bonus_hp])

# 获取当前境界名称
func get_current_realm_name() -> String:
	return get_realm_name(cultivation_data.current_realm)

# 获取境界名称
func get_realm_name(realm: CultivationRealm) -> String:
	return realm_names.get(realm, "未知境界")

# 获取修炼信息
func get_cultivation_info() -> Dictionary:
	var realm_modifier = calculate_realm_modifier()
	return {
		"realm": get_current_realm_name(),
		"progress": cultivation_data.cultivation_progress,
		"is_cultivating": cultivation_data.is_cultivating,
		"total_time": cultivation_data.total_cultivation_time,
		"realm_modifier": realm_modifier,
		"speed_percentage": int(realm_modifier * 100)
	}

# 保存修炼数据
func save_cultivation_data():
	GameState.player_data["cultivation_data"] = cultivation_data.duplicate()

# 加载修炼数据
func load_cultivation_data():
	if GameState.player_data.has("cultivation_data"):
		var saved_data = GameState.player_data["cultivation_data"]
		for key in saved_data.keys():
			if cultivation_data.has(key):
				cultivation_data[key] = saved_data[key]
		print("修炼数据加载完成，当前境界：%s" % get_current_realm_name())
	else:
		print("未找到修炼数据，使用默认设置") 