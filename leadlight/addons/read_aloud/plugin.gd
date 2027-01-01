@tool
extends EditorPlugin

var _export := ManifestExport.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class ManifestExport:
	extends EditorExportPlugin

	func _get_name() -> String:
		return "ReadAloud"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	## Android 11 hides speech engines from an app that does not ask for them.
	func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
	<queries>
		<intent><action android:name="android.intent.action.TTS_SERVICE" /></intent>
	</queries>
"""
