# skill_system.gd
extends Node

# 技能冷却时间记录
var skill_cooldowns: Dictionary = {}
# 正在施法的技能
var casting_skill: Dictionary = {}
# 施法计时器
var cast_timer: float = 0.0

# 使用技能
func use_skill(skill_id: int, caster: Node) -> bool:
	# 检查技能是否存在
	var skill_template = SkillTemplates.get_skill_template(skill_id)
	if skill_template.is_empty():
		print("技能不存在：%d" % skill_id)
		return false
	
	# 检查是否在施法中
	if not casting_skill.is_empty():
		print("正在施法中，无法释放技能")
		return false
	
	# 检查冷却时间
	if is_skill_on_cooldown(skill_id):
		var remaining = get_skill_cooldown_remaining(skill_id)
		print("技能冷却中，剩余时间：%.1f秒" % remaining)
		return false
	
	# 检查消耗
	if not check_skill_cost(skill_id, caster):
		print("资源不足，无法释放技能")
		return false
	
	# 开始施法
	start_casting(skill_id, caster)
	return true

# 开始施法
func start_casting(skill_id: int, caster: Node):
	var skill_template = SkillTemplates.get_skill_template(skill_id)
	var cast_time = skill_template.get("cast_time", 0.0)
	
	casting_skill = {
		"skill_id": skill_id,
		"caster": caster,
		"template": skill_template
	}
	
	cast_timer = cast_time
	
	# 消耗资源
	consume_skill_cost(skill_id, caster)
	
	# 设置冷却时间
	set_skill_cooldown(skill_id)
	
	print("开始施法：%s (%.1f秒)" % [skill_template.get("name", ""), cast_time])
	
	# 如果是瞬发技能，立即执行
	if cast_time <= 0.0:
		execute_skill()

# 更新施法进度
func update_casting(delta: float):
	if casting_skill.is_empty():
		return
	
	cast_timer -= delta
	
	if cast_timer <= 0.0:
		execute_skill()

# 执行技能效果
func execute_skill():
	if casting_skill.is_empty():
		return
	
	var skill_id = casting_skill.skill_id
	var caster = casting_skill.caster
	var template = casting_skill.template
	
	print("释放技能：%s" % template.get("name", ""))
	
	# 根据技能类型执行不同效果
	match template.get("skill_type", ""):
		"movement":
			execute_movement_skill(skill_id, caster, template)
		"attack":
			execute_attack_skill(skill_id, caster, template)
		"buff":
			execute_buff_skill(skill_id, caster, template)
		"heal":
			execute_heal_skill(skill_id, caster, template)
	
	# 清空施法状态
	casting_skill.clear()
	cast_timer = 0.0

# 执行移动类技能（如闪现）
func execute_movement_skill(skill_id: int, caster: Node, template: Dictionary):
	var effects = template.get("effects", {})
	
	if skill_id == 1001:  # 闪现
		var teleport_distance = effects.get("teleport_distance", 150)
		var ignore_collision = effects.get("ignore_collision", false)
		
		# 获取玩家当前面向方向
		var direction = Vector2.DOWN  # 默认向下
		if caster.has_method("get_facing_direction"):
			direction = caster.get_facing_direction()
			print("获取到玩家面向方向: ", direction)
		elif caster.has_property("last_direction"):
			direction = caster.last_direction
			print("使用last_direction: ", direction)
		else:
			print("使用默认方向: ", direction)
		
		# 计算目标位置
		var current_pos = caster.global_position
		var target_pos = current_pos + direction.normalized() * teleport_distance
		
		print("闪现信息:")
		print("  当前位置: ", current_pos)
		print("  移动方向: ", direction)
		print("  传送距离: ", teleport_distance)
		print("  目标位置: ", target_pos)
		
		# 如果需要检查碰撞
		if not ignore_collision:
			# 使用射线检测是否有障碍物
			var space_state = caster.get_world_2d().direct_space_state
			var query = PhysicsRayQueryParameters2D.create(current_pos, target_pos)
			query.collision_mask = 1  # 只检测地形碰撞层
			
			var result = space_state.intersect_ray(query)
			if result:
				# 如果有碰撞，传送到碰撞点前一点
				var collision_point = result.position
				var safe_distance = 20  # 距离碰撞点20像素
				var direction_to_collision = (collision_point - current_pos).normalized()
				target_pos = collision_point - direction_to_collision * safe_distance
				print("  检测到碰撞，调整目标位置: ", target_pos)
		
		# 检查地图边界
		var clamped_pos = clamp_to_map_bounds(target_pos)
		if clamped_pos != target_pos:
			print("  位置被地图边界限制: ", clamped_pos)
			target_pos = clamped_pos
		
		# 执行传送
		caster.global_position = target_pos
		print("  最终传送到: ", caster.global_position)
		
		# 播放闪现特效（如果有的话）
		play_skill_effect(skill_id, caster, target_pos)

# 执行攻击类技能
func execute_attack_skill(skill_id: int, caster: Node, template: Dictionary):
	var effects = template.get("effects", {})
	
	print("释放攻击技能：%s" % template.get("name", ""))
	
	# 检查施法者是否有技能攻击方法
	if not caster.has_method("execute_skill_attack"):
		print("施法者缺少技能攻击方法")
		return
	
	# 调用施法者的通用技能攻击方法，传递完整的技能模板
	caster.execute_skill_attack(skill_id, template)
	
	# 播放技能音效（如果技能模板中指定了音效）
	var sound_effect = effects.get("sound_effect", "")
	if sound_effect != "" and AudioManager:
		AudioManager.play_sfx(sound_effect)
	elif AudioManager:
		AudioManager.play_sfx("skill_attack")  # 默认技能攻击音效
	else:
		print("AudioManager未找到，无法播放音效")

# 执行增益类技能
func execute_buff_skill(skill_id: int, caster: Node, template: Dictionary):
	# 增益技能的实现
	pass

# 执行治疗类技能
func execute_heal_skill(skill_id: int, caster: Node, template: Dictionary):
	# 治疗技能的实现
	pass

# 播放技能特效
func play_skill_effect(skill_id: int, caster: Node, position: Vector2):
	# 这里可以播放技能特效、音效等
	print("播放技能特效：%s 在位置 %s" % [SkillTemplates.get_skill_name(skill_id), position])

# 限制位置在地图边界内
func clamp_to_map_bounds(position: Vector2) -> Vector2:
	# 地图大小（假设和主场景中的一样）
	const MAP_SIZE_PIXELS = 1024
	return Vector2(
		clamp(position.x, 50, MAP_SIZE_PIXELS - 50),
		clamp(position.y, 50, MAP_SIZE_PIXELS - 50)
	)

# 检查技能消耗
func check_skill_cost(skill_id: int, caster: Node) -> bool:
	var cost = SkillTemplates.get_skill_cost(skill_id)
	var cost_type = cost.type
	var cost_value = cost.value
	
	if cost_type == "":
		return true  # 无消耗
	
	# 检查玩家资源
	if cost_type in GameState.player_data:
		return GameState.player_data[cost_type] >= cost_value
	
	return false

# 消耗技能资源
func consume_skill_cost(skill_id: int, caster: Node):
	var cost = SkillTemplates.get_skill_cost(skill_id)
	var cost_type = cost.type
	var cost_value = cost.value
	
	if cost_type != "" and cost_type in GameState.player_data:
		GameState.player_data[cost_type] -= cost_value
		print("消耗 %d 点%s" % [cost_value, cost_type])

# 设置技能冷却
func set_skill_cooldown(skill_id: int):
	var cooldown = SkillTemplates.get_skill_cooldown(skill_id)
	if cooldown > 0:
		var current_time = Time.get_ticks_msec() / 1000.0
		skill_cooldowns[skill_id] = current_time + cooldown

# 检查技能是否在冷却中
func is_skill_on_cooldown(skill_id: int) -> bool:
	var current_time = Time.get_ticks_msec() / 1000.0
	var cooldown_end = skill_cooldowns.get(skill_id, 0.0)
	return current_time < cooldown_end

# 获取技能剩余冷却时间
func get_skill_cooldown_remaining(skill_id: int) -> float:
	var current_time = Time.get_ticks_msec() / 1000.0
	var cooldown_end = skill_cooldowns.get(skill_id, 0.0)
	return max(0.0, cooldown_end - current_time)

# 取消施法 (带资源返还和冷却重置)
func cancel_casting():
	if not casting_skill.is_empty():
		var skill_id = casting_skill.skill_id
		var caster = casting_skill.caster
		print("施法失败，取消技能：%s" % casting_skill.template.get("name", ""))
		
		# 返还资源并重置冷却
		refund_skill_cost(skill_id, caster)
		reset_skill_cooldown(skill_id)
		
		casting_skill.clear()
		cast_timer = 0.0

# 返还技能消耗
func refund_skill_cost(skill_id: int, caster: Node):
	var cost = SkillTemplates.get_skill_cost(skill_id)
	var cost_type = cost.type
	var cost_value = cost.value
	
	if cost_type != "" and cost_type in GameState.player_data:
		GameState.player_data[cost_type] += cost_value
		print("返还 %d 点 %s" % [cost_value, cost_type])

# 重置技能冷却
func reset_skill_cooldown(skill_id: int):
	if skill_cooldowns.has(skill_id):
		skill_cooldowns.erase(skill_id)
		print("技能 %d 冷却已重置" % skill_id)
