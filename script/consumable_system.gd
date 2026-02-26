# consumable_system.gd
extends Node

# 消耗品冷却时间记录
var item_cooldowns: Dictionary = {}
# 当前生效的buff效果
var active_buffs: Array = []

# 使用消耗品
func use_item(item_id: int, user: Node) -> bool:
	if not ItemTemplates.is_consumable_item(item_id):
		return false
	
	# 检查冷却时间
	var cooldown_key = str(item_id)
	var current_time = Time.get_ticks_msec() / 1000.0
	
	if GameState.has_method("get_item_cooldown_end_time"):
		var cooldown_end_time = GameState.get_item_cooldown_end_time(item_id)
		print(cooldown_end_time)
		print(current_time)
		if current_time < cooldown_end_time:
			var remaining = cooldown_end_time - current_time
			print("物品冷却中，剩余时间：%.1f秒" % remaining)
			return false
	
	# 检查是否有物品
	if not GameState.has_item_in_bag(item_id, 1):
		return false
	
	# 应用物品效果
	apply_item_effect(item_id, user)
	
	# 消耗物品
	GameState.remove_item_from_bag(item_id, 1)
	
	# 设置冷却时间
	var cooldown = ItemTemplates.get_item_cooldown(item_id)
	if cooldown > 0:
		GameState.set_item_cooldown(item_id, current_time + cooldown)
	
	var item_name = ItemTemplates.get_item_name(item_id)
	return true

# 应用物品效果
func apply_item_effect(item_id: int, user: Node):
	var effect = ItemTemplates.get_item_effect(item_id)
	var item_type = ItemTemplates.get_item_type(item_id)
	var duration = ItemTemplates.get_item_duration(item_id)
	
	match item_type:
		"healing":
			apply_healing_effect(effect, user)
		"buff":
			apply_buff_effect(item_id, effect, duration, user)
		"permanent":
			apply_permanent_effect(effect, user)

# 应用治疗效果
func apply_healing_effect(effect: Dictionary, user: Node):
	for attr_name in effect.keys():
		var value = effect[attr_name]
		
		match attr_name:
			"HP":
				if user.has_method("get_health_info") and user.has_method("set_health"):
					var health_info = user.get_health_info()
					var current_hp = health_info.get("current_hp")
					var max_hp = health_info.get("max_hp")
					var new_hp = min(max_hp, current_hp + value)
					print("new_hp: ", new_hp,user)
					user.set_health(new_hp)
			"LL":
				if "LL" in GameState.player_data and "LLmax" in GameState.player_data:
					var current_ll = GameState.player_data["LL"]
					var max_ll = GameState.player_data["LLmax"]
					GameState.player_data["LL"] = min(max_ll, current_ll + value)
			"NL":
				if "NL" in GameState.player_data and "NLmax" in GameState.player_data:
					var current_nl = GameState.player_data["NL"]
					var max_nl = GameState.player_data["NLmax"]
					GameState.player_data["NL"] = min(max_nl, current_nl + value)

# 应用增益效果
func apply_buff_effect(item_id: int, effect: Dictionary, duration: float, user: Node):
	var buff_data = {
		"item_id": item_id,
		"effect": effect,
		"start_time": Time.get_ticks_msec() / 1000.0,
		"duration": duration,
		"user": user
	}
	
	# 检查是否可叠加
	if not ItemTemplates.is_item_stackable(item_id):
		# 移除同类型的buff
		remove_buff_by_item_id(item_id)
	
	# 添加新buff
	if GameState.has_method("add_active_buff"):
		GameState.add_active_buff(buff_data)
	
	# 立即应用buff效果
	for attr_name in effect.keys():
		var value = effect[attr_name]
		if attr_name in GameState.player_data:
			GameState.player_data[attr_name] += value
			print("获得增益：%s +%d，持续 %.1f 秒" % [ItemTemplates.get_attribute_display_name(attr_name), value, duration])

# 应用永久效果
func apply_permanent_effect(effect: Dictionary, user: Node):
	for attr_name in effect.keys():
		var value = effect[attr_name]
		if attr_name in GameState.player_data:
			GameState.player_data[attr_name] += value
			
			# 特殊处理生命上限增加
			if attr_name == "HPmax" and user.has_method("get_health_info") and user.has_method("set_health"):
				var health_info = user.get_health_info()
				var current_hp = health_info.get("current_hp", 0)
				# 按比例增加当前生命值
				var hp_ratio = current_hp / (GameState.player_data["HPmax"] - value)
				var new_hp = hp_ratio * GameState.player_data["HPmax"]
				user.set_health(new_hp)

# 移除指定物品的buff效果
func remove_buff_by_item_id(item_id: int):
	if GameState.has_method("remove_buff_by_item_id"):
		GameState.remove_buff_by_item_id(item_id)

# 更新buff效果（需要在游戏主循环中调用）
func update_buffs(delta: float):
	if GameState.has_method("update_active_buffs"):
		GameState.update_active_buffs(delta) 
 
