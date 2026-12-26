
extends Node2D

@export var number_ball_scene: PackedScene


# Ball randomization configuration
@export var min_starting_ball_count: int = 4
@export var max_starting_ball_count: int = 12


# Drop area range configuration
@export var drop_left_limit: float = 300.0
@export var drop_right_limit: float = 700.0
@export var drop_height: float = 100.0
var enclosure_x_offset = 0
var enclosure_y_offset = 0

#Level configuration
@export var level_scenes: Array[PackedScene]
@onready var level_container: Node2D = $LevelContainer
var current_level: Node2D

# For generating the preview ball to drop
var current_ball_value: int = 1
var drop_preview: RigidBody2D
var dropping_ball: bool = false

#Game State
var game_over: bool = false
var mouse_position : Vector2
var use_touch_input: bool = false
var active_balls: Array[Node2D] = []
var current_score: int = 0
var target_score: int = 250

#Game State Signals
signal game_failed
signal score_changed


func _ready() -> void:
	randomize()
	use_touch_input = DisplayServer.is_touchscreen_available()
	#Setup current level
	load_level(0)
	
	#Trigger this at the start and when game dimensions change
	update_failure_detector()
	update_game_ui_position()
	update_enclosure_position()
	get_viewport().size_changed.connect(update_failure_detector)
	get_viewport().size_changed.connect(update_enclosure_position)
	get_viewport().size_changed.connect(update_game_ui_position)
	
	update_score_display()
	spawn_starting_balls()
	select_next_ball()
	create_drop_preview()
	
	#Trigger this function when the game failed signal is emitted
	game_failed.connect(_on_game_failed)
	
func create_drop_preview() -> void:
	drop_preview = number_ball_scene.instantiate()

	drop_preview.ball_value = 1
	drop_preview.is_preview = true

	add_child(drop_preview)

	update_drop_preview()
	
func update_drop_preview() -> void:
	if not game_over:
		#mouse_position = get_global_mouse_position()

		var drop_x := clampf(
			mouse_position.x,
			drop_left_limit+enclosure_x_offset+(drop_preview.ball_radius+9),
			drop_right_limit+enclosure_x_offset-(drop_preview.ball_radius-9)
		)

		drop_preview.global_position = Vector2(
			drop_x,
			drop_height
		)
		

func get_random_power_of_two() -> int:
	return 1 << randi_range(0, 4)

func select_next_ball() -> void:
	var next_ball_number = get_random_power_of_two()

	if is_instance_valid(drop_preview):
		drop_preview.ball_value = next_ball_number
		drop_preview.update_ball()
		
func drop_ball() -> void:
	dropping_ball = true
	if number_ball_scene == null:
		push_error("Number ball scene has not been assigned!")
		return

	var new_ball = number_ball_scene.instantiate()
	# Connect the replacement ball's signal.
	new_ball.merge_requested.connect(_on_merge_requested,
	CONNECT_DEFERRED) #CONNECT_DEFERRED tells Godot to invoke the receiving function during idle time rather than immediately when the signal is emitted.


	new_ball.ball_value = drop_preview.ball_value
	new_ball.is_preview = false

	add_child(new_ball)
	register_ball(new_ball)

	new_ball.global_position = drop_preview.global_position

	select_next_ball()
	dropping_ball = false

func _unhandled_input(event: InputEvent) -> void:

	# Touchscreen
	if event is InputEventScreenTouch:
		mouse_position = (
			get_viewport().get_canvas_transform().affine_inverse()
			* event.position
		)
		update_drop_preview()

		#if not event.pressed and not dropping_ball:
			#drop_ball()

	elif event is InputEventScreenDrag:
		mouse_position = (
			get_viewport().get_canvas_transform().affine_inverse()
			* event.position
		)
		update_drop_preview()

	# Mouse - ignore touchscreen-generated mouse events
	elif event is InputEventMouseMotion:
		mouse_position = get_global_mouse_position()
		update_drop_preview()

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			mouse_position = get_global_mouse_position()
			update_drop_preview()
			if not dropping_ball: 
				drop_ball()

			
func spawn_starting_balls() -> void:
	var count_of_starting_balls = randi_range(min_starting_ball_count,max_starting_ball_count)
	for i in range(count_of_starting_balls):
		spawn_random_ball()
func _on_merge_requested(ball_a: NumberBall, ball_b: NumberBall) -> void:
	print("DEBUG _on_merge_requested(): started function")
	# Make sure neither ball has already been used.
	if ball_a.is_merging or ball_b.is_merging:
		print("DEBUG _on_merge_requested(): rejected due to already merging ")
		return

	# Lock both balls to prevent duplicate merges.
	ball_a.is_merging = true
	ball_b.is_merging = true

	# Calculate the combined value.
	var combined_value = ball_a.ball_value + ball_b.ball_value

	# Find the midpoint between the two balls.
	var merge_position = (ball_a.global_position + ball_b.global_position) / 2.0

	# Remove the original balls.
	ball_a.queue_free()
	ball_b.queue_free()
	unregister_ball(ball_a)
	unregister_ball(ball_b)

	# Create the replacement ball.
	var new_ball = number_ball_scene.instantiate()

	new_ball.ball_value = combined_value
	
	# Connect the replacement ball's signal.
	new_ball.merge_requested.connect(_on_merge_requested,
	CONNECT_DEFERRED) #CONNECT_DEFERRED tells Godot to invoke the receiving function during idle time rather than immediately when the signal is emitted.

	print("DEBUG _on_merge_requested(): Creating new ball")
	add_child(new_ball)
	register_ball(new_ball)
	print("DEBUG _on_merge_requested(): Created new ball")
	new_ball.global_position = merge_position
	

func spawn_random_ball() -> void:
	# Create an instance of the ball scene.
	var new_ball = number_ball_scene.instantiate()
	new_ball.merge_requested.connect(_on_merge_requested,CONNECT_DEFERRED)

	# Generate random characteristics.
	var random_number = 1#randi_range(min_ball_number, mfax_ball_number)
	
	# Assign the characteristics.
	new_ball.ball_value = random_number

	# Add the ball to the Main scene.
	add_child(new_ball)
	register_ball(new_ball)

	# Give the ball a random starting position.
	var spawn_x = randf_range(enclosure_x_offset+310.0, enclosure_x_offset+600.0)
	var spawn_y = randf_range(-700.0, 200.0)
	new_ball.position = Vector2(spawn_x, spawn_y)

	# Update the ball's appearance and collision shape.
	new_ball.update_ball()

#Game Window Sizing
func update_enclosure_position() -> void:
	print("Updating enclosure position...")
	var enclosure_object: StaticBody2D = $Enclosure
	var viewport_size: Vector2 = get_viewport_rect().size
	enclosure_x_offset = (viewport_size.x / 2.0) - 400
	enclosure_y_offset = (viewport_size.y /2) - 400

	level_container.global_position = Vector2(
		enclosure_x_offset,
		enclosure_y_offset
	)
	
func update_game_ui_position() -> void:
	print("Updating game ui position...")
	var game_over_overlay_rect: ColorRect = $GameUI/GameOverOverlayRect
	var game_over_label: Label = $GameUI/GameOverLabel
	var game_over_restart_button: Button = $GameUI/GameOverRestartButton
	var score_label: Label = $GameUI/ScoreLabel
	var next_level_button: Button = $GameUI/NextLevelButton
	
	var viewport_size: Vector2 = get_viewport_rect().size

	game_over_overlay_rect.global_position = Vector2(
		0,
		0
	)
	game_over_overlay_rect.size = Vector2(
		viewport_size.x, 
		viewport_size.y 
		)
	
	game_over_label.global_position = Vector2(
		(viewport_size.x / 2.0) - (game_over_label.size.x/2),
		(viewport_size.y / 2.0)
	)
	
	game_over_restart_button.global_position = Vector2(
		(viewport_size.x / 2.0) - (game_over_label.size.x/2),
		(viewport_size.y / 2.0) + game_over_label.size.y
	)
	
	score_label.global_position = Vector2(
		(viewport_size.x * 0.8),
		(viewport_size.y * 0.1)
	)
	
	next_level_button.global_position = Vector2(
		(viewport_size.x * 0.8),
		(viewport_size.y * 0.9)
	)
	
	
	
func update_failure_detector() -> void:
	print("Updating failure detector...")
	var failure_detector: Area2D = $FailureDetector
	var failure_collider: CollisionShape2D = $FailureDetector/FailureCollider

	var failure_detector_height: float = 100.0
	var failure_detector_offset: float = 0.0

	var viewport_size: Vector2 = get_viewport_rect().size

	var rectangle: RectangleShape2D = failure_collider.shape as RectangleShape2D

	if rectangle == null:
		push_error("FailureCollider must use a RectangleShape2D.")
		return

	rectangle.size = Vector2(
		viewport_size.x,
		failure_detector_height
	)

	failure_detector.global_position = Vector2(
		viewport_size.x / 2.0,
		viewport_size.y + failure_detector_offset
	)

	print("Viewport size: ", viewport_size)
	print("Detector global position: ", failure_detector.global_position)
	print("Detector collision size: ", rectangle.size)

#Game State
func _on_game_failed() -> void:
	if current_score >= target_score:
		#still got high enough score
		load_next_level()
		return
		
	if game_over:
		return
		
	game_over = true

	$GameUI/GameOverLabel.visible = true
	$GameUI/GameOverOverlayRect.visible = true
	$GameUI/GameOverRestartButton.visible = true

	print("Game Over!")
func _on_failure_detector_body_entered(body: Node2D) -> void:
	if body is NumberBall:
		print("starting game failure")
		game_failed.emit()
	else:
		print("body is not a NumberBall")
		
func _on_game_over_restart_button_pressed() -> void:
	get_tree().reload_current_scene()
	
func register_ball(ball: Node2D) -> void:
	if active_balls.has(ball):
		return

	active_balls.append(ball)

	score_changed.emit()


func unregister_ball(ball: Node2D) -> void:
	if not active_balls.has(ball):
		return

	active_balls.erase(ball)

	score_changed.emit()


func recalculate_score() -> void:
	current_score = 0

	for ball in active_balls:
		if is_instance_valid(ball):
			current_score += ball.ball_value

		print("Current Score: ", current_score)
	update_score_display()
	if current_score >= target_score:
	#	game_failed.emit()
		var next_level_button = $GameUI/NextLevelButton
		next_level_button.visible = true
	
func update_score_display() -> void:
	var score_label: Label = $GameUI/ScoreLabel
	score_label.text = "Score: %d / %d" % [
		current_score,
		target_score
	]

func load_level(level_index: int) -> void:

	# Remove the previous level if one exists.
	if current_level != null:
		current_level.queue_free()

	# Make sure the requested level exists.
	if level_index < 0 or level_index >= level_scenes.size():
		push_error("Invalid level index: " + str(level_index))
		return

	# Instantiate the selected level.
	current_level = level_scenes[level_index].instantiate()

	# Add the level to the scene.
	level_container.add_child(current_level)

	# Retrieve the target score from the level.
	target_score = current_level.target_score
	

func load_next_level() -> void:
	print("Load Next Level...")
	# Remove current balls
	for i in range(active_balls.size()):
		#unregister_ball(ball)
		active_balls[i].queue_free()
		
	active_balls = []
	recalculate_score()
	
	# Find the current level's position in the array.
	var current_index: int = -1

	for i in range(level_scenes.size()):
		if level_scenes[i].resource_path == current_level.scene_file_path:
			current_index = i
			break

	# Check whether the current level was found.
	if current_index == -1:
		push_error("Current level was not found in level_scenes.")
		load_level(0)
		return

	# Calculate the next level's index.
	var next_index: int = current_index + 1

	# Check whether another level exists.
	if next_index >= level_scenes.size():
		print("No more levels available.")
		load_level(0)
		return

	# Load the next level.
	load_level(next_index)
	var next_level_button = $GameUI/NextLevelButton
	next_level_button.visible = false
