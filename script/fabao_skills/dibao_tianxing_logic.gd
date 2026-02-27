# script/fabao_skills/dibao_tianxing_logic.gd
class_name DibaoTianxingLogic

# 查找范围内的最近敌人 (基于直接物理空间查询)
static func _find_nearest_enemy_by_query(caster: Node2D, search_range: float) -> Node2D:
	var nearest_enemy = null
	var min_dist_sq = INF

	var space_state = caster.get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var shape = CircleShape2D.new()
	shape.radius = search_range
	query.shape = shape
	query.transform = caster.global_transform
	query.collision_mask = 4 # 敌人的碰撞层

	var results = space_state.intersect_shape(query)

	for result in results:
		var collider = result.get("collider")
		if is_instance_valid(collider) and collider.is_in_group("enemies"):
			var dist_sq = caster.global_position.distance_squared_to(collider.global_position)
			if dist_sq < min_dist_sq:
				min_dist_sq = dist_sq
				nearest_enemy = collider
	
	return nearest_enemy

# 执行技能的核心逻辑：只负责索敌和发射
static func execute(caster: Node2D, template: Dictionary):
	var search_range = template.get("range", 1000)
	var nearest_enemy = _find_nearest_enemy_by_query(caster, search_range)
	
	if not nearest_enemy:
		print("地爆天星：范围内未找到敌人。")
		SkillSystem.cancel_casting()
		return
		
	var projectile_scene_path = template.effects.get("projectile_scene")
	var explosion_scene_path = template.effects.get("explosion_scene")
	
	if not projectile_scene_path or not explosion_scene_path:
		print("地爆天星：技能场景路径未在模板中定义。")
		SkillSystem.cancel_casting()
		return
		
	var projectile_scene = load(projectile_scene_path)
	var projectile = projectile_scene.instantiate()

	# 关键步骤：必须先将节点添加到场景树中
	caster.get_tree().current_scene.add_child(projectile)
	projectile.global_position = caster.global_position
	
	# 使用 call() 调用 setup 函数，绕过类型检查
	var loaded_explosion_scene = load(explosion_scene_path)
	projectile.call("setup", nearest_enemy, template, loaded_explosion_scene)
