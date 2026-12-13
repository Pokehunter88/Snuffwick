extends RigidBody2D

func detach(player: CharacterBody2D):
	var direction = player.dash_direction
	linear_velocity = direction.normalized() * 700
	freeze = false
	$Sprite.scale = Vector2(2, 2)
	$CollisionShape2D.scale = Vector2(2, 2)
	print($Sprite/MainLight.get_groups())
	show_behind_parent = false
