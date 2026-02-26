# shop_ui.gd - 商店交易界面脚本
extends Control

# UI节点引用
@onready var shop_panel = $ShopPanel
@onready var tab_container = $ShopPanel/VBoxContainer/TabContainer
@onready var buy_tab = $ShopPanel/VBoxContainer/TabContainer/购买
@onready var sell_tab = $ShopPanel/VBoxContainer/TabContainer/出售
@onready var buy_item_list = $ShopPanel/VBoxContainer/TabContainer/购买/VBoxContainer/ScrollContainer/BuyItemList
@onready var sell_item_list = $ShopPanel/VBoxContainer/TabContainer/出售/VBoxContainer/ScrollContainer/SellItemList
@onready var player_money_label = $ShopPanel/VBoxContainer/HBoxContainer/PlayerMoneyLabel
@onready var shop_money_label = $ShopPanel/VBoxContainer/HBoxContainer/ShopMoneyLabel
@onready var close_button = $ShopPanel/VBoxContainer/ButtonContainer/CloseButton
@onready var message_label = $ShopPanel/VBoxContainer/MessageLabel

# 当前商店引用
var current_shop: Node = null

# 交易消息显示计时器
var message_timer: float = 0.0
const MESSAGE_DISPLAY_TIME: float = 3.0

func _ready():
	# 初始隐藏
	visible = false
	
	# 连接关闭按钮
	close_button.pressed.connect(_on_close_pressed)
	
	print("商店UI初始化完成")

func _process(delta):
	# 处理消息显示计时器
	if message_timer > 0:
		message_timer -= delta
		if message_timer <= 0:
			message_label.text = ""

# 显示商店界面
func show_shop(shop: Node):
	if not shop:
		print("错误: 无效的商店节点")
		return
	
	current_shop = shop
	
	# 更新界面
	refresh_ui()
	
	# 显示面板
	visible = true
	print("显示商店界面")

# 隐藏商店界面
func hide_shop():
	visible = false
	current_shop = null
	print("隐藏商店界面")

# 刷新界面
func refresh_ui():
	if not current_shop:
		return
	
	# 更新金钱显示
	player_money_label.text = "玩家灵石: %d" % GameState.get_spirit_stones()
	var building_data = current_shop.get_current_building_data()
	shop_money_label.text = "商店资金: %d" % building_data.get("wealth", 0)
	
	# 刷新商品列表
	refresh_buy_list()
	refresh_sell_list()

# 刷新购买列表
func refresh_buy_list():
	# 清除现有列表
	for child in buy_item_list.get_children():
		child.queue_free()
	
	# 获取商店库存
	var shop_inventory = current_shop.get_shop_inventory()
	
	if shop_inventory.is_empty():
		var no_items_label = Label.new()
		no_items_label.text = "商店暂无商品"
		no_items_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		buy_item_list.add_child(no_items_label)
		return
	
	# 为每个商品创建UI元素
	for item_data in shop_inventory:
		var item_container = create_buy_item_ui(item_data)
		buy_item_list.add_child(item_container)

# 刷新出售列表
func refresh_sell_list():
	# 清除现有列表
	for child in sell_item_list.get_children():
		child.queue_free()
	
	# 获取玩家可出售的物品
	var sellable_inventory = current_shop.get_sellable_inventory()
	
	if sellable_inventory.is_empty():
		var no_items_label = Label.new()
		no_items_label.text = "背包中暂无可出售物品"
		no_items_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sell_item_list.add_child(no_items_label)
		return
	
	# 为每个物品创建UI元素
	for item_data in sellable_inventory:
		var item_container = create_sell_item_ui(item_data)
		sell_item_list.add_child(item_container)

# 创建购买物品的UI元素
func create_buy_item_ui(item_data: Dictionary) -> Control:
	var container = HBoxContainer.new()
	
	# 物品名称
	var name_label = Label.new()
	name_label.text = item_data.get("name", "")
	name_label.custom_minimum_size.x = 100
	container.add_child(name_label)
	
	# 库存数量
	var count_label = Label.new()
	count_label.text = "库存: %d" % item_data.get("count", 0)
	count_label.custom_minimum_size.x = 80
	container.add_child(count_label)
	
	# 价格
	var price_label = Label.new()
	price_label.text = "价格: %d" % item_data.get("buy_price", 0)
	price_label.custom_minimum_size.x = 80
	container.add_child(price_label)
	
	# 数量输入
	var quantity_spinbox = SpinBox.new()
	quantity_spinbox.min_value = 1
	quantity_spinbox.max_value = item_data.get("count", 1)
	quantity_spinbox.value = 1
	quantity_spinbox.custom_minimum_size.x = 60
	container.add_child(quantity_spinbox)
	
	# 购买按钮
	var buy_button = Button.new()
	buy_button.text = "购买"
	buy_button.pressed.connect(_on_buy_item.bind(item_data.get("item_id", 0), quantity_spinbox))
	container.add_child(buy_button)
	
	return container

# 创建出售物品的UI元素
func create_sell_item_ui(item_data: Dictionary) -> Control:
	var container = HBoxContainer.new()
	
	# 物品名称
	var name_label = Label.new()
	name_label.text = item_data.get("name", "")
	name_label.custom_minimum_size.x = 100
	container.add_child(name_label)
	
	# 拥有数量
	var count_label = Label.new()
	count_label.text = "拥有: %d" % item_data.get("count", 0)
	count_label.custom_minimum_size.x = 80
	container.add_child(count_label)
	
	# 出售价格
	var price_label = Label.new()
	price_label.text = "售价: %d" % item_data.get("sell_price", 0)
	price_label.custom_minimum_size.x = 80
	container.add_child(price_label)
	
	# 数量输入
	var quantity_spinbox = SpinBox.new()
	quantity_spinbox.min_value = 1
	quantity_spinbox.max_value = item_data.get("count", 1)
	quantity_spinbox.value = 1
	quantity_spinbox.custom_minimum_size.x = 60
	container.add_child(quantity_spinbox)
	
	# 出售按钮
	var sell_button = Button.new()
	sell_button.text = "出售"
	sell_button.pressed.connect(_on_sell_item.bind(item_data.get("item_id", 0), quantity_spinbox))
	container.add_child(sell_button)
	
	return container

# 处理购买物品
func _on_buy_item(item_id: int, quantity_spinbox: SpinBox):
	var quantity = int(quantity_spinbox.value)
	
	if not current_shop:
		show_message("错误: 商店未连接")
		return
	
	# 执行交易
	var result = current_shop.buy_item(item_id, quantity)
	
	# 显示结果消息
	show_message(result.message)
	
	# 如果交易成功，刷新界面
	if result.success:
		refresh_ui()

# 处理出售物品
func _on_sell_item(item_id: int, quantity_spinbox: SpinBox):
	var quantity = int(quantity_spinbox.value)
	
	if not current_shop:
		show_message("错误: 商店未连接")
		return
	
	# 执行交易
	var result = current_shop.sell_item(item_id, quantity)
	
	# 显示结果消息
	show_message(result.message)
	
	# 如果交易成功，刷新界面
	if result.success:
		refresh_ui()

# 显示消息
func show_message(message: String):
	message_label.text = message
	message_timer = MESSAGE_DISPLAY_TIME
	print("商店消息: %s" % message)

# 关闭按钮事件
func _on_close_pressed():
	hide_shop()

# 处理ESC键关闭
func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		hide_shop() 