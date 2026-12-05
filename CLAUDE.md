# Little Farmworld (tên tạm)
Game nông trại sinh tồn, làng quê Việt. Godot 4.7, GDScript.
Bước hiện tại: Bước 1 – Ngày đầu trên bãi bồi. Việc đang làm: 1.4

## Quy ước
- GDScript có kiểu cho mọi biến, tham số, giá trị trả về.
- File snake_case, class_name PascalCase, signal ở thì quá khứ (item_added).
- Trạng thái game nằm trong autoload; scene và UI chỉ gọi hàm và nghe signal.
- Nội dung (item, tài nguyên, công thức, cây) là Resource .tres trong data/.
- Số liệu cân bằng để trong .tres hoặc @export, không viết cứng.
- Art tạm: hình khối có viền, mỗi vật một node riêng để thay sau.
- Chỉ làm đúng việc đang làm; ý tưởng mới ghi vào LATER.md.

## Signal
- Signal của một hệ thống khai báo ngay trong autoload của hệ thống đó; nơi khác nghe trực tiếp (vd. GameClock.time_ticked).
- EventBus chỉ dành cho signal không thuộc riêng hệ thống nào.
- GameClock: time_ticked(hour, minute), hour_passed(hour), phase_changed(phase), day_started(day), day_ended(day), time_scale_changed(time_scale).

## Lệnh
- Chạy: godot --path .
- Test: godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
- Vẽ lại ảnh tileset tạm: godot --headless --path . -s scripts/tools/generate_riverbank_tiles.gd
- Bản đồ bãi bồi: sửa data/maps/riverbank.txt, rồi trong editor chọn node Riverbank → bấm "Build map" → Ctrl+S.
