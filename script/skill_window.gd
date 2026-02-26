# skill_window.gd
extends Panel

var skill_list_container: VBoxContainer
var skill_info_container: VBoxContainer
var hotkey_area: HBoxContainer
var close_button: Button
var skill_buttons_container: VBoxContainer  # 添加直接引用

var selected_skill_id: int = 0

func _ready():
	print("技能窗口初始化...")
	
	# 获取基础节点
	skill_list_container = get_node("MainContainer/Content/SkillList")
	skill_info_container = get_node("MainContainer/Content/SkillInfo")
	hotkey_area = get_node("MainContainer/HotkeyArea")
	close_button = get_node("MainContainer/CloseBtn")
	
	print("基础节点获取完成")
	
	# 设置技能列表
	setup_skill_list()
	
	# 设置技能信息区域
	setup_skill_info()
	
	# 设置快捷键区域
	setup_hotkey_area()
	
	# 连接关闭按钮
	close_button.pressed.connect(_on_close_pressed)
	
	print("技能窗口初始化完成")

func setup_skill_list():
	# 添加标题
	var title = Label.new()
	title.text = "已学技能"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_list_container.add_child(title)
	
	# 添加滚动容器
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skill_list_container.add_child(scroll)
	
	# 技能列表
	skill_buttons_container = VBoxContainer.new()
	skill_buttons_container.name = "SkillButtons"
	scroll.add_child(skill_buttons_container)
	
	print("技能列表容器创建完成")

func setup_skill_info():
	# 添加标题
	var title = Label.new()
	title.text = "技能信息"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_info_container.add_child(title)
	
	# 技能名称
	var name_label = Label.new()
	name_label.name = "NameLabel"
	name_label.text = "选择一个技能查看详情"
	skill_info_container.add_child(name_label)
	
	# 技能描述
	var desc_label = Label.new()
	desc_label.name = "DescLabel"
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_info_container.add_child(desc_label)
	
	# 消耗
	var cost_label = Label.new()
	cost_label.name = "CostLabel"
	skill_info_container.add_child(cost_label)
	
	# 冷却
	var cooldown_label = Label.new()
	cooldown_label.name = "CooldownLabel"
	skill_info_container.add_child(cooldown_label)

func setup_hotkey_area():
	# 添加标题
	var title = Label.new()
	title.text = "快捷键 (右键绑定，左键使用)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# 插入到快捷键区域前面
	var main_container = get_node("MainContainer")
	var hotkey_index = hotkey_area.get_index()
	main_container.add_child(title)
	main_container.move_child(title, hotkey_index)
	
	# 创建5个快捷键按钮
	var hotkey_names = ["T", "Y", "U", "I", "O"]
	for i in range(5):
		var container = VBoxContainer.new()
		
		var label = Label.new()
		label.text = hotkey_names[i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		container.add_child(label)
		
		var button = Button.new()
		button.text = "未绑定"
		button.custom_minimum_size = Vector2(80, 60)
		button.name = "Hotkey" + str(i + 1)
		container.add_child(button)
		
		hotkey_area.add_child(container)

func show_skill_window():
	print("显示技能窗口")
	refresh_skill_list()
	refresh_hotkey_display()
	visible = true

func refresh_skill_list():
	if not skill_buttons_container:
		print("技能按钮容器未初始化")
		return
	
	print("刷新技能列表，容器: ", skill_buttons_container.name)
	
	# 清空现有按钮
	for child in skill_buttons_container.get_children():
		child.queue_free()
	
	var learned_skills = GameState.player_data.get("learned_skills", [])
	print("已学技能: ", learned_skills)
	
	if learned_skills.is_empty():
		var label = Label.new()
		label.text = "尚未学会任何技能"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skill_buttons_container.add_child(label)
		print("添加了无技能提示")
		return
	
	for skill_id in learned_skills:
		var skill_template = SkillTemplates.get_skill_template(skill_id)
		if skill_template.is_empty():
			continue
		
		var button = Button.new()
		button.text = skill_template.get("name", "未知技能")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		# 显示冷却状态
		if SkillSystem.is_skill_on_cooldown(skill_id):
			var remaining = SkillSystem.get_skill_cooldown_remaining(skill_id)
			button.text += " (冷却中: %.1fs)" % remaining
			button.modulate = Color.GRAY
		else:
			button.modulate = Color.WHITE
		
		button.pressed.connect(_on_skill_selected.bind(skill_id))
		skill_buttons_container.add_child(button)
		print("添加技能按钮: ", button.text)

func _on_skill_selected(skill_id: int):
	print("选择技能: ", skill_id)
	selected_skill_id = skill_id
	show_skill_info(skill_id)

func show_skill_info(skill_id: int):
	print("开始显示技能信息，技能ID: ", skill_id)
	
	var skill_template = SkillTemplates.get_skill_template(skill_id)
	if skill_template.is_empty():
		print("错误：技能模板为空")
		return
	
	print("技能模板获取成功: ", skill_template)
	
	# 检查技能信息容器
	if not skill_info_container:
		print("错误：skill_info_container 为空")
		return
	
	print("技能信息容器子节点数量: ", skill_info_container.get_child_count())
	
	# 尝试获取各个标签节点
	var name_label = skill_info_container.get_node_or_null("NameLabel")
	var desc_label = skill_info_container.get_node_or_null("DescLabel")
	var cost_label = skill_info_container.get_node_or_null("CostLabel")
	var cooldown_label = skill_info_container.get_node_or_null("CooldownLabel")
	
	print("标签节点状态:")
	print("  NameLabel: ", name_label != null)
	print("  DescLabel: ", desc_label != null)
	print("  CostLabel: ", cost_label != null)
	print("  CooldownLabel: ", cooldown_label != null)
	
	if not name_label:
		print("错误：找不到NameLabel节点")
		return
	
	name_label.text = "技能名称: " + skill_template.get("name", "")
	print("设置技能名称: ", name_label.text)
	
	if desc_label:
		desc_label.text = "描述: " + skill_template.get("description", "")
		print("设置技能描述: ", desc_label.text)
	
	if cost_label:
		var cost = SkillTemplates.get_skill_cost(skill_id)
		var cost_text = "消耗: "
		if cost.value > 0:
			cost_text += "%d %s" % [cost.value, get_resource_name(cost.type)]
		else:
			cost_text += "无"
		cost_label.text = cost_text
		print("设置技能消耗: ", cost_label.text)
	
	if cooldown_label:
		var cooldown = SkillTemplates.get_skill_cooldown(skill_id)
		cooldown_label.text = "冷却时间: %.1f秒" % cooldown
		print("设置冷却时间: ", cooldown_label.text)
	
	print("技能信息显示完成")

func get_resource_name(type: String) -> String:
	match type:
		"HP": return "生命值"
		"LL": return "灵力"
		"NL": return "内力"
		_: return type

func refresh_hotkey_display():
	var hotkeys = GameState.player_data.get("skill_hotkeys", {})
	
	for i in range(5):
		if i >= hotkey_area.get_child_count():
			continue
			
		var container = hotkey_area.get_child(i)
		if container.get_child_count() < 2:
			continue
			
		var button = container.get_child(1)
		var hotkey_id = i + 1
		var skill_id = hotkeys.get(hotkey_id, 0)
		
		if skill_id == 0:
			button.text = "未绑定"
			button.modulate = Color.GRAY
		else:
			var skill_name = SkillTemplates.get_skill_name(skill_id)
			button.text = skill_name
			
			if SkillSystem.is_skill_on_cooldown(skill_id):
				button.modulate = Color.GRAY
			else:
				button.modulate = Color.WHITE
		
		# 重新连接信号（避免重复）
		if button.pressed.get_connections().is_empty():
			button.pressed.connect(_on_hotkey_pressed.bind(hotkey_id))
		if button.gui_input.get_connections().is_empty():
			button.gui_input.connect(_on_hotkey_input.bind(hotkey_id))

func _on_hotkey_pressed(hotkey_id: int):
	# 左键使用技能
	var player = get_node_or_null("/root/MainScene/Player")
	if player and player.has_method("use_skill_hotkey"):
		player.use_skill_hotkey(hotkey_id)

func _on_hotkey_input(event: InputEvent, hotkey_id: int):
	# 右键绑定技能
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		bind_skill_to_hotkey(hotkey_id)

func bind_skill_to_hotkey(hotkey_id: int):
	if selected_skill_id == 0:
		print("请先选择一个技能")
		return
	
	GameState.player_data.skill_hotkeys[hotkey_id] = selected_skill_id
	
	var skill_name = SkillTemplates.get_skill_name(selected_skill_id)
	var hotkey_names = ["T", "Y", "U", "I", "O"]
	print("快捷键 %s 绑定了技能：%s" % [hotkey_names[hotkey_id-1], skill_name])
	
	refresh_hotkey_display()

func _on_close_pressed():
	visible = false

func _process(_delta):
	if visible:
		# 只更新快捷键显示（因为涉及冷却状态），不要频繁刷新技能列表
		if Engine.get_process_frames() % 6 == 0:
			refresh_hotkey_display()
			# 只在技能冷却状态可能改变时更新技能列表的显示状态
			update_skill_cooldown_display()

func update_skill_cooldown_display():
	if not skill_buttons_container:
		return
	
	var learned_skills = GameState.player_data.get("learned_skills", [])
	var button_index = 0
	
	for skill_id in learned_skills:
		if button_index >= skill_buttons_container.get_child_count():
			break
			
		var child = skill_buttons_container.get_child(button_index)
		if child is Button:
			var button = child as Button
			var skill_template = SkillTemplates.get_skill_template(skill_id)
			if not skill_template.is_empty():
				var base_text = skill_template.get("name", "未知技能")
				
				# 只更新冷却状态显示，不重新创建按钮
				if SkillSystem.is_skill_on_cooldown(skill_id):
					var remaining = SkillSystem.get_skill_cooldown_remaining(skill_id)
					button.text = base_text + " (冷却中: %.1fs)" % remaining
					button.modulate = Color.GRAY
				else:
					button.text = base_text
					button.modulate = Color.WHITE
		
		button_index += 1 
 
