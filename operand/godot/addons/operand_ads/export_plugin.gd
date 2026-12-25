## Adds ads to Android exports: the bridge library, Google's SDK (which brings the consent SDK, UMP)
## and the app ID from ads/ads_config.gd in the manifest. Needs a Gradle build.
@tool
extends EditorPlugin

var _export: AdsExport


func _enter_tree() -> void:
	_export = AdsExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class AdsExport extends EditorExportPlugin:
	const Config = preload("res://ads/ads_config.gd")

	func _get_name() -> String:
		return "OperandAds"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["operand_ads/operand-ads-release.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.7.0"])

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s" />\n' % Config.app_id()

	func _export_begin(features: PackedStringArray, is_debug: bool, _path: String, _flags: int) -> void:
		if is_debug or not features.has("android"):
			return
		if Config.USE_TEST_ADS:
			push_warning("This release build shows Google's TEST ads: set USE_TEST_ADS to false in ads/ads_config.gd.")
		elif Config.APP_ID == "" or Config.UNIT_IDS.values().has(""):
			push_warning("Some AdMob IDs are missing in ads/ads_config.gd.")
