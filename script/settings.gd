# Settings.gd
extends Panel

var music_slider: HSlider
var sfx_slider: HSlider
var music_label: Label
var sfx_label: Label

func _ready():
	# 创建界面
	setup_ui()
	
	# 初始化滑块值
	update_sliders()

func setup_ui():
	# 创建主容器
	var vbox = VBoxContainer.new()
	vbox.set("theme_override_constants/separation", 20)
	vbox.position = Vector2(20, 20)
	add_child(vbox)
	
	# 标题
	var title = Label.new()
	title.text = "游戏设置"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)
	
	# 音频设置分组
	var audio_group = VBoxContainer.new()
	vbox.add_child(audio_group)
	
	var audio_title = Label.new()
	audio_title.text = "音频设置"
	audio_title.add_theme_font_size_override("font_size", 16)
	audio_group.add_child(audio_title)
	
	# 音乐音量设置
	var music_container = VBoxContainer.new()
	audio_group.add_child(music_container)
	
	music_label = Label.new()
	music_label.text = "背景音乐音量: 80%"
	music_container.add_child(music_label)
	
	music_slider = HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.1
	music_slider.custom_minimum_size = Vector2(200, 20)
	music_slider.value_changed.connect(_on_music_volume_changed)
	music_container.add_child(music_slider)
	
	# 音效音量设置
	var sfx_container = VBoxContainer.new()
	audio_group.add_child(sfx_container)
	
	sfx_label = Label.new()
	sfx_label.text = "音效音量: 80%"
	sfx_container.add_child(sfx_label)
	
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.1
	sfx_slider.custom_minimum_size = Vector2(200, 20)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	sfx_container.add_child(sfx_slider)
	
	# 按钮容器
	var button_container = HBoxContainer.new()
	button_container.set("theme_override_constants/separation", 10)
	vbox.add_child(button_container)
	
	# 关闭按钮
	var close_btn = Button.new()
	close_btn.text = "关闭"
	close_btn.pressed.connect(_on_close_pressed)
	button_container.add_child(close_btn)
	
	# 设置面板大小和位置
	custom_minimum_size = Vector2(300, 200)
	position = Vector2(100, 100)

func update_sliders():
	if AudioManager:
		music_slider.value = AudioManager.get_music_volume()
		sfx_slider.value = AudioManager.get_sfx_volume()
		_update_labels()

func _update_labels():
	music_label.text = "背景音乐音量: %d%%" % (music_slider.value * 100)
	sfx_label.text = "音效音量: %d%%" % (sfx_slider.value * 100)

func _on_music_volume_changed(value: float):
	if AudioManager:
		AudioManager.set_music_volume(value)
		_update_labels()

func _on_sfx_volume_changed(value: float):
	if AudioManager:
		AudioManager.set_sfx_volume(value)
		_update_labels()

func _on_close_pressed():
	visible = false 