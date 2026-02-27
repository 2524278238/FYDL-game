# skill_templates.gd
extends Node

# 技能模板字典
var skill_templates = {
	1001: {
		"id": 1001,
		"name": "闪现",
		"description": "瞬间向前方传送一段距离",
		"icon_path": "res://assets/skills/flash.png",  # 技能图标路径
		"skill_type": "movement",  # 技能类型：movement(移动), attack(攻击), buff(增益), heal(治疗)
		"cooldown": 8.0,  # 冷却时间（秒）
		"cost_type": "LL",  # 消耗类型：LL(灵力), NL(内力), HP(生命)
		"cost_value": 20,  # 消耗数值
		"cast_time": 0.2,  # 施法时间（秒）
		"range": 150,  # 技能范围/距离（像素）
		"target_type": "self",  # 目标类型：self(自身), enemy(敌人), ground(地面位置)
		"effects": {
			"teleport_distance": 150,  # 传送距离
			"ignore_collision": false  # 是否无视碰撞
		}
	},
	1002: {
		"id": 1002,
		"name": "火焰刀",
		"description": "挥舞火焰缠绕的武器，对敌人造成火焰伤害",
		"icon_path": "res://assets/skill/火焰刀/Flameslash1 frames_Animation 1_0.png",  # 技能图标路径
		"skill_type": "attack",  # 技能类型：攻击
		"weapon_requirement": "melee",  # 武器要求：melee(近战), ranged(远程), any(任意), none(无武器)
		"cooldown": 5,  # 冷却时间（秒）
		"cost_type": "LL",  # 消耗类型：LL(灵力)
		"cost_value": 15,  # 消耗数值
		"cast_time": 0.1,  # 施法时间（秒）
		"range": 160,  # 技能范围（像素）
		"target_type": "enemy",  # 目标类型：敌人
		"effects": {
			"damage_multiplier": 1.5,  # 伤害倍数（基于普攻伤害）
			"effect_path": "res://assets/skill/火焰刀",  # 技能特效路径
			"effect_duration": 0.5,  # 特效持续时间
			"fire_damage": true,  # 是否造成火焰伤害
			"animation_frames": 8,  # 动画帧数
			"sound_effect": "weapon_swing"  # 音效名称
		}
	},
	1003: {
		"id": 1003,
		"name": "精准射击",
		"description": "聚精会神，射出一发具有追踪效果的子弹，锁定最近的敌人，提高命中率和暴击率10%",
		"icon_path": "res://assets/skills/precision_shot.png",  # 技能图标路径
		"skill_type": "attack",  # 技能类型：攻击
		"weapon_requirement": "ranged",  # 武器要求：远程武器
		"cooldown": 0,  # 冷却时间（秒）
		"cost_type": "LL",  # 消耗类型：LL(灵力)
		"cost_value": 1,  # 消耗数值
		"cast_time": 0.3,  # 施法时间（秒）
		"range": 5000,  # 技能范围（像素）
		"target_type": "enemy",  # 目标类型：敌人
		"effects": {
			"damage_multiplier": 1.2,  # 伤害倍数（基于远程武器伤害）
			"tracking": true,  # 追踪效果
			"hit_bonus": 10,  # 命中率加成（%）
			"crit_bonus": 10,  # 暴击率加成（%）
			"bullet_speed": 500,  # 子弹速度
			"sound_effect": "precision_shot"  # 音效名称
		}
	},
	1004: {
		"id": 1004,
		"name": "地爆天星",
		"description": "向最近的敌人扔出法宝，触碰敌人后爆炸，对范围内所有敌人造成伤害。",
		"icon_path": "res://assets/items/地爆天星.png",
		"skill_type": "attack",
		"weapon_requirement": "none",
		"cooldown": 0,
		"cost_type": "LL",
		"cost_value": 50,
		"cast_time": 0.5,
		"range": 1000, # 搜索敌人的范围
		"target_type": "enemy",
		"effects": {
			"damage": 100,
			"explosion_radius": 200,
			"projectile_scene": "res://scence/skills/dibao_tianxing_projectile.tscn",
			"explosion_scene": "res://scence/skills/dibao_tianxing_explosion.tscn",
			"sound_effect": "res://assets/player/music/近战攻击命中音效1.ogg"
		}
	}
}

# 根据技能ID获取技能模板
func get_skill_template(skill_id: int) -> Dictionary:
	if skill_templates.has(skill_id):
		return skill_templates[skill_id].duplicate(true)
	return {}

# 根据技能ID获取技能名称
func get_skill_name(skill_id: int) -> String:
	var template = get_skill_template(skill_id)
	return template.get("name", "未知技能")

# 根据技能ID获取技能描述
func get_skill_description(skill_id: int) -> String:
	var template = get_skill_template(skill_id)
	return template.get("description", "")

# 根据技能ID获取技能图标路径
func get_skill_icon_path(skill_id: int) -> String:
	var template = get_skill_template(skill_id)
	return template.get("icon_path", "")

# 根据技能ID获取冷却时间
func get_skill_cooldown(skill_id: int) -> float:
	var template = get_skill_template(skill_id)
	return template.get("cooldown", 0.0)

# 根据技能ID获取消耗
func get_skill_cost(skill_id: int) -> Dictionary:
	var template = get_skill_template(skill_id)
	return {
		"type": template.get("cost_type", ""),
		"value": template.get("cost_value", 0)
	}

# 根据技能ID获取施法时间
func get_skill_cast_time(skill_id: int) -> float:
	var template = get_skill_template(skill_id)
	return template.get("cast_time", 0.0)

# 根据技能ID获取技能效果
func get_skill_effects(skill_id: int) -> Dictionary:
	var template = get_skill_template(skill_id)
	return template.get("effects", {})

# 根据技能ID获取武器要求
func get_skill_weapon_requirement(skill_id: int) -> String:
	var template = get_skill_template(skill_id)
	return template.get("weapon_requirement", "any")

# 获取所有技能模板
func get_all_skill_templates() -> Dictionary:
	return skill_templates 