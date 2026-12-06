class_name SurvivalBalance
extends Resource
## Số liệu cân bằng cho Máu, No, Nước, Thể lực
## (PlayerStats đọc từ data/balance/survival_balance.tres).

@export_group("Health")
## Máu hồi sau mỗi 10 phút game, khi cả No và Nước từ well_fed_threshold trở lên.
@export_range(0.0, 20.0, 0.1) var health_regen_per_10_min: float = 1.0
## No và Nước đều từ mức này trở lên thì máu tự hồi.
@export_range(0.0, 100.0, 1.0) var well_fed_threshold: float = 50.0
## Máu dưới mức này: trạng thái "Máu thấp", màn hình đỏ ở viền.
@export_range(0.0, 100.0, 1.0) var low_health_threshold: float = 25.0

@export_group("Hunger")
## Điểm no mất đi sau mỗi 10 phút game.
@export_range(0.0, 10.0, 0.1) var hunger_decay_per_10_min: float = 1.0
## No dưới mức này: trạng thái "Đói", thể lực hồi chậm hơn.
@export_range(0.0, 100.0, 1.0) var hungry_threshold: float = 25.0
## Hệ số tốc độ hồi thể lực khi đói (0.5 = hồi chậm một nửa).
@export_range(0.0, 1.0, 0.05) var hungry_stamina_regen_multiplier: float = 0.5
## Hệ số tốc độ đi khi no về 0 ("Đói lả").
@export_range(0.1, 1.0, 0.05) var starving_speed_multiplier: float = 0.7
## Máu mất sau mỗi 10 phút game khi no về 0.
@export_range(0.0, 20.0, 0.1) var starving_health_loss_per_10_min: float = 2.0

@export_group("Thirst")
## Điểm nước mất đi sau mỗi 10 phút game.
@export_range(0.0, 10.0, 0.1) var thirst_decay_per_10_min: float = 2.0
## Nước dưới mức này: trạng thái "Khát", không chạy nhanh được.
@export_range(0.0, 100.0, 1.0) var thirsty_threshold: float = 25.0
## Máu mất sau mỗi 10 phút game khi nước về 0 ("Mất nước").
@export_range(0.0, 20.0, 0.1) var dehydrated_health_loss_per_10_min: float = 4.0
## Điểm nước hồi mỗi lần múc nước sông uống.
@export_range(0.0, 100.0, 1.0) var drink_thirst_restore: float = 25.0

@export_group("Stamina")
## Thể lực tự hồi mỗi giây thật khi không chạy nhanh.
@export_range(0.0, 50.0, 0.5) var stamina_regen_per_second: float = 10.0
## Sau khi tốn thể lực, chờ bấy nhiêu giây mới bắt đầu hồi.
@export_range(0.0, 5.0, 0.1) var stamina_regen_delay: float = 1.0
## Kiệt sức (thể lực về 0) thì phải hồi tới mức này mới chạy, chặt hái lại được.
@export_range(0.0, 100.0, 1.0) var exhausted_recover_stamina: float = 20.0
## Hệ số tốc độ khi giữ phím chạy nhanh.
@export_range(1.0, 3.0, 0.05) var sprint_speed_multiplier: float = 1.6
## Thể lực tốn mỗi giây khi chạy nhanh.
@export_range(0.0, 50.0, 0.5) var sprint_stamina_per_second: float = 12.0

@export_group("Sickness")
## Thể lực mất ngay khi bị đau bụng.
@export_range(0.0, 100.0, 1.0) var sick_stamina_loss: float = 20.0
## Thời gian đau bụng (phút game).
@export_range(0.0, 600.0, 10.0) var sick_duration_minutes: float = 60.0
## Hệ số tốc độ hồi thể lực khi đau bụng.
@export_range(0.0, 1.0, 0.05) var sick_stamina_regen_multiplier: float = 0.5
