
extends CanvasLayer

@onready var map_display: Control = $MapDisplay


func _ready() -> void:
    layer = 30


func open_map() -> void:
    visible = true
    map_display.open_map()


func close_map() -> void:
    map_display.close_map()
