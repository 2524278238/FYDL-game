# 主场景音乐播放修复

## 问题描述
主场景没有播放对应的背景音乐。

## 问题原因
1. **音乐冲突**: 开始界面的音乐在切换场景时没有停止，导致主场景音乐无法播放
2. **音量设置**: 默认音量可能过低
3. **场景切换**: 各个场景之间的音乐切换没有正确处理

## 修复方案

### 1. 场景音乐管理
- **开始界面**: 在切换场景前停止音乐
- **角色创建**: 播放开始界面音乐，切换场景前停止
- **主场景**: 先停止之前的音乐，再播放主场景音乐

### 2. 音量优化
- 将默认音乐音量从 0.5 提升到 0.8
- 将默认音效音量从 0.7 提升到 0.8
- 更新设置界面的默认显示值

### 3. 调试增强
- 添加详细的音频播放日志
- 添加音频设备检查
- 添加播放状态验证
- 添加音频流状态检查

## 修改的文件

### script/main_scene.gd
```gdscript
# 停止之前的音乐，播放主场景背景音乐
if AudioManager:
    AudioManager.stop_music()  # 先停止之前的音乐
    AudioManager.play_music("main_scene_music", true)
    print("主场景音乐开始播放")
```

### script/start_screen.gd
```gdscript
# 在切换场景前停止音乐
func _on_start_pressed():
    if AudioManager:
        AudioManager.stop_music()
    # ... 切换场景

func _on_load_pressed():
    if GameState.load_game():
        if AudioManager:
            AudioManager.stop_music()
        # ... 切换场景
```

### script/CharacterCreation.gd
```gdscript
func _ready():
    # 播放开始界面背景音乐
    if AudioManager:
        AudioManager.play_music("start_screen_music", true)

func _on_confirm_pressed():
    # 停止音乐
    if AudioManager:
        AudioManager.stop_music()
    # ... 切换场景
```

### script/audio_manager.gd
- 提升默认音量到 0.8
- 添加详细的调试日志
- 添加音频设备检查
- 添加播放状态验证

### script/settings.gd
- 更新默认音量显示文本

## 音乐播放流程

1. **开始界面**: 播放 `start_screen_music`
2. **角色创建**: 继续播放 `start_screen_music`
3. **主场景**: 停止之前音乐，播放 `main_scene_music`

## 验证方法

运行游戏后检查控制台输出：
- AudioManager 初始化信息
- 音频设备信息
- 音乐播放状态
- 音频流信息

## 注意事项

- 确保音频文件存在于 `assets/music/` 目录
- 检查系统音频设备是否正常
- 确认游戏音量设置不为静音 