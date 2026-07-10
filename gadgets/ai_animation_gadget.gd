@tool
extends Object
class_name AIAnimationGadget

const DEFAULT_EASING = EasingGadget.EASE_LINEAR

static func sample_channel_progress(
	template_text: String,
	progress: float,
	channel := "y",
	loops := false,
	default_value := 0.0
) -> float:

	var keyframes = parse_channel_keyframes(template_text, channel)

	if keyframes.size() == 0:
		return default_value

	var last_frame = keyframes[keyframes.size() - 1]["frame"]

	if last_frame <= 0.0:
		return keyframes[keyframes.size() - 1]["value"]

	var frame = clampf(progress, 0.0, 1.0) * last_frame

	if loops:
		frame = wrapf(frame, 0.0, last_frame)

	return sample_keyframes(keyframes, frame, default_value)


static func sample_channel_seconds(
	template_text: String,
	elapsed_seconds: float,
	channel := "y",
	authored_fps := 30.0,
	loops := true,
	default_value := 0.0
) -> float:

	var keyframes = parse_channel_keyframes(template_text, channel)

	if keyframes.size() == 0:
		return default_value

	var frame = elapsed_seconds * maxf(authored_fps, 0.001)
	var last_frame = keyframes[keyframes.size() - 1]["frame"]

	if loops and last_frame > 0.0:
		frame = wrapf(frame, 0.0, last_frame)

	return sample_keyframes(keyframes, frame, default_value)


static func get_duration_seconds(template_text: String, authored_fps := 30.0) -> float:

	return get_duration_frames(template_text) / maxf(authored_fps, 0.001)


static func get_duration_frames(template_text: String) -> float:

	var keyframes = parse_keyframes(template_text)

	if keyframes.size() == 0:
		return 0.0

	return keyframes[keyframes.size() - 1]["frame"]


static func sample_keyframes(
	keyframes: Array,
	frame: float,
	default_value := 0.0
) -> float:

	if keyframes.size() == 0:
		return default_value

	if frame <= keyframes[0]["frame"]:
		return keyframes[0]["value"]

	for index in range(keyframes.size() - 1):
		var from_key = keyframes[index]
		var to_key = keyframes[index + 1]

		if frame > to_key["frame"]:
			continue

		var segment_length = maxf(to_key["frame"] - from_key["frame"], 0.001)
		var progress = (frame - from_key["frame"]) / segment_length
		var eased_progress = EasingGadget.apply(
			progress,
			from_key.get("easing", DEFAULT_EASING)
		)

		return lerpf(from_key["value"], to_key["value"], eased_progress)

	return keyframes[keyframes.size() - 1]["value"]


static func parse_channel_keyframes(template_text: String, channel := "y") -> Array:

	var all_keyframes = parse_keyframes(template_text)
	var channel_keyframes := []

	for keyframe in all_keyframes:
		if keyframe.get("channel", "") == channel:
			channel_keyframes.append(keyframe)

	return channel_keyframes


static func parse_keyframes(template_text: String) -> Array:

	var tokens = template_text.strip_edges().split("_", false)
	var keyframes := []
	var index := 0

	while index < tokens.size():
		if not is_frame_token(tokens[index]):
			index += 1
			continue

		if index + 1 >= tokens.size():
			break

		var value_data = parse_value_token(tokens[index + 1])

		if value_data.is_empty():
			index += 1
			continue

		var keyframe = {
			"frame": parse_frame_token(tokens[index]),
			"value": value_data["value"],
			"channel": value_data["channel"],
			"easing": DEFAULT_EASING,
		}

		index += 2
		var easing_words := []

		while index < tokens.size() and not is_frame_token(tokens[index]):
			easing_words.append(tokens[index])
			index += 1

		if easing_words.size() > 0:
			keyframe["easing"] = normalize_easing(join_easing_words(easing_words))

		keyframes.append(keyframe)

	keyframes.sort_custom(func(a, b): return a["frame"] < b["frame"])
	return keyframes


static func is_frame_token(token: String) -> bool:

	if not token.ends_with("f"):
		return false

	return token.substr(0, token.length() - 1).is_valid_float()


static func parse_frame_token(token: String) -> float:

	return token.substr(0, token.length() - 1).to_float()


static func parse_value_token(token: String) -> Dictionary:

	var number_text := ""
	var channel_text := ""

	for index in range(token.length()):
		var letter = token.substr(index, 1)

		if (
			letter == "."
			or letter == "-"
			or letter == "+"
			or "0123456789".contains(letter)
		):
			number_text += letter
		else:
			channel_text += letter

	if number_text == "" or channel_text == "":
		return {}

	return {
		"value": number_text.to_float(),
		"channel": channel_text,
	}


static func join_easing_words(words: Array) -> String:

	var text := ""

	for index in range(words.size()):
		if index > 0:
			text += "_"

		text += str(words[index])

	return text


static func normalize_easing(easing_text: String) -> String:

	match easing_text.to_lower():

		"linear":
			return EasingGadget.EASE_LINEAR

		"auto":
			return EasingGadget.EASE_AUTO

		"cubic_in", "ease_in_cubic":
			return EasingGadget.EASE_IN_CUBIC

		"cubic_out", "ease_out_cubic":
			return EasingGadget.EASE_OUT_CUBIC

		"cubic_inout", "cubic_in_out", "ease_in_out_cubic":
			return EasingGadget.EASE_IN_OUT_CUBIC

		"quint_out", "ease_out_quint":
			return EasingGadget.EASE_OUT_QUINT

		_:
			return easing_text
