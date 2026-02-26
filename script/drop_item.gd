# drop_item.gd
extends Area2D

var item_id: int = 0
var item_count: int = 1
var item_texture: Texture2D
var is_picked_up: bool = false
var pickup_radius: float = 50.0  # 拾取半径
var move_speed: float = 200.0    # 被吸引时的移动速度

# 掉落时的随机偏移
var drop_offset: Vector2 = Vector2.ZERO
var drop_height: float = 0.0
var drop_gravity: float = 980.0  # 改名为drop_gravity
var bounce_height: float = 50.0
var bounce_speed: float = 0.0

func _ready():
	# 连接信号
	$PickupArea.body_entered.connect(_on_pickup_area_body_entered)
	
	# 设置碰撞层，使物品能够被玩家和NPC检测到
	collision_layer = 16  # 物品层
	collision_mask = 2 | 8  # 检测玩家(2)和NPC(8)
	$PickupArea.collision_layer = 16  # 物品层
	$PickupArea.collision_mask = 2  # 检测玩家(2)和NPC(8)
	
	# 设置随机掉落偏移
	drop_offset = Vector2(randf_range(-20, 20), randf_range(-20, 20))
	drop_height = bounce_height
	bounce_speed = sqrt(2 * drop_gravity * bounce_height)  # 使用新的变量名
	
	# 设置初始位置
	position += drop_offset

func _process(delta):
	if is_picked_up:
		# 如果已经被拾取，向玩家移动
		var player = get_tree().get_first_node_in_group("player")
		if player:
			var direction = (player.global_position - global_position).normalized()
			position += direction * move_speed * delta
			
			# 当物品非常接近玩家时，直接拾取
			if global_position.distance_to(player.global_position) < 10:
				# 添加到玩家背包
				GameState.add_item_to_bag(item_id, item_count)
				
				# 播放拾取音效
				if AudioManager:
					AudioManager.play_sfx("item_pickup")
				
				# 销毁掉落物
				queue_free()
	else:
		# 掉落动画
		if drop_height > 0:
			drop_height -= bounce_speed * delta
			bounce_speed -= drop_gravity * delta
			position.y += bounce_speed * delta
		else:
			# 掉落完成，开始检测拾取
			check_pickup()

func check_pickup():
	var player = get_tree().get_first_node_in_group("player")
	if player:
		var distance = global_position.distance_to(player.global_position)
		if distance <= pickup_radius:
			is_picked_up = true

func setup(item_id: int, count: int = 1):
	self.item_id = item_id
	self.item_count = count
	
	# 加载物品贴图
	var item_template = ItemTemplates.get_item_template(item_id)
	if item_template.has("image_path"):
		item_texture = load(item_template["image_path"])
		if item_texture:
			$Sprite2D.texture = item_texture

func _on_pickup_area_body_entered(body):
	if body.is_in_group("player") and not is_picked_up:
		# 玩家拾取
		GameState.add_item_to_bag(item_id, item_count)
		
		# 播放拾取音效
		if AudioManager:
			AudioManager.play_sfx("item_pickup")
		
		# 销毁掉落物
		queue_free()
	elif body.is_in_group("npcs") and not is_picked_up:
		# NPC拾取
		if body.has_method("pickup_item"):
			body.pickup_item(self)
		else:
			# 如果NPC没有pickup_item方法，直接销毁物品
			queue_free()

# 静态方法：创建掉落物
static func create_drop_item(item_id: int, count: int, position: Vector2) -> Node:
	var drop_scene = load("res://scence/drop_item.tscn")
	var drop_instance = drop_scene.instantiate()
	
	# 设置位置和属性
	drop_instance.global_position = position
	drop_instance.setup(item_id, count)
	
	return drop_instance 
 
