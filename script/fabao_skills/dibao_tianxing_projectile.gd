extends Node2D

var target: Node2D
var explosion_scene: PackedScene
var template: Dictionary
var speed: float = 500

@onready var sprite: Sprite2D = $Sprite2D
@onready var area: Area2D = $Area2D

func setup(p_target: Node2D, p_template: Dictionary, p_explosion_scene: PackedScene):
	self.target = p_target
	self.template = p_template
	self.explosion_scene = p_explosion_scene
	
	# 如果有速度定义，则使用
	if p_template.effects.has("projectile_speed"):
		self.speed = p_template.effects.get("projectile_speed")
	
	# 初始方向指向目标
	if is_instance_valid(target):
		look_at(target.global_position)

func _ready():
	area.body_entered.connect(_on_body_entered)

func _physics_process(delta):
	# 如果目标有效，就持续飞向它
	if is_instance_valid(target):
		var direction = (target.global_position - global_position).normalized()
		global_position += direction * speed * delta
		# 如果非常接近目标，直接爆炸
		if global_position.distance_to(target.global_position) < 20:
			explode()
	else:
		# 目标消失，直接在当前位置爆炸
		explode()

func _on_body_entered(body):
	# 确保碰撞的是目标敌人，或者任何敌人
	if body == target or body.is_in_group("enemies"):
		explode()
	# 如果撞墙也爆炸
	elif body.is_in_group("walls") or body.is_in_group("obstacles"):
		explode()

func explode():
	if not is_queued_for_deletion():
		if explosion_scene:
			var explosion = explosion_scene.instantiate()
			explosion.global_position = self.global_position
			explosion.template = template # 将技能模板传递给爆炸效果
			get_parent().add_child(explosion)
		queue_free() 
