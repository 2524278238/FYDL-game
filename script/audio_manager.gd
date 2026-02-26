# AudioManager.gd
extends Node

# 音频播放器节点
var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

# 音频资源路径
const AUDIO_PATHS = {
	# 背景音乐
	"start_screen_music": "res://assets/player/music/开始界面及角色加点.mp3",
	"main_scene_music": "res://assets/player/music/主场景2.mp3",
	
	# 音效
	"weapon_swing": "res://assets/player/music/近战挥舞音效.WAV",
	"weapon_hit": "res://assets/player/music/近战攻击命中音效1.ogg",
	"player_hurt": "res://assets/player/music/玩家受击音效.ogg",
	"ranged_fire": "res://assets/player/music/远程激发音效.wav",
	"ranged_hit": "res://assets/player/music/远程命中音效.ogg"
}

# 音量设置
var music_volume: float = 0.8
var sfx_volume: float = 0.8

func _ready():
	print("AudioManager 正在初始化...")
	# 创建音频播放器
	setup_audio_players()
	
	# 设置为自动加载单例
	name = "AudioManager"
	print("AudioManager 初始化完成")

func setup_audio_players():
	print("创建音频播放器...")
	# 创建背景音乐播放器
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.volume_db = linear_to_db(music_volume)
	music_player.autoplay = false
	music_player.stream_paused = false  # 确保没有暂停
	add_child(music_player)
	
	# 创建音效播放器
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SFXPlayer"
	sfx_player.volume_db = linear_to_db(sfx_volume)
	sfx_player.autoplay = false
	sfx_player.stream_paused = false  # 确保没有暂停
	add_child(sfx_player)
	print("音频播放器创建完成")
	print("音乐音量设置为: %.1f (%.1f dB)" % [music_volume, linear_to_db(music_volume)])
	print("音效音量设置为: %.1f (%.1f dB)" % [sfx_volume, linear_to_db(sfx_volume)])
	
	

# 播放背景音乐
func play_music(music_name: String, loop: bool = true):
	print("尝试播放音乐: %s" % music_name)
	
	if not AUDIO_PATHS.has(music_name):
		print("错误: 音乐文件不存在: ", music_name)
		return
	
	var audio_path = AUDIO_PATHS[music_name]
	print("音乐文件路径: %s" % audio_path)
	
	var audio_stream = load(audio_path)
	
	if audio_stream:
		print("音乐文件加载成功，类型: %s" % audio_stream.get_class())
		
		# 详细检查音频流属性
		if audio_stream is AudioStreamWAV:
			print("WAV文件详细信息:")
			print("  采样率: %d Hz" % audio_stream.mix_rate)
			print("  格式: %s" % audio_stream.format)
			print("  立体声: %s" % audio_stream.stereo)
			print("  数据长度: %d 字节" % audio_stream.data.size())
			print("  循环模式: %s" % audio_stream.loop_mode)
			
			# 检查数据是否有效
			if audio_stream.data.size() == 0:
				print("错误: WAV文件数据为空")
				return
		
		music_player.stream = audio_stream
		
		# 设置循环 - 在设置到播放器之前修改
		if audio_stream is AudioStreamOggVorbis:
			audio_stream.loop = loop
			print("设置OGG循环: %s" % loop)
		elif audio_stream is AudioStreamWAV:
			# 强制设置WAV循环模式
			if loop:
				audio_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			else:
				audio_stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
			print("设置WAV循环: %s (模式: %s)" % [loop, audio_stream.loop_mode])
		elif audio_stream is AudioStreamMP3:
			audio_stream.loop = loop
			print("设置MP3循环: %s" % loop)
		
		# 重新设置流到播放器（确保循环设置生效）
		music_player.stream = audio_stream
		
		# 确保播放器状态正确
		music_player.stream_paused = false
		print("播放器状态: volume_db=%.1f, stream_paused=%s" % [music_player.volume_db, music_player.stream_paused])
		
		music_player.play()
		print("音乐开始播放: %s (音量: %.1f dB)" % [music_name, music_player.volume_db])
		
		# 检查播放状态
		await get_tree().process_frame  # 等待一帧
		if music_player.playing:
			print("音乐播放状态: 正在播放")
		else:
			print("警告: 音乐未能开始播放")
			
			# 如果是主场景音乐播放失败，尝试备用方案
			if music_name == "main_scene_music":
				print("尝试备用方案: 播放开始界面音乐")
				music_player.stop()
				await get_tree().process_frame
				
				# 加载开始界面音乐作为备用
				var backup_path = AUDIO_PATHS["start_screen_music"]
				var backup_stream = load(backup_path)
				if backup_stream:
					music_player.stream = backup_stream
					if backup_stream is AudioStreamMP3:
						backup_stream.loop = loop
					music_player.play()
					await get_tree().process_frame
					if music_player.playing:
						print("备用音乐播放成功")
						return
				
			print("尝试重新播放原音乐...")
			music_player.stop()
			await get_tree().process_frame
			music_player.play()
			await get_tree().process_frame
			if music_player.playing:
				print("重新播放成功")
			else:
				print("重新播放失败")
		
		# 检查音频流状态
		if music_player.stream:
			print("音频流已设置，长度: %.2f 秒" % music_player.stream.get_length())
		else:
			print("错误: 音频流未设置")
	else:
		print("错误: 无法加载音乐文件: ", audio_path)

# 停止背景音乐
func stop_music():
	if music_player.playing:
		music_player.stop()

# 播放音效
func play_sfx(sfx_name: String):
	if not AUDIO_PATHS.has(sfx_name):
		print("音效文件不存在: ", sfx_name)
		return
	
	var audio_path = AUDIO_PATHS[sfx_name]
	var audio_stream = load(audio_path)
	
	if audio_stream:
		sfx_player.stream = audio_stream
		sfx_player.play()
		print("播放音效: ", sfx_name)
	else:
		print("无法加载音效文件: ", audio_path)

# 设置音乐音量 (0.0 到 1.0)
func set_music_volume(volume: float):
	music_volume = clamp(volume, 0.0, 1.0)
	music_player.volume_db = linear_to_db(music_volume)

# 设置音效音量 (0.0 到 1.0)
func set_sfx_volume(volume: float):
	sfx_volume = clamp(volume, 0.0, 1.0)
	sfx_player.volume_db = linear_to_db(sfx_volume)

# 获取音乐音量
func get_music_volume() -> float:
	return music_volume

# 获取音效音量
func get_sfx_volume() -> float:
	return sfx_volume

# 静音/取消静音音乐
func toggle_music_mute():
	music_player.stream_paused = !music_player.stream_paused

# 静音/取消静音音效
func toggle_sfx_mute():
	if sfx_volume > 0:
		set_sfx_volume(0.0)
	else:
		set_sfx_volume(0.7)

# 检查音乐是否正在播放
func is_music_playing() -> bool:
	return music_player.playing

# 淡入音乐
func fade_in_music(music_name: String, duration: float = 2.0):
	play_music(music_name)
	music_player.volume_db = linear_to_db(0.0)
	
	var tween = create_tween()
	tween.tween_method(set_music_volume, 0.0, music_volume, duration)

# 淡出音乐
func fade_out_music(duration: float = 2.0):
	if not music_player.playing:
		return
	
	var tween = create_tween()
	tween.tween_method(set_music_volume, music_volume, 0.0, duration)
	tween.tween_callback(stop_music) 
 
