
extends RigidBody2D
class_name NumberBall

signal merge_requested(ball_a: NumberBall, ball_b: NumberBall)

# --------------------------------------------------
# BALL CONFIGURATION
# --------------------------------------------------

@export var ball_value: int = 1
@export var base_radius: float = 24.0
@export var ball_radius: float = 1
@export var radius_exponent: float = 0.35
@export var is_preview: bool = false

@export var base_mass: float = 3.0
@export var mass_per_value: float = 0.08

## Color control (affects merging by color)
enum BallColor {
	RED,
	BLUE,
	GREEN,
	YELLOW,
	PURPLE
	}

@export var ball_color: BallColor = BallColor.RED

## Proportional font scaling
@export var base_font_size: int = 16
@export var font_scale: float = 0.67

## internal variables
### This variable will prevent a ball from participating in multiple merges simultaneously.
var is_merging: bool = false

### Game State
var ball_control_active = true

# --------------------------------------------------
# NODE REFERENCES
# --------------------------------------------------

@onready var ball_collision: CollisionShape2D = $BallCollision
@onready var ball_visual: Polygon2D = $BallVisual
@onready var ball_number: Label = $BallNumber


# --------------------------------------------------
# INITIALIZATION
# --------------------------------------------------

func _ready() -> void:
	## (removed) For classifying it to merge on contact only with members of this group "number_balls"
	#add_to_group("number_balls")
	update_ball()
	


# --------------------------------------------------
# BALL APPEARANCE AND SIZE
# --------------------------------------------------
func update_ball_mass() -> void:
	mass = base_mass + (ball_value * mass_per_value)

func update_ball() -> void:
	# Preview logic vs actual ball falling
	if is_preview:
		freeze = true # Prevents the ball from moving under physics simulation.
		collision_layer = 0 # Prevents it from being registered as a physics object on any collision layer.
		collision_mask = 0 # Prevents it from detecting other physics objects.
		modulate.a = 0.4 # Makes the preview partially transparent.
	
	# update ball color
	ball_visual.color = get_ball_color()
	
	# keep shapes unique to each ball
	if not ball_collision.shape.resource_local_to_scene:
		ball_collision.shape = ball_collision.shape.duplicate()
	
	# Prevent invalid ball values.
	ball_value = max(1, ball_value)
	
	# Calculate the ball's weight
	update_ball_mass()

	# Calculate the ball's radius with power scaling.
	ball_radius = base_radius * pow(float(ball_value), radius_exponent)

	# Update the existing collision shape.
	var circle := ball_collision.shape as CircleShape2D

	if circle == null:
		push_error("BallCollision requires a CircleShape2D resource.")
		return

	circle.radius = ball_radius

	# Generate the visual polygon.
	var points := PackedVector2Array()
	var segments := 32

	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		var point := Vector2(cos(angle), sin(angle)) * ball_radius
		points.append(point)

	ball_visual.polygon = points

	# Update the displayed number.
	ball_number.text = str(ball_value)

	# Calculate the font size based on the ball radius.
	var new_font_size: int = int(base_font_size * pow(ball_radius / base_radius, font_scale))
	# clamping if a font size max is needed
	#new_font_size = clampi(new_font_size, 12, 64)

	# Apply the font size.
	ball_number.add_theme_font_size_override("font_size", new_font_size)
	
	# Improve number appearance.
	ball_number.add_theme_color_override(
		"font_color",
		Color.LIGHT_YELLOW
	)

	ball_number.add_theme_color_override(
		"font_outline_color",
		Color("#17243A")
	)

	ball_number.add_theme_constant_override(
		"outline_size",
		4
	)

	# Add a subtle shadow.
	ball_number.add_theme_color_override(
		"font_shadow_color",
		Color(0, 0, 0, 0.4)
	)

	ball_number.add_theme_constant_override(
		"shadow_offset_x",
		1
	)

	ball_number.add_theme_constant_override(
		"shadow_offset_y",
		2
	)


	# Calculate the label's dimensions.
	var label_width: float = ball_radius * 1.6
	var label_height: float = ball_radius * 1.0

	# Center the label over the ball.
	ball_number.position = Vector2(-label_width / 2, -label_height / 2)
	ball_number.size = Vector2(label_width, label_height)

	# Center the text.
	ball_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ball_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Prevent text from extending beyond the label boundaries.
	ball_number.clip_text = true

	# Make sure the label renders above the polygon.
	ball_number.z_index = 2
	ball_visual.z_index = 0

func _on_body_entered(body: Node) -> void:
	#only merge numberballs together
	print("DEBUG 1. Body entered: ", body.name)
	var other_ball := body as NumberBall

	if other_ball == null:
		print("DEBUG 2. Rejected: Not a NumberBall")
		return

	if is_merging or other_ball.is_merging:
		print("DEBUG 3. Rejected: One ball is already merging")
		return
	# Only allow balls of the same number to merge.
	if ball_value != other_ball.ball_value:
		print("DEBUG 4. Rejected: Colors do not match ",ball_color," != ",other_ball.ball_color)
		return
	# this is reached if the return conditions above are not met
	print("DEBUG 5. Merge conditions passed!")
	# Both balls are now reserved for merging.
	merge_requested.emit(self, other_ball)
	print("DEBUG 6. Merge request emitted!")

func get_value_exponent() -> int:
	return int(round(log(float(ball_value)) / log(2.0)))

func get_ball_color() -> Color:
	
	match get_value_exponent(): #number's exponent
		BallColor.RED:
			return Color.RED
		BallColor.BLUE:
			return Color.BLUE
		BallColor.GREEN:
			return Color.GREEN
		BallColor.YELLOW:
			return Color.YELLOW
		BallColor.PURPLE:
			return Color.PURPLE
	return Color.WHITE
