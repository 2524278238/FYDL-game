# shop_building.gd - 商店内部建筑脚本
extends "res://script/building/internal_building.gd"

# 交易系统引用
var trade_system: Node

# 信号：玩家与商店交互
signal shop_interaction_requested(shop_data)

func _ready():
	# 创建交易系统实例
	var trade_system_script = load("res://script/trade/trade_system.gd")
	trade_system = Node.new()
	trade_system.set_script(trade_system_script)
	add_child(trade_system)


# 重写点击事件处理，商店的点击应该打开交易界面
func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# 发出商店交互信号而不是普通的clicked信号
		emit_signal("shop_interaction_requested", internal_building_data)

# 获取当前建筑数据（用于交易）
func get_current_building_data() -> Dictionary:
	# 从GameState中获取当前建筑数据
	return GameState.current_building_data

# 执行购买交易
func buy_item(item_id: int, quantity: int) -> Dictionary:
	var building_data = get_current_building_data()
	if building_data.is_empty():
		return {"success": false, "message": "无法获取建筑数据"}
	
	# 准备交易参数（使用数组引用以便修改）
	var player_spirit_stones = [GameState.get_spirit_stones()]
	var player_bag = [GameState.player_data.bag]
	var town_wealth = [building_data.get("wealth", 0)]
	var town_warehouse = [building_data.get("warehouse", [])]
	
	# 执行交易
	var result = trade_system.buy_item(player_spirit_stones, player_bag, town_wealth, town_warehouse, item_id, quantity)
	
	# 如果交易成功，更新GameState和建筑数据
	if result.success:
		# 更新玩家灵石
		GameState.player_data["spirit_stones"] = player_spirit_stones[0]
		
		# 更新玩家背包
		GameState.player_data.bag = player_bag[0]
		
		# 更新建筑数据
		_update_building_data(town_wealth[0], town_warehouse[0])
		
		# 刷新状态栏
		GameState.refresh_status_bar()
	
	return result

# 执行出售交易
func sell_item(item_id: int, quantity: int) -> Dictionary:
	var building_data = get_current_building_data()
	if building_data.is_empty():
		return {"success": false, "message": "无法获取建筑数据"}
	
	# 准备交易参数（使用数组引用以便修改）
	var player_spirit_stones = [GameState.get_spirit_stones()]
	var player_bag = [GameState.player_data.bag]
	var town_wealth = [building_data.get("wealth", 0)]
	var town_warehouse = [building_data.get("warehouse", [])]
	
	# 执行交易
	var result = trade_system.sell_item(player_spirit_stones, player_bag, town_wealth, town_warehouse, item_id, quantity)
	
	# 如果交易成功，更新GameState和建筑数据
	if result.success:
		# 更新玩家灵石
		GameState.player_data["spirit_stones"] = player_spirit_stones[0]
		
		# 更新玩家背包
		GameState.player_data.bag = player_bag[0]
		
		# 更新建筑数据
		_update_building_data(town_wealth[0], town_warehouse[0])
		
		# 刷新状态栏
		GameState.refresh_status_bar()
		
	return result

# 获取商店库存
func get_shop_inventory() -> Array:
	var building_data = get_current_building_data()
	var warehouse = building_data.get("warehouse", [])
	return trade_system.get_shop_inventory(warehouse)

# 获取玩家可出售的物品
func get_sellable_inventory() -> Array:
	return trade_system.get_sellable_inventory(GameState.player_data.bag)

# 获取物品价格信息
func get_item_prices(item_id: int) -> Dictionary:
	return {
		"buy_price": trade_system.get_buy_price(item_id),
		"sell_price": trade_system.get_sell_price(item_id)
	}

# 检查是否可以购买
func can_buy_item(item_id: int, quantity: int) -> bool:
	var building_data = get_current_building_data()
	var warehouse = building_data.get("warehouse", [])
	return trade_system.can_buy(GameState.get_spirit_stones(), warehouse, item_id, quantity)

# 检查是否可以出售
func can_sell_item(item_id: int, quantity: int) -> bool:
	var building_data = get_current_building_data()
	var wealth = building_data.get("wealth", 0)
	return trade_system.can_sell(GameState.player_data.bag, wealth, item_id, quantity)

# 更新建筑数据（财富和仓库）
func _update_building_data(new_wealth: int, new_warehouse: Array):
	# 更新GameState中的当前建筑数据
	GameState.current_building_data["wealth"] = new_wealth
	GameState.current_building_data["warehouse"] = new_warehouse.duplicate(true)
	
	# 更新全局建筑信息系统
	GameState.update_current_building_info({
		"wealth": new_wealth,
		"warehouse": new_warehouse.duplicate(true)
	})
	
	# 同时更新演变状态
	var building_id = GameState.current_building_data.get("id", 0)
	var position = GameState.current_building_data.get("exit_position", Vector2.ZERO)
	GameState.update_building_evolution_state(building_id, position, {
		"wealth": new_wealth,
		"warehouse": new_warehouse.duplicate(true)
	})

# 获取内部建筑数据（供查找使用）
func get_internal_building_data() -> Dictionary:
	return internal_building_data

# 重写setup方法确保数据正确存储
func setup(data: Dictionary):
	super.setup(data)
	# 确保内部建筑数据被正确存储
	internal_building_data = data 
