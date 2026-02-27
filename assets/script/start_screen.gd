# StartScreen.gd
extends Control

# 设置窗口
var settings_window: Panel

func _ready():
	# 播放开始界面背景音乐
	if AudioManager:
		AudioManager.play_music("start_screen_music", true)
	else:
		print("警告: AudioManager 未找到")
	
	# 创建设置窗口
	setup_settings_window()
	
	# 1. 中心容器
	var center = CenterContainer.new()
	add_child(center)
	center.position=get_node("./Background").size/2.5
	# 2. 在 CenterContainer 里放 VBoxContainer
	var vbox = VBoxContainer.new()
	vbox.name = "ButtonContainer"
	vbox.set("custom_constants/separation", 20)
	vbox.custom_minimum_size = Vector2(200,260)
	center.add_child(vbox)
	
	# 3. 按钮配置（同上）
	var btn_cfg = {
		"StartButton":    {"text":"开始游戏",   "cb":"_on_start_pressed"},
		"LoadButton":     {"text":"读取存档",   "cb":"_on_load_pressed"},
		"SettingsButton": {"text":"设置",       "cb":"_on_settings_pressed"},
		"QuitButton":     {"text":"退出游戏",   "cb":"_on_quit_pressed"},
	}
	
		# 4. 循环创建按钮、设置样式、连接信号
	for name in btn_cfg.keys():
		var cfg = btn_cfg[name]
		var btn = Button.new()
		btn.name = name
		btn.text = cfg.text
		# 水平填满容器宽度
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		# 用 Callable(self, 方法名) 来包装回调
		var cb = Callable(self, cfg["cb"])
		btn.pressed.connect(cb)
		
		# 如果是读取存档按钮，检查是否有存档
		if name == "LoadButton":
			btn.disabled = not GameState.has_save()
		
		vbox.add_child(btn)

func setup_settings_window():
	# 创建设置窗口
	var settings_script = load("res://script/settings.gd")
	settings_window = Panel.new()
	settings_window.set_script(settings_script)
	settings_window.visible = false
	add_child(settings_window)

# --- 回调实现区 ---
func _on_start_pressed():
	print("开始游戏！进入角色创建场景。")
	# 开始新游戏时初始化
	GameState.start_new_game()
	get_tree().change_scene_to_file("res://scence//CharacterCreation.tscn")

func _on_load_pressed():
	print("读取存档…")
	if GameState.load_game():
		# 停止开始界面音乐
		if AudioManager:
			AudioManager.stop_music()
		# 直接进入主场景
		get_tree().change_scene_to_file("res://scence//MainScene.tscn")
	else:
		print("加载存档失败！")

func _on_settings_pressed():
	print("打开设置界面…")
	settings_window.visible = not settings_window.visible

func _on_quit_pressed():
	print("退出游戏！")
	get_tree().quit()
