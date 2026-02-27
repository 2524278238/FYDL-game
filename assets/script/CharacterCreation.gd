extends Control

const ATTRS = ["Str", "Agi", "Int", "Sta", "Cha"]
const MAX_TALENT = 10
const MAX_TRAIT  = 5

var rem_talent := MAX_TALENT
var rem_trait  := MAX_TRAIT

# 节点引用
@onready var gender_sel    : OptionButton    = $CenterContainer/VBoxContainer/GenderSelect/OptionButton
@onready var talent_lbl    : Label           = $CenterContainer/VBoxContainer/TalentLabel
@onready var trait_lbl     : Label           = $CenterContainer/VBoxContainer/TraitLabel
@onready var attrs_vbox    : VBoxContainer   = $CenterContainer/VBoxContainer/AttrsVBox
@onready var traits_vbox   : VBoxContainer   = $CenterContainer/VBoxContainer/TraitsVBox
@onready var main_vbox     : VBoxContainer = $CenterContainer/VBoxContainer

# SpinBox 和 CheckBox 的映射
var sb_map   := {"Str": SpinBox,"Agi": SpinBox,"Int": SpinBox,"Sta": SpinBox,"Cha": SpinBox}
var cb_map   := {}   # e.g. { "Brave": CheckBox, … }
var trait_costs := {
	"Brave": 1,    # 勇敢
	"Smart": 2,    # 聪慧
	"Cunning":2,   # 狡诈
	"Charming":1,  # 富有魅力
	# …… 如果还有其他特质
}

func _ready():
	
	# —— 性别选项填充 —— 
	gender_sel.add_item("男性")
	gender_sel.add_item("女性")
	# 如果想默认选中第一项： gender_sel.selected = 0

	# —— 绑定所有属性 SpinBox —— 
	for attr in ATTRS:
		var sb : SpinBox = attrs_vbox.get_node(attr).get_node(attr + "Spin")
		sb.min_value = 0
		sb.max_value = MAX_TALENT
		sb.step     = 1
		sb.value    = 0
		var cb = Callable(self, "_on_attr_changed").bind(attr)
		sb.connect("value_changed", cb)
		sb_map[attr] = sb

	_update_talent_label()
	# —— 绑定所有特质 CheckBox ——
	for t in trait_costs.keys():
		var cb : CheckBox = traits_vbox.get_node(t).get_node(t + "CB")
		cb.set_pressed(false)
		var sb = Callable(self, "_on_trait_toggled").bind(t)
		cb.connect("toggled",sb)
		cb_map[t] = cb

	_update_trait_label()
	# —— 1. 创建 Confirm 按钮 —— 
	var confirm_btn = Button.new()
	confirm_btn.name = "ConfirmButton"
	confirm_btn.text = "确认创建"
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# signal 连接
	confirm_btn.pressed.connect(Callable(self, "_on_confirm_pressed"))
	# 加到主 VBox 最后
	main_vbox.add_child(confirm_btn)

# 属性点 改变回调


func _on_attr_changed(new_val: float, attr: String) -> void:
	# 计算总分
	var total = 0
	for a in ATTRS:
		total += int(sb_map[a].value)
	if total > MAX_TALENT:
		# 超过时，撤销这次操作：把刚改动的 SpinBox 减去超出部分
		sb_map[attr].value = new_val - (total - MAX_TALENT)
		return
	rem_talent = MAX_TALENT - total
	_update_talent_label()

func _update_talent_label() -> void:
	talent_lbl.text = "天赋点：%d" % rem_talent


# 特质勾选回调
func _on_trait_toggled(pressed: bool, t: String) -> void:
	var cost = trait_costs[t]
	if pressed:
		if rem_trait >= cost:
			rem_trait -= cost
		else:
			# 点数不足，拒绝勾选
			cb_map[t].set_pressed(false)
			rem_trait-= cost
			_update_trait_label()
			return
	else:
		# 取消勾选，退回点数
		rem_trait += cost
	_update_trait_label()

func _update_trait_label() -> void:
	trait_lbl.text = "特质点：%d" % rem_trait
func _on_confirm_pressed() -> void:
	# 停止角色创建界面音乐
	if AudioManager:
		AudioManager.stop_music()
	
	# 2.1 收集数据
	GameState.player_data["gender"]=gender_sel.get_item_text(gender_sel.selected)
	GameState.player_data["traits"]=[]
	# 属性
	for attr in ATTRS:
		var sb = sb_map[attr]
		GameState.player_data[attr] = int(sb.value)
	# 特质
	for t in trait_costs.keys():
		if cb_map[t].is_pressed():
			GameState.player_data["traits"].append(t)
	# 2.2 存入全局单例
	#GameState.player_data = data
	# 打印验证
	print("角色创建数据：", GameState.player_data)
	# 2.3 切换到下一个场景
	get_tree().change_scene_to_file("res://scence//MainScene.tscn")
