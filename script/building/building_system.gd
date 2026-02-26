# BuildingSystem.gd - 建筑系统管理器
extends Node

# 建筑场景预制体
var building_scene = preload("res://scence/building/building.tscn")

# 当前地图上的建筑列表
var map_buildings: Array[Node] = []

# 建筑信息UI引用
var building_info_ui: Control = null

func _ready():
	# 将建筑系统添加到组中，方便其他系统查找
	add_to_group("building_system")
	
	# 确保建筑列表已初始化
	if not map_buildings:
		map_buildings = []
	
	print("建筑系统已初始化并加入到building_system组")

# 健康检查方法（供演变系统调用）
func is_healthy() -> bool:
	return map_buildings != null and is_instance_valid(self)

# 获取有效建筑数量
func get_valid_building_count() -> int:
	if not map_buildings:
		return 0
	
	var count = 0
	for building in map_buildings:
		if is_instance_valid(building):
			count += 1
	return count

# 在地图上生成建筑
func spawn_building(building_id: int, position: Vector2, parent_node: Node) -> Node:
	if not BuildingTemplates.is_valid_building_id(building_id):
		return null
	
	# 创建建筑实例
	var building = building_scene.instantiate()
	
	# 添加到父节点
	parent_node.add_child(building)
	
	# 设置建筑数据
	building.setup_building(building_id, position)
	
	# 注册到全局建筑系统
	var building_info = building.get_building_info()
	GameState.register_building(building_id, position, building_info)
	
	# 连接建筑点击信号
	building.building_clicked.connect(_on_building_clicked)
	
	# 添加到建筑列表
	map_buildings.append(building)
	
	return building

# 批量生成建筑
func spawn_multiple_buildings(building_data: Array, parent_node: Node):
	for data in building_data:
		if data.has("id") and data.has("position"):
			spawn_building(data.id, data.position, parent_node)

# 从存档数据加载建筑
func load_buildings_from_save_data(buildings_data: Array, parent_node: Node):
	# 清理现有建筑
	clear_all_buildings()
	
	for building_data in buildings_data:
		var building_id = building_data.get("id", 0)
		var position = building_data.get("position", Vector2.ZERO)
		
		if building_id > 0:
			var building = spawn_building(building_id, position, parent_node)
			
			# 恢复建筑的其他状态（如果有的话）
			if building and building_data.has("state"):
				var state = building_data["state"]
				# 这里可以恢复建筑的特殊状态，比如升级等级等
				# building.restore_state(state)
	

# 获取建筑存档数据
func get_buildings_save_data() -> Array:
	var buildings_data = []
	
	for building in map_buildings:
		if is_instance_valid(building) and building.has_method("get_building_save_data"):
			buildings_data.append(building.get_building_save_data())
	
	return buildings_data

# 在地图上随机生成建筑（仅新游戏使用）
func generate_random_buildings(parent_node: Node, count: int = 5, map_size: Vector2 = Vector2(1000, 1000)):
	var building_ids = BuildingTemplates.get_all_building_ids()
	
	for i in count:
		# 随机选择建筑类型
		var building_id = building_ids[randi() % building_ids.size()]
		
		# 随机位置（避免太靠近边缘）
		var margin = 100
		var x = randf_range(margin, map_size.x - margin)
		var y = randf_range(margin, map_size.y - margin)
		var position = Vector2(x, y)
		
		spawn_building(building_id, position, parent_node)

# 生成默认建筑（仅新游戏使用）
func generate_default_buildings(parent_node: Node):
	# 定义一些固定建筑位置，避免重叠和太靠近边缘
	var building_positions = [
		{"id": 1001, "position": Vector2(200, 200)},   # 青松村
		{"id": 1002, "position": Vector2(800, 300)},   # 石桥村
		{"id": 1003, "position": Vector2(300, 700)},   # 长安城
		{"id": 1004, "position": Vector2(750, 750)}    # 洛阳城
	]
	
	# 批量生成建筑
	spawn_multiple_buildings(building_positions, parent_node)
	
	print("生成了 %d 个默认建筑" % building_positions.size())

# 建筑被点击时的处理
func _on_building_clicked(building: Node):
	print("建筑系统收到点击事件: %s" % building.get_building_name())
	
	# 显示建筑信息UI
	if building_info_ui:
		building_info_ui.show_building_info(building)

# 设置建筑信息UI引用
func set_building_info_ui(ui: Control):
	building_info_ui = ui

# 清理所有建筑
func clear_all_buildings():
	for building in map_buildings:
		if is_instance_valid(building):
			building.queue_free()
	map_buildings.clear()
	print("清理了所有建筑")

# 获取指定位置附近的建筑
func get_buildings_near_position(position: Vector2, radius: float = 100.0) -> Array:
	var nearby_buildings = []
	for building in map_buildings:
		if is_instance_valid(building):
			var distance = position.distance_to(building.global_position)
			if distance <= radius:
				nearby_buildings.append(building)
	return nearby_buildings

# 根据类型获取建筑
func get_buildings_by_type(building_type: String) -> Array:
	var filtered_buildings = []
	for building in map_buildings:
		if is_instance_valid(building) and building.get_building_type() == building_type:
			filtered_buildings.append(building)
	return filtered_buildings

# 获取所有村庄
func get_villages() -> Array:
	return get_buildings_by_type("聚居点-村庄")

# 获取所有城镇
func get_towns() -> Array:
	return get_buildings_by_type("聚居点-城镇")

# 从全局建筑信息系统同步数据到建筑节点
func sync_from_global_buildings():
	print("从全局建筑信息系统同步数据...")
	
	var global_buildings = GameState.get_all_buildings()
	var synced_count = 0
	
	for building in map_buildings:
		if not is_instance_valid(building):
			continue
		
		var building_info = GameState.get_building_info(building.building_id, building.global_position)
		if not building_info.is_empty():
			# 同步演变状态到建筑节点
			var evolution_state = building_info.get("evolution_state", {})
			if not evolution_state.is_empty():
				building.evolution_state = evolution_state.duplicate(true)
			
			# 同步其他可能的动态数据（如财富、仓库等）
			if building_info.has("wealth") and building_info["wealth"] != building.get_wealth():
				building.evolution_state["wealth"] = building_info["wealth"]
			
			if building_info.has("warehouse"):
				building.evolution_state["warehouse"] = building_info["warehouse"]
				
			if building_info.has("internal_buildings"):
				# 注意：internal_buildings可能需要特殊处理
				var internal_buildings = building_info["internal_buildings"]
				if internal_buildings is Array:
					building.evolution_state["internal_buildings"] = internal_buildings.duplicate(true)
			
			synced_count += 1
	

# 将当前建筑状态同步到全局系统（智能合并，不覆盖演变数据）
func sync_to_global_buildings():
	
	var synced_count = 0
	for building in map_buildings:
		if not is_instance_valid(building):
			continue
		
		var building_id = building.building_id
		var building_position = building.global_position
		var building_info = building.get_building_info()
		
		# 检查全局系统中是否已有该建筑的数据
		var existing_info = GameState.get_building_info(building_id, building_position)
		
		if existing_info.is_empty():
			# 如果全局系统没有该建筑，直接注册
			GameState.register_building(building_id, building_position, building_info)
		else:
			# 如果已有数据，只更新基础信息，保留演变状态
			var updates = {}
			
			# 只更新这些基础字段，不覆盖演变相关数据
			var basic_fields = ["name", "type", "population", "max_population", "area_size"]
			for field in basic_fields:
				if building_info.has(field):
					updates[field] = building_info[field]
			
			# 更新全局建筑信息（不覆盖演变状态）
			if not updates.is_empty():
				GameState.update_building_info(building_id, building_position, updates)
		
		synced_count += 1