extends TileMapLayer

@export var map_width: int = 64
@export var map_height: int = 64
@export var tile_pixel_size: Vector2i = Vector2i(100,100)

var map_data = []  # 存储地图数据的数组
var spiritual_energy_data = []  # 存储灵气分布数据

# 灵气相关常量
const MIN_SPIRITUAL_ENERGY = 0
const MAX_SPIRITUAL_ENERGY = 100
const BASE_SPIRITUAL_ENERGY = 20  # 基础灵气值

# 灵气恢复计时器
var energy_regen_timer: float = 0.0
const ENERGY_REGEN_INTERVAL: float = 5.0  # 每5秒恢复一次灵气

# 灵气流动系统（元胞自动机）
var energy_flow_timer: float = 0.0
const ENERGY_FLOW_INTERVAL: float = 5.0  # 每5秒进行一次灵气流动计算
const FLOW_RATE: float = 0.1  # 流动速率（每次流动的比例）
const MIN_FLOW_DIFFERENCE: int = 10  # 最小流动差值（灵气差小于此值时不流动）
const TERRAIN_FLOW_RESISTANCE = {  # 地形流动阻力
	Vector2i(0,0): 0.8,      # 草地 - 低阻力，灵气容易流动
	Vector2i(12,12): 0.3,    # 石头 - 高阻力，灵气难以流动
	Vector2i(16,19): 0.6     # 泥土 - 中等阻力
}

# 生成新地图
func generate_new_map():
	var noise = FastNoiseLite.new()
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH       # 选平滑 Simplex 噪声 :contentReference[oaicite:0]{index=0}
	noise.frequency = 0.05                                     # 控制整体纹理尺度 :contentReference[oaicite:1]{index=1}
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM             # 分形布朗运动 :contentReference[oaicite:2]{index=2}
	noise.fractal_octaves = 4                                  # 采样层数 :contentReference[oaicite:3]{index=3}
	
	# 创建灵气噪声生成器（使用不同的参数）
	var spiritual_noise = FastNoiseLite.new()
	spiritual_noise.seed = randi()
	spiritual_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	spiritual_noise.frequency = 0.03  # 更低的频率，产生更大的灵气区域
	spiritual_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	spiritual_noise.fractal_octaves = 3
	
	randomize()  # 随机种子
	var ts = tile_set
	if ts.get_source_count() == 0:
		push_error("TileSet 里没有任何源（Atlas）！")
		return
	print(ts.get_source_count())
	# 取第一个 Atlas 源 ID
	var source_id = ts.get_source_id(0)
	var atlas_src = ts.get_source(source_id)
	var tex = atlas_src.texture
	print(tex.get_width())
	print(tex.get_height())
	# 计算图集行列数
	var cols = tex.get_width()  / tile_pixel_size.x
	var rows = tex.get_height() / tile_pixel_size.y
	#草地图块
	var rand_coords1 = Vector2i(0,0)
	#石头图块
	var rand_coords0 = Vector2i(12,12)
	#泥土图块
	var rand_coords2 = Vector2i(16,19)
	
	# 清空地图数据
	map_data.clear()
	spiritual_energy_data.clear()
	
	# 生成并存储地图数据和灵气数据
	for x in range(map_width):
		var row = []
		var spiritual_row = []
		for y in range(map_height):
			# 生成地形
			var n = noise.get_noise_2d(x, y)
			var choice = rand_coords0
			if n < -0.2:
				choice = rand_coords0
			elif n < 0.3:
				choice = rand_coords1
			else:
				choice = rand_coords2
			row.append({"coords": choice})
			set_cell(Vector2i(x, y), source_id, choice, 0)
			
			# 生成灵气值
			var spiritual_noise_value = spiritual_noise.get_noise_2d(x, y)
			var spiritual_energy = calculate_spiritual_energy(spiritual_noise_value, choice)
			spiritual_row.append(spiritual_energy)
		
		map_data.append(row)
		spiritual_energy_data.append(spiritual_row)
	
	print("地图生成完成，包含灵气分布数据")

# 根据地形类型和噪声值计算灵气值
func calculate_spiritual_energy(noise_value: float, terrain_coords: Vector2i) -> int:
	# 将噪声值从[-1,1]映射到[0,1]
	var normalized_noise = (noise_value + 1.0) / 2.0
	
	# 基础灵气值
	var base_energy = BASE_SPIRITUAL_ENERGY
	
	# 根据地形类型调整灵气
	if terrain_coords == Vector2i(0,0):      # 草地 - 灵气丰富
		base_energy += 30
	elif terrain_coords == Vector2i(12,12):  # 石头 - 灵气稀少
		base_energy -= 10
	elif terrain_coords == Vector2i(16,19):  # 泥土 - 灵气一般
		base_energy += 10
	
	# 应用噪声变化
	var final_energy = base_energy + int(normalized_noise * 40) - 20
	
	# 限制在合理范围内
	return clamp(final_energy, MIN_SPIRITUAL_ENERGY, MAX_SPIRITUAL_ENERGY)

# 获取指定世界位置的灵气值
func get_spiritual_energy_at_position(world_pos: Vector2) -> int:
	var tile_pos = local_to_map(world_pos)
	return get_spiritual_energy_at_tile(tile_pos)

# 获取指定图块的灵气值
func get_spiritual_energy_at_tile(tile_pos: Vector2i) -> int:
	if tile_pos.x < 0 or tile_pos.x >= map_width or tile_pos.y < 0 or tile_pos.y >= map_height:
		return 0
	
	if spiritual_energy_data.size() > tile_pos.x and spiritual_energy_data[tile_pos.x].size() > tile_pos.y:
		return spiritual_energy_data[tile_pos.x][tile_pos.y]
	
	return BASE_SPIRITUAL_ENERGY

# 获取指定区域的平均灵气值
func get_average_spiritual_energy_in_area(center_pos: Vector2, radius: int = 2) -> float:
	var tile_center = local_to_map(center_pos)
	var total_energy = 0.0
	var count = 0
	
	for x in range(tile_center.x - radius, tile_center.x + radius + 1):
		for y in range(tile_center.y - radius, tile_center.y + radius + 1):
			var energy = get_spiritual_energy_at_tile(Vector2i(x, y))
			total_energy += energy
			count += 1
	
	return total_energy / count if count > 0 else 0.0

# 修改灵气值（用于修炼消耗等）
func modify_spiritual_energy_at_position(world_pos: Vector2, delta: int):
	var tile_pos = local_to_map(world_pos)
	modify_spiritual_energy_at_tile(tile_pos, delta)

func modify_spiritual_energy_at_tile(tile_pos: Vector2i, delta: int):
	if tile_pos.x < 0 or tile_pos.x >= map_width or tile_pos.y < 0 or tile_pos.y >= map_height:
		return
	
	if spiritual_energy_data.size() > tile_pos.x and spiritual_energy_data[tile_pos.x].size() > tile_pos.y:
		var current_energy = spiritual_energy_data[tile_pos.x][tile_pos.y]
		var new_energy = clamp(current_energy + delta, MIN_SPIRITUAL_ENERGY, MAX_SPIRITUAL_ENERGY)
		spiritual_energy_data[tile_pos.x][tile_pos.y] = new_energy
		# print("位置 (%d,%d) 灵气从 %d 变为 %d" % [tile_pos.x, tile_pos.y, current_energy, new_energy])

# 灵气自然恢复
func regenerate_spiritual_energy():
	var regenerated_count = 0
	for x in range(map_width):
		for y in range(map_height):
			var current_energy = spiritual_energy_data[x][y]
			# 计算该位置的原始灵气值
			var terrain_coords = map_data[x][y]["coords"]
			var original_energy = calculate_base_spiritual_energy(terrain_coords)
			
			# 如果当前灵气低于原始值，缓慢恢复
			if current_energy < original_energy:
				spiritual_energy_data[x][y] = min(current_energy + 1, original_energy)
				regenerated_count += 1
	

# 计算基础灵气值（不含噪声）
func calculate_base_spiritual_energy(terrain_coords: Vector2i) -> int:
	var base_energy = BASE_SPIRITUAL_ENERGY
	
	if terrain_coords == Vector2i(0,0):      # 草地
		base_energy += 30
	elif terrain_coords == Vector2i(12,12):  # 石头
		base_energy -= 10
	elif terrain_coords == Vector2i(16,19):  # 泥土
		base_energy += 10
	
	return base_energy

# 获取灵气等级描述
func get_spiritual_energy_level_description(energy: int) -> String:
	if energy >= 80:
		return "灵气充沛"
	elif energy >= 60:
		return "灵气丰富"
	elif energy >= 40:
		return "灵气一般"
	elif energy >= 20:
		return "灵气稀薄"
	else:
		return "灵气枯竭"

# 从数据加载地图
func load_map_from_data(data):
	if data == null or data.is_empty():
		generate_new_map()
		return
		
	var ts = tile_set
	if ts.get_source_count() == 0:
		push_error("TileSet 里没有任何源（Atlas）！")
		return
		
	var source_id = ts.get_source_id(0)
	
	# 检查数据格式
	if data.has("map_data") and data.has("spiritual_energy_data"):
		# 新格式：包含灵气数据
		map_data = data["map_data"]
		spiritual_energy_data = data["spiritual_energy_data"]
	else:
		# 旧格式：只有地图数据，需要重新生成灵气数据
		map_data = data
		generate_spiritual_energy_for_existing_map()
	
	# 根据保存的数据重建地图
	for x in range(len(map_data)):
		for y in range(len(map_data[x])):
			var cell_data = map_data[x][y]
			set_cell(Vector2i(x, y), source_id, cell_data["coords"], 0)

# 为现有地图生成灵气数据
func generate_spiritual_energy_for_existing_map():
	# print("为现有地图生成灵气数据...")
	var spiritual_noise = FastNoiseLite.new()
	spiritual_noise.seed = randi()
	spiritual_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	spiritual_noise.frequency = 0.03
	spiritual_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	spiritual_noise.fractal_octaves = 3
	
	spiritual_energy_data.clear()
	
	for x in range(map_width):
		var spiritual_row = []
		for y in range(map_height):
			var terrain_coords = map_data[x][y]["coords"]
			var spiritual_noise_value = spiritual_noise.get_noise_2d(x, y)
			var spiritual_energy = calculate_spiritual_energy(spiritual_noise_value, terrain_coords)
			spiritual_row.append(spiritual_energy)
		spiritual_energy_data.append(spiritual_row)

# 获取地图数据用于保存（包含灵气数据）
func get_map_data():
	return {
		"map_data": map_data,
		"spiritual_energy_data": spiritual_energy_data
	}

func _ready():
	# 检查是否有存档数据
	var save_data = GameState.get_save_data()
	if save_data and save_data.has("map_data"):
		load_map_from_data(save_data["map_data"])
	else:
		generate_new_map()

func _process(delta):
	# 灵气自然恢复计时器
	energy_regen_timer += delta
	if energy_regen_timer >= ENERGY_REGEN_INTERVAL:
		energy_regen_timer = 0.0
		regenerate_spiritual_energy()
	
	# 灵气流动计时器
	energy_flow_timer += delta
	if energy_flow_timer >= ENERGY_FLOW_INTERVAL:
		energy_flow_timer = 0.0
		calculate_spiritual_energy_flow()

# 灵气流动计算（元胞自动机核心算法）
func calculate_spiritual_energy_flow():
	# 创建新的灵气数据副本，避免在计算过程中修改原数据
	var new_spiritual_energy_data = []
	for x in range(map_width):
		var row = []
		for y in range(map_height):
			row.append(spiritual_energy_data[x][y])
		new_spiritual_energy_data.append(row)
	
	var total_flow = 0.0
	var flow_count = 0
	
	# 遍历每个地块
	for x in range(map_width):
		for y in range(map_height):
			var current_energy = spiritual_energy_data[x][y]
			var current_terrain = map_data[x][y]["coords"]
			var current_resistance = TERRAIN_FLOW_RESISTANCE.get(current_terrain, 0.5)
			
			# 检查四个相邻方向
			var neighbors = [
				Vector2i(x-1, y),  # 左
				Vector2i(x+1, y),  # 右
				Vector2i(x, y-1),  # 上
				Vector2i(x, y+1)   # 下
			]
			
			for neighbor_pos in neighbors:
				# 检查邻居是否在地图范围内
				if is_valid_tile_position(neighbor_pos):
					var neighbor_energy = spiritual_energy_data[neighbor_pos.x][neighbor_pos.y]
					var neighbor_terrain = map_data[neighbor_pos.x][neighbor_pos.y]["coords"]
					var neighbor_resistance = TERRAIN_FLOW_RESISTANCE.get(neighbor_terrain, 0.5)
					
					# 计算灵气差值
					var energy_difference = current_energy - neighbor_energy
					
					# 只有当差值足够大时才进行流动
					if abs(energy_difference) >= MIN_FLOW_DIFFERENCE:
						# 计算流动量
						var flow_amount = calculate_flow_amount(
							energy_difference, 
							current_resistance, 
							neighbor_resistance
						)
						
						# 应用流动（从高浓度向低浓度流动）
						if energy_difference > 0:  # 当前地块灵气更高
							# 当前地块失去灵气
							new_spiritual_energy_data[x][y] -= flow_amount
							# 邻居地块获得灵气
							new_spiritual_energy_data[neighbor_pos.x][neighbor_pos.y] += flow_amount
							
							total_flow += flow_amount
							flow_count += 1
	
	# 应用新的灵气数据，并确保在合理范围内
	for x in range(map_width):
		for y in range(map_height):
			spiritual_energy_data[x][y] = clamp(
				new_spiritual_energy_data[x][y], 
				MIN_SPIRITUAL_ENERGY, 
				MAX_SPIRITUAL_ENERGY
			)
	

# 计算具体的流动量
func calculate_flow_amount(energy_difference: int, source_resistance: float, target_resistance: float) -> float:
	# 基础流动量基于能量差和流动速率
	var base_flow = abs(energy_difference) * FLOW_RATE
	
	# 考虑地形阻力（取两个地块阻力的平均值）
	var average_resistance = (source_resistance + target_resistance) / 2.0
	var flow_amount = base_flow * average_resistance
	
	# 限制单次流动的最大量，避免过度流动
	var max_flow = abs(energy_difference) * 0.3  # 最多流动30%的差值
	flow_amount = min(flow_amount, max_flow)
	
	return flow_amount

# 检查图块位置是否有效
func is_valid_tile_position(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < map_width and pos.y >= 0 and pos.y < map_height

# 获取指定区域的灵气梯度信息（用于调试和可视化）
func get_spiritual_energy_gradient(center_pos: Vector2, radius: int = 1) -> Dictionary:
	var tile_center = local_to_map(center_pos)
	var gradient_info = {
		"center_energy": get_spiritual_energy_at_tile(tile_center),
		"neighbors": []
	}
	
	for x in range(tile_center.x - radius, tile_center.x + radius + 1):
		for y in range(tile_center.y - radius, tile_center.y + radius + 1):
			if x == tile_center.x and y == tile_center.y:
				continue  # 跳过中心点
			
			var pos = Vector2i(x, y)
			if is_valid_tile_position(pos):
				var energy = get_spiritual_energy_at_tile(pos)
				var difference = energy - gradient_info.center_energy
				gradient_info.neighbors.append({
					"position": pos,
					"energy": energy,
					"difference": difference
				})
	
	return gradient_info

# 创建灵气源（高浓度区域）
func create_spiritual_energy_source(center_pos: Vector2, radius: int = 3, energy_level: int = 90):
	var tile_center = local_to_map(center_pos)
	
	for x in range(tile_center.x - radius, tile_center.x + radius + 1):
		for y in range(tile_center.y - radius, tile_center.y + radius + 1):
			var pos = Vector2i(x, y)
			if is_valid_tile_position(pos):
				var distance = tile_center.distance_to(Vector2(pos))
				if distance <= radius:
					# 根据距离中心的远近设置不同的灵气值
					var distance_factor = 1.0 - (distance / radius)
					var target_energy = int(energy_level * distance_factor)
					spiritual_energy_data[pos.x][pos.y] = clamp(target_energy, MIN_SPIRITUAL_ENERGY, MAX_SPIRITUAL_ENERGY)
	
	print("在位置 %s 创建了灵气源，半径: %d，强度: %d" % [center_pos, radius, energy_level])

# 创建灵气汇（低浓度区域）
func create_spiritual_energy_sink(center_pos: Vector2, radius: int = 2, energy_level: int = 5):
	var tile_center = local_to_map(center_pos)
	
	for x in range(tile_center.x - radius, tile_center.x + radius + 1):
		for y in range(tile_center.y - radius, tile_center.y + radius + 1):
			var pos = Vector2i(x, y)
			if is_valid_tile_position(pos):
				var distance = tile_center.distance_to(Vector2(pos))
				if distance <= radius:
					spiritual_energy_data[pos.x][pos.y] = energy_level
	
	print("在位置 %s 创建了灵气汇，半径: %d，强度: %d" % [center_pos, radius, energy_level])

# 获取整个地图的灵气统计信息
func get_spiritual_energy_statistics() -> Dictionary:
	var total_energy = 0
	var min_energy = MAX_SPIRITUAL_ENERGY
	var max_energy = MIN_SPIRITUAL_ENERGY
	var energy_distribution = {}
	
	for x in range(map_width):
		for y in range(map_height):
			var energy = spiritual_energy_data[x][y]
			total_energy += energy
			min_energy = min(min_energy, energy)
			max_energy = max(max_energy, energy)
			
			# 统计能量分布
			var energy_range = get_energy_range_category(energy)
			energy_distribution[energy_range] = energy_distribution.get(energy_range, 0) + 1
	
	var total_tiles = map_width * map_height
	return {
		"total_energy": total_energy,
		"average_energy": float(total_energy) / total_tiles,
		"min_energy": min_energy,
		"max_energy": max_energy,
		"total_tiles": total_tiles,
		"distribution": energy_distribution
	}

# 获取灵气值的分类
func get_energy_range_category(energy: int) -> String:
	if energy >= 80:
		return "充沛(80+)"
	elif energy >= 60:
		return "丰富(60-79)"
	elif energy >= 40:
		return "一般(40-59)"
	elif energy >= 20:
		return "稀薄(20-39)"
	else:
		return "枯竭(0-19)"

# 调试：打印灵气统计信息
func print_spiritual_energy_statistics():
	var stats = get_spiritual_energy_statistics()
	print("\n=== 灵气统计信息 ===")
	print("总灵气: %d" % stats.total_energy)
	print("平均灵气: %.2f" % stats.average_energy)
	print("最小灵气: %d" % stats.min_energy)
	print("最大灵气: %d" % stats.max_energy)
	print("地块总数: %d" % stats.total_tiles)
	print("灵气分布:")
	for category in stats.distribution:
		var count = stats.distribution[category]
		var percentage = float(count) / stats.total_tiles * 100
		print("  %s: %d 块 (%.1f%%)" % [category, count, percentage])
	print("==================\n")
