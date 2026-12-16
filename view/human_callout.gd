class_name HumanCallout
extends RefCounted
## What the human's speech bubble says (CapsuleView): the phone's news while
## a stop or a stunt is telegraphed, then while it plays out.


static func of(ap: HumanAutopilot) -> String:
	if ap.is_fallen():
		return "Phone broken!"
	if ap.state == HumanAutopilot.State.STUMBLE:
		return "Bonk!"
	if ap.bump_warn:
		return "Watch out!"
	if ap.is_telegraphing():
		match ap.pending:
			HumanAutopilot.State.STOP:
				return "Ring-ring..."
			HumanAutopilot.State.TURN:
				return "Typing..."
			HumanAutopilot.State.SELFIE:
				return "Selfie time..."
			HumanAutopilot.State.DASH:
				return "Ooh..."
			HumanAutopilot.State.SIGNAL:
				return "No signal..."
			HumanAutopilot.State.CALL:
				return "Hello?..."
	match ap.state:
		HumanAutopilot.State.STOP:
			return "Texting"
		HumanAutopilot.State.TURN:
			return "Typing"
		HumanAutopilot.State.SELFIE:
			return "Selfie!"
		HumanAutopilot.State.DASH:
			return "Ooh!"
		HumanAutopilot.State.SIGNAL:
			return "No signal"
		HumanAutopilot.State.CALL:
			return "On a call"
	return ""
