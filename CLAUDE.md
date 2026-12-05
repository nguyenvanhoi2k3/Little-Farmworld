# Little Farmworld (tên tạm)
Game nông trại sinh tồn, làng quê Việt. Godot 4.7, GDScript.
Bước hiện tại: Bước 1 – Ngày đầu trên bãi bồi. Việc đang làm: 1.5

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

## Signal
- Signal của một hệ thống khai báo ngay trong autoload của hệ thống đó; nơi khác nghe trực tiếp (vd. GameClock.time_ticked).
- EventBus chỉ dành cho signal không thuộc riêng hệ thống nào.
- GameClock: time_ticked(hour, minute), hour_passed(hour), phase_changed(phase), day_started(day), day_ended(day), time_scale_changed(time_scale).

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
- Bản đồ bãi bồi: sửa data/maps/riverbank.txt, rồi trong editor chọn node Riverbank → bấm "Build map" → Ctrl+S.
