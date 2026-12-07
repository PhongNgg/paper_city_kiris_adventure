extends Node

## Hệ thống đa ngôn ngữ tự động nhận diện ngôn ngữ thiết bị (Tiếng Việt / English).
## Thiết bị dùng tiếng Việt ("vi" / "vi_VN") -> Tiếng Việt; mọi ngôn ngữ khác -> English.

var lang: String = "en"


func _ready() -> void:
	detect_device_language()


func detect_device_language() -> void:
	var locale := OS.get_locale().to_lower()
	lang = "vi" if locale.begins_with("vi") else "en"


func is_vi() -> bool:
	return lang == "vi"


func pick(vi_text: String, en_text: String) -> String:
	return vi_text if lang == "vi" else en_text
