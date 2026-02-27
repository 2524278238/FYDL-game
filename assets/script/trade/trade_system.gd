# TradeSystem.gd - 通用交易系统
extends Node

# 交易结果枚举
enum TradeResult {
	SUCCESS,           # 交易成功
	INSUFFICIENT_MONEY, # 灵石不足
	INSUFFICIENT_ITEMS, # 物品不足
	INVALID_ITEM,      # 无效物品
	INVALID_QUANTITY   # 无效数量
}

# 买入物品（玩家购买）
# player_spirit_stones: 玩家当前灵石数量（引用）
# player_bag: 玩家背包（引用）
# town_wealth: 城镇财富（引用）
# town_warehouse: 城镇仓库（引用）
# item_id: 要购买的物品ID
# quantity: 购买数量
func buy_item(player_spirit_stones: Array, player_bag: Array, town_wealth: Array, town_warehouse: Array, item_id: int, quantity: int) -> Dictionary:
	# 验证输入参数
	if quantity <= 0:
		return _create_trade_result(TradeResult.INVALID_QUANTITY, "购买数量必须大于0")
	
	# 获取物品模板
	var item_template = ItemTemplates.get_item_template(item_id)
	if item_template.is_empty():
		return _create_trade_result(TradeResult.INVALID_ITEM, "物品不存在")
	
	var item_name = item_template.get("name", "未知物品")
	var item_value = item_template.get("value", 0)
	var total_cost = item_value * quantity
	
	# 检查玩家灵石是否足够
	if player_spirit_stones[0] < total_cost:
		return _create_trade_result(TradeResult.INSUFFICIENT_MONEY, 
			"灵石不足。需要%d灵石，拥有%d灵石" % [total_cost, player_spirit_stones[0]])
	
	# 检查城镇仓库中是否有足够的物品
	var available_count = _get_item_count_in_inventory(town_warehouse[0], item_id)
	if available_count < quantity:
		return _create_trade_result(TradeResult.INSUFFICIENT_ITEMS, 
			"商店库存不足。需要%d个，库存%d个" % [quantity, available_count])
	
	# 执行交易
	# 扣除玩家灵石
	player_spirit_stones[0] -= total_cost
	
	# 增加城镇财富
	town_wealth[0] += total_cost
	
	# 从城镇仓库移除物品
	_remove_item_from_inventory(town_warehouse[0], item_id, quantity)
	
	# 添加物品到玩家背包
	_add_item_to_inventory(player_bag[0], item_id, quantity)
	
	var message = "购买成功！花费%d灵石购买了%d个%s" % [total_cost, quantity, item_name]
	return _create_trade_result(TradeResult.SUCCESS, message, {
		"item_id": item_id,
		"item_name": item_name,
		"quantity": quantity,
		"total_cost": total_cost
	})

# 卖出物品（玩家出售）
# player_spirit_stones: 玩家当前灵石数量（引用）
# player_bag: 玩家背包（引用）
# town_wealth: 城镇财富（引用）
# town_warehouse: 城镇仓库（引用）
# item_id: 要出售的物品ID
# quantity: 出售数量
func sell_item(player_spirit_stones: Array, player_bag: Array, town_wealth: Array, town_warehouse: Array, item_id: int, quantity: int) -> Dictionary:
	# 验证输入参数
	if quantity <= 0:
		return _create_trade_result(TradeResult.INVALID_QUANTITY, "出售数量必须大于0")
	
	# 获取物品模板
	var item_template = ItemTemplates.get_item_template(item_id)
	if item_template.is_empty():
		return _create_trade_result(TradeResult.INVALID_ITEM, "物品不存在")
	
	var item_name = item_template.get("name", "未知物品")
	var item_value = item_template.get("value", 0)
	# 出售价格通常为原价的70%
	var sell_price = int(item_value * 0.7)
	var total_income = sell_price * quantity
	
	# 检查玩家背包中是否有足够的物品
	var available_count = _get_item_count_in_inventory(player_bag[0], item_id)
	if available_count < quantity:
		return _create_trade_result(TradeResult.INSUFFICIENT_ITEMS, 
			"背包中物品不足。需要%d个，拥有%d个" % [quantity, available_count])
	
	# 检查城镇财富是否足够支付
	if town_wealth[0] < total_income:
		return _create_trade_result(TradeResult.INSUFFICIENT_MONEY, 
			"商店资金不足，无法收购。需要%d灵石，商店只有%d灵石" % [total_income, town_wealth[0]])
	
	# 执行交易
	# 增加玩家灵石
	player_spirit_stones[0] += total_income
	
	# 扣除城镇财富
	town_wealth[0] -= total_income
	
	# 从玩家背包移除物品
	_remove_item_from_inventory(player_bag[0], item_id, quantity)
	
	# 添加物品到城镇仓库
	_add_item_to_inventory(town_warehouse[0], item_id, quantity)
	
	var message = "出售成功！获得%d灵石，出售了%d个%s" % [total_income, quantity, item_name]
	return _create_trade_result(TradeResult.SUCCESS, message, {
		"item_id": item_id,
		"item_name": item_name,
		"quantity": quantity,
		"total_income": total_income,
		"sell_price": sell_price
	})

# 获取物品的购买价格
func get_buy_price(item_id: int) -> int:
	var item_template = ItemTemplates.get_item_template(item_id)
	return item_template.get("value", 0)

# 获取物品的出售价格（原价的70%）
func get_sell_price(item_id: int) -> int:
	var item_value = get_buy_price(item_id)
	return int(item_value * 0.7)

# 检查是否可以购买指定数量的物品
func can_buy(player_spirit_stones: int, town_warehouse: Array, item_id: int, quantity: int) -> bool:
	var item_value = get_buy_price(item_id)
	var total_cost = item_value * quantity
	var available_count = _get_item_count_in_inventory(town_warehouse, item_id)
	
	return player_spirit_stones >= total_cost and available_count >= quantity

# 检查是否可以出售指定数量的物品
func can_sell(player_bag: Array, town_wealth: int, item_id: int, quantity: int) -> bool:
	var sell_price = get_sell_price(item_id)
	var total_income = sell_price * quantity
	var available_count = _get_item_count_in_inventory(player_bag, item_id)
	
	return available_count >= quantity and town_wealth >= total_income

# 获取商店中可购买的物品列表（有库存的物品）
func get_shop_inventory(town_warehouse: Array) -> Array:
	var shop_items = []
	for item in town_warehouse:
		var item_id = item.get("item_id", 0)
		var count = item.get("count", 0)
		if count > 0:
			var item_template = ItemTemplates.get_item_template(item_id)
			if not item_template.is_empty():
				shop_items.append({
					"item_id": item_id,
					"name": item_template.get("name", ""),
					"count": count,
					"buy_price": get_buy_price(item_id),
					"sell_price": get_sell_price(item_id)
				})
	return shop_items

# 获取玩家可出售的物品列表
func get_sellable_inventory(player_bag: Array) -> Array:
	var sellable_items = []
	for item in player_bag:
		var item_id = item.get("item_id", 0)
		var count = item.get("count", 0)
		if count > 0:
			var item_template = ItemTemplates.get_item_template(item_id)
			if not item_template.is_empty():
				sellable_items.append({
					"item_id": item_id,
					"name": item_template.get("name", ""),
					"count": count,
					"buy_price": get_buy_price(item_id),
					"sell_price": get_sell_price(item_id)
				})
	return sellable_items

# === 内部辅助函数 ===

# 创建交易结果字典
func _create_trade_result(result: TradeResult, message: String, data: Dictionary = {}) -> Dictionary:
	return {
		"result": result,
		"message": message,
		"success": result == TradeResult.SUCCESS,
		"data": data
	}

# 获取背包/仓库中指定物品的数量
func _get_item_count_in_inventory(inventory: Array, item_id: int) -> int:
	for item in inventory:
		if item.get("item_id", 0) == item_id:
			return item.get("count", 0)
	return 0

# 从背包/仓库中移除物品
func _remove_item_from_inventory(inventory: Array, item_id: int, quantity: int) -> bool:
	for i in range(inventory.size()):
		var item = inventory[i]
		if item.get("item_id", 0) == item_id:
			var current_count = item.get("count", 0)
			if current_count >= quantity:
				item["count"] -= quantity
				if item["count"] <= 0:
					inventory.remove_at(i)
				return true
	return false

# 向背包/仓库中添加物品
func _add_item_to_inventory(inventory: Array, item_id: int, quantity: int):
	# 检查是否已有该物品
	for item in inventory:
		if item.get("item_id", 0) == item_id:
			item["count"] += quantity
			return
	
	# 没有该物品，添加新条目
	inventory.append({"item_id": item_id, "count": quantity}) 