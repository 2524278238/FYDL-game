# GameState.gd
extends Node

# 存放角色创建的数据
var player_data : Dictionary = { 
	# 基础属性
	'Str': 0, #膂力
	'Agi': 0, #敏捷
	'Int': 0, #智慧
	'Sta': 0, #根骨
	'Cha': 0, #魅力
	
	# 战斗属性
	'HPmax':100,#生命上限
	'HP':100,#生命
	'LLmax':500,#灵力上限
	'LL':500,#灵力
	'NLmax':0,#内力上限
	'NL':0,#内力
	'attack':10,#攻击
	'defense':5,#防御
	'bj':0,#暴击
	'mz':0,#命中
	'bs':2,#暴击倍率
	'sb':0,#闪避
	'position': Vector2(400, 400), # 添加位置信息
	
	# 经济系统
	'spirit_stones': 1000, # 灵石（交易货币），初始1000
	
	# 技能系统
	'learned_skills': [1001, 1002, 1003], # 学会的技能列表（闪现、火焰刀、精准射击）
	'skill_hotkeys': {  # 技能快捷键绑定 T=1, Y=2, U=3, I=4, O=5
		1: 1001,  # T键绑定闪现
		2: 1002,  # Y键绑定火焰刀
		3: 1003,  # U键绑定精准射击
		4: 0,     # I键未绑定
		5: 0      # O键未绑定
	},
	
	'bag':[
	{"item_id": 1001, 'count': 5},  # 小血瓶
	{"item_id": 1002, 'count': 2},  # 血核
	{"item_id": 1005, 'count': 3},  # 灵力药水
	{"item_id": 1006, 'count': 2},  # 力量药剂
	{"item_id": 1007, 'count': 1},  # 永久体质丹
	{"item_id": 2001, 'count': 1},  # 铁剑
	{"item_id": 2002, 'count': 1},  # 灵能枪
	{"item_id": 3001, 'count': 1},  # 战盔
	{"item_id": 1003, 'count': 3},  # 水晶
	{"item_id": 1004, 'count': 2},   # 陨铁
	],
	"cultivation_data": {
		"current_realm": 0, # CultivationRealm.MORTAL
		"cultivation_progress": 0.0,
		"total_cultivation_time": 0.0,
		"is_cultivating": false,
		"accumulated_consumption": 0.0
	},

	'equipment': {
		"主武器": 0,    # 装备的物品ID，0表示未装备
		"副武器": 0,
		"头盔": 0,
		"身甲": 0,
		"鞋子": 0,
		"法宝": 0,
		"坐骑": 0
	}
}

var current_save_data = null
const SAVE_DIR = "res://save"
const SAVE_FILE = "save_game.dat"

# 消耗品系统相关数据
var item_cooldowns: Dictionary = {}  # 物品冷却时间
var active_buffs: Array = []  # 当前生效的buff

# 建筑系统相关数据
var current_building_data: Dictionary = {}  # 当前进入的建筑信息

# 地图数据相关 - 新增
var map_buildings_data: Array = []  # 地图建筑信息
var map_enemies_data: Array = []    # 地图怪物信息
var is_new_game: bool = true        # 是否是新游戏

# 全局建筑信息系统
var global_buildings: Dictionary = {}  # 全局建筑信息 {building_key: building_data}

# 通知系统
var notification_queue: Array = []
var current_notification: String = ""
var notification_timer: float = 0.0
const NOTIFICATION_DURATION: float = 3.0

# 信号
signal notification(message, duration)

func _ready():
	
	# 确保存档目录存在
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_absolute(SAVE_DIR)
	
	# 延迟初始化建筑演变系统，确保场景树完全初始化
	call_deferred("_initialize_building_evolution_system")

func _process(delta):
	# 更新buff效果
	update_active_buffs(delta)
	
	# 更新通知系统
	update_notifications(delta)

# 初始化建筑演变系统
func _initialize_building_evolution_system():
	
	# 检查系统是否已存在
	var existing_system = get_node_or_null("/root/BuildingEvolutionSystem")
	if existing_system:
		return
	
	# 检查脚本文件是否存在
	var script_path = "res://script/building/building_evolution_system.gd"
	if not ResourceLoader.exists(script_path):
		return
	
	# 创建建筑演变系统
	var evolution_system_script = load(script_path)
	if not evolution_system_script:
		return
	
	var evolution_system = Node.new()
	evolution_system.set_script(evolution_system_script)
	evolution_system.name = "BuildingEvolutionSystem"
	
	# 添加到根节点
	get_tree().root.add_child(evolution_system)

# 消耗品冷却时间管理
func set_item_cooldown(item_id: int, end_time: float):
	item_cooldowns[item_id] = end_time

func get_item_cooldown_end_time(item_id: int) -> float:
	return item_cooldowns.get(item_id, 0.0)

func is_item_on_cooldown(item_id: int) -> bool:
	var current_time = Time.get_ticks_msec() / 1000.0
	var cooldown_end = get_item_cooldown_end_time(item_id)
	return current_time < cooldown_end

func get_item_cooldown_remaining(item_id: int) -> float:
	var current_time = Time.get_ticks_msec() / 1000.0
	var cooldown_end = get_item_cooldown_end_time(item_id)
	return max(0.0, cooldown_end - current_time)

# Buff效果管理
func add_active_buff(buff_data: Dictionary):
	active_buffs.append(buff_data)

func remove_buff_by_item_id(item_id: int):
	for i in range(active_buffs.size() - 1, -1, -1):
		var buff = active_buffs[i]
		if buff.get("item_id", 0) == item_id:
			# 移除buff效果
			remove_buff_effect(buff)
			active_buffs.remove_at(i)

func remove_buff_effect(buff_data: Dictionary):
	var effect = buff_data.get("effect", {})
	for attr_name in effect.keys():
		var value = effect[attr_name]
		if attr_name in player_data:
			player_data[attr_name] -= value
			print("移除增益：%s -%d" % [ItemTemplates.get_attribute_display_name(attr_name), value])

func update_active_buffs(delta: float):
	var current_time = Time.get_ticks_msec() / 1000.0
	
	for i in range(active_buffs.size() - 1, -1, -1):
		var buff = active_buffs[i]
		var start_time = buff.get("start_time", 0.0)
		var duration = buff.get("duration", 0.0)
		
		# 检查buff是否过期
		if current_time >= start_time + duration:
			# 移除过期的buff
			remove_buff_effect(buff)
			active_buffs.remove_at(i)
			print("增益效果已过期")

func get_active_buffs() -> Array:
	return active_buffs.duplicate()

# 保存游戏数据
func save_game():
	# 更新角色位置
	var current_scene = get_tree().current_scene
	var player_node = null
	
	# 根据当前场景类型查找玩家节点
	if current_scene.name == "MainScene":
		player_node = get_node_or_null("/root/MainScene/Player")
	else:
		# 其他场景：尝试通过通用路径查找
		player_node = current_scene.get_node_or_null("Player")

	if player_node:
		player_data["position"] = player_node.position
		# 从玩家节点同步最新的修炼数据到GameState以供保存
		# if player_node.has_method("get_cultivation_data"):
		# 	player_data["cultivation_data"] = player_node.get_cultivation_data().duplicate(true)
		print("玩家位置已更新准备保存")
	elif current_scene.name == "BuildingInterior":
		# 建筑内部场景：不更新玩家位置
		pass
	
	# 获取地图数据
	var map_data = null
	var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
	if map_node and map_node.has_method("get_map_data"):
		map_data = map_node.get_map_data()
	
	# 获取建筑数据
	var buildings_data = []
	var building_system = get_node_or_null("/root/MainScene/BuildingSystem")
	if building_system and building_system.has_method("get_buildings_save_data"):
		buildings_data = building_system.get_buildings_save_data()
	else:
		# 如果当前不在主场景，使用之前保存的建筑数据
		buildings_data = map_buildings_data
	
	# 获取怪物数据
	var enemies_data = []
	var main_scene = get_node_or_null("/root/MainScene")
	if main_scene and main_scene.has_method("get_enemies_save_data"):
		enemies_data = main_scene.get_enemies_save_data()
		# 更新内存中的怪物数据
		map_enemies_data = enemies_data
	else:
		# 如果当前不在主场景，使用之前保存的怪物数据
		enemies_data = map_enemies_data
	
	# 获取资源点数据
	var resources_data = {}
	if ResourceSystem:
		resources_data = ResourceSystem.save_resources_data()
	
	# 获取区域管理器状态
	var area_manager_data = {}
	if AreaManager:
		area_manager_data = {
			"current_area": AreaManager.get_current_area(),
			"building_interior_positions": AreaManager.building_interior_positions
		}
	
	var save_data = {
		"player_data": player_data,
		"map_data": map_data,
		"buildings_data": buildings_data,
		"enemies_data": enemies_data,
		"resources_data": resources_data,  # 添加资源点数据
		"area_manager_data": area_manager_data,  # 添加区域管理器数据
		"current_building_data": current_building_data,  # 保存当前建筑数据
		"item_cooldowns": item_cooldowns,
		"active_buffs": active_buffs,
		"global_buildings": global_buildings  # 保存全局建筑信息
	}
	
	var save_path = SAVE_DIR.path_join(SAVE_FILE)
	var save_file = FileAccess.open(save_path, FileAccess.WRITE)
	if save_file == null:
		push_error("无法创建存档文件！")
		return false
		
	save_file.store_var(save_data)
	current_save_data = save_data
	print("游戏数据已保存到: %s" % save_path)
	print("保存了 %d 个建筑，%d 个怪物，%d 个全局建筑信息" % [buildings_data.size(), enemies_data.size(), global_buildings.size()])
	
	# 添加区域和建筑状态的调试信息
	if AreaManager:
		print("当前区域: %s" % AreaManager.get_area_name(AreaManager.get_current_area()))
	if not current_building_data.is_empty():
		print("当前建筑: %s (ID: %d)" % [current_building_data.get("name", "未知"), current_building_data.get("id", 0)])
	else:
		print("当前建筑: 无")
	
	return true

# 加载游戏数据
func load_game():
	var save_path = SAVE_DIR.path_join(SAVE_FILE)
	var save_file = FileAccess.open(save_path, FileAccess.READ)
	if save_file == null:
		push_error("无法读取存档文件！")
		return false
		
	var save_data = save_file.get_var()
	if save_data == null:
		push_error("存档数据损坏！")
		return false
		
	if save_data.has("player_data"):
		player_data = save_data["player_data"]
	
	# 加载建筑和怪物数据
	if save_data.has("buildings_data"):
		map_buildings_data = save_data["buildings_data"]
	
	if save_data.has("enemies_data"):
		map_enemies_data = save_data["enemies_data"]
	
	# 加载消耗品数据
	if save_data.has("item_cooldowns"):
		item_cooldowns = save_data["item_cooldowns"]
	
	if save_data.has("active_buffs"):
		active_buffs = save_data["active_buffs"]
	
	# 加载全局建筑信息
	if save_data.has("global_buildings"):
		global_buildings = save_data["global_buildings"]
	else:
		global_buildings.clear()
	
	# 加载当前建筑数据
	if save_data.has("current_building_data"):
		current_building_data = save_data["current_building_data"]
	else:
		current_building_data.clear()
	
	# 加载资源点数据
	if save_data.has("resources_data"):
		ResourceSystem.load_resources_data(save_data["resources_data"])
	
	# 加载区域管理器数据
	if save_data.has("area_manager_data"):
		var area_manager_data = save_data["area_manager_data"]
		if AreaManager and area_manager_data.has("current_area"):
			AreaManager.set_current_area(area_manager_data["current_area"])
			if area_manager_data.has("building_interior_positions"):
				AreaManager.building_interior_positions = area_manager_data["building_interior_positions"]
	
	current_save_data = save_data
	is_new_game = false  # 标记为读档游戏
	
	# 添加读档后的调试信息
	print("游戏数据加载完成")
	print("玩家位置: %s" % player_data.get("position", Vector2.ZERO))
	if AreaManager:
		print("当前区域: %s" % AreaManager.get_area_name(AreaManager.get_current_area()))
	if not current_building_data.is_empty():
		print("当前建筑: %s (ID: %d)" % [current_building_data.get("name", "未知"), current_building_data.get("id", 0)])
	else:
		print("当前建筑: 无")
	
	var player_node = get_tree().get_first_node_in_group("player")
	if player_node:
		player_node.position = player_data["position"]
		# 修炼数据现在直接在 player_data 中，由 player 脚本读取，无需手动同步
		# if player_data.has("cultivation_data"):
		# 	player_node.cultivation_data = player_data.get("cultivation_data").duplicate(true)

	return true

# 获取当前存档数据
func get_save_data():
	return current_save_data

# 检查是否有存档
func has_save():
	return FileAccess.file_exists(SAVE_DIR.path_join(SAVE_FILE))

# 新游戏初始化
func start_new_game():
	is_new_game = true
	current_save_data = null
	map_buildings_data.clear()
	map_enemies_data.clear()
	item_cooldowns.clear()
	active_buffs.clear()
	clear_global_buildings()  # 清空全局建筑信息

# 获取建筑数据（供建筑系统使用）
func get_buildings_data() -> Array:
	return map_buildings_data

# 获取怪物数据（供主场景使用）
func get_enemies_data() -> Array:
	return map_enemies_data

# 获取资源点数据（供资源系统使用）
func get_resources_data() -> Dictionary:
	if current_save_data and current_save_data.has("resources_data"):
		return current_save_data["resources_data"]
	return {}

# 检查是否是新游戏
func is_new_game_session() -> bool:
	return is_new_game

# 标记新游戏初始化完成（防止重复初始化）
func mark_new_game_initialized():
	is_new_game = false

# 背包管理函数

# 添加物品到背包
func add_item_to_bag(item_id: int, count: int = 1):
	# 检查背包中是否已有该物品
	for item in player_data.bag:
		if item.get("item_id", 0) == item_id:
			item["count"] += count
			return
	
	# 如果没有，添加新物品
	player_data.bag.append({"item_id": item_id, "count": count})

# 从背包移除物品
func remove_item_from_bag(item_id: int, count: int = 1) -> bool:
	for i in range(player_data.bag.size()):
		var item = player_data.bag[i]
		if item.get("item_id", 0) == item_id:
			item["count"] -= count
			if item["count"] <= 0:
				player_data.bag.remove_at(i)
			return true
	return false

# 检查背包中是否有指定物品
func has_item_in_bag(item_id: int, count: int = 1) -> bool:
	for item in player_data.bag:
		if item.get("item_id", 0) == item_id and item.get("count", 0) >= count:
			return true
	return false

# 获取背包中指定物品的数量
func get_item_count_in_bag(item_id: int) -> int:
	for item in player_data.bag:
		if item.get("item_id", 0) == item_id:
			return item.get("count", 0)
	return 0

# 装备管理函数

# 装备物品
func equip_item(item_id: int) -> bool:
	var item_template = ItemTemplates.get_item_template(item_id)
	if item_template.is_empty():
		return false
	
	var category = item_template.get("category", "")
	if not category.begins_with("装备-"):
		return false
	
	# 获取装备槽位
	var slot = category.replace("装备-", "")
	if not player_data.equipment.has(slot):
		return false
	
	# 检查背包中是否有该物品
	if not has_item_in_bag(item_id, 1):
		return false
	
	# 如果该槽位已有装备，先卸下
	var old_equipment_id = player_data.equipment[slot]
	if old_equipment_id != 0:
		unequip_item(slot)
	
	# 装备新物品
	player_data.equipment[slot] = item_id
	remove_item_from_bag(item_id, 1)
	
	# 应用装备属性加成
	apply_equipment_attributes(item_id, true)
	
	return true

# 卸下装备
func unequip_item(slot: String) -> bool:
	if not player_data.equipment.has(slot):
		return false
	
	var equipment_id = player_data.equipment[slot]
	if equipment_id == 0:
		return false
	
	# 移除装备属性加成
	apply_equipment_attributes(equipment_id, false)
	
	# 将装备放回背包
	add_item_to_bag(equipment_id, 1)
	player_data.equipment[slot] = 0
	
	var item_name = ItemTemplates.get_item_name(equipment_id)
	return true

# 应用装备属性加成
func apply_equipment_attributes(item_id: int, is_equip: bool):
	var item_template = ItemTemplates.get_item_template(item_id)
	if item_template.is_empty():
		return
		
	var attributes = item_template.get("attributes", {})
	
	for attr_name in attributes.keys():
		var value = attributes[attr_name]
		if attr_name in player_data:
			if is_equip:
				player_data[attr_name] += value
			else:
				player_data[attr_name] -= value
	
	# 处理装备授予的技能
	var granted_skill = item_template.get("grants_skill", 0)
	if granted_skill != 0:
		if is_equip:
			# 添加技能
			if not granted_skill in player_data.learned_skills:
				player_data.learned_skills.append(granted_skill)
		else:
			# 移除技能
			if granted_skill in player_data.learned_skills:
				player_data.learned_skills.erase(granted_skill)
				# 从快捷键中移除
				for key in player_data.skill_hotkeys:
					if player_data.skill_hotkeys[key] == granted_skill:
						player_data.skill_hotkeys[key] = 0

# 获取所有装备的总属性加成
func get_total_equipment_attributes() -> Dictionary:
	var total_attributes = {}
	
	for slot in player_data.equipment.keys():
		var equipment_id = player_data.equipment[slot]
		if equipment_id != 0:
			var item_template = ItemTemplates.get_item_template(equipment_id)
			var attributes = item_template.get("attributes", {})
			
			for attr_name in attributes.keys():
				var value = attributes[attr_name]
				if total_attributes.has(attr_name):
					total_attributes[attr_name] += value
				else:
					total_attributes[attr_name] = value
	
	return total_attributes

# 获取装备槽位信息
func get_equipment_info() -> Dictionary:
	var equipment_info = {}
	
	for slot in player_data.equipment.keys():
		var equipment_id = player_data.equipment[slot]
		if equipment_id != 0:
			var item_template = ItemTemplates.get_item_template(equipment_id)
			equipment_info[slot] = {
				"id": equipment_id,
				"name": item_template.get("name", ""),
				"icon": item_template.get("icon", ""),
				"attributes": item_template.get("attributes", {})
			}
		else:
			equipment_info[slot] = null
	
	return equipment_info

# 获取指定槽位的装备ID
func get_equipped_item(slot: String) -> int:
	return player_data.equipment.get(slot, 0)

# 检查物品是否可以装备到指定槽位
func can_equip_to_slot(item_id: int, slot: String) -> bool:
	var item_template = ItemTemplates.get_item_template(item_id)
	if item_template.is_empty():
		return false
	
	var category = item_template.get("category", "")
	var required_slot = category.replace("装备-", "")
	return required_slot == slot

# 获取基础属性值（不包含装备加成）
func get_base_attribute(attr_name: String) -> int:
	var current_value = player_data.get(attr_name, 0)
	var equipment_bonus = get_total_equipment_attributes().get(attr_name, 0)
	return current_value - equipment_bonus

# 灵石操作方法
func get_spirit_stones() -> int:
	return player_data.get("spirit_stones", 0)

func add_spirit_stones(amount: int):
	player_data["spirit_stones"] = get_spirit_stones() + amount
	# 刷新状态栏显示
	refresh_status_bar()

func spend_spirit_stones(amount: int) -> bool:
	var current_stones = get_spirit_stones()
	if current_stones >= amount:
		player_data["spirit_stones"] = current_stones - amount
		# 刷新状态栏显示
		refresh_status_bar()
		return true
	else:
		return false

func has_enough_spirit_stones(amount: int) -> bool:
	return get_spirit_stones() >= amount

# 刷新状态栏显示
func refresh_status_bar():
	# 查找当前场景中的状态栏并刷新
	var current_scene = get_tree().current_scene
	var status_bar = null
	
	# 尝试在主场景中查找状态栏
	if current_scene.name == "MainScene":
		status_bar = current_scene.get_node_or_null("UI/StatusBar")
	elif current_scene.name == "BuildingInterior":
		status_bar = current_scene.get_node_or_null("UI/StatusBar")
	
	# 如果找到状态栏，刷新显示
	if status_bar and status_bar.has_method("refresh"):
		status_bar.refresh()

# 获取建筑唯一标识符
func get_building_key(building_id: int, position: Vector2) -> String:
	return "%d_%d_%d" % [building_id, int(position.x), int(position.y)]

# 注册建筑到全局系统
func register_building(building_id: int, position: Vector2, building_data: Dictionary):
	var key = get_building_key(building_id, position)
	var complete_data = building_data.duplicate(true)
	
	# 确保包含基本字段
	complete_data["id"] = building_id
	complete_data["position"] = position
	complete_data["last_update"] = Time.get_ticks_msec()
	
	# 初始化演变状态（如果没有的话）
	if not complete_data.has("evolution_state"):
		complete_data["evolution_state"] = {}
	
	global_buildings[key] = complete_data

# 获取建筑信息
func get_building_info(building_id: int, position: Vector2) -> Dictionary:
	var key = get_building_key(building_id, position)
	return global_buildings.get(key, {})

# 更新建筑信息
func update_building_info(building_id: int, position: Vector2, updates: Dictionary):
	var key = get_building_key(building_id, position)
	if not global_buildings.has(key):
		return
	
	var building_data = global_buildings[key]
	building_data.merge(updates, true)
	building_data["last_update"] = Time.get_ticks_msec()

# 更新建筑演变状态
func update_building_evolution_state(building_id: int, position: Vector2, evolution_updates: Dictionary):
	var key = get_building_key(building_id, position)
	if not global_buildings.has(key):
		return
	
	var building_data = global_buildings[key]
	if not building_data.has("evolution_state"):
		building_data["evolution_state"] = {}
	
	building_data["evolution_state"].merge(evolution_updates, true)
	building_data["last_update"] = Time.get_ticks_msec()


# 获取所有建筑信息
func get_all_buildings() -> Dictionary:
	return global_buildings

# 获取当前进入的建筑信息（基于current_building_data）
func get_current_building_info() -> Dictionary:
	if current_building_data.is_empty():
		return {}
	
	var building_id = current_building_data.get("id", 0)
	var position = current_building_data.get("exit_position", Vector2.ZERO)
	return get_building_info(building_id, position)

# 更新当前建筑信息
func update_current_building_info(updates: Dictionary):
	if current_building_data.is_empty():
		print("警告: 没有当前建筑数据")
		return
	
	var building_id = current_building_data.get("id", 0)
	var position = current_building_data.get("exit_position", Vector2.ZERO)
	
	# 更新全局建筑信息
	update_building_info(building_id, position, updates)
	
	# 同时更新current_building_data
	current_building_data.merge(updates, true)

# 清空全局建筑信息（新游戏时使用）
func clear_global_buildings():
	global_buildings.clear()
	print("清空全局建筑信息")

# 显示通知
func show_notification(message: String):
	notification_queue.append(message)
	if current_notification == "":
		show_next_notification()

# 显示下一个通知
func show_next_notification():
	if notification_queue.size() > 0:
		current_notification = notification_queue.pop_front()
		notification_timer = NOTIFICATION_DURATION
		print("通知: %s" % current_notification)

# 更新通知系统
func update_notifications(delta: float):
	if current_notification != "":
		notification_timer -= delta
		if notification_timer <= 0:
			current_notification = ""
			show_next_notification()

# 获取当前通知
func get_current_notification() -> String:
	return current_notification

func new_game():
	# 重置玩家数据为默认值
	player_data = {
		"position": Vector2(600, 400),
		"name": "玩家",
		"HPmax": 100,
		"HP": 100,
		"LLmax": 500,
		"LL": 500,
		"NLmax": 0,
		"NL": 0,
		"Str": 10,
		"Agi": 10,
		"Int": 10,
		"Sta": 10,
		"Cha": 10,
		"bag": [2001, 3001, 4001],
		"equipment": {
			"主武器": 2001,
			"副武器": 0,
			"头盔": 3001,
			"身甲": 0,
			"鞋子": 0,
			"法宝": 0,
			"坐骑": 0
		},
		"spirit_stones": 100,
		"learned_skills": [1001, 1002],
		"skill_hotkeys": {
			"1": 1001,
			"2": 1002
		},
		"cultivation_data": {
			"current_realm": 0, # CultivationRealm.MORTAL
			"cultivation_progress": 0.0,
			"total_cultivation_time": 0.0,
			"is_cultivating": false,
			"accumulated_consumption": 0.0
		}
	}
	
	# 重置地图数据...
	var map_node = get_node_or_null("/root/MainScene/TileMapLayer")
