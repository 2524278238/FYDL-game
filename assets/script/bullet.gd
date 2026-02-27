# bullet.gd
extends Area2D

var velocity: Vector2
var base_damage: float  # 改为基础伤害
var max_range: float
var traveled_distance: float = 0.0
var shooter  # 发射者引用，避免自伤

# 追踪子弹相关属性
var is_tracking: bool = false
var target: Node2D = null
var tracking_speed: float = 0.0
var hit_bonus: float = 0.0  # 命中率加成
var crit_bonus: float = 0.0  # 暴击率加成

signal bullet_hit(target, damage_amount)

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D

func _ready():
	# 设置子弹碰撞层和掩码
	collision_layer = 0  # 不产生碰撞
	collision_mask = 4   # 检测怪物层
	
	# 连接碰撞信号
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# 创建简单的子弹视觉效果
	create_bullet_visual()

func create_bullet_visual():
	# 创建一个简单的黄色矩形作为子弹
	var image = Image.create(8, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.YELLOW)
	var texture = ImageTexture.new()
	texture.set_image(image)
	sprite.texture = texture

func _physics_process(delta):
	if is_tracking and target and is_instance_valid(target):
		# 追踪模式：计算朝向目标的方向
		var direction_to_target = (target.global_position - global_position).normalized()
		velocity = direction_to_target * tracking_speed
		
		# 更新子弹旋转角度
		rotation = velocity.angle()
	
	# 移动子弹
	var movement = velocity * delta
	position += movement
	traveled_distance += movement.length()
	
	# 检查是否超出射程
	if traveled_distance >= max_range:
		destroy_bullet()

func setup(start_pos: Vector2, direction: Vector2, bullet_base_damage: float, bullet_speed: float, bullet_range: float, bullet_shooter):
	position = start_pos
	velocity = direction.normalized() * bullet_speed
	base_damage = bullet_base_damage  # 存储基础伤害
	max_range = bullet_range
	shooter = bullet_shooter
	
	# 设置子弹旋转角度
	rotation = direction.angle()

# 设置追踪子弹
func setup_tracking_bullet(start_pos: Vector2, bullet_target: Node2D, bullet_base_damage: float, bullet_speed: float, bullet_range: float, bullet_shooter, hit_rate_bonus: float = 0.0, crit_rate_bonus: float = 0.0):
	position = start_pos
	target = bullet_target
	is_tracking = true
	tracking_speed = bullet_speed
	base_damage = bullet_base_damage
	max_range = bullet_range
	shooter = bullet_shooter
	hit_bonus = hit_rate_bonus
	crit_bonus = crit_rate_bonus
	
	# 初始方向指向目标
	if target and is_instance_valid(target):
		var direction_to_target = (target.global_position - global_position).normalized()
		velocity = direction_to_target * tracking_speed
		rotation = velocity.angle()
	
	# 改变追踪子弹的颜色以示区别
	create_tracking_bullet_visual()

func create_tracking_bullet_visual():
	# 创建一个红色的追踪子弹视觉效果
	var image = Image.create(10, 6, false, Image.FORMAT_RGBA8)
	image.fill(Color.RED)
	var texture = ImageTexture.new()
	texture.set_image(image)
	sprite.texture = texture

func _on_body_entered(body):
	# 避免击中发射者
	if body == shooter:
		return
	
	# 检查是否击中敌人
	if body.is_in_group("enemies"):
		hit_target(body)
	# 检查是否击中墙壁或障碍物
	elif body.is_in_group("walls") or body.is_in_group("obstacles"):
		destroy_bullet()

func _on_area_entered(area):
	# 处理与其他Area2D的碰撞（如果需要）
	pass

func hit_target(target):
	# 播放命中音效
	if AudioManager:
		AudioManager.play_sfx("ranged_hit")
	else:
		print("警告: AudioManager 未找到")
	
	# 计算最终伤害（考虑敌人的防御力）
	var final_damage = base_damage  # 默认伤害
	
	if target.has_method("get_combat_attributes") and shooter.has_method("get_combat_attributes"):
		# 获取攻击者和防御者属性
		var attacker_attributes = shooter.get_combat_attributes().duplicate()  # 复制避免修改原数据
		var defender_attributes = target.get_combat_attributes()
		
		# 临时替换攻击者的攻击力为武器基础伤害
		attacker_attributes["attack"] = base_damage
		
		# 如果是追踪子弹，应用命中率和暴击率加成
		if is_tracking:
			attacker_attributes["sb"] = max(0, attacker_attributes.get("sb", 0) - hit_bonus)  # 减少对方闪避率（相当于提高命中率）
			attacker_attributes["bj"] = attacker_attributes.get("bj", 0) + crit_bonus  # 增加暴击率
			print("精准射击加成：命中率+%d%%, 暴击率+%d%%" % [hit_bonus, crit_bonus])
		
		# 使用战斗系统计算最终伤害
		final_damage = CombatSystem.calculate_damage(attacker_attributes, defender_attributes, "physical")
	
	# 发送命中信号
	emit_signal("bullet_hit", target, final_damage)
	
	# 对目标造成伤害
	if target.has_method("take_damage"):
		target.take_damage(final_damage, "physical")
		if is_tracking:
			print("精准射击命中目标，基础伤害: %.1f，最终伤害: %.1f" % [base_damage, final_damage])
		else:
			print("子弹命中目标，基础伤害: %.1f，最终伤害: %.1f" % [base_damage, final_damage])
	
	# 销毁子弹
	destroy_bullet()

func destroy_bullet():
	queue_free() 
