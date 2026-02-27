# ResourceSystem.gd - 资源点管理系统
extends Node

# 预加载资源点场景
var resource_point_scene = preload("res://scence/resource_point.tscn")

# 当前地图上的资源点
var active_resources: Dictionary = {}  # {resource_id: [resource_point_nodes]}

# 刷新计时器
var respawn_timers: Dictionary = {}  # {resource_id: timer}

# 地图信息
const MAP_SIZE_PIXELS = 1024  # 地图大小
const BORDER_MARGIN = 100     # 边界留白

# 父节点引用
var parent_scene: Node = null

func _ready():
	pass

# 设置父场景
func set_parent_scene(scene: Node):
	parent_scene = scene

func _process(delta):
	# 更新所有资源的刷新计时器
	update_respawn_timers(delta)

# 初始化资源点系统
func initialize_resources():
	if not parent_scene:
		return
	
	# 为每种资源类型生成初始资源点
	var resource_ids = ResourceTemplates.get_all_resource_ids()
	
	for resource_id in resource_ids:
		var template = ResourceTemplates.get_resource_template(resource_id)
		var max_count = template.get("max_spawn_count", 5)
		
		# 初始化数据结构
		active_resources[resource_id] = []
		respawn_timers[resource_id] = 0.0
		
		# 生成初始资源点（最大数量的50%）
		var initial_count = max(1, max_count / 2)
		for i in range(initial_count):
			spawn_resource_point(resource_id)

# 生成单个资源点
func spawn_resource_point(resource_id: int):
	if not parent_scene:
		return
	
	var template = ResourceTemplates.get_resource_template(resource_id)
	if template.is_empty():
		return
	
	var max_count = template.get("max_spawn_count", 5)
	var current_count = active_resources.get(resource_id, []).size()
	
	# 检查是否已达到最大数量
	if current_count >= max_count:
		return
	
	# 创建资源点实例
	var resource_point = resource_point_scene.instantiate()
	
	# 生成随机位置
	var spawn_position = generate_spawn_position()
	
	# 设置资源点
	resource_point.setup_resource(resource_id, spawn_position)
	
	# 连接信号
	resource_point.resource_depleted.connect(_on_resource_depleted)
	
	# 添加到场景
	parent_scene.add_child(resource_point)
	
	# 添加到管理列表
	if not active_resources.has(resource_id):
		active_resources[resource_id] = []
	active_resources[resource_id].append(resource_point)

# 生成随机生成位置
func generate_spawn_position() -> Vector2:
	var x = randf_range(BORDER_MARGIN, MAP_SIZE_PIXELS - BORDER_MARGIN)
	var y = randf_range(BORDER_MARGIN, MAP_SIZE_PIXELS - BORDER_MARGIN)
	
	# 确保位置不与现有资源点重叠
	var min_distance = 80  # 最小距离
	var max_attempts = 10  # 最大尝试次数
	var attempts = 0
	
	while attempts < max_attempts:
		var position = Vector2(x, y)
		var too_close = false
		
		# 检查与所有现有资源点的距离
		for resource_list in active_resources.values():
			for resource_point in resource_list:
				# 添加有效性检查
				if resource_point and is_instance_valid(resource_point):
					if resource_point.global_position.distance_to(position) < min_distance:
						too_close = true
						break
			if too_close:
				break
		
		if not too_close:
			return position
		
		# 重新生成位置
		x = randf_range(BORDER_MARGIN, MAP_SIZE_PIXELS - BORDER_MARGIN)
		y = randf_range(BORDER_MARGIN, MAP_SIZE_PIXELS - BORDER_MARGIN)
		attempts += 1
	
	# 如果找不到合适位置，返回随机位置
	return Vector2(x, y)

# 更新刷新计时器
func update_respawn_timers(delta):
	for resource_id in respawn_timers.keys():
		var template = ResourceTemplates.get_resource_template(resource_id)
		if template.is_empty():
			continue
		
		var respawn_interval = template.get("respawn_interval", 30.0)
		var max_count = template.get("max_spawn_count", 5)
		
		# 清理无效的资源点引用
		if active_resources.has(resource_id):
			var resource_list = active_resources[resource_id]
			for i in range(resource_list.size() - 1, -1, -1):
				var resource_point = resource_list[i]
				if not resource_point or not is_instance_valid(resource_point):
					resource_list.remove_at(i)
		
		var current_count = active_resources.get(resource_id, []).size()
		
		# 只有在数量未满时才更新计时器
		if current_count < max_count:
			respawn_timers[resource_id] += delta
			
			# 检查是否到达刷新时间
			if respawn_timers[resource_id] >= respawn_interval:
				respawn_timers[resource_id] = 0.0
				spawn_resource_point(resource_id)

# 资源点耗尽时的回调
func _on_resource_depleted(resource_point: Node):
	# 从管理列表中移除
	for resource_id in active_resources.keys():
		var resource_list = active_resources[resource_id]
		if resource_point in resource_list:
			resource_list.erase(resource_point)
			break

# 获取所有资源点信息
func get_all_resources_info() -> Dictionary:
	var info = {}
	
	for resource_id in active_resources.keys():
		var resource_list = active_resources[resource_id]
		var resource_info_list = []
		
		# 清理无效引用并收集信息
		for i in range(resource_list.size() - 1, -1, -1):
			var resource_point = resource_list[i]
			if resource_point and is_instance_valid(resource_point):
				resource_info_list.append(resource_point.get_resource_info())
			else:
				# 移除无效引用
				resource_list.remove_at(i)
		
		info[resource_id] = {
			"template": ResourceTemplates.get_resource_template(resource_id),
			"active_count": resource_info_list.size(),
			"resources": resource_info_list
		}
	
	return info

# 保存资源点数据
func save_resources_data() -> Dictionary:
	var save_data = {}
	
	for resource_id in active_resources.keys():
		var resource_list = active_resources[resource_id]
		var saved_resources = []
		
		# 清理无效引用并保存有效数据
		for i in range(resource_list.size() - 1, -1, -1):
			var resource_point = resource_list[i]
			if resource_point and is_instance_valid(resource_point):
				saved_resources.append({
					"id": resource_point.resource_id,
					"position": resource_point.global_position,
					"current_amount": resource_point.current_amount
				})
			else:
				# 移除无效引用
				resource_list.remove_at(i)
		
		if not saved_resources.is_empty():
			save_data[resource_id] = saved_resources
	
	return save_data

# 加载资源点数据
func load_resources_data(data: Dictionary):
	if not parent_scene:
		return
	
	# 清空现有资源点
	clear_all_resources()
	
	# 加载保存的资源点
	for resource_id_str in data.keys():
		var resource_id = int(resource_id_str)
		var resources_data = data[resource_id_str]
		
		if not active_resources.has(resource_id):
			active_resources[resource_id] = []
			respawn_timers[resource_id] = 0.0
		
		for resource_data in resources_data:
			var resource_point = resource_point_scene.instantiate()
			resource_point.setup_resource(resource_id, resource_data["position"])
			resource_point.current_amount = resource_data.get("current_amount", 1)
			
			# 连接信号
			resource_point.resource_depleted.connect(_on_resource_depleted)
			
			# 添加到场景和管理列表
			parent_scene.add_child(resource_point)
			active_resources[resource_id].append(resource_point)

# 清空所有资源点
func clear_all_resources():
	for resource_list in active_resources.values():
		for resource_point in resource_list:
			if resource_point and is_instance_valid(resource_point):
				resource_point.queue_free()
	
	active_resources.clear()
	respawn_timers.clear()

# 调试：强制生成资源点
func debug_spawn_resource(resource_id: int, position: Vector2 = Vector2.ZERO):
	if position == Vector2.ZERO:
		position = generate_spawn_position()
	
	var resource_point = resource_point_scene.instantiate()
	resource_point.setup_resource(resource_id, position)
	resource_point.resource_depleted.connect(_on_resource_depleted)
	
	if parent_scene:
		parent_scene.add_child(resource_point)
		
		if not active_resources.has(resource_id):
			active_resources[resource_id] = []
		active_resources[resource_id].append(resource_point) 
