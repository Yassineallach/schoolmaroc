@tool
extends EditorPlugin

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = AdExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


## Adds the library, what it needs from Google, and the app ID from src/ads/ad_config.gd.
class AdExport extends EditorExportPlugin:
	const NEEDS := [
		"com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.7.0",
		"com.google.android.ump:user-messaging-platform:4.0.0",
	]

	func _get_name() -> String:
		return "BoxwardsAds"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return ["boxwards_ads/boxwards_ads.aar"]

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(NEEDS)

	func _export_begin(_features: PackedStringArray, debug: bool, _path: String, _flags: int) -> void:
		var missing := AdConfig.missing()
		if not missing.is_empty():
			push_warning("src/ads/ad_config.gd still needs: %s. There will be no ads there." % ", ".join(missing))
		if not debug and AdConfig.TEST_ADS:
			push_warning("This release shows Google's test ads, which earn nothing. See TEST_ADS in src/ads/ad_config.gd.")

	## Google's consent form reads the app ID here.
	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s" />' % AdConfig.app_id()
