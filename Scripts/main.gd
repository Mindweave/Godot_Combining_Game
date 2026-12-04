
extends Node2D

@export var number_ball_scene: PackedScene

@export var starting_ball_count: int = 5

# Ball randomization configuration
@export var min_ball_number: int = 1
@export var max_ball_number: int = 4

@export var min_ball_radius: float = 20.0
@export var max_ball_radius: float = 45.0

# Drop area range configuration
@export var drop_left_limit: float = 300.0
@export var drop_right_limit: float = 700.0
@export var drop_height: float = 100.0

# For generating the preview ball to drop
var current_ball_value: int = 1
var current_ball_color: int = 1
var drop_preview: RigidBody2D


func _ready() -> void:
	randomize()
	spawn_starting_balls()
	select_next_ball()
	create_drop_preview()
	
func create_drop_preview() -> void:
	drop_preview = number_ball_scene.instantiate()

	drop_preview.ball_value = 1
	drop_preview.is_preview = true

	add_child(drop_preview)

	update_drop_preview()
	
func update_drop_preview() -> void:
	var mouse_position := get_global_mouse_position()

	var drop_x := clampf(
		mouse_position.x,
		drop_left_limit,
		drop_right_limit
	)

	drop_preview.global_position = Vector2(
		drop_x,
		drop_height
	)

func select_next_ball() -> void:
	var next_ball_number = randi_range(
		min_ball_number,
		max_ball_number
	)
	
	var next_ball_color = randi_range(
	0, NumberBall.BallColor.size()
)

	if is_instance_valid(drop_preview):
		drop_preview.ball_value = next_ball_number
		drop_preview.ball_color = next_ball_color
		drop_preview.update_ball()
		
func drop_ball() -> void:
	if number_ball_scene == null:
		push_error("Number ball scene has not been assigned!")
		return

	var new_ball = number_ball_scene.instantiate()
	# Connect the replacement ball's signal.
	new_ball.merge_requested.connect(_on_merge_requested,
	CONNECT_DEFERRED) #CONNECT_DEFERRED tells Godot to invoke the receiving function during idle time rather than immediately when the signal is emitted.


	new_ball.ball_value = drop_preview.ball_value
	new_ball.ball_color = drop_preview.ball_color
	new_ball.is_preview = false

	add_child(new_ball)

	new_ball.global_position = drop_preview.global_position

	select_next_ball()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			drop_ball()
			
func _process(_delta: float) -> void:
	update_drop_preview()

func spawn_starting_balls() -> void:
	for i in range(starting_ball_count):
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

	# Create the replacement ball.
	var new_ball = number_ball_scene.instantiate()

	new_ball.ball_value = combined_value
	new_ball.ball_color = ball_a.ball_color
	
	# Connect the replacement ball's signal.
	new_ball.merge_requested.connect(_on_merge_requested,
	CONNECT_DEFERRED) #CONNECT_DEFERRED tells Godot to invoke the receiving function during idle time rather than immediately when the signal is emitted.

	print("DEBUG _on_merge_requested(): Creating new ball")
	add_child(new_ball)
	print("DEBUG _on_merge_requested(): Created new ball")
	new_ball.global_position = merge_position
	

func spawn_random_ball() -> void:
	# Create an instance of the ball scene.
	var new_ball = number_ball_scene.instantiate()
	new_ball.merge_requested.connect(_on_merge_requested,CONNECT_DEFERRED)

	# Generate random characteristics.
	var random_number = randi_range(min_ball_number, max_ball_number)
	var random_radius = randf_range(min_ball_radius, max_ball_radius)

	# Assign the characteristics.
	new_ball.ball_value = random_number
	new_ball.base_radius = random_radius
	new_ball.ball_color = randi_range(
	0, NumberBall.BallColor.size()
)

	# Add the ball to the Main scene.
	add_child(new_ball)

	# Give the ball a random starting position.
	var spawn_x = randf_range(310.0, 600.0)
	var spawn_y = randf_range(-700.0, 200.0)
	new_ball.position = Vector2(spawn_x, spawn_y)

	# Update the ball's appearance and collision shape.
	new_ball.update_ball()
