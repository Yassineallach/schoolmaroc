@tool
extends EditorPlugin

const Config := preload("res://src/ads/ad_config.gd")

var _export := AdsExport.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class AdsExport:
	extends EditorExportPlugin

	func _get_name() -> String:
		return "Ads"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _export_begin(_features: PackedStringArray, is_debug: bool, _path: String, _flags: int) -> void:
		if not is_debug and Config.TEST_ADS:
			push_warning("This release shows Google's test ads. Set TEST_ADS to false in src/ads/ad_config.gd.")
		if Config.app_id() == "":
			push_error("APP_ID is missing in src/ads/ad_config.gd. The app would close as soon as it starts.")

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return ["ads/bin/leadlight-ads.aar"]

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return ["com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.7.0",
				"com.google.android.ump:user-messaging-platform:4.0.0"]

	## The consent form reads the app ID from here.
	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
		<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s" />
""" % Config.app_id()
