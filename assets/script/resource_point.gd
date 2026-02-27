# ResourcePoint.gd - 资源点节点脚本
extends Area2D

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D
@onready var progress_bar = $ProgressBar

# 资源点数据
var resource_id: int = 0
var resource_data: Dictionary = {}
var current_amount: int = 0  # 当前可采集次数

# 交互状态
var player_in_range: bool = false
var current_player: Node = null
var is_harvesting: bool = false
var harvest_progress: float = 0.0

# 信号
signal resource_depleted(resource_point: Node)

func _ready():
	# 连接区域检测信号
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# 添加到资源点组
	add_to_group("resource_points")
	
	# 初始化进度条
	if progress_bar:
		progress_bar.visible = false
		progress_bar.min_value = 0.0
		progress_bar.max_value = 100.0
		progress_bar.value = 0.0
	
	# 确保Area2D监听开启
	monitoring = true
	monitorable = true
	
	# 设置碰撞层级（确保能检测到玩家）
	collision_layer = 2
	collision_mask = 2
	


# 初始化资源点
func setup_resource(id: int, position: Vector2):
	resource_id = id
	resource_data = ResourceTemplates.get_resource_template(id)
	
	if resource_data.is_empty():
		print("错误: 无效的资源点ID %d" % id)
		return
	
	# 设置位置
	global_position = position
	
	# 设置当前可采集次数
	current_amount = resource_data.get("resource_amount", 1)
	
	# 确保节点已经初始化后再设置图片和碰撞
	if is_inside_tree():
		_setup_visual_components()
	else:
		# 如果还没有进入场景树，等待进入后再设置
		await tree_entered
		_setup_visual_components()

# 设置视觉组件（分离出来确保节点已初始化）
func _setup_visual_components():
	# 确保节点引用存在
	if not sprite:
		sprite = $Sprite2D
	if not collision:
		collision = $CollisionShape2D
	if not progress_bar:
		progress_bar = $ProgressBar
	
	# 加载资源点图片
	load_resource_sprite()
	
	# 设置碰撞区域
	setup_collision()

# 加载资源点精灵
func load_resource_sprite():
	if not sprite:
		print("错误: sprite节点未找到")
		return
		
	var image_path = resource_data.get("image_path", "")
	if image_path != "" and ResourceLoader.exists(image_path):
		sprite.texture = load(image_path)
		
		# 根据模板设置大小
		var size = resource_data.get("size", Vector2(32, 32))
		if sprite.texture:
			var texture_size = Vector2(sprite.texture.get_width(), sprite.texture.get_height())
			sprite.scale = size / texture_size
	else:
		print("警告: 资源点图片不存在: %s" % image_path)
		create_placeholder_sprite()

# 创建占位符精灵
func create_placeholder_sprite():
	if not sprite:
		print("错误: sprite节点未找到，无法创建占位符")
		return
		
	var size = resource_data.get("size", Vector2(32, 32))
	var image = Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
	
	# 根据资源类型设置颜色
	var resource_name = resource_data.get("name", "")
	var color = Color.GRAY
	if "岩石" in resource_name:
		color = Color.DIM_GRAY
	elif "树木" in resource_name:
		color = Color.SADDLE_BROWN
	elif "草" in resource_name:
		color = Color.GREEN
	
	image.fill(color)
	var texture = ImageTexture.new()
	texture.set_image(image)
	sprite.texture = texture

# 设置碰撞区域
func setup_collision():
	if not collision:
		return
		
	var size = resource_data.get("size", Vector2(32, 32))
	# 增大碰撞区域，让玩家更容易触发交互
	var collision_size = Vector2(size.x + 40, size.y + 40)  # 比视觉大小大40像素
	
	var shape = RectangleShape2D.new()
	shape.size = collision_size
	collision.shape = shape

# 玩家进入范围
func _on_body_entered(body):
	if body.is_in_group("player"):
		player_in_range = true
		current_player = body
		print("靠近资源点: %s，长按E键采集" % resource_data.get("name", ""))

# 玩家离开范围
func _on_body_exited(body):
	if body.is_in_group("player"):
		player_in_range = false
		current_player = null
		
		# 如果正在采集，停止采集
		if is_harvesting:
			stop_harvesting()

func _process(delta):
	# 检查玩家是否在范围内且按下E键
	if player_in_range and current_player and current_amount > 0:
		if Input.is_action_pressed("interact"):  # E键
			if not is_harvesting:
				start_harvesting()
			update_harvesting(delta)
		else:
			if is_harvesting:
				stop_harvesting()

# 开始采集
func start_harvesting():
	is_harvesting = true
	harvest_progress = 0.0
	if progress_bar:
		progress_bar.visible = true
		progress_bar.value = 0.0

# 更新采集进度
func update_harvesting(delta):
	var harvest_time = resource_data.get("harvest_difficulty", 1.0)
	harvest_progress += delta
	
	# 更新进度条
	if progress_bar:
		var progress_percent = (harvest_progress / harvest_time) * 100.0
		progress_bar.value = progress_percent
	
	# 检查是否完成采集
	if harvest_progress >= harvest_time:
		complete_harvesting()

# 停止采集
func stop_harvesting():
	is_harvesting = false
	harvest_progress = 0.0
	if progress_bar:
		progress_bar.visible = false
		progress_bar.value = 0.0

# 完成采集
func complete_harvesting():
	stop_harvesting()
	
	# 减少可采集次数
	current_amount -= 1
	
	# 计算收获物品
	var harvested_items = calculate_harvest()
	
	# 将物品添加到玩家背包
	for item_data in harvested_items:
		var item_id = item_data["item_id"]
		var count = item_data["count"]
		GameState.add_item_to_bag(item_id, count)
		
		var item_name = ItemTemplates.get_item_name(item_id)
		print("采集获得: %s x%d" % [item_name, count])
	
	# 检查是否耗尽
	if current_amount <= 0:
		deplete_resource()

# 计算收获
func calculate_harvest() -> Array:
	var harvested = []
	var products = resource_data.get("products", {})
	
	for item_id in products.keys():
		var product_data = products[item_id]
		var probability = product_data[0]  # 收获概率
		var base_amount = product_data[1]  # 基础收获量
		
		# 概率判定
		if randf() <= probability:
			# 计算最终收获量 (0.7-1.3倍随机)
			var multiplier = randf_range(0.7, 1.3)
			var final_amount = int(base_amount * multiplier)
			final_amount = max(1, final_amount)  # 至少1个
			
			harvested.append({
				"item_id": item_id,
				"count": final_amount
			})
	
	return harvested

# 资源点耗尽
func deplete_resource():
	# 发射信号通知资源管理系统
	resource_depleted.emit(self)
	
	# 从场景中移除
	queue_free()

# 获取资源点信息
func get_resource_info() -> Dictionary:
	return {
		"id": resource_id,
		"name": resource_data.get("name", ""),
		"position": global_position,
		"current_amount": current_amount,
		"max_amount": resource_data.get("resource_amount", 1),
		"products": resource_data.get("products", {})
	} 
