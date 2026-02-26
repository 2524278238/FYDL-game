# enemy_templates.gd
extends Node

# 怪物模板字典
var enemy_templates = {
	"草原白狼": {
		# 基础属性
		'Str': 5,  # 膂力
		'Agi': 3,  # 敏捷
		'Int': 2,  # 智慧
		'Sta': 4,  # 根骨
		'Cha': 1,  # 魅力
        'texture':'assets/enemys/01.png',
		
		# 战斗属性
		'HPmax': 100,  # 生命上限
		'HP': 100,     # 生命
		'LLmax': 0,    # 灵力上限
		'LL': 0,       # 灵力
		'NLmax': 0,    # 内力上限
		'NL': 0,       # 内力
		'attack': 10,  # 攻击
		'defense': 5,  # 防御
		'bj': 0,       # 暴击
		'mz': 0,       # 命中
		'bs': 2,       # 暴击倍率
		'sb': 0,       # 闪避
		
		# 怪物特有属性
		'move_speed': 50.0,      # 移动速度
		'attack_cooldown': 1.0,  # 攻击冷却时间
		'patrol_radius': 150.0,  # 巡逻半径
		'detection_radius': 150.0,  # 检测半径
		'attack_radius': 35.0,   # 攻击半径
		
		# 生成相关属性
		'max_nums': 10,          # 最大数量
		'appear_prob': 1,      # 出现概率（每5秒判定一次）
		
		# 掉落系统
		'drops': [
			{
				'item_id': 1001,  # 小血瓶
				'probability': 1,  # 30%概率掉落
				'min_count': 1,  # 最少掉落1个
				'max_count': 2   # 最多掉落2个
			},
			{
				'item_id': 1003,  # 水晶
				'probability': 1,  # 10%概率掉落
				'min_count': 1,
				'max_count': 1
			},
			{
				'item_id': 1004,  # 陨铁
				'probability': 1,  # 5%概率掉落
				'min_count': 1,
				'max_count': 1
			}
		],
		'exp_reward': 10,  # 击杀经验值奖励
		'spirit_stones': {  # 灵石奖励
			'min': 5,  # 最少5个
			'max': 15  # 最多15个
		}
	}
}

# 获取怪物模板
func get_enemy_template(template_name: String) -> Dictionary:
	if enemy_templates.has(template_name):
		return enemy_templates[template_name].duplicate(true)  # 返回深拷贝
	return {}

# 获取怪物的掉落物
func get_enemy_drops(template_name: String) -> Array:
	var drops = []
	if enemy_templates.has(template_name):
		var template = enemy_templates[template_name]
		if template.has('drops'):
			for drop in template['drops']:
				if randf() <= drop['probability']:
					var count = randi_range(drop['min_count'], drop['max_count'])
					drops.append({
						'item_id': drop['item_id'],
						'count': count
					})
	return drops

# 获取怪物的经验值奖励
func get_enemy_exp(template_name: String) -> int:
	if enemy_templates.has(template_name):
		return enemy_templates[template_name].get('exp_reward', 0)
	return 0

# 获取怪物的灵石奖励
func get_enemy_spirit_stones(template_name: String) -> int:
	if enemy_templates.has(template_name):
		var template = enemy_templates[template_name]
		if template.has('spirit_stones'):
			return randi_range(template['spirit_stones']['min'], template['spirit_stones']['max'])
	return 0 