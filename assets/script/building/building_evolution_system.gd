# BuildingEvolutionSystem.gd - 建筑演变系统（自动加载版本）
extends Node

# 演变间隔（秒）
const EVOLUTION_INTERVAL = 300.0  # 改为30秒便于测试

# 演变定时器
var evolution_timer: float = 0.0

func _ready():
	name = "BuildingEvolutionSystem"

func _process(delta):
	evolution_timer += delta
	if evolution_timer >= EVOLUTION_INTERVAL:
		evolution_timer = 0.0
		evolve_all_buildings()

# 对所有建筑进行演变
func evolve_all_buildings():
	# 直接从全局建筑信息系统获取所有建筑
	var all_buildings = GameState.get_all_buildings()
	if all_buildings.is_empty():
		return
	
	# 演变每个建筑
	for building_key in all_buildings.keys():
		var building_data = all_buildings[building_key]
		evolve_building_data(building_data)

# 演变建筑数据（统一的演变逻辑）
func evolve_building_data(building_data: Dictionary):
	var building_id = building_data.get("id", 0)
	var building_position = building_data.get("position", Vector2.ZERO)
	var building_name = building_data.get("name", "未知建筑")
	var evolution_state = building_data.get("evolution_state", {})
	
	
	# 获取当前状态（优先使用演变状态）
	var current_population = evolution_state.get("population", building_data.get("population", 0))
	var current_food = evolution_state.get("food", building_data.get("food", 0))
	var current_wealth = evolution_state.get("wealth", building_data.get("wealth", 0))
	var internal_buildings = building_data.get("internal_buildings", [])
	
	# 计算内部建筑数量
	var farm_count = count_internal_buildings(internal_buildings, 2001)
	var mill_count = count_internal_buildings(internal_buildings, 2002)
	
	# 计算变化
	var food_change = calculate_food_change(current_population, farm_count, mill_count)
	var new_food = max(0, current_food + food_change)
	
	var population_change = calculate_population_change(current_population, new_food)
	var max_population = building_data.get("max_population", 0)
	var new_population = clamp(current_population + population_change, 0, max_population)
	
	# 更新全局建筑信息
	GameState.update_building_evolution_state(building_id, building_position, {
		"population": new_population,
		"food": new_food
	})
	
	# 如果是当前建筑，同步到current_building_data
	if not GameState.current_building_data.is_empty():
		var current_building_id = GameState.current_building_data.get("id", 0)
		var current_building_position = GameState.current_building_data.get("exit_position", Vector2.ZERO)
		
		if building_id == current_building_id and building_position.distance_to(current_building_position) < 10:
			GameState.current_building_data["population"] = new_population
			GameState.current_building_data["food"] = new_food

# 计算粮草变化
func calculate_food_change(population: int, farm_count: int, mill_count: int) -> int:
	if farm_count == 0:
		# 没有良田，只消耗粮草
		var food_consumption = int(population * 0.2)
		return -food_consumption
	
	# 获取良田模板数据
	var farm_template = BuildingTemplates.get_internal_building_template(2001)
	var food_production_per_farm = farm_template.get("effects", {}).get("food_production", 1)
	var max_man_per_farm = farm_template.get("max_man", 50)
	
	# 计算良田产出数 = min(人口*良田food_production, 良田数*良田的max_man*良田food_production)
	var production_by_population = population * food_production_per_farm
	var production_by_farm_capacity = farm_count * max_man_per_farm * food_production_per_farm
	var farm_output = min(production_by_population, production_by_farm_capacity)
	
	# 计算产粮加成 = 磨坊数*0.1
	var food_bonus = mill_count * 0.1
	
	# 总产出粮草 = 良田产出数*(1+产粮加成)
	var total_food_production = int(farm_output * (1.0 + food_bonus))
	
	# 粮草消耗 = 人口数*0.2
	var food_consumption = int(population * 0.2)
	
	# 净变化
	var net_change = total_food_production - food_consumption
	
	
	return net_change

# 计算人口变化
func calculate_population_change(population: int, food: int) -> int:
	var food_per_person_threshold_growth = population * 2  # 粮草>人口*2开始增长
	var food_per_person_threshold_decline = int(population * 0.8)  # 粮草<人口*0.8开始减少
	
	var population_change = 0
	
	if food > food_per_person_threshold_growth:
		# 粮草充足，人口增长1%
		population_change = max(1, int(population * 0.01))
	elif food < food_per_person_threshold_decline:
		# 粮草不足，人口减少1%
		population_change = -max(1, int(population * 0.01))
	else:
		pass
	
	return population_change

# 统计特定类型的内部建筑数量
func count_internal_buildings(internal_buildings: Array, building_id: int) -> int:
	var count = 0
	for building_info in internal_buildings:
		if building_info.get("id", 0) == building_id:
			count += 1
	return count 