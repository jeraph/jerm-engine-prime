@tool
extends Resource
class_name AIAnimationTemplate

# A small frame-authored motion card.
# Example:
# 0f_0y_cubic_inout_15f_1.0y_cubic_out_30f_0y
#
# Read as:
# frame 0 has y value 0, ease toward frame 15 with cubic_inout,
# frame 15 has y value 1, ease toward frame 30 with cubic_out,
# frame 30 returns y to 0.
@export_multiline var template_text := ""
@export var authored_fps := 30.0
@export var loops := true


func get_duration_seconds() -> float:

	return AIAnimationGadget.get_duration_seconds(template_text, authored_fps)


func sample_channel_seconds(
	elapsed_seconds: float,
	channel := "y",
	default_value := 0.0
) -> float:

	return AIAnimationGadget.sample_channel_seconds(
		template_text,
		elapsed_seconds,
		channel,
		authored_fps,
		loops,
		default_value
	)


func sample_channel_progress(
	progress: float,
	channel := "y",
	default_value := 0.0
) -> float:

	return AIAnimationGadget.sample_channel_progress(
		template_text,
		progress,
		channel,
		loops,
		default_value
	)
