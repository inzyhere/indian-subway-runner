extends Resource
## Catalogue metadata only. Save owns the unlock state and equipped ID.
@export var skin_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var unlock_cost: int = 0
@export var is_unlocked: bool = false
@export var mesh_scene: PackedScene
@export var accent_color: Color = Color.WHITE
@export var portrait_icon: Texture2D
@export var token_cost: int = 1
