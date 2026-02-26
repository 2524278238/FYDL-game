# CombatSystem.gd
# 通用战斗数值逻辑处理脚本
extends Node

class_name CombatSystem

# 基础伤害计算函数
# attacker: 攻击者的属性字典 (包含 Str, Agi, Int 等)
# defender: 防御者的属性字典 (包含 Str, Agi, Int 等)
# attack_type: 攻击类型 ("physical", "magic", "mixed","fire")
# base_damage: 基础伤害值 (可选，默认为0)
static func calculate_damage(attacker: Dictionary, defender: Dictionary, attack_type: String = "physical") -> float:
	var final_damage = 0
	
	match attack_type:
		"physical":
			var attack_power = attacker['attack']
			var defense=defender['defense']
			final_damage += attack_power - defense
		"fire":
			var attack_power = attacker['attack']
			var defense=defender['defense']
			final_damage += attack_power - defense
	
	# 暴击判定 (敏捷差值影响暴击率)
	var crit_chance = attacker['bj']/100
	if randf() < crit_chance: 
		final_damage *= attacker['bs']
		print("暴击！")
	
	# 闪避判定 (防御者敏捷影响闪避率)
	var dodge_chance = defender['sb']/100
	if randf() < dodge_chance:
		print("闪避！")
		return 0.0  # 闪避成功，伤害为0
	
	# 确保最小伤害为1
	final_damage = max(1.0, final_damage)
	
	return final_damage

# 通用受击函数
# target: 受击目标 (Node，必须有 current_hp 和 max_hp 属性)
# damage: 伤害值
# damage_type: 伤害类型 ("physical", "magic", "true") 
# 返回值: 是否死亡
static func take_damage(target: Node, damage: float, damage_type: String = "physical") -> bool:
	if not target:
		return false
		
	# 获取当前生命值
	var current_hp = 0.0
	var max_hp = 100.0
	
	# 尝试通过自定义方法获取生命值
	if target.has_method("get_health_info"):
		var health_info = target.get_health_info()
		current_hp = health_info.get("current_hp", 0.0)
		max_hp = health_info.get("max_hp", 100.0)
	# 尝试直接访问属性
	elif "current_health" in target and "max_health" in target:
		current_hp = target.current_health
		max_hp = target.max_health
	else:
		print("警告：目标缺少必要的生命值属性")
		return false
	
	# 应用伤害
	var actual_damage = damage
	
	# 真实伤害不受任何减免
	if damage_type != "true":
		# 这里可以添加护甲、魔抗等减伤逻辑
		pass
	
	# 计算新的生命值
	var new_hp = max(0.0, current_hp - actual_damage)
	
	# 更新目标生命值
	if target.has_method("set_health"):
		target.set_health(new_hp)
	elif "current_health" in target:
		target.current_health = new_hp
	
	# 输出伤害信息
	# print("%s 受到 %.1f 点 %s 伤害，剩余生命值: %.1f/%.1f" % [target.name, actual_damage, damage_type, new_hp, max_hp])
	
	# 发送生命值变化信号（如果目标支持）
	if target.has_signal("health_changed"):
		target.emit_signal("health_changed", new_hp, max_hp)
	
	# 检查是否死亡
	var is_dead = new_hp <= 0.0
	if is_dead:
		print("%s 死亡！" % target.name)
		# 发送死亡信号（如果目标支持）
		if target.has_signal("died"):
			target.emit_signal("died")
	
	return is_dead

# 治疗函数
static func heal(target: Node, heal_amount: float) -> void:
	if not target:
		return
		
	var current_hp = 0.0
	var max_hp = 100.0
	
	# 尝试通过自定义方法获取生命值
	if target.has_method("get_health_info"):
		var health_info = target.get_health_info()
		current_hp = health_info.get("current_hp", 0.0)
		max_hp = health_info.get("max_hp", 100.0)
	elif "current_health" in target and "max_health" in target:
		current_hp = target.current_health
		max_hp = target.max_health
	
	var new_hp = min(max_hp, current_hp + heal_amount)
	
	if target.has_method("set_health"):
		target.set_health(new_hp)
	elif "current_health" in target:
		target.current_health = new_hp
	
	print("%s 恢复 %.1f 点生命值，当前生命值: %.1f/%.1f" % [target.name, heal_amount, new_hp, max_hp])
	
	if target.has_signal("health_changed"):
		target.emit_signal("health_changed", new_hp, max_hp) 
