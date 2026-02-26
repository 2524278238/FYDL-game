# script/area_manager.gd
extends Node

# 区域类型枚举
enum AreaType {
	MAIN_WORLD,
	BUILDING_INTERIOR
}

# 当前区域
var current_area: AreaType = AreaType.MAIN_WORLD

# 区域边界定义
var area_bounds: Dictionary = {
	AreaType.MAIN_WORLD: Rect2(0, 0, 1024, 1024),
	AreaType.BUILDING_INTERIOR: Rect2(-1000000, -1000000, 2000000, 2000000)  # 巨大的建筑内部区域
}

# 建筑内部区域分配
var building_interior_positions: Dictionary = {}
var used_interior_positions: Array[Vector2] = []  # 记录已使用的位置
var rng: RandomNumberGenerator

# 建筑内部位置配置
const MIN_INTERIOR_DISTANCE: float = 50000.0  # 建筑间最小距离
const INTERIOR_COORD_RANGE: float = 500000.0  # 坐标范围 (-500000 到 500000)

# 信号
signal area_changed(from_area: AreaType, to_area: AreaType)
signal player_teleported(new_position: Vector2)

func _ready():
	print("区域管理器初始化")
	# 初始化随机数生成器
	rng = RandomNumberGenerator.new()
	rng.randomize()

# 传送玩家到指定位置和区域
func teleport_player_to(target_position: Vector2, target_area: AreaType = AreaType.MAIN_WORLD):
	var main_scene = get_node_or_null("/root/MainScene")
	if not main_scene:
		print("错误：找不到主场景")
		return false
	
	var player = main_scene.get_node_or_null("Player")
	if not player:
		print("错误：找不到玩家")
		return false
	
	var old_area = current_area
	current_area = target_area
	
	# 传送玩家
	player.global_position = target_position
	
	# 更新GameState中的玩家位置
	GameState.player_data["position"] = target_position
	
	# 发送信号
	if old_area != current_area:
		area_changed.emit(old_area, current_area)
	player_teleported.emit(target_position)
	
	print("玩家传送到: %s, 区域: %s" % [target_position, AreaType.keys()[target_area]])
	return true

# 为建筑分配内部区域位置（重写版本）
func get_building_interior_position(building_id: int) -> Vector2:
	if building_interior_positions.has(building_id):
		return building_interior_positions[building_id]
	
	# 生成新的随机位置，确保与其他建筑相隔足够远
	var interior_pos = generate_unique_interior_position()
	building_interior_positions[building_id] = interior_pos
	used_interior_positions.append(interior_pos)
	
	print("为建筑 %d 分配内部位置: %s (距离主世界: %.0f)" % [
		building_id, 
		interior_pos, 
		interior_pos.distance_to(Vector2.ZERO)
	])
	return interior_pos

# 生成唯一的建筑内部位置
func generate_unique_interior_position() -> Vector2:
	var max_attempts = 100  # 最大尝试次数
	var attempts = 0
	
	while attempts < max_attempts:
		# 生成随机坐标（绝对值大于100000）
		var x = generate_large_random_coordinate()
		var y = generate_large_random_coordinate()
		var candidate_pos = Vector2(x, y)
		
		# 检查是否与已有位置距离足够远
		if is_position_valid(candidate_pos):
			return candidate_pos
		
		attempts += 1
	
	# 如果尝试次数用完，使用备用方案
	print("警告：无法找到合适的建筑内部位置，使用备用方案")
	return generate_fallback_position()

# 生成大范围随机坐标（绝对值 > 100000）
func generate_large_random_coordinate() -> float:
	# 生成 100000 到 500000 范围的坐标
	var abs_value = rng.randf_range(100000.0, INTERIOR_COORD_RANGE)
	# 随机选择正负
	var sign = 1 if rng.randf() > 0.5 else -1
	return abs_value * sign

# 检查位置是否有效（与其他位置距离足够远）
func is_position_valid(pos: Vector2) -> bool:
	# 确保绝对值足够大
	if abs(pos.x) < 100000 or abs(pos.y) < 100000:
		return false
	
	# 检查与已有位置的距离
	for used_pos in used_interior_positions:
		if pos.distance_to(used_pos) < MIN_INTERIOR_DISTANCE:
			return false
	
	return true

# 备用位置生成方案
func generate_fallback_position() -> Vector2:
	var index = used_interior_positions.size()
	# 使用螺旋分布确保不重叠
	var angle = index * 2.5  # 螺旋角度
	var radius = 150000.0 + index * 60000.0  # 螺旋半径
	
	var x = cos(angle) * radius
	var y = sin(angle) * radius
	
	return Vector2(x, y)

# 获取建筑的出口位置（在主世界中）
func get_building_exit_position(building_position: Vector2) -> Vector2:
	# 在建筑门口附近生成出口位置
	return Vector2(building_position.x + 80, building_position.y)

# 检查位置是否在指定区域内
func is_position_in_area(position: Vector2, area: AreaType) -> bool:
	if not area_bounds.has(area):
		return false
	
	var bounds = area_bounds[area]
	return bounds.has_point(position)

# 获取当前区域
func get_current_area() -> AreaType:
	return current_area

# 设置当前区域（用于读档）
func set_current_area(area: AreaType):
	current_area = area
	print("区域管理器：设置当前区域为 %s" % get_area_name(area))

# 获取区域名称
func get_area_name(area: AreaType) -> String:
	match area:
		AreaType.MAIN_WORLD:
			return "主世界"
		AreaType.BUILDING_INTERIOR:
			return "建筑内部"
		_:
			return "未知区域"

# 调试函数：显示所有建筑内部位置
func debug_show_interior_positions():
	print("\n=== 建筑内部位置分配情况 ===")
	for building_id in building_interior_positions.keys():
		var pos = building_interior_positions[building_id]
		var distance_from_origin = pos.distance_to(Vector2.ZERO)
		print("建筑 %d: %s (距离原点: %.0f)" % [building_id, pos, distance_from_origin])
	print("总计分配: %d 个建筑" % building_interior_positions.size())
	print("===============================\n")

# 重置建筑内部位置分配（用于测试）
func reset_interior_positions():
	building_interior_positions.clear()
	used_interior_positions.clear()
	print("建筑内部位置分配已重置") 