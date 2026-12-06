extends Node
## EventBus: nơi khai báo các signal dùng chung giữa các hệ thống.
## Hệ thống phát signal qua EventBus, scene và UI kết nối để lắng nghe,
## nhờ vậy các hệ thống không cần tham chiếu trực tiếp tới nhau.

## Người chơi vừa ăn count món đồ ăn cùng lúc (PlayerStats cộng chỉ số, Player chạy hiệu ứng ăn).
@warning_ignore("unused_signal")
signal item_consumed(item: ItemData, count: int)

## Người chơi vừa tốn thể lực (mỗi lần đánh tài nguyên). Việc 1.6: PlayerStats nghe signal này.
@warning_ignore("unused_signal")
signal stamina_spent(amount: int)

## Xin rung màn hình nhẹ (strength: pixel, duration: giây). Camera của Player nghe signal này.
@warning_ignore("unused_signal")
signal screen_shake_requested(strength: float, duration: float)

## Yêu cầu mở menu thao tác (Ăn, Hủy…) cho ô đồ slot_index.
## anchor: vùng trên màn hình để đặt menu (ô được bấm, hoặc vị trí chuột với size 0).
@warning_ignore("unused_signal")
signal item_menu_requested(slot_index: int, anchor: Rect2)
