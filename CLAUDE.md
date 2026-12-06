# Little Farmworld (tên tạm)
Game nông trại sinh tồn, làng quê Việt. Godot 4.7, GDScript.
Bước hiện tại: Bước 1 – Ngày đầu trên bãi bồi. Việc đang làm: 1.8

## Quy ước
- GDScript có kiểu cho mọi biến, tham số, giá trị trả về.
- File snake_case, class_name PascalCase, signal ở thì quá khứ (item_added).
- Trạng thái game nằm trong autoload; scene và UI chỉ gọi hàm và nghe signal.
- Nội dung (item, tài nguyên, công thức, cây) là Resource .tres trong data/.
- Số liệu cân bằng để trong .tres hoặc @export, không viết cứng.
- Art tạm: hình khối có viền, mỗi vật một node riêng để thay sau.
- Mọi thứ bấm được bằng chuột (nút, ô đồ, mũi tên ô số…) đặt con trỏ bàn tay: mouse_default_cursor_shape = CURSOR_POINTING_HAND.
- Lúc kéo thả dùng con trỏ bàn tay nắm (art/placeholder/cursors/hand_grab.png, sinh bằng scripts/tools/generate_cursors.gd).
- Chỉ làm đúng việc đang làm; ý tưởng mới ghi vào LATER.md.

## Hiệu năng (bắt buộc)
- Không được có giật, lag do game gây ra: giữ 60 FPS ổn định, kể cả máy yếu và mobile (renderer Compatibility).
- Không cấp phát mỗi khung hình: không tạo node, Resource, StyleBox, Array/Dictionary mới trong _process, _physics_process, _draw; tạo sẵn rồi dùng lại.
- Thứ sinh ra nhiều và liên tục (đồ rơi, mảnh vụn, chữ nổi…) dùng pool, không tạo rồi xóa liên tục.
- _process/_physics_process chỉ bật khi đang có việc (set_process(false) khi đứng yên); queue_redraw chỉ khi hình thật sự đổi.
- Không tìm node mỗi khung (get_node, get_first_node_in_group, find_children); lấy một lần rồi giữ tham chiếu.
- Truy vấn vật lý, quét vùng, tìm đường: chạy theo sự kiện hoặc giãn nhịp, không chạy mỗi khung cho nhiều vật.
- Tài nguyên dùng preload hoặc nạp trước lúc vào cảnh; không load() giữa lúc đang chơi.
- Việc nặng (dựng map, lưu/nạp game, sinh hàng loạt) làm lúc chuyển cảnh hoặc chia nhỏ qua nhiều khung.
- Hoạt ảnh bằng transform, modulate, tween hoặc shader; tránh đổi texture lớn hay dựng lại cây node.
- Thêm thứ chạy liên tục hoặc số lượng lớn thì tự rà lại theo các ý trên trước khi báo xong; nghi ngờ thì đo bằng Profiler/Monitors của Godot.

## Đa ngôn ngữ và cài đặt (chuẩn bị cho sau này)
- Game sẽ có cài đặt chọn ngôn ngữ. Chữ người chơi nhìn thấy không viết cứng tiếng Việt trong code, scene hay .tres:
  dùng key dịch viết HOA (ITEM_WILD_BERRY_NAME, UI_BAG_TITLE), bảng dịch CSV trong data/i18n/ (cột keys, vi, en).
- Script hiển thị chữ bằng tr("KEY"); Label/Button trong scene đặt text là key (Godot tự dịch).
- Câu có số hoặc tên: một chuỗi mẫu trong bảng dịch, `tr("FOOD_RESTORE").format({"hunger": 8})`;
  không ghép câu từ nhiều mảnh (thứ tự từ mỗi tiếng khác nhau). Số nhiều dùng tr_n.
- ItemData và các Resource nội dung lưu key ở display_name/description; UI gọi tr() lúc hiển thị.
- Bố cục chịu được chữ dài hơn 50%: không đặt chiều rộng sát chữ, dùng autowrap hoặc co giãn. Không vẽ chữ vào ảnh.
- Font phải đủ dấu tiếng Việt; khi thêm ngôn ngữ khác thì thêm font dự phòng (fallback), không đổi code.
- Tên phím hiện cho người chơi lấy từ InputMap (sẽ có đổi phím), không viết cứng "Tab", "E".
- Test không so sánh với câu tiếng Việt hiển thị: so sánh key, hoặc đặt TranslationServer.set_locale("vi") trước.
- Những gì sẽ thành cài đặt (ngôn ngữ, âm lượng từng loại, đổi phím, cỡ chữ, toàn màn hình, rung trên mobile)
  đọc từ một chỗ chung (autoload Settings, lưu user://settings.cfg) khi tới lúc làm; trước đó để @export, không rải hằng số.
- print/log debug và comment không cần dịch.

## Signal
- Signal của một hệ thống khai báo ngay trong autoload của hệ thống đó; nơi khác nghe trực tiếp (vd. GameClock.time_ticked).
- EventBus chỉ dành cho signal không thuộc riêng hệ thống nào.
- GameClock: time_ticked(hour, minute), hour_passed(hour), phase_changed(phase), day_started(day), day_ended(day), time_scale_changed(time_scale).
- PlayerStats: stats_changed(health, hunger, thirst, stamina), status_changed(status, active), got_sick, damaged(amount), health_depleted.
- Structures: structure_placed(uid), structure_removed(uid), structure_state_changed(uid), structures_loaded, tent_used(uid), placement_mode_changed(data).

## Âm thanh
- Mọi âm thanh phát qua AudioManager.play_sfx(id, position) — không tạo AudioStreamPlayer rải rác trong scene.
- Mỗi khi làm một hành động hoặc sự kiện mới có thể có tiếng (đánh, nhặt, đặt, mở menu, đổi trạng thái…),
  luôn gắn lời gọi play_sfx với id rõ nghĩa (snake_case, ví dụ chop_bamboo, pickup_item, place_structure),
  kể cả khi chưa có file âm thanh.
- Thêm id mới vào data/audio/sfx_table.tres (để trống file nếu chưa có) và liệt kê id mới trong báo cáo cuối mỗi việc.
- Âm thanh hiện tại chỉ là âm tạm (gói Kenney CC0 trong audio/sfx/placeholder/).
- Nhạc nền và âm thanh môi trường dài hạn KHÔNG làm cho tới bước đánh bóng.

## Lệnh
- Chạy: godot --path .
- Test: godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
- Vẽ lại ảnh tileset tạm: godot --headless --path . -s scripts/tools/generate_riverbank_tiles.gd
- Vẽ lại icon tạm của nút phím tắt góc trái dưới: godot --headless --path . -s scripts/tools/generate_hud_icons.gd
- Bản đồ bãi bồi: sửa data/maps/riverbank.txt, rồi trong editor chọn node Riverbank → bấm "Build map" → Ctrl+S.
