extends Panel

# 基础属性标签映射
const BASE_ATTRIBUTES = {
	"膂力": "Str",
	"敏捷": "Agi",
	"智慧": "Int",
	"根骨": "Sta",
	"魅力": "Cha"
}

# 战斗属性标签映射
const COMBAT_ATTRIBUTES = {
	"生命值": ["HP", "HPmax"],
	"灵力": ["LL", "LLmax"],
	"内力": ["NL", "NLmax"],
	"攻击力": ["attack"],
	"防御力": ["defense"],
	"暴击率": ["bj"],
	"命中率": ["mz"],
	"暴击倍率": ["bs"],
	"闪避率": ["sb"]
}

# 存储属性值标签的引用
var base_value_labels = {}
var combat_value_labels = {}

func _ready():
	# 创建一个垂直布局容器
	var vbox = VBoxContainer.new()
	vbox.set("theme_override_constants/separation", 10)
	vbox.position = Vector2(10, 10)
	add_child(vbox)
	
	# 添加标题
	var title = Label.new()
	title.text = "角色属性"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)
	
	# 创建水平布局容器用于左右排列两个属性类别
	var hbox = HBoxContainer.new()
	hbox.set("theme_override_constants/separation", 20)
	vbox.add_child(hbox)
	
	# 左侧：基础属性部分
	var base_section = VBoxContainer.new()
	hbox.add_child(base_section)
	
	# 添加基础属性标题
	var base_title = Label.new()
	base_title.text = "基础属性"
	base_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base_title.add_theme_font_size_override("font_size", 16)
	base_section.add_child(base_title)
	
	# 添加基础属性
	for label in BASE_ATTRIBUTES:
		var attr_hbox = HBoxContainer.new()
		attr_hbox.set("theme_override_constants/separation", 10)
		base_section.add_child(attr_hbox)
		
		var name_label = Label.new()
		name_label.text = label + ":"
		name_label.custom_minimum_size = Vector2(60, 0)
		attr_hbox.add_child(name_label)
		
		var value_label = Label.new()
		value_label.custom_minimum_size = Vector2(60, 0)
		attr_hbox.add_child(value_label)
		
		# 存储标签引用
		base_value_labels[label] = value_label
	
	# 右侧：战斗属性部分
	var combat_section = VBoxContainer.new()
	hbox.add_child(combat_section)
	
	# 添加战斗属性标题
	var combat_title = Label.new()
	combat_title.text = "战斗属性"
	combat_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combat_title.add_theme_font_size_override("font_size", 16)
	combat_section.add_child(combat_title)
	
	# 添加战斗属性
	for label in COMBAT_ATTRIBUTES:
		var attr_hbox = HBoxContainer.new()
		attr_hbox.set("theme_override_constants/separation", 10)
		combat_section.add_child(attr_hbox)
		
		var name_label = Label.new()
		name_label.text = label + ":"
		name_label.custom_minimum_size = Vector2(80, 0)
		attr_hbox.add_child(name_label)
		
		var value_label = Label.new()
		value_label.custom_minimum_size = Vector2(100, 0)
		attr_hbox.add_child(value_label)
		
		# 存储标签引用
		combat_value_labels[label] = value_label
	
	# 添加关闭按钮
	var close_btn = Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(60, 30)
	close_btn.pressed.connect(_on_close_pressed)
	vbox.add_child(close_btn)
	
	# 设置面板大小和位置
	custom_minimum_size = Vector2(400, 400)  # 调整宽度以适应横向布局
	position = Vector2(50, 50)
	
	# 初始更新属性值
	update_attributes()

# 更新属性显示
func update_attributes():
	print("正在更新属性值...")
	
	# 获取装备总加成
	var equipment_bonuses = GameState.get_total_equipment_attributes()
	
	# 更新基础属性
	for label in BASE_ATTRIBUTES:
		var value_label = base_value_labels[label]
		if value_label:
			var key = BASE_ATTRIBUTES[label]
			var current_value = GameState.player_data[key]
			var equipment_bonus = equipment_bonuses.get(key, 0)
			
			# 只显示最终数值
			value_label.text = str(current_value)
			
			# 如果有装备加成，用绿色显示
			if equipment_bonus != 0:
				value_label.add_theme_color_override("font_color", Color(0.8, 1, 0.8))  # 浅绿色表示有装备加成
			else:
				value_label.remove_theme_color_override("font_color")  # 恢复默认颜色
			
			print("设置基础属性 %s: %s" % [label, value_label.text])
	
	# 更新战斗属性
	for label in COMBAT_ATTRIBUTES:
		var value_label = combat_value_labels[label]
		if value_label:
			var keys = COMBAT_ATTRIBUTES[label]
			var text = ""
			
			if keys.size() == 2:  # 如果是有最大值的属性
				var current = GameState.player_data[keys[0]]
				var max_val = GameState.player_data[keys[1]]
				
				# 只显示最终数值
				text = str(current) + " / " + str(max_val)
				
				# 检查最大值是否有装备加成
				var max_equipment_bonus = equipment_bonuses.get(keys[1], 0)
				if max_equipment_bonus != 0:
					value_label.add_theme_color_override("font_color", Color(0.8, 1, 0.8))  # 浅绿色表示有装备加成
				else:
					# 设置生命值颜色（只在没有装备加成时应用默认颜色逻辑）
					if keys[0] == "HP":
						var health_percent = float(current) / float(max_val)
						if health_percent <= 0.3:
							value_label.add_theme_color_override("font_color", Color(1, 0, 0))  # 红色
						elif health_percent <= 0.6:
							value_label.add_theme_color_override("font_color", Color(1, 1, 0))  # 黄色
						else:
							value_label.add_theme_color_override("font_color", Color(0, 1, 0))  # 绿色
					else:
						value_label.remove_theme_color_override("font_color")
			else:  # 单一数值的属性
				var current_value = GameState.player_data[keys[0]]
				var equipment_bonus = equipment_bonuses.get(keys[0], 0)
				
				# 对于百分比类型的属性，添加百分号
				if keys[0] in ["bj", "mz", "sb"]:
					text = str(current_value) + "%"
				else:
					text = str(current_value)
				
				# 如果有装备加成，用绿色显示
				if equipment_bonus != 0:
					value_label.add_theme_color_override("font_color", Color(0.8, 1, 0.8))  # 浅绿色表示有装备加成
				else:
					value_label.remove_theme_color_override("font_color")  # 恢复默认颜色
			
			value_label.text = text
			print("设置战斗属性 %s: %s" % [label, value_label.text])

func _on_close_pressed():
	visible = false

# 当窗口变为可见时更新属性
func _notification(what):
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		update_attributes() 
 
