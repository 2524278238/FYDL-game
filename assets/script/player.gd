# Player.gd
extends CharacterBody2D

@export var speed : float = 100.0
@onready var anim = $AnimatedSprite2D
@onready var c = $Camera2D

# 战斗相关属性
var current_health: float
var max_health: float

# 灵气检测相关
var spiritual_energy_display_timer: float = 0.0
var show_spiritual_energy: bool = false

# 攻击系统
enum State { IDLE, MOVING, ATTACKING, RANGED_ATTACKING, SKILL_ATTACKING }
var current_state = State.IDLE
var last_direction = Vector2.DOWN  # 记录最后的移动方向
var attack_timer = 0.0
var attack_duration = 0.4  # 攻击持续时间
var attacked_enemies = []  # 本次攻击已攻击的敌人列表

# 远程攻击系统
var ranged_attack_timer = 0.0
var ranged_attack_cooldown = 0.8  # 默认射击冷却时间
var bullet_scene = preload("res://scence/bullet.tscn")  # 子弹场景

# 武器节点
var weapon_pivot: Node2D
var weapon_sprite: Sprite2D
var weapon_area: Area2D
var weapon_collision: CollisionShape2D

# 技能攻击系统
var skill_attack_timer = 0.0
var skill_attack_duration = 0.4  # 默认技能攻击持续时间
var skill_damage_multiplier = 1.0  # 技能伤害倍数
var current_skill_id = 0  # 当前使用的技能ID
var current_skill_template: Dictionary = {}  # 当前技能模板
var skill_effect_sprite: Sprite2D  # 技能特效精灵
var skill_effect_frames = []  # 技能特效帧列表
var current_skill_frame = 0  # 当前特效帧
var skill_frame_timer = 0.0  # 特效帧计时器
var skill_frame_duration = 0.0625  # 每帧持续时间

# 添加信号
signal health_changed(current_hp: float, max_hp: float)
signal died()

# 修炼系统接口
func get_cultivation_data() -> Dictionary:
	# 数据源现在是 GameState
	if not GameState.player_data.has("cultivation_data"):
		# 如果没有，则创建默认值，以防万一
		GameState.player_data.cultivation_data = {
			"current_realm": 0, # CultivationRealm.MORTAL
			"cultivation_progress": 0.0,
			"total_cultivation_time": 0.0,
			"is_cultivating": false,
			"accumulated_consumption": 0.0
		}
	return GameState.player_data.cultivation_data

func get_stat(stat_name: String) -> int:
	return GameState.player_data.get(stat_name, 0)

func apply_attribute_bonus(attribute: String, value: int):
	GameState.player_data[attribute] += value
	# 如果更新了生命值，则更新当前生命值和信号
	if attribute == "HPmax":
		max_health = GameState.player_data["HPmax"]
		current_health = max_health # 突破时满血
		emit_signal("health_changed", current_health, max_health)
	elif attribute == "HP":
		current_health = GameState.player_data["HP"]
		emit_signal("health_changed", current_health, max_health)

func show_feedback(message: String):
	GameState.show_notification(message)

func is_moving() -> bool:
	return current_state == State.MOVING

func is_attacking() -> bool:
	return current_state == State.ATTACKING or \
		   current_state == State.RANGED_ATTACKING or \
		   current_state == State.SKILL_ATTACKING

func _ready():
	# 初始化玩家生命值
	max_health = GameState.player_data.get("HPmax", 100)
	current_health = GameState.player_data.get("HP", max_health)
	
	# 将玩家添加到 player 组
	add_to_group("player")
	
	# 创建武器系统
	setup_weapon_system()

func setup_weapon_system():
	# 创建武器旋转中心点
	weapon_pivot = Node2D.new()
	weapon_pivot.name = "WeaponPivot"
	add_child(weapon_pivot)
	
	# 创建武器精灵
	weapon_sprite = Sprite2D.new()
	weapon_sprite.name = "WeaponSprite"
	weapon_pivot.add_child(weapon_sprite)
	
	# 创建技能特效精灵
	skill_effect_sprite = Sprite2D.new()
	skill_effect_sprite.name = "SkillEffectSprite"
	weapon_pivot.add_child(skill_effect_sprite)
	skill_effect_sprite.visible = false
	
	# 创建技能特效碰撞区域
	var skill_effect_area = Area2D.new()
	skill_effect_area.name = "SkillEffectArea"
	skill_effect_sprite.add_child(skill_effect_area)
	
	# 设置技能特效碰撞层和掩码
	skill_effect_area.collision_layer = 0  # 不产生碰撞
	skill_effect_area.collision_mask = 4   # 检测怪物层
	
	# 创建技能特效碰撞形状
	var skill_effect_collision = CollisionShape2D.new()
	var skill_effect_shape = RectangleShape2D.new()
	skill_effect_shape.size = Vector2(80, 80)  # 特效碰撞区域大小
	skill_effect_collision.shape = skill_effect_shape
	skill_effect_collision.position = Vector2(0, 0)
	skill_effect_area.add_child(skill_effect_collision)
	
	# 连接技能特效碰撞信号
	skill_effect_area.body_entered.connect(_on_skill_effect_hit)
	skill_effect_area.monitoring = false  # 初始不监听
	
	# 创建武器碰撞区域
	weapon_area = Area2D.new()
	weapon_area.name = "WeaponArea"
	weapon_sprite.add_child(weapon_area)
	
	# 设置武器碰撞层和掩码
	weapon_area.collision_layer = 0  # 不产生碰撞
	weapon_area.collision_mask = 4   # 检测怪物层
	
	# 创建碰撞形状
	weapon_collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(40, 8)  # 默认大小，会被动态更新
	weapon_collision.shape = shape
	weapon_collision.position = Vector2(0, -4)  # 默认位置，会被动态更新
	weapon_area.add_child(weapon_collision)
	
	# 连接碰撞信号
	weapon_area.body_entered.connect(_on_weapon_hit)
	
	# 初始隐藏武器
	weapon_sprite.visible = false
	weapon_area.monitoring = false

func _physics_process(delta):
	# 更新技能系统
	SkillSystem.update_casting(delta)
	
	# 更新远程攻击冷却
	if ranged_attack_timer > 0:
		ranged_attack_timer -= delta
	
	# 更新灵气显示计时器
	if spiritual_energy_display_timer > 0:
		spiritual_energy_display_timer -= delta
		if spiritual_energy_display_timer <= 0:
			show_spiritual_energy = false
	
	# 处理攻击状态
	if current_state == State.ATTACKING:
		handle_attack(delta)
		return
	elif current_state == State.RANGED_ATTACKING:
		handle_ranged_attack(delta)
		return
	elif current_state == State.SKILL_ATTACKING:
		handle_skill_attack(delta)
		return
	
	# 处理技能快捷键 TYUIO对应1-5
	if Input.is_action_just_pressed("skill_1"):  # T键
		use_skill_hotkey(1)
	elif Input.is_action_just_pressed("skill_2"):  # Y键
		use_skill_hotkey(2)
	elif Input.is_action_just_pressed("skill_3"):  # U键
		use_skill_hotkey(3)
	elif Input.is_action_just_pressed("skill_4"):  # I键
		use_skill_hotkey(4)
	elif Input.is_action_just_pressed("skill_5"):  # O键
		use_skill_hotkey(5)
	
	# 处理移动
	var dir = Vector2.ZERO
	
	if Input.is_action_pressed("move_right"):
		dir.x += 1
		anim.play("walk_right")
		last_direction = Vector2.RIGHT
	if Input.is_action_pressed("move_left"):
		dir.x -= 1
		anim.play("walk_left")
		last_direction = Vector2.LEFT
	if Input.is_action_pressed("move_down"):
		dir.y += 1
		anim.play("walk_down")
		last_direction = Vector2.DOWN
	if Input.is_action_pressed("move_up"):
		dir.y -= 1
		anim.play("walk_up")
		last_direction = Vector2.UP

	# 处理攻击输入
	if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ranged_attack"):
		var weapon_id = GameState.get_equipped_item("主武器")
		if weapon_id != 0 and ItemTemplates.is_ranged_weapon(weapon_id):
			# 装备了远程武器，进行远程攻击
			start_ranged_attack()
		else:
			# 近战攻击或无武器
			start_attack()
		return

	# 更新状态
	if dir != Vector2.ZERO:
		current_state = State.MOVING
		dir = dir.normalized()
	else:
		current_state = State.IDLE
		anim.stop()
	
	velocity = dir * speed
	move_and_slide()
	max_health = GameState.player_data.get("HPmax")
	current_health = GameState.player_data.get("HP")
func start_attack():
	if current_state == State.ATTACKING:
		return
	
	current_state = State.ATTACKING
	attack_timer = 0.0
	attacked_enemies.clear()
	
	# 播放武器挥舞音效
	if AudioManager:
		AudioManager.play_sfx("weapon_swing")
	# 显示武器
	weapon_sprite.visible = true
	weapon_area.monitoring = false  # 初始时不检测碰撞
	
	# 加载当前装备的武器图片
	load_weapon_sprite()
	
	# 设置武器初始位置和角度
	setup_weapon_attack()

func load_weapon_sprite():
	# 获取当前装备的主武器
	var weapon_id = GameState.get_equipped_item("主武器")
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
				# 远程武器：让武器中心位于pivot点，这样旋转时武器会围绕中心旋转
				weapon_sprite.offset = Vector2(-texture_width/2, -texture_height/2)
			else:
				# 近战武器：让剑柄（底部）位于pivot中心
				weapon_sprite.offset = Vector2(0, -texture_height)
			
			# 根据武器实际大小调整碰撞区域
			update_weapon_collision(texture_width, texture_height)
		else:
			create_default_weapon()
	else:
		# 没有武器时使用默认拳头
		create_default_weapon()

func create_default_weapon():
	# 创建一个简单的默认武器图形
	var weapon_width = 40
	var weapon_height = 8
	var image = Image.create(weapon_width, weapon_height, false, Image.FORMAT_RGBA8)
	image.fill(Color.GRAY)  # 灰色矩形作为默认武器
	var texture = ImageTexture.new()
	texture.set_image(image)
	weapon_sprite.texture = texture
	weapon_sprite.scale = Vector2(1.0, 1.0)
	
	# 根据当前攻击状态设置偏移
	if current_state == State.RANGED_ATTACKING:
		# 远程攻击：武器中心位于pivot点
		weapon_sprite.offset = Vector2(-weapon_width/2, -weapon_height/2)
	else:
		# 近战攻击：让底部作为旋转中心
		weapon_sprite.offset = Vector2(0, -weapon_height)
	
	# 设置默认武器的碰撞区域
	update_weapon_collision(weapon_width, weapon_height)

func update_weapon_collision(weapon_width: int, weapon_height: int):
	# 碰撞区域与武器显示大小完全一致
	var collision_width = weapon_width
	var collision_height = weapon_height
	
	# 更新碰撞形状大小
	var shape = weapon_collision.shape as RectangleShape2D
	shape.size = Vector2(collision_width, collision_height)
	
	# 碰撞区域位置与武器精灵位置完全一致
	weapon_collision.position = Vector2(0, -weapon_height)

func setup_weapon_attack():
	# 根据朝向设置武器起始位置
	var start_angle = get_attack_start_angle()
	weapon_pivot.rotation = deg_to_rad(start_angle)
	
	# 武器精灵相对于pivot的位置
	weapon_sprite.position = Vector2(0, 0)
	
	# 根据攻击方向设置pivot位置（剑柄位置）
	var pivot_distance = 3  # 剑柄到角色的距离
	match last_direction:
		Vector2.RIGHT:
			weapon_pivot.position = Vector2(pivot_distance, 0)
		Vector2.LEFT:
			weapon_pivot.position = Vector2(-pivot_distance, 0)
		Vector2.DOWN:
			weapon_pivot.position = Vector2(0, pivot_distance)
		Vector2.UP:
			weapon_pivot.position = Vector2(0, -pivot_distance)
		_:
			weapon_pivot.position = Vector2(pivot_distance, 0)  # 默认右侧

func get_attack_start_angle() -> float:
	# 根据最后移动方向返回攻击起始角度
	match last_direction:
		Vector2.RIGHT:
			return 45  # 右侧攻击：从-45度开始
		Vector2.LEFT:
			return 225  # 左侧攻击：从135度开始
		Vector2.DOWN:
			return 135   # 下方攻击：从45度开始
		Vector2.UP:
			return -45  # 上方攻击：从225度开始
		_:
			return 45  # 默认右侧

func get_attack_end_angle() -> float:
	# 根据最后移动方向返回攻击结束角度
	match last_direction:
		Vector2.RIGHT:
			return 135   # 右侧攻击：到45度结束
		Vector2.LEFT:
			return 315  # 左侧攻击：到225度结束
		Vector2.DOWN:
			return 225  # 下方攻击：到135度结束
		Vector2.UP:
			return 45  # 上方攻击：到315度结束
		_:
			return 135   # 默认右侧

func handle_attack(delta):
	attack_timer += delta
	
	# 计算攻击进度 (0.0 到 1.0)
	var progress = attack_timer / attack_duration
	
	if progress >= 1.0:
		# 攻击结束
		end_attack()
		return
	
	# 只在攻击的中间阶段（20%-80%）进行碰撞检测
	var hit_start = 0.2
	var hit_end = 0.8
	var should_detect = progress >= hit_start and progress <= hit_end
	
	weapon_area.monitoring = should_detect
	
	# 计算当前武器角度
	var start_angle = get_attack_start_angle()
	var end_angle = get_attack_end_angle()
	var current_angle = lerp(start_angle, end_angle, progress)
	
	weapon_pivot.rotation = deg_to_rad(current_angle)

func end_attack():
	current_state = State.IDLE
	weapon_sprite.visible = false
	weapon_area.monitoring = false
	attacked_enemies.clear()
	
	# 重置weapon_pivot状态，避免影响后续技能释放
	weapon_pivot.position = Vector2.ZERO
	weapon_pivot.rotation = 0
	weapon_pivot.scale = Vector2.ONE

func _on_weapon_hit(body):
	# 技能攻击状态下不处理武器碰撞，使用独立的技能特效碰撞
	if current_state == State.SKILL_ATTACKING:
		return
	
	# 检查是否是敌人
	if not body.is_in_group("enemies"):
		return
	
	# 检查是否已经攻击过这个敌人
	if body in attacked_enemies:
		return
	
	# 添加到已攻击列表
	attacked_enemies.append(body)
	
	# 播放武器命中音效
	if AudioManager:
		AudioManager.play_sfx("weapon_hit")
	
	# 根据当前状态计算伤害
	var damage = 0.0
	if current_state == State.SKILL_ATTACKING:
		damage = calculate_skill_attack_damage(body)
	else:
		damage = calculate_normal_attack_damage(body)
	
	# 对敌人造成伤害
	body.take_damage(damage, "physical")
	
# 计算普通攻击伤害
func calculate_normal_attack_damage(body) -> float:
	var damage = 0.0
	
	if body.has_method("get_combat_attributes"):
		var player_attributes = get_combat_attributes()
		var enemy_attributes = body.get_combat_attributes()
		damage = CombatSystem.calculate_damage(player_attributes, enemy_attributes, "physical")
	else:
		# 兼容旧系统，使用简单伤害计算
		damage = calculate_attack_damage()
	
	print("普通攻击敌人，造成 %.1f 点伤害" % damage)
	return damage

# 计算技能攻击伤害
func calculate_skill_attack_damage(body) -> float:
	var player_attributes = get_combat_attributes().duplicate()  # 创建副本，避免篡改原始属性
	var enemy_attributes = body.get_combat_attributes().duplicate()
	
	# 应用技能伤害倍数
	player_attributes['attack'] *= skill_damage_multiplier
	
	# 根据技能ID应用特殊效果
	var damage_type = get_skill_damage_type(current_skill_id)
	apply_skill_special_effects(current_skill_id, player_attributes, enemy_attributes)
	
	# 计算技能伤害
	var damage = CombatSystem.calculate_damage(player_attributes, enemy_attributes, damage_type)
	
	# 获取技能名称用于显示
	var skill_name = SkillTemplates.get_skill_name(current_skill_id)
	print("%s攻击敌人，造成 %.1f 点%s伤害 (倍数: %.1fx)" % [skill_name, damage, get_damage_type_name(damage_type), skill_damage_multiplier])
	print("技能攻击属性: 攻击力 %d (基础 %d × %.1f)" % [player_attributes['attack'], get_combat_attributes()['attack'], skill_damage_multiplier])
	
	return damage

# 获取技能伤害类型
func get_skill_damage_type(skill_id: int) -> String:
	match skill_id:
		1002:  # 火焰刀
			return "fire"
		_:
			return "physical"

# 应用技能特殊效果
func apply_skill_special_effects(skill_id: int, player_attributes: Dictionary, enemy_attributes: Dictionary):
	match skill_id:
		1002:  # 火焰刀
			# 火焰刀对某些敌人有额外伤害加成
			# 这里可以添加更多火焰刀的特殊效果
			pass
		_:
			# 其他技能的特殊效果
			pass

# 获取伤害类型显示名称
func get_damage_type_name(damage_type: String) -> String:
	match damage_type:
		"physical":
			return "物理"
		"magic":
			return "魔法"
		"fire":
			return "火焰"
		"ice":
			return "冰霜"
		"lightning":
			return "雷电"
		_:
			return "未知"

func calculate_attack_damage() -> float:
	# 基础攻击力
	var base_damage = GameState.player_data.get("attack", 10)
	
	# 武器额外伤害
	var weapon_id = GameState.get_equipped_item("主武器")
	if weapon_id != 0:
		var weapon_attributes = ItemTemplates.get_item_attributes(weapon_id)
		base_damage += weapon_attributes.get("attack", 0)
	
	# 这里可以添加暴击、随机伤害等计算
	return float(base_damage)

# 新的受击函数，使用战斗系统
func take_damage(amount: float, damage_type: String = "physical"):
	if current_health <= 0:
		return

	# 播放玩家受击音效
	if AudioManager:
		AudioManager.play_sfx("player_hurt")
	else:
		print("警告: AudioManager 未找到")
		
	# 如果正在修炼，打断它
	if get_cultivation_data().get("is_cultivating", false):
		var cultivation_system = get_node_or_null("/root/CultivationSystem")
		if cultivation_system:
			cultivation_system.stop_cultivation(self)
			show_feedback("受到攻击，修炼被打断！")

	# 使用战斗系统计算伤害
	var final_damage = amount
	var is_dead = false # 声明 is_dead 变量
	if damage_type != "true":  #真实伤害无视防御
		is_dead = CombatSystem.take_damage(self, final_damage, damage_type)
	else:
		is_dead = CombatSystem.take_damage(self, final_damage, damage_type)
	
	# 更新游戏状态中的生命值（在CombatSystem更新后）
	GameState.player_data["HP"] = current_health
	
	# 发送生命值变化信号
	emit_signal("health_changed", current_health, max_health)
	
	if is_dead:
		emit_signal("died")
		print("玩家死亡！")
		# 这里可以添加死亡处理逻辑

# 为战斗系统提供属性访问
func get_combat_attributes() -> Dictionary:
	return GameState.player_data

# 为战斗系统提供生命值信息
func get_health_info() -> Dictionary:
	return {
		"current_hp": current_health,
		"max_hp": max_health
	}

# 为战斗系统设置生命值
func set_health(new_hp: float,):
	current_health = new_hp
	GameState.player_data["HP"] = current_health

func start_ranged_attack():
	# 检查冷却时间
	if ranged_attack_timer > 0:
		return
	
	var weapon_id = GameState.get_equipped_item("主武器")
	if weapon_id == 0 or not ItemTemplates.is_ranged_weapon(weapon_id):
		return
	
	current_state = State.RANGED_ATTACKING
	
	# 获取武器属性
	var weapon_attributes = ItemTemplates.get_item_attributes(weapon_id)
	ranged_attack_cooldown = weapon_attributes.get("fire_rate", 0.8)
	ranged_attack_timer = ranged_attack_cooldown
	
	# 播放远程武器发射音效
	if AudioManager:
		AudioManager.play_sfx("ranged_fire")
	else:
		print("警告: AudioManager 未找到")
	
	# 显示武器
	weapon_sprite.visible = true
	load_weapon_sprite()
	setup_ranged_weapon_display()
	
	# 发射子弹
	fire_bullet(weapon_attributes)

func setup_ranged_weapon_display():
	# 设置远程武器的显示位置和角度
	# 远程武器应该显示在玩家身边，枪口朝向攻击方向
	# 注意：灵能枪图片的枪口默认朝向右边
	# Godot坐标系：X正方向向右，Y正方向向下
	
	# 根据朝向设置武器位置和角度/翻转
	match last_direction:
		Vector2.RIGHT:
			weapon_pivot.position = Vector2(40, 15)  # 玩家右侧
			weapon_pivot.rotation = 0  # 枪口向右（原始方向）
			weapon_sprite.scale = Vector2(1, 1)  # 正常显示
		Vector2.LEFT:
			weapon_pivot.position = Vector2(-40, 15)  # 玩家左侧，保持相同的Y偏移
			weapon_pivot.rotation = 0  # 不旋转
			weapon_sprite.scale = Vector2(-1, 1)  # 水平翻转（轴对称）
		Vector2.DOWN:
			weapon_pivot.position = Vector2(-15, 40)  # 玩家下方，X偏移对应Y偏移
			weapon_pivot.rotation = PI/2  # 旋转90度，枪口向下
			weapon_sprite.scale = Vector2(1, 1)  # 正常显示
		Vector2.UP:
			weapon_pivot.position = Vector2(15, -40)  # 玩家上方，X偏移对应Y偏移
			weapon_pivot.rotation = -PI/2  # 旋转-90度，枪口向上
			weapon_sprite.scale = Vector2(1, 1)  # 正常显示
		_:
			weapon_pivot.position = Vector2(40, 15)  # 默认右侧
			weapon_pivot.rotation = 0  # 枪口向右
			weapon_sprite.scale = Vector2(1, 1)  # 正常显示

func fire_bullet(weapon_attributes: Dictionary):
	# 创建子弹实例
	var bullet = bullet_scene.instantiate()
	
	# 将子弹添加到场景
	get_tree().current_scene.add_child(bullet)
	
	# 计算发射位置（玩家前方一点距离）
	var fire_offset = last_direction * 20  # 在玩家前方20像素发射
	var fire_position = global_position + fire_offset
	
	# 获取武器基础伤害（不在这里计算最终伤害）
	var base_damage = weapon_attributes.get("base_damage", 20)
	
	# 设置子弹属性，传递武器基础伤害和玩家引用
	bullet.setup(
		fire_position,
		last_direction,
		base_damage,  # 传递基础伤害，让子弹在击中时计算最终伤害
		weapon_attributes.get("bullet_speed", 400),
		weapon_attributes.get("range", 300),
		self
	)
	
	print("发射子弹，基础伤害: %.1f" % base_damage)

func handle_ranged_attack(delta):
	# 远程攻击状态很短，主要是显示武器
	attack_timer += delta
	
	if attack_timer >= 0.2:  # 显示武器0.2秒
		end_ranged_attack()

func end_ranged_attack():
	current_state = State.IDLE
	weapon_sprite.visible = false
	attack_timer = 0.0

# 技能系统相关函数
func use_skill_hotkey(hotkey_id: int):
	# 获取快捷键绑定的技能ID
	var skill_id = GameState.player_data.skill_hotkeys.get(hotkey_id, 0)
	
	if skill_id == 0:
		print("快捷键 %d 未绑定技能" % hotkey_id)
		return
	
	# 检查是否学会了这个技能
	if not has_learned_skill(skill_id):
		print("尚未学会技能：%s" % SkillTemplates.get_skill_name(skill_id))
		return
	
	# 检查技能的武器要求
	if not check_skill_weapon_requirement(skill_id):
		return
	
	# 使用技能
	SkillSystem.use_skill(skill_id, self)

# 检查技能的武器要求
func check_skill_weapon_requirement(skill_id: int) -> bool:
	var weapon_requirement = SkillTemplates.get_skill_weapon_requirement(skill_id)
	var current_weapon_id = GameState.get_equipped_item("主武器")
	var skill_name = SkillTemplates.get_skill_name(skill_id)
	
	match weapon_requirement:
		"melee":
			if current_weapon_id == 0:
				print("%s需要装备武器才能释放！" % skill_name)
				return false
			elif ItemTemplates.is_ranged_weapon(current_weapon_id):
				print("%s只能在装备近战武器时释放！" % skill_name)
				return false
			else:
				return true
		"ranged":
			if current_weapon_id == 0:
				print("%s需要装备远程武器才能释放！" % skill_name)
				return false
			elif not ItemTemplates.is_ranged_weapon(current_weapon_id):
				print("%s只能在装备远程武器时释放！" % skill_name)
				return false
			else:
				return true
		"none":
			if current_weapon_id != 0:
				print("%s需要空手才能释放！" % skill_name)
				return false
			else:
				return true
		"any", _:
			# 任意武器或无要求
			return true

func has_learned_skill(skill_id: int) -> bool:
	return skill_id in GameState.player_data.learned_skills

# 获取玩家当前面向方向（为技能系统提供）
func get_facing_direction() -> Vector2:
	return last_direction

# 学会新技能
func learn_skill(skill_id: int):
	if not has_learned_skill(skill_id):
		GameState.player_data.learned_skills.append(skill_id)

# 设置技能快捷键
func set_skill_hotkey(hotkey_id: int, skill_id: int):
	if skill_id == 0 or has_learned_skill(skill_id):
		GameState.player_data.skill_hotkeys[hotkey_id] = skill_id

# 通用技能攻击方法
func execute_skill_attack(skill_id: int, template: Dictionary):
	if current_state == State.SKILL_ATTACKING:
		return
	
	var effects = template.get("effects", {})
	
	# 检查是否是精准射击技能
	if skill_id == 1003:  # 精准射击
		execute_precision_shot(skill_id, template)
		return
	if skill_id == 1004:  # 地爆天星
		_execute_dibao_tianxing(template)
		return
	# 设置技能攻击状态
	current_state = State.SKILL_ATTACKING
	skill_attack_timer = 0.0
	attacked_enemies.clear()
	
	# 记录当前技能信息
	current_skill_id = skill_id
	current_skill_template = template
	
	# 从技能模板获取参数
	skill_attack_duration = effects.get("effect_duration", 0.4)
	skill_damage_multiplier = effects.get("damage_multiplier", 1.0)
	
	# 重置weapon_pivot状态，避免被普攻影响
	weapon_pivot.position = Vector2.ZERO
	weapon_pivot.rotation = 0
	weapon_pivot.scale = Vector2.ONE
	
	# 不显示武器，只显示技能特效
	weapon_sprite.visible = false
	weapon_area.monitoring = false
	
	# 加载并显示技能特效
	load_skill_effect(effects)
	
	# 启用技能特效碰撞检测
	var skill_effect_area = skill_effect_sprite.get_node("SkillEffectArea")
	if skill_effect_area:
		skill_effect_area.monitoring = false  # 初始时不检测碰撞

# 加载技能特效
func load_skill_effect(effects: Dictionary):
	var effect_path = effects.get("effect_path", "")
	if effect_path == "":
		skill_effect_sprite.visible = false
		return
	
	var animation_frames = effects.get("animation_frames", 1)
	skill_frame_duration = skill_attack_duration / animation_frames
	
	# 清空之前的特效帧
	skill_effect_frames.clear()
	
	# 加载特效帧
	for i in range(animation_frames):
		var frame_path = "%s/Flameslash1 frames_Animation 1_%d.png" % [effect_path, i]
		if ResourceLoader.exists(frame_path):
			var texture = load(frame_path)
			skill_effect_frames.append(texture)
	
	# 如果成功加载了特效帧，显示第一帧
	if skill_effect_frames.size() > 0:
		skill_effect_sprite.texture = skill_effect_frames[0]
		skill_effect_sprite.visible = true
		current_skill_frame = 0
		skill_frame_timer = 0.0
		
		# 根据玩家朝向设置技能特效的位置、旋转和缩放
		var effect_distance = 20  # 特效距离固定为20像素
		var effect_offset = last_direction * effect_distance
		# 特效位置直接基于玩家中心位置，不受weapon_pivot影响
		skill_effect_sprite.position = effect_offset
		
		# 根据技能range计算动画缩放大小
		var skill_range = current_skill_template.get("range", 80)  # 从技能模板获取射程
		var base_scale = skill_range / 80.0  # 以80像素为基准缩放，火焰刀默认80像素射程对应1.0倍缩放
		
		# 更新技能特效碰撞区域大小
		var skill_effect_area = skill_effect_sprite.get_node("SkillEffectArea")
		if skill_effect_area:
			var collision_node = skill_effect_area.get_node("CollisionShape2D")
			if collision_node and collision_node.shape:
				var shape = collision_node.shape as RectangleShape2D
				shape.size = Vector2(80 * base_scale, 80 * base_scale)  # 碰撞区域也跟随缩放
		
		# 根据朝向调整动画方向和大小
		match last_direction:
			Vector2.RIGHT:
				# 向右：默认方向，不需要旋转或翻转
				skill_effect_sprite.rotation = 0
				skill_effect_sprite.scale = Vector2(base_scale, base_scale)
			Vector2.LEFT:
				# 向左：水平翻转（轴对称）
				skill_effect_sprite.rotation = 0
				skill_effect_sprite.scale = Vector2(-base_scale, base_scale)
			Vector2.DOWN:
				# 向下：顺时针旋转90度
				skill_effect_sprite.rotation = PI/2
				skill_effect_sprite.scale = Vector2(base_scale, base_scale)
			Vector2.UP:
				# 向上：逆时针旋转90度
				skill_effect_sprite.rotation = -PI/2
				skill_effect_sprite.scale = Vector2(base_scale, base_scale)
			_:
				# 默认向右
				skill_effect_sprite.rotation = 0
				skill_effect_sprite.scale = Vector2(base_scale, base_scale)
	else:
		skill_effect_sprite.visible = false

# 处理技能攻击状态
func handle_skill_attack(delta):
	skill_attack_timer += delta
	
	# 更新特效动画
	if skill_effect_sprite.visible and skill_effect_frames.size() > 1:
		skill_frame_timer += delta
		if skill_frame_timer >= skill_frame_duration:
			skill_frame_timer = 0.0
			current_skill_frame = (current_skill_frame + 1) % skill_effect_frames.size()
			skill_effect_sprite.texture = skill_effect_frames[current_skill_frame]
	
	# 计算攻击进度 (0.0 到 1.0)
	var progress = skill_attack_timer / skill_attack_duration
	
	if progress >= 1.0:
		# 技能攻击结束
		end_skill_attack()
		return
	
	# 控制技能特效的碰撞检测时机（20%-80%期间检测）
	var hit_start = 0.2
	var hit_end = 0.8
	var should_detect = progress >= hit_start and progress <= hit_end
	
	var skill_effect_area = skill_effect_sprite.get_node("SkillEffectArea")
	if skill_effect_area:
		skill_effect_area.monitoring = should_detect
	
	# 根据玩家朝向设置技能特效的位置、旋转和缩放
	var effect_distance = 20  # 特效距离固定为20像素
	var effect_offset = last_direction * effect_distance
	# 特效位置直接基于玩家中心位置，不受weapon_pivot影响
	skill_effect_sprite.position = effect_offset
	
	# 根据技能range计算动画缩放大小
	var skill_range = current_skill_template.get("range", 80)  # 从技能模板获取射程
	var base_scale = skill_range / 80.0  # 以80像素为基准缩放，火焰刀默认80像素射程对应1.0倍缩放
	
	# 更新技能特效碰撞区域大小
	if skill_effect_area:
		var collision_node = skill_effect_area.get_node("CollisionShape2D")
		if collision_node and collision_node.shape:
			var shape = collision_node.shape as RectangleShape2D
			shape.size = Vector2(80 * base_scale, 80 * base_scale)  # 碰撞区域也跟随缩放
	
	# 根据朝向调整动画方向和大小
	match last_direction:
		Vector2.RIGHT:
			# 向右：默认方向，不需要旋转或翻转
			skill_effect_sprite.rotation = 0
			skill_effect_sprite.scale = Vector2(base_scale, base_scale)
		Vector2.LEFT:
			# 向左：水平翻转（轴对称）
			skill_effect_sprite.rotation = 0
			skill_effect_sprite.scale = Vector2(-base_scale, base_scale)
		Vector2.DOWN:
			# 向下：顺时针旋转90度
			skill_effect_sprite.rotation = PI/2
			skill_effect_sprite.scale = Vector2(base_scale, base_scale)
		Vector2.UP:
			# 向上：逆时针旋转90度
			skill_effect_sprite.rotation = -PI/2
			skill_effect_sprite.scale = Vector2(base_scale, base_scale)
		_:
			# 默认向右
			skill_effect_sprite.rotation = 0
			skill_effect_sprite.scale = Vector2(base_scale, base_scale)

# 结束技能攻击
func end_skill_attack():
	current_state = State.IDLE
	weapon_sprite.visible = false
	skill_effect_sprite.visible = false
	weapon_area.monitoring = false
	
	# 重置weapon_pivot状态
	weapon_pivot.position = Vector2.ZERO
	weapon_pivot.rotation = 0
	weapon_pivot.scale = Vector2.ONE
	
	# 关闭技能特效碰撞检测
	var skill_effect_area = skill_effect_sprite.get_node("SkillEffectArea")
	if skill_effect_area:
		skill_effect_area.monitoring = false
	
	attacked_enemies.clear()
	skill_effect_frames.clear()
	current_skill_id = 0  # 清理技能ID
	current_skill_template.clear()  # 清理技能模板

func _on_skill_effect_hit(body):
	# 检查是否是敌人
	if not body.is_in_group("enemies"):
		return
	
	# 检查是否已经攻击过这个敌人
	if body in attacked_enemies:
		return
	
	# 添加到已攻击列表
	attacked_enemies.append(body)
	
	# 播放技能命中音效
	if AudioManager:
		AudioManager.play_sfx("weapon_hit")
	
	# 计算技能伤害
	var damage = calculate_skill_attack_damage(body)
	
	# 对敌人造成伤害
	body.take_damage(damage, "fire")

# 执行精准射击技能
func execute_precision_shot(skill_id: int, template: Dictionary):
	
	# 寻找最近的敌人
	var target_enemy = find_nearest_enemy()
	if not target_enemy:
		return
	
	# 播放技能音效
	var effects = template.get("effects", {})
	if AudioManager:
		AudioManager.play_sfx("ranged_fire")  # 使用远程攻击音效
	
	# 显示武器（远程武器）
	weapon_sprite.visible = true
	load_weapon_sprite()
	setup_ranged_weapon_display()
	
	# 发射追踪子弹，传递完整模板
	fire_tracking_bullet(target_enemy, template)
	
	# 短暂显示武器后隐藏
	var timer = get_tree().create_timer(0.3)
	timer.timeout.connect(func(): weapon_sprite.visible = false)

# 寻找最近的敌人
func find_nearest_enemy() -> Node2D:
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	
	var nearest_enemy = null
	var nearest_distance = INF
	
	for enemy in enemies:
		var distance = global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy
	
	return nearest_enemy

# 发射追踪子弹
func fire_tracking_bullet(target: Node2D, template: Dictionary):
	# 创建子弹实例
	var bullet = bullet_scene.instantiate()
	
	# 将子弹添加到场景
	get_tree().current_scene.add_child(bullet)
	
	# 计算发射位置（玩家前方一点距离）
	var fire_offset = last_direction * 20
	var fire_position = global_position + fire_offset
	
	# 获取武器属性来计算基础伤害
	var weapon_id = GameState.get_equipped_item("主武器")
	var weapon_attributes = ItemTemplates.get_item_attributes(weapon_id)
	var base_damage = weapon_attributes.get("base_damage", 20)
	
	# 获取技能参数
	var effects = template.get("effects", {})
	var skill_range = template.get("range", 500)  # 从技能模板根级别获取射程
	var bullet_speed = effects.get("bullet_speed", 300)
	
	# 应用技能伤害倍数
	var damage_multiplier = effects.get("damage_multiplier", 1.0)
	var final_base_damage = base_damage * damage_multiplier
	
	# 设置追踪子弹属性，使用技能模板中的参数
	bullet.setup_tracking_bullet(
		fire_position,
		target,
		final_base_damage,  # 传递应用倍数后的伤害
		bullet_speed,       # 使用技能的子弹速度
		skill_range,        # 使用技能的射程范围
		self,
		effects.get("hit_bonus", 0),  # 命中率加成
		effects.get("crit_bonus", 0)  # 暴击率加成
	)
	
	print("发射精准射击子弹，目标: %s，基础伤害: %.1f (武器: %.1f × %.1fx)，射程: %d，速度: %d" % [target.name, final_base_damage, base_damage, damage_multiplier, skill_range, bullet_speed])

# 切换修炼状态
func toggle_cultivation():
	var cultivation_system = get_node_or_null("/root/CultivationSystem")
	if not cultivation_system:
		print("修炼系统未找到")
		return
	
	var cultivation_info = cultivation_system.get_cultivation_info(self)
	if cultivation_info.get("is_cultivating", false):
		cultivation_system.stop_cultivation(self)
	else:
		cultivation_system.start_cultivation(self)

# 获取当前位置灵气值（供修炼系统调用）
func get_current_spiritual_energy() -> int:
	var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
	if not map_node:
		return 0
	return map_node.get_spiritual_energy_at_position(global_position)

# 消耗当前位置灵气（供修炼系统调用）
func consume_spiritual_energy(amount: int) -> bool:
	var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
	if not map_node:
		return false
	
	var current_energy = map_node.get_spiritual_energy_at_position(global_position)
	if current_energy >= amount:
		map_node.modify_spiritual_energy_at_position(global_position, -amount)
		return true
	return false


func _execute_dibao_tianxing(template: Dictionary):
	DibaoTianxingLogic.execute(self, template)
