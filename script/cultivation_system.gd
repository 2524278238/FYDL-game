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

# 修炼相关常量
const BASE_CULTIVATION_SPEED = 0.01  # 基础修炼速度
const SPIRITUAL_ENERGY_CONSUMPTION = 1  # 每秒消耗的灵气
const MIN_SPIRITUAL_ENERGY_FOR_CULTIVATION = 10  # 修炼所需的最低灵气

# 用于追踪所有正在修炼的实体
var cultivating_entities = {}

func _process(delta):
	# 遍历所有正在修炼的实体，并处理他们的修炼过程
	# 使用 .keys().duplicate() 以避免在迭代时修改字典出错
	var entity_ids = cultivating_entities.keys()
	for entity_id in entity_ids:
		var entity = cultivating_entities.get(entity_id)
		if is_instance_valid(entity):
			process_cultivation(delta, entity)
		else:
			# 如果实体已失效（例如被销毁），则从列表中移除
			cultivating_entities.erase(entity_id)

# 开始修炼 (接收一个实体作为参数)
func start_cultivation(entity) -> bool:
	if not _is_valid_entity(entity): return false
	
	# 检查当前位置的灵气
	var current_spiritual_energy = entity.get_current_spiritual_energy()
	if current_spiritual_energy < MIN_SPIRITUAL_ENERGY_FOR_CULTIVATION:
		entity.show_feedback("此地灵气不足，无法修炼！")
		return false
	
	var entity_id = entity.get_instance_id()
	if not cultivating_entities.has(entity_id):
		cultivating_entities[entity_id] = entity

	entity.get_cultivation_data()["is_cultivating"] = true
	entity.show_feedback("开始修炼...")
	print("实体 %s 开始修炼，当前境界：%s" % [entity.name, get_realm_name_for_entity(entity)])
	return true

# 停止修炼 (接收一个实体作为参数)
func stop_cultivation(entity):
	if not _is_valid_entity(entity): return

	var data = entity.get_cultivation_data()
	data["is_cultivating"] = false
	data["accumulated_consumption"] = 0.0
	
	var entity_id = entity.get_instance_id()
	if cultivating_entities.has(entity_id):
		cultivating_entities.erase(entity_id)
	
	entity.show_feedback("停止修炼")
	print("实体 %s 停止修炼" % entity.name)

# 处理修炼过程 (接收一个实体作为参数)
func process_cultivation(delta: float, entity):
	if not _is_valid_entity(entity):
		stop_cultivation(entity)
		return

	var data = entity.get_cultivation_data()
	
	# --- 打断机制 ---
	# 1. 检查移动
	if entity.is_moving():
		entity.show_feedback("移动打断了修炼！")
		stop_cultivation(entity)
		return

	# 2. 检查攻击
	if entity.is_attacking():
		entity.show_feedback("攻击打断了修炼！")
		stop_cultivation(entity)
		return
	# ---
	
	# 检查灵气是否足够
	var current_spiritual_energy = entity.get_current_spiritual_energy()
	if current_spiritual_energy < MIN_SPIRITUAL_ENERGY_FOR_CULTIVATION:
		entity.show_feedback("灵气不足，修炼中断！")
		stop_cultivation(entity)
		return
	
	# 计算修炼效率
	var efficiency = calculate_cultivation_efficiency(entity, current_spiritual_energy)
	
	# 计算境界修正系数
	var realm_modifier = calculate_realm_modifier(data.current_realm)
	
	# 增加修炼进度
	var progress_gain = BASE_CULTIVATION_SPEED * efficiency * realm_modifier * delta
	data.cultivation_progress += progress_gain
	data.total_cultivation_time += delta
	
    # 累积灵气消耗
	var consumption_this_frame = SPIRITUAL_ENERGY_CONSUMPTION * delta * efficiency
	data.accumulated_consumption += consumption_this_frame
	
	# 当累积消耗达到1点或以上时，实际消耗灵气
	var consumption_to_apply = int(data.accumulated_consumption)
	if consumption_to_apply > 0:
		var consumed = entity.consume_spiritual_energy(consumption_to_apply)
		if consumed:
			data.accumulated_consumption -= consumption_to_apply
		else:
			entity.show_feedback("灵气不足，修炼中断！")
			stop_cultivation(entity)
			return

	# 检查是否可以突破
	if data.cultivation_progress >= 1.0:
		attempt_breakthrough(entity)

# 计算修炼效率 (接收一个实体作为参数)
func calculate_cultivation_efficiency(entity, spiritual_energy: int) -> float:
	var player_sta = entity.get_stat("Sta")
	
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

# 计算境界修正系数 (接收境界作为参数)
func calculate_realm_modifier(realm: CultivationRealm) -> float:
	var current_realm = realm
	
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

# 尝试突破 (接收一个实体作为参数)
func attempt_breakthrough(entity):
	var data = entity.get_cultivation_data()
	var current_realm = data.current_realm
	var next_realm = current_realm + 1
	
	# 检查是否已达到最高境界
	if next_realm >= CultivationRealm.size():
		entity.show_feedback("已达到当前版本最高境界！")
		data.cultivation_progress = 1.0
		return
	
	# 突破成功
	data.current_realm = next_realm
	data.cultivation_progress = 0.0
	
	var realm_name = get_realm_name(next_realm)
	entity.show_feedback("突破成功！晋升至%s" % realm_name)
	print("实体 %s 突破成功！当前境界：%s" % [entity.name, realm_name])
	
	# 提升属性
	apply_realm_bonus(entity, next_realm)

# 应用境界奖励 (接收一个实体作为参数)
func apply_realm_bonus(entity, realm: CultivationRealm):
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
	entity.apply_attribute_bonus("LLmax", bonus_ll)
	entity.apply_attribute_bonus("LL", bonus_ll)
	entity.apply_attribute_bonus("HPmax", bonus_hp)
	entity.apply_attribute_bonus("HP", bonus_hp)
	
	print("实体 %s 境界奖励：灵力上限 +%d，生命上限 +%d" % [entity.name, bonus_ll, bonus_hp])

# 获取境界名称
func get_realm_name(realm: CultivationRealm) -> String:
	return realm_names.get(realm, "未知境界")

# 获取修炼信息 (接收一个实体作为参数)
func get_cultivation_info(entity) -> Dictionary:
	if not _is_valid_entity(entity): return {}

	var data = entity.get_cultivation_data()
	var realm_modifier = calculate_realm_modifier(data.current_realm)
	return {
		"realm": get_realm_name(data.current_realm),
		"progress": data.cultivation_progress,
		"is_cultivating": data.is_cultivating,
		"total_time": data.total_cultivation_time,
		"realm_modifier": realm_modifier,
		"speed_percentage": int(realm_modifier * 100)
	}

func get_realm_name_for_entity(entity) -> String:
	if not _is_valid_entity(entity): return "未知境界"
	var data = entity.get_cultivation_data()
	return get_realm_name(data.current_realm)

# 辅助函数，用于检查实体是否有效并实现了必要的接口
func _is_valid_entity(entity) -> bool:
	if not is_instance_valid(entity): return false
	var required_methods = [
		"get_cultivation_data", "get_current_spiritual_energy", "consume_spiritual_energy",
		"get_stat", "apply_attribute_bonus", "show_feedback",
		"is_moving", "is_attacking"
	]
	for method in required_methods:
		if not entity.has_method(method):
			printerr("CultivationSystem Error: 实体 %s 缺少必要的方法: %s" % [entity.name, method])
			return false
	return true 