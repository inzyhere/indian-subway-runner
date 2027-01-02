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

## Character identity is separate from costume ID. These fields are immutable.
@export var character_id:String="inzy"
@export var roles:PackedStringArray=PackedStringArray(["runner"])
@export var rig_profile:String="inzy_native_indian_v17"
@export var material_role:String="hero"
@export var voice_bank:String="adult_male"
@export var phone_socket_left:StringName=&"Wrist.L"
@export var phone_socket_right:StringName=&"Wrist.R"
@export var appearance:String=""
