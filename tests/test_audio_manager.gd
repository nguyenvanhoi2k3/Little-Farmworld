extends GutTest

const RESOURCES_DIR: String = "res://data/resources/"


func test_buses_exist() -> void:
	for bus: String in ["Master", "SFX", "Ambience", "Music"]:
		assert_ne(AudioServer.get_bus_index(bus), -1, "Có bus %s" % bus)


func test_pools_are_created_up_front() -> void:
	var players: int = 0
	for child: Node in AudioManager.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer2D:
			players += 1
	assert_eq(
		players,
		AudioManager.positional_pool_size + AudioManager.global_pool_size + AudioManager.loop_pool_size
	)


func test_missing_file_is_skipped_silently() -> void:
	assert_true(AudioManager.table.has_id(&"pickup_item"), "Id đã đăng ký trong bảng")
	assert_false(AudioManager.play_sfx(&"pickup_item", Vector2.ZERO), "Chưa có file thì không phát")
	assert_false(AudioManager.play_sfx(&""), "Id rỗng thì bỏ qua")


func test_plays_registered_stream() -> void:
	var table: SfxTable = SfxTable.new()
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	table.sounds[&"test_beep"] = stream
	var original: SfxTable = AudioManager.table
	AudioManager.table = table
	assert_true(AudioManager.play_sfx(&"test_beep"))
	assert_true(AudioManager.play_sfx(&"test_beep", Vector2(10.0, 20.0)))
	AudioManager.table = original


func test_resource_sound_ids_are_registered() -> void:
	for file: String in DirAccess.get_files_at(RESOURCES_DIR):
		if not file.ends_with(".tres"):
			continue
		var data: ResourceNodeData = load(RESOURCES_DIR + file) as ResourceNodeData
		for id: StringName in [data.hit_sfx, data.harvest_sfx]:
			if id != &"":
				assert_true(AudioManager.table.has_id(id), "%s: id '%s' có trong sfx_table" % [file, id])
