class_name SurvivalBalance
extends Resource
## Số liệu cân bằng cho Đói và Thể lực (PlayerStats đọc từ data/balance/survival_balance.tres).

@export_group("Hunger")
## Điểm no mất đi sau mỗi 10 phút game.
@export_range(0.0, 10.0, 0.1) var hunger_decay_per_10_min: float = 1.0
## No dưới mức này là đói: thể lực tối đa bị giới hạn ở hungry_stamina_cap.
@export_range(0.0, 100.0, 1.0) var hungry_threshold: float = 25.0
## Thể lực tối đa khi đang đói.
@export_range(0.0, 100.0, 1.0) var hungry_stamina_cap: float = 60.0
## Hệ số tốc độ đi khi no về 0 (0.7 = chậm còn 70%).
@export_range(0.1, 1.0, 0.05) var starving_speed_multiplier: float = 0.7

@export_group("Sickness")
## Thể lực mất ngay khi bị đau bụng.
@export_range(0.0, 100.0, 1.0) var sick_stamina_loss: float = 20.0
## Thời gian đau bụng (phút game).
@export_range(0.0, 600.0, 10.0) var sick_duration_minutes: float = 60.0
