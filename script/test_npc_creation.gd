extends Node2D

# 测试用的NPC类型
const NPC_TYPES = {
	"AGGRESSIVE": {
		"name": "好战者",
		"personality": {
			"AGGRESSIVENESS": 80,
			"ALTRUISM": -20,
			"GREED": 30,
			"CAUTIOUSNESS": -40,
			"LAWFULNESS": -30
		}
	},
	"MERCHANT": {
		"name": "商人",
		"personality": {
			"AGGRESSIVENESS": -60,
			"ALTRUISM": -10,
			"GREED": 90,
			"CAUTIOUSNESS": 70,
			"LAWFULNESS": 50
		}
	},
	"GUARDIAN": {
		"name": "守护者",
		"personality": {
			"AGGRESSIVENESS": 40,
			"ALTRUISM": 80,
			"GREED": -30,
			"CAUTIOUSNESS": 50,
			"LAWFULNESS": 90
		}
	}
}

var npcs = []

func _ready():
	# 创建测试NPC
	for npc_type in NPC_TYPES.values():
		var npc = load("res://script/npc_ai.gd").new(npc_type["name"])
		# 设置预设性格
		for trait in npc_type["personality"]:
			npc.personality[trait] = npc_type["personality"][trait]
		npcs.append(npc)
	
	# 打印NPC属性
	print_npc_stats()

func print_npc_stats():
	for npc in npcs:
		print("\n=== %s 的属性 ===" % npc.npc_name)
		
		# 打印基础属性
		print("\n基础属性：")
		print("- 膂力: %d" % npc.npc_data['Str'])
		print("- 敏捷: %d" % npc.npc_data['Agi'])
		print("- 智慧: %d" % npc.npc_data['Int'])
		print("- 根骨: %d" % npc.npc_data['Sta'])
		print("- 魅力: %d" % npc.npc_data['Cha'])
		
		# 打印战斗属性
		print("\n战斗属性：")
		print("- 生命值: %d/%d" % [npc.npc_data['HP'], npc.npc_data['HPmax']])
		print("- 灵力: %d/%d" % [npc.npc_data['LL'], npc.npc_data['LLmax']])
		print("- 攻击力: %d" % npc.npc_data['attack'])
		print("- 防御力: %d" % npc.npc_data['defense'])
		print("- 暴击: %.1f" % npc.npc_data['bj'])
		print("- 命中: %.1f" % npc.npc_data['mz'])
		print("- 闪避: %.1f" % npc.npc_data['sb'])
		
		# 打印技能
		print("\n技能：")
		for skill_id in npc.npc_data['learned_skills']:
			print("- 技能ID: %d" % skill_id)
		
		# 打印装备
		print("\n装备：")
		for slot in npc.npc_data['equipment']:
			if npc.npc_data['equipment'][slot] != 0:
				print("- %s: %d" % [slot, npc.npc_data['equipment'][slot]]) 