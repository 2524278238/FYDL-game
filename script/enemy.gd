extends CharacterBody2D

# 预加载DropItem脚本
const DropItemScript = preload("res://script/drop_item.gd")
# 预加载enemy_templates脚本
const EnemyTemplatesScript = preload("res://script/enemy_templates.gd")

@export var template_name: String = "basic_enemy"  # 默认使用基础怪物模板

var current_health: float
var max_health: float
var patrol_points = []
var current_patrol_index: int = 0
var is_patrolling: bool = true
var player: Node2D = null
var can_attack: bool = true
var attack_timer: float = 0.0
var is_attacking: bool = false
var original_modulate: Color
var wait_time = 2.0
var wait_timer = 0.0
var is_waiting = false
var is_chasing = false

# 怪物属性
var attributes: Dictionary = {}

# 添加信号
signal health_changed(current_hp: float, max_hp: float)
signal died()

func _ready():
	# 将敌人添加到 enemies 组
	add_to_group("enemies")
	
	# 加载怪物模板
	var autoload_node = get_node("/root/Autoload")
	var templates = null
	if autoload_node:
		templates = autoload_node.get_enemy_templates()
	
	if templates:
		attributes = templates.get_enemy_template(template_name)
		if attributes.size() > 0:
			# 设置怪物属性
			max_health = attributes['HPmax']
			current_health = max_health
			$HealthBar.max_value = max_health
			$HealthBar.value = current_health
			
			# 设置碰撞区域大小
			$DetectionArea/CollisionShape2D.shape.radius = attributes['detection_radius']
			$AttackArea/CollisionShape2D.shape.radius = attributes['attack_radius']
	
	original_modulate = modulate
	if patrol_points.size() > 0:
		position = patrol_points[0]
	
	# 修改检测区域的碰撞掩码，使其能够检测NPC
	$DetectionArea.collision_mask = 2|8  # 检测玩家(2)和NPC(8)
	print("怪物 %s 检测区域设置 - 碰撞层: %d, 碰撞掩码: %d" % [name, $DetectionArea.collision_layer, $DetectionArea.collision_mask])
func _physics_process(delta):
	if is_attacking:
		attack_timer += delta
		if attack_timer >= 0.1:  # 闪烁动画持续时间
			is_attacking = false
			modulate = original_modulate
			attack_timer = 0.0
		return
		
	if not can_attack:
		attack_timer += delta
		if attack_timer >= attributes.get('attack_cooldown', 1.0):
			can_attack = true
			attack_timer = 0.0
			# 如果玩家在攻击区域内，立即攻击
			if player != null and $AttackArea.overlaps_body(player):
				attack(player)
			
	if is_chasing and player != null:
		# 追逐玩家或NPC
		var direction = (player.global_position - global_position).normalized()
		velocity = direction * attributes.get('move_speed', 50.0)
		move_and_slide()
		return
		
	if patrol_points.size() == 0:
		return
		
	if is_waiting:
		wait_timer += delta
		if wait_timer >= wait_time:
			is_waiting = false
			wait_timer = 0.0
			current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		return
		
	var target = patrol_points[current_patrol_index]
	var direction = (target - position).normalized()
	
	if position.distance_to(target) < 5:
		is_waiting = true
		return
		
	velocity = direction * attributes.get('move_speed', 50.0)
	move_and_slide()

func _on_detection_area_body_entered(body):
	print("怪物检测到物体: %s, 组: %s" % [body.name, body.get_groups()])
	if body.is_in_group("player"):
		player = body
		is_chasing = true
		print("怪物开始追击玩家: %s" % [body.name])
	elif body.is_in_group("npcs"):
		# 开始追击NPC
		player = body
		is_chasing = true
		# 通知NPC它正在被追击
		if body.has_method("start_being_chased"):
			body.start_being_chased(self)
		print("怪物开始追击NPC: %s" % [body.name])
	else:
		print("怪物检测到未知物体: %s" % [body.name])

func _on_detection_area_body_exited(body):
	if body.is_in_group("player") or body.is_in_group("npcs"):
		player = null
		is_chasing = false
		# 通知NPC停止被追击
		if body.has_method("stop_being_chased"):
			body.stop_being_chased()
		print("怪物停止追击: %s" % [body.name])

func _on_attack_area_body_entered(body):
	if (body.is_in_group("player") or body.is_in_group("npcs")) and can_attack:
		attack(body)

func attack(target):
	if not can_attack:
		return
		
	can_attack = false
	is_attacking = true
	modulate = Color(1, 1,0, 1)  # 闪烁为黄色
	
	# 使用新的战斗系统计算伤害
	if target.has_method("get_combat_attributes"):
		var target_attributes = target.get_combat_attributes()
		var damage = CombatSystem.calculate_damage(attributes, target_attributes, "physical")
		# 调用目标的take_damage方法，而不是直接调用CombatSystem
		target.take_damage(damage, "physical")
	elif target.has_method("take_damage"):
		# 兼容旧的伤害系统
		target.take_damage(attributes.get('attack', 10))

# 新的受击函数，使用战斗系统
func take_damage(amount: float, damage_type: String = "physical"):
	var is_dead = CombatSystem.take_damage(self, amount, damage_type)
	
	# 更新血条
	$HealthBar.value = current_health
	
	if is_dead:
		emit_signal("died")
		die()

# 为战斗系统提供属性访问
func get_combat_attributes() -> Dictionary:
	return attributes

# 为战斗系统提供生命值信息
func get_health_info() -> Dictionary:
	return {
		"current_hp": current_health,
		"max_hp": max_health
	}

# 为战斗系统设置生命值
func set_health(new_hp: float):
	current_health = new_hp

# 获取怪物存档数据
func get_enemy_save_data() -> Dictionary:
	return {
		"template_name": template_name,
		"position": global_position,
		"patrol_points": patrol_points,
		"current_health": current_health,
		"max_health": max_health,
		"current_patrol_index": current_patrol_index,
		"is_waiting": is_waiting,
		"wait_timer": wait_timer,
		"is_chasing": is_chasing,
		"can_attack": can_attack,
		"attack_timer": attack_timer,
		# 保存完整的怪物属性（包含可能的修饰符）
		"attributes": attributes.duplicate(true),
		# 保存当前状态
		"state": {
			"velocity": velocity,
			"modulate": modulate,
			"is_attacking": is_attacking
		}
		# 后续可以在这里添加buff系统的数据
		# "active_buffs": active_buffs,
		# "status_effects": status_effects
	} 

# 从存档数据恢复怪物状态
func load_from_save_data(save_data: Dictionary):
	if save_data.is_empty():
		return
	
	# 恢复基本信息
	template_name = save_data.get("template_name", template_name)
	global_position = save_data.get("position", global_position)
	patrol_points = save_data.get("patrol_points", patrol_points)
	
	# 恢复生命值
	current_health = save_data.get("current_health", current_health)
	max_health = save_data.get("max_health", max_health)
	
	# 恢复巡逻状态
	current_patrol_index = save_data.get("current_patrol_index", 0)
	is_waiting = save_data.get("is_waiting", false)
	wait_timer = save_data.get("wait_timer", 0.0)
	
	# 恢复战斗状态
	is_chasing = save_data.get("is_chasing", false)
	can_attack = save_data.get("can_attack", true)
	attack_timer = save_data.get("attack_timer", 0.0)
	
	# 恢复完整属性（优先使用存档中的属性，可能包含修饰符）
	if save_data.has("attributes"):
		var saved_attributes = save_data.get("attributes", {})
		if not saved_attributes.is_empty():
			attributes = saved_attributes.duplicate(true)
			print("怪物 %s 恢复了存档属性" % template_name)
	
	# 恢复状态
	if save_data.has("state"):
		var state_data = save_data.get("state", {})
		velocity = state_data.get("velocity", Vector2.ZERO)
		modulate = state_data.get("modulate", Color.WHITE)
		is_attacking = state_data.get("is_attacking", false)
	
	# 更新血条
	if $HealthBar:
		$HealthBar.max_value = max_health
		$HealthBar.value = current_health
	
	# 后续可以在这里恢复buff系统的数据
	# if save_data.has("active_buffs"):
	#     active_buffs = save_data.get("active_buffs", [])
	
	print("怪物 %s 状态恢复完成 - 生命值: %.1f/%.1f" % [template_name, current_health, max_health]) 

# 在怪物死亡函数中添加掉落物生成逻辑
func die():
	# 播放死亡动画
	# $AnimatedSprite2D.play("death")
	
	# 禁用碰撞
	$CollisionShape2D.set_deferred("disabled", true)
	
	# 生成掉落物
	spawn_drops()
	
	# 延迟销毁
	#await $AnimatedSprite2D.animation_finished
	queue_free()

# 生成掉落物
func spawn_drops():
	# 创建enemy_templates实例
	var enemy_templates = EnemyTemplatesScript.new()
	var drops = enemy_templates.get_enemy_drops(template_name)
	
	# 生成每个掉落物
	for drop in drops:
		var drop_instance = DropItemScript.create_drop_item(drop['item_id'], drop['count'], global_position)
		get_tree().current_scene.add_child(drop_instance)
	
	# 直接增加玩家灵石数量
	var stones = enemy_templates.get_enemy_spirit_stones(template_name)
	if stones > 0:
		# 获取玩家节点
		var player = get_tree().get_first_node_in_group("player")
		if player and player.has_method("add_spirit_stones"):
			player.add_spirit_stones(stones)
			# 显示获得灵石的提示
			if GameState:
				GameState.show_notification("获得灵石 x%d" % stones) 
