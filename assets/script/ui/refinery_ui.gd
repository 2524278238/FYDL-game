# refinery_ui.gd
extends Control

# 选型结果存储
var refinery_selection = {
	"weapon_type": "",     # 器型
	"function": "",        # 功能
	"methods": []          # 炼制手法（数组，可多选）
}

# UI节点引用
@onready var weapon_type_checkboxes = {
	"主武器-近战": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/MainWeaponMelee,
	"主武器-远程": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/MainWeaponRanged,
	"副武器-近战": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/SubWeaponMelee,
	"副武器-远程": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/SubWeaponRanged,
	"头盔": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/ArmorHelmet,
	"身甲": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/ArmorBody,
	"鞋子": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/ArmorShoes,
	"法宝": $Panel/ScrollContainer/VBoxContainer/WeaponTypeSection/WeaponTypeGrid/Artifact
}

@onready var function_checkboxes = {
	"攻击型": $Panel/ScrollContainer/VBoxContainer/FunctionSection/FunctionGrid/FunctionAttack,
	"防御型": $Panel/ScrollContainer/VBoxContainer/FunctionSection/FunctionGrid/FunctionDefense,
	"辅助型": $Panel/ScrollContainer/VBoxContainer/FunctionSection/FunctionGrid/FunctionAssist
}

@onready var method_checkboxes = {
	"灵力炼制": $Panel/ScrollContainer/VBoxContainer/MethodSection/MethodGrid/MethodSpirit,
	"内力炼制": $Panel/ScrollContainer/VBoxContainer/MethodSection/MethodGrid/MethodInner,
	"科技炼制": $Panel/ScrollContainer/VBoxContainer/MethodSection/MethodGrid/MethodTech
}

# 预加载选材UI
var material_ui_scene = preload("res://scence/ui/refinery_material_ui.tscn")

func _ready():
	# 连接器型选择改变信号，当选择法宝时自动调整功能选项
	for checkbox in weapon_type_checkboxes.values():
		checkbox.toggled.connect(_on_weapon_type_changed)

func _on_weapon_type_changed(button_pressed: bool):
	# 检查是否选择了法宝
	var is_artifact_selected = weapon_type_checkboxes["法宝"].button_pressed
	
	# 功能选择只对法宝启用
	for checkbox in function_checkboxes.values():
		checkbox.disabled = not is_artifact_selected
		# 如果选择的不是法宝，确保功能选择被清空
		if not is_artifact_selected:
			checkbox.button_pressed = false

func _on_confirm_button_pressed():
	# 收集选型信息
	if not _collect_selection():
		return
	
	# 验证选择的有效性
	if not _validate_selection():
		return
		
	print("选型完成:")
	print("  器型: ", refinery_selection.weapon_type)
	print("  功能: ", refinery_selection.function)
	print("  炼制手法: ", refinery_selection.methods)
	
	# TODO: 进入下一步骤（选材）
	_proceed_to_material_selection()

func _collect_selection() -> bool:
	# 收集器型选择
	refinery_selection.weapon_type = ""
	for type_name in weapon_type_checkboxes:
		if weapon_type_checkboxes[type_name].button_pressed:
			refinery_selection.weapon_type = type_name
			break
	
	# 收集功能选择
	refinery_selection.function = ""
	for func_name in function_checkboxes:
		if function_checkboxes[func_name].button_pressed:
			refinery_selection.function = func_name
			break
	
	# 收集炼制手法选择
	refinery_selection.methods.clear()
	for method_name in method_checkboxes:
		if method_checkboxes[method_name].button_pressed:
			refinery_selection.methods.append(method_name)
	
	return true

func _validate_selection() -> bool:
	# 验证器型选择
	if refinery_selection.weapon_type.is_empty():
		_show_error("请选择器型！")
		return false
	
	# 验证功能选择（法宝除外）
	if refinery_selection.weapon_type != "法宝" and refinery_selection.function.is_empty():
		_show_error("请选择功能类型！")
		return false
	
	# 验证炼制手法选择
	if refinery_selection.methods.is_empty():
		_show_error("请至少选择一种炼制手法！")
		return false
	
	return true

func _show_error(message: String):
	# 简单的错误提示，后期可以用更好的UI
	print("错误: ", message)
	# TODO: 显示错误对话框

func _proceed_to_material_selection():
	# 隐藏选型界面
	self.visible = false
	
	# 创建并显示选材界面
	var material_ui = material_ui_scene.instantiate()
	# 将选型数据传递给选材界面
	material_ui.set_selection_data(refinery_selection)
	
	# 连接返回信号，以便能重新显示选型界面
	material_ui.back_to_selection.connect(_on_back_to_selection)
	
	# 将选材UI添加到父节点，使其与选型UI处于同一层级
	get_parent().add_child(material_ui)
	
	print("切换到选材界面...")

func _on_back_to_selection():
	# 当从选材界面返回时，重新显示自己
	self.visible = true

func _on_close_button_pressed():
	queue_free() # 关闭UI 