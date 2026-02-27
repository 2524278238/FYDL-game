extends CharacterBody2D

# NPC基础属性（包含性格维度）
var npc_data: Dictionary = {
	# 基础信息
	'npc_name': "",
	
	# 基础属性
	'Str': 0, #膂力
	'Agi': 0, #敏捷
	'Int': 0, #智慧
	'Sta': 0, #根骨
	'Cha': 0, #魅力
	
	# 性格维度
	'AGGRESSIVENESS': 0, #好战性
	'ALTRUISM': 0,      #利他性
	'GREED': 0,        #贪婪度
	'CAUTIOUSNESS': 0,  #谨慎度
	'LAWFULNESS': 0,    #守序性
	
	# 战斗属性
	'HPmax': 100, #生命上限
	'HP': 100, #生命
	'LLmax': 500, #灵力上限
	'LL': 500, #灵力
	'NLmax': 0, #内力上限
	'NL': 0, #内力
	'attack': 10, #攻击
	'defense': 25, #防御
	'bj': 0, #暴击
	'mz': 0, #命中
	'bs': 2, #暴击倍率
	'sb': 0, #闪避
	'speed': 100.0, #移动速度
	
	# 状态系统属性
	'current_target': null,
	'current_state': "idle",
	'faction': "neutral",  # 阵营
	'reputation': {},  # 与其他NPC的关系
	
	# 环境交互属性
	'detected_enemies': [],  # 检测到的敌人
	'detected_items': [],    # 检测到的物品
	'is_being_chased': false,  # 是否正在被追击
	'chase_target': null,           # 追击者
	'item_pickup_target': null,     # 要拾取的物品目标
	'detection_radius': 1000.0,  # 检测半径
	'item_pickup_radius': 1000.0,  # 物品拾取半径
	
	# 移动系统属性
	'patrol_points': [],  # 巡逻点列表
	'current_patrol_index': 0,  # 当前巡逻点索引
	'is_moving': false,  # 是否正在移动
	'target_position': Vector2.ZERO,  # 目标位置
	'last_direction': Vector2.DOWN,  # 最后移动方向
	'should_check_attack_on_arrival': false,  # 到达目标点时是否检查攻击
	
	# 经济系统
	'spirit_stones': 0, # 灵石
	
	# 技能系统
	'learned_skills': [], # 学会的技能列表
	'skill_hotkeys': {}, # 技能快捷键绑定
	
	# 物品系统
	'bag': [], # 背包
	'equipment': {  # 装备
		"主武器": 2001,
		"副武器": 0,
		"头盔": 0,
		"身甲": 0,
		"鞋子": 0,
		"法宝": 0,
		"坐骑": 0
	},
	
	# 动画系统
	'animation_paths': {
		'walk_down': "res://assets/player/人物向下走/",
		'walk_up': "res://assets/player/人物向上走/",
		'walk_left': "res://assets/player/人物向左走/",
		'walk_right': "res://assets/player/人物向右走/"
	},
	'cultivation_data': {
		"current_realm": 0, # CultivationRealm.MORTAL
		"cultivation_progress": 0.0,
		"total_cultivation_time": 0.0,
		"is_cultivating": false,
		"accumulated_consumption": 0.0
	}
}

# 修炼系统接口
func get_cultivation_data() -> Dictionary:
	return npc_data.cultivation_data

func get_current_spiritual_energy() -> int:
	var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
	if not map_node: return 0
	return map_node.get_spiritual_energy_at_position(global_position)

func consume_spiritual_energy(amount: int) -> bool:
	var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
	if not map_node: return false
	
	var current_energy = get_current_spiritual_energy()
	if current_energy >= amount:
		map_node.modify_spiritual_energy_at_position(global_position, -amount)
		return true
	return false

func get_stat(stat_name: String) -> int:
	return npc_data.get(stat_name, 0)

func apply_attribute_bonus(attribute: String, value: int):
	npc_data[attribute] += value
	# 如果NPC将来有独立的生命值变量，也需要在这里更新
	if attribute == "HP":
		npc_data['HP'] = min(npc_data['HP'], npc_data['HPmax'])

func show_feedback(message: String):
	# NPC的反馈可以显示在头顶，或打印到控制台
	print("NPC %s: %s" % [self.name, message])

# 计时器
var perception_timer: float = 0.0  # 环境感知计时器
var action_timer: float = 0.0      # 行为执行计时器
const PERCEPTION_INTERVAL: float = 1.0  # 环境感知间隔（秒）
const ACTION_INTERVAL: float = 3.0      # 行为执行间隔（秒）

# 动画相关
var sprite: Sprite2D
var animation_player: AnimationPlayer
var current_animation: String = "idle"
var current_direction: String = "down"
var animation_timer: float = 0.0
var current_frame: int = 0
var animation_speed: float = 0.0625  # 动画帧间隔，约1/6秒播放一帧（每5个游戏帧播放一个动画帧，假设60FPS）
var walk_frames: Array = []  # 当前行走动画帧

# 检测区域
var detection_area: Area2D
var item_pickup_area: Area2D

# 攻击模式枚举
enum AttackMode { MELEE, RANGED, SKILL }
var attack_mode = AttackMode.MELEE
var attack_timer: float = 0.0
var attack_duration: float = 0.5  # 攻击持续时间
var attacked_enemies = []  # 本次攻击已命中的敌人
var weapon_pivot: Node2D
var weapon_sprite: Sprite2D
var weapon_area: Area2D
var weapon_collision: CollisionShape2D
var _is_attacking_flag: bool = false

func _init(npc_name: String = "NPC", personality: Dictionary = {}) -> void:
	npc_data['npc_name'] = npc_name
	initialize_personality(personality)
	initialize_stats()

func initialize_personality(personality: Dictionary) -> void:
	var traits_array = ["AGGRESSIVENESS", "ALTRUISM", "GREED", "CAUTIOUSNESS", "LAWFULNESS"]
	for i in range(traits_array.size()):
		var current_trait = traits_array[i]
		npc_data[current_trait] = personality.get(current_trait, randf_range(-100, 100))
	
	print("%s 的性格特征：" % npc_data['npc_name'])
	print("- 好战性: %.1f" % npc_data["AGGRESSIVENESS"])
	print("- 利他性: %.1f" % npc_data["ALTRUISM"])
	print("- 贪婪度: %.1f" % npc_data["GREED"])
	print("- 谨慎度: %.1f" % npc_data["CAUTIOUSNESS"])
	print("- 守序性: %.1f" % npc_data["LAWFULNESS"])

func initialize_stats() -> void:
	# 根据性格特征调整基础属性
	npc_data['Str'] = int(randf_range(5, 15) * (1 + npc_data["AGGRESSIVENESS"] / 200))
	npc_data['Agi'] = int(randf_range(5, 15) * (1 + npc_data["CAUTIOUSNESS"] / 200))
	npc_data['Int'] = int(randf_range(5, 15) * (1 + npc_data["LAWFULNESS"] / 200))
	npc_data['Sta'] = int(randf_range(5, 15) * (1 + npc_data["ALTRUISM"] / 200))
	npc_data['Cha'] = int(randf_range(5, 15) * (1 + npc_data["GREED"] / 200))
	
	# 计算战斗属性
	calculate_combat_stats()
	
	# 初始化技能
	initialize_skills()
	
	# 初始化装备
	initialize_equipment()

func calculate_combat_stats() -> void:
	# 生命值 = 根骨 * 10
	npc_data['HPmax'] = npc_data['Sta'] * 10
	npc_data['HP'] = npc_data['HPmax']
	
	# 灵力 = 智慧 * 10
	npc_data['LLmax'] = npc_data['Int'] * 10
	npc_data['LL'] = npc_data['LLmax']
	
	# 攻击力 = 膂力 * 2
	npc_data['attack'] = npc_data['Str'] * 2
	
	# 防御力 = 根骨
	npc_data['defense'] = npc_data['Sta']
	
	# 暴击 = 敏捷 * 0.5
	npc_data['bj'] = npc_data['Agi'] * 0.5
	
	# 命中 = 敏捷 * 0.5
	npc_data['mz'] = npc_data['Agi'] * 0.5
	
	# 闪避 = 敏捷 * 0.3
	npc_data['sb'] = npc_data['Agi'] * 0.3

func initialize_skills() -> void:
	# 根据性格和属性决定初始技能
	if npc_data["AGGRESSIVENESS"] > 50:
		npc_data['learned_skills'].append(1002)  # 火焰刀
	if npc_data["CAUTIOUSNESS"] > 50:
		npc_data['learned_skills'].append(1001)  # 闪现
	if npc_data["LAWFULNESS"] > 50:
		npc_data['learned_skills'].append(1003)  # 精准射击

func initialize_equipment() -> void:
	# 根据性格和属性决定初始装备
	if npc_data["AGGRESSIVENESS"] > 50:
		npc_data['equipment']["主武器"] = 2001  # 铁剑
	else:
		npc_data['equipment']["主武器"] = 2002  # 灵能枪
	
	npc_data['equipment']["头盔"] = 3001  # 战盔

func get_trait(trait_name: String) -> float:
	return npc_data.get(trait_name, 0.0)

func evaluate_action(action: Dictionary) -> float:
	var score: float = action.get("base_score", 0.0)
	
	# 根据性格特征调整分数
	var trait_modifiers = action.get("trait_modifiers", {})
	for trait_name in trait_modifiers.keys():
		var modifier = trait_modifiers[trait_name]
		var trait_value = get_trait(trait_name)
		score += modifier * (trait_value / 100.0)
	
	return score

func choose_best_action(available_actions: Array) -> Dictionary:
	# 计算所有行为的分数
	var action_scores = []
	var total_score = 0.0
	
	for action in available_actions:
		var score = evaluate_action(action)
		# 确保分数为正值，用于概率计算
		score = max(score, 0.1)  # 最小概率为0.1
		action_scores.append({"action": action, "score": score})
		total_score += score
	
	# 如果没有有效分数，随机选择一个行为
	if total_score <= 0:
		return available_actions[randi() % available_actions.size()]
	
	# 根据分数生成概率分布
	var random_value = randf() * total_score
	var current_sum = 0.0
	
	for action_data in action_scores:
		current_sum += action_data["score"]
		if random_value <= current_sum:
			return action_data["action"]
	
	# 如果出现意外情况，返回最后一个行为
	return action_scores[-1]["action"]

func perceive_environment() -> Dictionary:
	var perception = {
		"enemies": [],
		"allies": [],
		"items": [],
		"threats": []
	}
	
	# 检测敌人
	for enemy in npc_data['detected_enemies']:
		if is_instance_valid(enemy) and enemy.is_in_group("enemies"):
			perception["enemies"].append(enemy)
			perception["threats"].append(enemy)
	
	# 检测物品
	for item in npc_data['detected_items']:
		if is_instance_valid(item) and item.has_method("setup"):
			perception["items"].append(item)
	
	# 检查是否正在被追击
	if npc_data['is_being_chased'] and npc_data['chase_target'] and is_instance_valid(npc_data['chase_target']):
		perception["threats"].append(npc_data['chase_target'])
	
	return perception

func generate_actions(perception: Dictionary) -> Array:
	var actions = []
	
	# 计算血量比例
	var health_ratio = float(npc_data['HP']) / float(npc_data['HPmax'])
	
	# 基础行为选项
	actions.append({
		"name": "idle",
		"base_score": 0.0,
		"trait_modifiers": {
			"CAUTIOUSNESS": 1  # 谨慎的NPC更倾向于保持静止
		}
	})
	
	# 添加巡逻选项
	actions.append({
		"name": "patrol",
		"base_score": 5.0,
		"trait_modifiers": {
			"CAUTIOUSNESS": 2,  # 谨慎的NPC更倾向于巡逻
			"LAWFULNESS": 1     # 守序的NPC更倾向于巡逻
		}
	})
	
	# 如果有敌人，添加战斗相关选项
	if perception["enemies"].size() > 0:
		actions.append({
			"name": "attack",
			"base_score": 10.0,
			"trait_modifiers": {
				"AGGRESSIVENESS": 5,  # 好战的NPC更倾向于攻击
				"CAUTIOUSNESS": 1    # 谨慎的NPC不太愿意攻击
			}
		})
		
		# 逃跑行为的基础分数根据血量比例动态计算
		# 血量越低，逃跑基础分数越高（线性关系）
		var flee_base_score = 15.0 * (1.0 - health_ratio)  # 血量0%时15分，血量100%时0分
		
		actions.append({
			"name": "flee",
			"base_score": flee_base_score,
			"trait_modifiers": {
				"AGGRESSIVENESS": -0.4,  # 好战的NPC不太愿意逃跑
				"CAUTIOUSNESS": 0.6      # 谨慎的NPC更倾向于逃跑
			}
		})
	
	# 如果正在被追击，优先考虑逃跑
	if npc_data['is_being_chased']:
		# 被追击时的逃跑基础分数也受血量影响
		var chase_flee_base_score = 5.0 + 15.0 * (1.0 - health_ratio)  # 基础5分 + 血量影响
		
		actions.append({
			"name": "flee_from_chaser",
			"base_score": chase_flee_base_score,  # 根据血量动态调整的基础分数
			"trait_modifiers": {
				"AGGRESSIVENESS": -3,  # 好战的NPC不太愿意逃跑
				"CAUTIOUSNESS": 3      # 谨慎的NPC更倾向于逃跑
			}
		})
	
	# 如果有物品，添加拾取选项
	if perception["items"].size() > 0:
		actions.append({
			"name": "collect",
			"base_score": 8.0,
			"trait_modifiers": {
				"GREED": 4,           # 贪婪的NPC更倾向于收集物品
				"CAUTIOUSNESS": 1     # 谨慎的NPC不太愿意冒险收集物品
			}
		})
	
	# 如果完全没有威胁，可以考虑修炼
	if perception["threats"].size() == 0:
		actions.append({
			"name": "cultivate",
			"base_score": 6.0,  # 和平时期，修炼是很有吸引力的选择
			"trait_modifiers": {
				"AGGRESSIVENESS": 2,# 好战分子更喜欢惹是生非
				"CAUTIOUSNESS": 3,    # 谨慎的人喜欢在安全时提升自己
				"LAWFULNESS": 2       # 守序的人倾向于有规律的修炼
			}
		})

	#print(perception)
	return actions

func execute_action(action: Dictionary) -> void:
	match action["name"]:
		"idle":
			print("%s 选择保持静止，当前位置: %s" % [npc_data['npc_name'], position])
			update_animation("idle", "down")
		"patrol":
			print("%s 选择巡逻，当前位置: %s" % [npc_data['npc_name'], position])
			start_patrol()
		"attack":
			print("%s 选择攻击敌人，当前位置: %s" % [npc_data['npc_name'], position])
			attack_nearest_enemy()
		"flee":
			print("%s 选择逃跑，当前位置: %s" % [npc_data['npc_name'], position])
			flee_from_enemies()
		"flee_from_chaser":
			print("%s 选择从追击者逃跑，当前位置: %s" % [npc_data['npc_name'], position])
			flee_from_chaser()
		"collect":
			print("%s 选择收集物品，当前位置: %s" % [npc_data['npc_name'], position])
			collect_nearest_item()
		"cultivate":
			print("%s 选择在当前位置修炼" % npc_data['npc_name'])
			# 停止移动以开始修炼
			npc_data['is_moving'] = false
			velocity = Vector2.ZERO
			update_animation("idle", "down")
			
			var cultivation_system = get_node_or_null("/root/CultivationSystem")
			if cultivation_system:
				cultivation_system.start_cultivation(self)

func attack_nearest_enemy() -> void:
	if npc_data['detected_enemies'].size() == 0:
		return
	
	var nearest_enemy = null
	var nearest_distance = INF
	
	for enemy in npc_data['detected_enemies']:
		if is_instance_valid(enemy):
			var distance = global_position.distance_to(enemy.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_enemy = enemy
	
	if nearest_enemy:
		# 检查是否在攻击范围内
		var attack_range = 50.0  # NPC攻击范围
		if nearest_distance <= attack_range:
			# 在攻击范围内，直接攻击
			attack_target(nearest_enemy)
			print("%s 正在攻击敌人: %s" % [npc_data['npc_name'], nearest_enemy.name])
		else:
			# 不在攻击范围内，移动到敌人附近
			npc_data['target_position'] = nearest_enemy.global_position
			npc_data['is_moving'] = true
			npc_data['should_check_attack_on_arrival'] = true  # 设置标志，到达时检查攻击
			print("%s 正在接近敌人: %s" % [npc_data['npc_name'], nearest_enemy.name])

func flee_from_enemies() -> void:
	if npc_data['detected_enemies'].size() == 0:
		return
	
	# 计算所有敌人的平均位置
	var enemy_center = Vector2.ZERO
	var valid_enemies = 0
	
	for enemy in npc_data['detected_enemies']:
		if is_instance_valid(enemy):
			enemy_center += enemy.global_position
			valid_enemies += 1
	
	if valid_enemies > 0:
		enemy_center /= valid_enemies
		# 计算逃跑方向（远离敌人中心）
		var flee_direction = (global_position - enemy_center).normalized()
		npc_data['target_position'] = global_position + flee_direction * 300  # 逃跑300像素
		npc_data['is_moving'] = true
		print("%s 正在逃跑，目标位置: %s" % [npc_data['npc_name'], npc_data['target_position']])

func flee_from_chaser() -> void:
	if not npc_data['chase_target'] or not is_instance_valid(npc_data['chase_target']):
		return
	
	# 计算逃跑方向（远离追击者）
	var flee_direction = (global_position - npc_data['chase_target'].global_position).normalized()
	npc_data['target_position'] = global_position + flee_direction * 400  # 逃跑400像素
	npc_data['is_moving'] = true
	print("%s 正在从追击者逃跑，目标位置: %s" % [npc_data['npc_name'], npc_data['target_position']])

func collect_nearest_item() -> void:
	if npc_data['detected_items'].size() == 0:
		return
	
	var nearest_item = null
	var nearest_distance = INF
	
	for item in npc_data['detected_items']:
		if is_instance_valid(item):
			var distance = global_position.distance_to(item.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_item = item
	
	if nearest_item:
		# 移动到物品位置进行拾取
		npc_data['target_position'] = nearest_item.global_position
		npc_data['is_moving'] = true
		npc_data['item_pickup_target'] = nearest_item
		print("%s 正在拾取物品: %s" % [npc_data['npc_name'], nearest_item.name])

func _ready() -> void:
	# 设置初始位置
	position = Vector2(600, 400)  # 初始位置可以根据需要修改
	npc_data['target_position'] = position
	
	# 设置NPC的碰撞层，使其能够被怪物检测到
	collision_layer = 2  # NPC层
	collision_mask = 1   # 与地形碰撞
	
	# 添加身体碰撞体
	var body_collision = CollisionShape2D.new()
	var body_shape = RectangleShape2D.new()
	body_shape.size = Vector2(21, 28)  # 设置碰撞体大小
	body_collision.shape = body_shape
	add_child(body_collision)
	
	# 初始化动画系统
	initialize_animation_system()
	
	# 初始化检测区域
	initialize_detection_areas()
	
	# 将NPC添加到npc组
	add_to_group("npcs")
	print("NPC %s 已添加到npcs组，碰撞层: %d" % [npc_data['npc_name'], collision_layer])
	
	setup_weapon_system()

func initialize_animation_system() -> void:
	# 创建Sprite2D节点
	sprite = Sprite2D.new()
	sprite.scale = Vector2(0.4, 0.4)  # 与玩家相同的缩放比例
	add_child(sprite)
	
	# 创建AnimationPlayer节点
	animation_player = AnimationPlayer.new()
	add_child(animation_player)
	
	# 设置初始静止状态
	set_idle_frame()

func set_idle_frame() -> void:
	# 设置静止状态，使用第一帧
	var idle_texture = load("res://assets/player/人物向下走/Crouched Walking (3)_export_mixamocom_01.png")
	if idle_texture:
		sprite.texture = idle_texture

func load_walk_frames(direction: String) -> void:
	walk_frames.clear()
	var path = npc_data['animation_paths']['walk_' + direction]
	
	# 加载26帧动画
	for i in range(1, 27):
		var frame_name = "Crouched Walking (3)_export_mixamocom_%02d.png" % i
		var frame_path = path + frame_name
		var texture = load(frame_path)
		if texture:
			walk_frames.append(texture)

func update_animation(anim_type: String, direction: String) -> void:
	if current_animation == anim_type and current_direction == direction:
		return
		
	current_animation = anim_type
	current_direction = direction
	
	if anim_type == "walk":
		load_walk_frames(direction)
		current_frame = 0
		animation_timer = 0.0
	else:
		set_idle_frame()

func _process(delta: float) -> void:
	# 更新计时器
	perception_timer += delta
	action_timer += delta
	
	# 更新动画帧
	if current_animation == "walk" and walk_frames.size() > 0:
		animation_timer += delta
		if animation_timer >= animation_speed:
			animation_timer = 0.0
			current_frame = (current_frame + 1) % walk_frames.size()
			sprite.texture = walk_frames[current_frame]
	
	# 每秒感知一次环境
	if perception_timer >= PERCEPTION_INTERVAL:
		perception_timer = 0.0
		var perception = perceive_environment()
		
		# 生成可能的行为
		var actions = generate_actions(perception)
		
		# 每5秒执行一次行为
		if action_timer >= ACTION_INTERVAL:
			action_timer = 0.0
			var best_action = choose_best_action(actions)
			if best_action:
				execute_action(best_action)

func _physics_process(delta: float) -> void:
	# 如果正在攻击，处理攻击逻辑
	if _is_attacking_flag:
		handle_melee_attack(delta)
		return
	
	if npc_data['is_moving']:
		var direction = (npc_data['target_position'] - position).normalized()
		velocity = direction * npc_data['speed']  # 使用npc_data中的速度
		
		# 确定新的动画方向
		var new_direction: Vector2
		if abs(direction.x) >= abs(direction.y):
			if direction.x > 0:
				new_direction = Vector2.RIGHT
			else:
				new_direction = Vector2.LEFT
		else:
			if direction.y > 0:
				new_direction = Vector2.DOWN
			else:
				new_direction = Vector2.UP
		
		# 只有在方向改变时才更新动画
		if new_direction != npc_data['last_direction']:
			npc_data['last_direction'] = new_direction
			match npc_data['last_direction']:
				Vector2.RIGHT:
					update_animation("walk", "right")
				Vector2.LEFT:
					update_animation("walk", "left")
				Vector2.DOWN:
					update_animation("walk", "down")
				Vector2.UP:
					update_animation("walk", "up")
		
		# 移动
		move_and_slide()
		
		# 检查是否到达目标点
		if position.distance_to(npc_data['target_position']) < 5:
			npc_data['is_moving'] = false
			velocity = Vector2.ZERO
			npc_data['last_direction'] = Vector2.ZERO
			# 停止时播放静止状态
			update_animation("idle", "down")
			
			# 如果目标是物品，尝试拾取
			if npc_data['item_pickup_target'] and is_instance_valid(npc_data['item_pickup_target']):
				pickup_item(npc_data['item_pickup_target'])
				npc_data['item_pickup_target'] = null
			
			# 如果设置了攻击检查标志，重新检查攻击
			if npc_data['should_check_attack_on_arrival']:
				npc_data['should_check_attack_on_arrival'] = false
				attack_nearest_enemy()

func check_and_attack_enemies():
	# 检查是否有敌人在攻击范围内
	if npc_data['detected_enemies'].size() == 0:
		return
	
	var nearest_enemy = null
	var nearest_distance = INF
	
	for enemy in npc_data['detected_enemies']:
		if is_instance_valid(enemy):
			var distance = global_position.distance_to(enemy.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_enemy = enemy
	
	if nearest_enemy:
		var attack_range = 50.0  # NPC攻击范围
		if nearest_distance <= attack_range:
			# 在攻击范围内，开始攻击
			attack_target(nearest_enemy)
			print("%s 到达目标点，开始攻击敌人: %s" % [npc_data['npc_name'], nearest_enemy.name])

func pickup_item(item: Node2D) -> void:
	if not item.has_method("setup"):
		return
	
	# 获取物品信息
	var item_id = item.item_id
	var item_count = item.item_count
	
	if item_id:
		# 添加到NPC背包
		if item_id not in npc_data['bag']:
			npc_data['bag'].append(item_id)
		else:
			# 如果已有该物品，增加数量（这里简化处理）
			pass
		
		print("%s 拾取了物品: %d x%d" % [npc_data['npc_name'], item_id, item_count])
		
		# 播放拾取音效
		var audio_manager = get_node_or_null("/root/AudioManager")
		if audio_manager:
			audio_manager.play_sfx("item_pickup")
		
		# 销毁掉落物
		item.queue_free()

func start_being_chased(chaser: Node2D) -> void:
	npc_data['is_being_chased'] = true
	npc_data['chase_target'] = chaser
	print("%s 开始被追击: %s" % [npc_data['npc_name'], chaser.name])

func stop_being_chased() -> void:
	npc_data['is_being_chased'] = false
	npc_data['chase_target'] = null
	print("%s 停止被追击" % [npc_data['npc_name']])

# 为战斗系统提供属性访问
func get_combat_attributes() -> Dictionary:
	return {
		"HPmax": npc_data['HPmax'],
		"HP": npc_data['HP'],
		"attack": npc_data['attack'],
		"defense": npc_data['defense'],
		"bj": npc_data['bj'],
		"mz": npc_data['mz'],
		"bs": npc_data['bs'],
		"sb": npc_data['sb']
	}

# 为战斗系统提供生命值信息
func get_health_info() -> Dictionary:
	return {
		"current_hp": npc_data['HP'],
		"max_hp": npc_data['HPmax']
	}

# 为战斗系统设置生命值
func set_health(new_hp: float):
	npc_data['HP'] = new_hp

# 受击函数
func take_damage(amount: float, damage_type: String = "physical"):
	# 如果正在修炼，打断它
	if npc_data.cultivation_data.get("is_cultivating", false):
		var cultivation_system = get_node_or_null("/root/CultivationSystem")
		if cultivation_system:
			cultivation_system.stop_cultivation(self)
			show_feedback("受到攻击，修炼被打断！")

	# 使用战斗系统计算伤害
	var final_damage = amount
	if damage_type != "true":
		var combat_system = get_node_or_null("/root/CombatSystem")
		if combat_system:
			var is_dead = combat_system.take_damage(self, amount, damage_type)
			if is_dead:
				print("%s 死亡了" % [npc_data['npc_name']])
				queue_free()
		else:
			# 简单的伤害计算
			npc_data['HP'] = max(0, npc_data['HP'] - amount)
			if npc_data['HP'] <= 0:
				print("%s 死亡了" % [npc_data['npc_name']])
				queue_free()

func generate_random_patrol_point() -> Vector2:
	# 在当前位置100范围内生成随机点
	var random_angle = randf_range(0, 2 * PI)
	var random_distance = randf_range(50, 100)
	var offset = Vector2(
		cos(random_angle) * random_distance,
		sin(random_angle) * random_distance
	)
	return position + offset

func start_patrol() -> void:
	# 生成新的巡逻点
	npc_data['target_position'] = generate_random_patrol_point()
	npc_data['is_moving'] = true

func initialize_detection_areas() -> void:
	# 创建敌人检测区域
	detection_area = Area2D.new()
	var detection_shape = CircleShape2D.new()
	detection_shape.radius = npc_data['detection_radius']
	var detection_collision = CollisionShape2D.new()
	detection_collision.shape = detection_shape
	detection_area.add_child(detection_collision)
	detection_area.collision_layer = 0  # 不产生碰撞
	detection_area.collision_mask = 4   # 检测怪物层
	add_child(detection_area)
	
	# 连接检测信号
	detection_area.body_entered.connect(_on_detection_area_body_entered)
	detection_area.body_exited.connect(_on_detection_area_body_exited)
	
	print("%s 敌人检测区域设置 - 碰撞层: %d, 碰撞掩码: %d, 半径: %.1f" % [npc_data['npc_name'], detection_area.collision_layer, detection_area.collision_mask, npc_data['detection_radius']])
	
	# 创建物品拾取区域
	item_pickup_area = Area2D.new()
	var pickup_shape = CircleShape2D.new()
	pickup_shape.radius = npc_data['item_pickup_radius']
	var pickup_collision = CollisionShape2D.new()
	pickup_collision.shape = pickup_shape
	item_pickup_area.add_child(pickup_collision)
	item_pickup_area.collision_layer = 0  # 不产生碰撞
	item_pickup_area.collision_mask = 16  # 检测物品层
	add_child(item_pickup_area)
	
	# 连接物品检测信号
	item_pickup_area.area_entered.connect(_on_item_pickup_area_body_entered)
	item_pickup_area.area_exited.connect(_on_item_pickup_area_body_exited)

func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		npc_data['detected_enemies'].append(body)
		print("%s 检测到敌人: %s" % [npc_data['npc_name'], body.name])

func _on_detection_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		npc_data['detected_enemies'].erase(body)
		print("%s 敌人离开检测范围: %s" % [npc_data['npc_name'], body.name])

func _on_item_pickup_area_body_entered(area: Area2D) -> void:
	if area.has_method("setup"):  # 检查是否是掉落物品
		npc_data['detected_items'].append(area)
		print("%s 检测到物品: %s" % [npc_data['npc_name'], area.name])

func _on_item_pickup_area_body_exited(area: Area2D) -> void:
	if area.has_method("setup"):  # 检查是否是掉落物品
		npc_data['detected_items'].erase(area)
		print("%s 物品离开检测范围: %s" % [npc_data['npc_name'], area.name])

func setup_weapon_system():
	weapon_pivot = Node2D.new()
	weapon_pivot.name = "WeaponPivot"
	add_child(weapon_pivot)

	weapon_sprite = Sprite2D.new()
	weapon_sprite.name = "WeaponSprite"
	weapon_pivot.add_child(weapon_sprite)

	weapon_area = Area2D.new()
	weapon_area.name = "WeaponArea"
	weapon_sprite.add_child(weapon_area)

	weapon_collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	# 初始大小，会被动态更新
	shape.size = Vector2(40, 8)
	weapon_collision.shape = shape
	weapon_collision.position = Vector2(0, -4)
	weapon_area.add_child(weapon_collision)

	# 设置武器碰撞区域的碰撞层和掩码
	weapon_area.collision_layer = 0  # 不产生碰撞
	weapon_area.collision_mask = 4   # 检测怪物层

	weapon_area.body_entered.connect(_on_npc_weapon_hit)
	weapon_sprite.visible = false
	weapon_area.monitoring = false
	
	# 加载NPC的武器贴图
	load_npc_weapon_sprite()

func load_npc_weapon_sprite():
	# 获取NPC装备的主武器
	var weapon_id = npc_data['equipment'].get("主武器", 0)
	if weapon_id != 0:
		var weapon_template = ItemTemplates.get_item_template(weapon_id)
		var image_path = weapon_template.get("image_path", "")
		if image_path != "":
			weapon_sprite.texture = load(image_path)
			weapon_sprite.scale = Vector2(1, 1)
			
			var texture_height = weapon_sprite.texture.get_height()
			var texture_width = weapon_sprite.texture.get_width()
			
			# 根据武器类型设置不同的偏移
			if ItemTemplates.is_ranged_weapon(weapon_id):
				# 远程武器：让武器中心位于pivot点
				weapon_sprite.offset = Vector2(-texture_width/2, -texture_height/2)
			else:
				# 近战武器：让剑柄（底部）位于pivot中心
				weapon_sprite.offset = Vector2(0, -texture_height)
			
			# 根据武器实际大小调整碰撞区域
			update_npc_weapon_collision(texture_width, texture_height)
		else:
			create_default_npc_weapon()
	else:
		# 没有武器时使用默认拳头
		create_default_npc_weapon()

func update_npc_weapon_collision(weapon_width: int, weapon_height: int):
	# 碰撞区域与武器显示大小完全一致
	var collision_width = weapon_width
	var collision_height = weapon_height
	
	# 更新碰撞形状大小
	var shape = weapon_collision.shape as RectangleShape2D
	shape.size = Vector2(collision_width, collision_height)
	
	# 碰撞区域位置与武器精灵位置完全一致
	weapon_collision.position = Vector2(0, -weapon_height)

func create_default_npc_weapon():
	# 创建一个简单的默认武器图形
	var weapon_width = 40
	var weapon_height = 8
	var image = Image.create(weapon_width, weapon_height, false, Image.FORMAT_RGBA8)
	image.fill(Color.RED)  # 红色矩形作为NPC的默认武器
	var texture = ImageTexture.new()
	texture.set_image(image)
	weapon_sprite.texture = texture
	weapon_sprite.scale = Vector2(1.0, 1.0)
	
	# 让底部作为旋转中心
	weapon_sprite.offset = Vector2(0, -weapon_height)
	
	# 更新碰撞区域大小
	update_npc_weapon_collision(weapon_width, weapon_height)

func attack_target(target):
	match attack_mode:
		AttackMode.MELEE:
			start_melee_attack(target)
		AttackMode.RANGED:
			# 预留远程攻击接口
			pass
		AttackMode.SKILL:
			# 预留技能攻击接口
			pass

func start_melee_attack(target):
	if _is_attacking_flag:
		return
	_is_attacking_flag = true
	attack_timer = 0.0
	attacked_enemies.clear()
	weapon_sprite.visible = true
	weapon_area.monitoring = false
	# 设置武器初始位置和角度
	setup_weapon_attack(target)

func setup_weapon_attack(target):
	# NPC朝向目标
	var direction = (target.global_position - global_position).normalized()
	if abs(direction.x) >= abs(direction.y):
		if direction.x > 0:
			npc_data['last_direction'] = Vector2.RIGHT
		else:
			npc_data['last_direction'] = Vector2.LEFT
	else:
		if direction.y > 0:
			npc_data['last_direction'] = Vector2.DOWN
		else:
			npc_data['last_direction'] = Vector2.UP
	weapon_pivot.position = Vector2.ZERO
	weapon_pivot.rotation = 0
	weapon_pivot.scale = Vector2.ONE

func handle_melee_attack(delta):
	if not _is_attacking_flag:
		return
	attack_timer += delta
	var progress = attack_timer / attack_duration
	if progress >= 1.0:
		end_melee_attack()
		return
	var hit_start = 0.2
	var hit_end = 0.8
	var should_detect = progress >= hit_start and progress <= hit_end
	weapon_area.monitoring = should_detect
	# 挥舞动画（可扩展）
	var start_angle = get_attack_start_angle()
	var end_angle = get_attack_end_angle()
	var current_angle = lerp(start_angle, end_angle, progress)
	weapon_pivot.rotation = deg_to_rad(current_angle)

func get_attack_start_angle() -> float:
	match npc_data['last_direction']:
		Vector2.RIGHT:
			return 45
		Vector2.LEFT:
			return 225
		Vector2.DOWN:
			return 135
		Vector2.UP:
			return -45
		_:
			return 45

func get_attack_end_angle() -> float:
	match npc_data['last_direction']:
		Vector2.RIGHT:
			return 135
		Vector2.LEFT:
			return 315
		Vector2.DOWN:
			return 225
		Vector2.UP:
			return 45
		_:
			return 135

func end_melee_attack():
	_is_attacking_flag = false
	weapon_sprite.visible = false
	weapon_area.monitoring = false
	attacked_enemies.clear()
	weapon_pivot.position = Vector2.ZERO
	weapon_pivot.rotation = 0
	weapon_pivot.scale = Vector2.ONE
	
	# 攻击结束后，检查是否还有敌人在攻击范围内
	check_and_attack_enemies()

func _on_npc_weapon_hit(body):
	print("%s 武器碰撞检测到物体: %s, 组: %s" % [npc_data['npc_name'], body.name, body.get_groups()])
	
	if not body.is_in_group("enemies"):
		print("%s 武器碰撞的不是敌人，忽略" % [npc_data['npc_name']])
		return
	if body in attacked_enemies:
		print("%s 已经攻击过这个敌人，忽略" % [npc_data['npc_name']])
		return
	
	attacked_enemies.append(body)
	print("%s 武器命中敌人: %s" % [npc_data['npc_name'], body.name])
	
	# 伤害结算
	var npc_attributes = get_combat_attributes()
	var enemy_attributes = body.get_combat_attributes()
	var damage = CombatSystem.calculate_damage(npc_attributes, enemy_attributes, "physical")
	
	print("%s 对敌人 %s 造成 %.1f 点伤害" % [npc_data['npc_name'], body.name, damage])
	body.take_damage(damage, "physical") 

func is_moving() -> bool:
	# 检查速度向量的长度是否大于一个很小的值，以避免浮点数精度问题
	return velocity.length() > 0.1

func is_attacking() -> bool:
	return _is_attacking_flag 
