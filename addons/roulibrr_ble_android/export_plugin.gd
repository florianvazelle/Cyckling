@tool
extends EditorExportPlugin
## Adds the RoulibrrBle plugin AAR (built by tools/build_android_plugin.sh) to Android exports.


func _get_name() -> String:
	return "RoulibrrBle"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray(["roulibrr_ble_android/bin/roulibrr-ble-release.aar"])
