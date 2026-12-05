extends Node
## EventBus: nơi khai báo các signal dùng chung giữa các hệ thống.
## Hệ thống phát signal qua EventBus, scene và UI kết nối để lắng nghe,
## nhờ vậy các hệ thống không cần tham chiếu trực tiếp tới nhau.

## Người chơi vừa ăn/dùng hết một món đồ ăn (việc 1.6: chỉ số đói nghe signal này).
@warning_ignore("unused_signal")
signal item_consumed(item: ItemData)
