@tool
extends Object
class_name EasingGadget

const EASE_LINEAR = "linear"
const EASE_AUTO = "auto"
const EASE_IN_CUBIC = "ease_in_cubic"
const EASE_OUT_CUBIC = "ease_out_cubic"
const EASE_IN_OUT_CUBIC = "ease_in_out_cubic"
const EASE_OUT_QUINT = "ease_out_quint"

static func apply(progress: float, easing := EASE_OUT_CUBIC) -> float:

	var t = clampf(progress, 0.0, 1.0)

	match easing:

		EASE_AUTO:
			return ease_out_quad(t)

		EASE_IN_CUBIC:
			return ease_in_cubic(t)

		EASE_IN_OUT_CUBIC:
			return ease_in_out_cubic(t)

		EASE_OUT_QUINT:
			return ease_out_quint(t)

		EASE_LINEAR:
			return t

		_:
			return ease_out_cubic(t)


static func time_to_apex_progress(
	elapsed_time: float,
	time_to_apex: float,
	easing := EASE_OUT_CUBIC
) -> float:

	var progress: float = elapsed_time / maxf(time_to_apex, 0.001)
	return apply(progress, easing)


static func ease_in_cubic(t: float) -> float:

	return t * t * t


static func ease_out_quad(t: float) -> float:

	return 1.0 - (1.0 - t) * (1.0 - t)


static func ease_out_cubic(t: float) -> float:

	return 1.0 - pow(1.0 - t, 3.0)


static func ease_in_out_cubic(t: float) -> float:

	if t < 0.5:
		return 4.0 * t * t * t

	return 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5


static func ease_out_quint(t: float) -> float:

	return 1.0 - pow(1.0 - t, 5.0)
