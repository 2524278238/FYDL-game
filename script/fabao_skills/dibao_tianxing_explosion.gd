extends Node2D

var template: Dictionary

@onready var animated_sprite = $AnimatedSprite2D
@onready var damage_area = $DamageArea
@onready var collision_shape = $DamageArea/CollisionShape2D
@onready var audio_player = $AudioStreamPlayer2D

func _ready():
	setup_explosion_scale()
	animated_sprite.play("explosion")
	animated_sprite.animation_finished.connect(queue_free)
	# 播放爆炸音效
	audio_player.play()
	deal_damage()

func setup_explosion_scale():
	# 获取爆炸半径
	var radius = template.effects.get("explosion_radius", 150)
	
	# 原始帧大小为512x512像素
	var original_size = 256
	
	# 计算所需的直径（半径 * 2）
	var desired_diameter = radius * 2.0
	
	# 计算缩放比例
	var scale_factor = desired_diameter / original_size
	
	# 应用缩放
	animated_sprite.scale = Vector2(scale_factor, scale_factor)
	print(animated_sprite.scale)
	


func deal_damage():
	var radius = template.effects.get("explosion_radius", 150)
	var damage = template.effects.get("damage", 100)
	
	# 1. 获取物理空间状态
	var space_state = get_world_2d().direct_space_state
	
	# 2. 设置查询参数
	var query = PhysicsShapeQueryParameters2D.new()
	var shape = CircleShape2D.new()
	shape.radius = radius
	query.shape = shape
	query.transform = global_transform # 使用爆炸效果自身的全局位置
	query.collision_mask = 4 # 只检测敌人的碰撞层

	# 3. 执行查询
	var results = space_state.intersect_shape(query)
	print(space_state)
	# 4. 对范围内的敌人造成伤害
	for result in results:
		var body = result.get("collider")
		if body and body.is_in_group("enemies") and body.has_method("take_damage"):
			print("地爆天星击中敌人: ", body.name)
			body.take_damage(damage) 
