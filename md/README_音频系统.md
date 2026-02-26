# 游戏音频系统说明

## 概述
本游戏实现了完整的音频系统，包括背景音乐和音效播放功能。音频系统通过全局单例`AudioManager`进行管理，支持音量控制、循环播放等功能。

## 系统架构

### AudioManager (全局单例)
- **位置**: `script/audio_manager.gd`
- **功能**: 统一管理所有音频播放
- **特性**: 
  - 双播放器设计（音乐和音效分离）
  - 音量控制
  - 淡入淡出效果
  - 循环播放支持

### 音频资源
所有音频文件存放在 `assets/music/` 目录下：

#### 背景音乐
- `开始界面及角色加点.mp3` - 开始界面背景音乐
- `主场景1.wav` - 主场景背景音乐

#### 音效
- `近战挥舞音效.WAV` - 武器挥舞音效
- `近战攻击命中音效1.ogg` - 攻击命中音效
- `玩家受击音效.ogg` - 玩家受伤音效

## 使用方法

### 播放背景音乐
```gdscript
# 播放并循环
AudioManager.play_music("start_screen_music", true)

# 停止音乐
AudioManager.stop_music()

# 淡入播放
AudioManager.fade_in_music("main_scene_music", 2.0)

# 淡出停止
AudioManager.fade_out_music(2.0)
```

### 播放音效
```gdscript
# 播放音效
AudioManager.play_sfx("weapon_swing")
AudioManager.play_sfx("weapon_hit")
AudioManager.play_sfx("player_hurt")
```

### 音量控制
```gdscript
# 设置音量 (0.0 到 1.0)
AudioManager.set_music_volume(0.5)
AudioManager.set_sfx_volume(0.7)

# 获取当前音量
var music_vol = AudioManager.get_music_volume()
var sfx_vol = AudioManager.get_sfx_volume()
```

## 设置界面

### Settings.gd
- **位置**: `script/settings.gd`
- **功能**: 提供游戏设置界面
- **特性**:
  - 音频音量调节
  - 实时音量预览
  - 可扩展的设置分组结构

### 界面组成
- **音频设置分组**:
  - 背景音乐音量滑块
  - 音效音量滑块
  - 实时音量显示

### 访问方式
- 开始界面：点击"设置"按钮
- 主场景：点击"设置"按钮

## 集成位置

### 开始界面 (start_screen.gd)
- 自动播放开始界面背景音乐
- 提供设置按钮访问音频设置

### 主场景 (main_scene.gd)
- 自动播放主场景背景音乐
- 提供设置按钮访问音频设置

### 玩家系统 (player.gd)
- 攻击时播放挥舞音效
- 命中敌人时播放命中音效
- 受伤时播放受击音效

## 技术特性

### 音频格式支持
- MP3: 背景音乐
- WAV: 背景音乐和音效
- OGG: 音效

### 循环播放
系统自动检测音频格式并设置适当的循环模式：
- AudioStreamOggVorbis: 使用 `loop` 属性
- AudioStreamWAV: 使用 `loop_mode` 属性
- AudioStreamMP3: 使用 `loop` 属性

### 音量管理
- 线性音量值 (0.0-1.0) 自动转换为分贝值
- 独立的音乐和音效音量控制
- 实时音量调节支持

## 扩展说明

### 添加新音频
1. 将音频文件放入 `assets/music/` 目录
2. 在 `AudioManager.AUDIO_PATHS` 中添加路径映射
3. 使用 `AudioManager.play_music()` 或 `AudioManager.play_sfx()` 播放

### 添加新设置
在 `Settings.gd` 中的 `setup_ui()` 函数中添加新的设置分组和控件。

## 项目配置

### AutoLoad 设置
在 `project.godot` 中配置：
```
[autoload]
AudioManager="*res://script/audio_manager.gd"
```

确保AudioManager在其他需要使用音频的autoload之前加载。 