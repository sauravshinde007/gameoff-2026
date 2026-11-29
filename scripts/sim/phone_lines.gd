class_name PhoneLines
extends RefCounted
## Wording for the random phone calls PhoneDispatcher builds. Each call kind has several variants;
## a variant may be tied to a time of day ("when"; empty = any time). The dispatcher picks one at
## random, never the same twice in a row. Choices and call logic never depend on the wording.
## Placeholders: {name} caller name, {time} arrival time, {room} room name.

const MORNING: StringName = &"morning"
const AFTERNOON: StringName = &"afternoon"
const EVENING: StringName = &"evening"
const NIGHT: StringName = &"night"

## Game minutes of the day (0 to 1440) where each period starts.
const AFTERNOON_FROM: int = 12 * 60
const EVENING_FROM: int = 17 * 60
const NIGHT_FROM: int = 21 * 60
const MORNING_FROM: int = 5 * 60

## "Do you have a room? What does it cost?" Amy's own reply line comes from the dispatcher.
const ENQUIRY: Array[Dictionary] = [
	{"ask": "Hi, do you have any vacancies tonight? And what is the rate?",
		"free": "Thanks, I'll think about it.", "full": "Okay. Thanks anyway."},
	{"when": [MORNING], "ask": "Morning. Is there a room free for tonight? How much is it?",
		"free": "Good to know. I'll call back.", "full": "Shame. Thanks for checking."},
	{"when": [MORNING], "ask": "Hello? I'm on the road early. Any rooms tonight, and what's the price?",
		"free": "Fair enough. I'll see how far I get.", "full": "No luck, then. Thanks."},
	{"when": [AFTERNOON], "ask": "Afternoon. Got anything open for the night? What do you charge?",
		"free": "Alright. I'll let you know.", "full": "Right. I'll try the next place."},
	{"when": [AFTERNOON], "ask": "Hi there. How much for a night, and are you full?",
		"free": "That's reasonable. I might swing by.", "full": "Full. Of course. Thanks."},
	{"when": [EVENING], "ask": "Evening. It's getting dark and I'm tired. Any rooms left?",
		"free": "Good. Still deciding, though.", "full": "Another full one. Thanks anyway."},
	{"when": [EVENING, NIGHT], "ask": "Sorry to call so late. Do you have a bed, and what's it cost?",
		"free": "Okay. I'll think about it on the road.", "full": "Understood. Thanks."},
	{"when": [NIGHT], "ask": "I know it's late. Is there any room at all?",
		"free": "Thank you. I'm not far.", "full": "Never mind. I'll keep driving."},
	{"ask": "Quick question. Vacancies tonight? And your nightly rate?",
		"free": "Great. That helps.", "full": "Thanks anyway. Bye."},
	{"ask": "Hello, I'm calling about a room. What's the price, and are you open?",
		"free": "Okay. I'll be in touch.", "full": "Thanks for letting me know."},
]

## A booking call. The caller's name comes from the dispatcher.
const RESERVATION: Array[Dictionary] = [
	{"hello": "Hello, front desk? Do you have a room for tonight?",
		"arrive": "I'd get in around {time}. The name is {name}."},
	{"when": [MORNING], "hello": "Good morning. I'd like to book a room for tonight, please.",
		"arrive": "I should arrive near {time}. It's {name}."},
	{"when": [MORNING], "hello": "Hi, I'm planning ahead. Can I reserve a room for tonight?",
		"arrive": "Probably around {time}. Put it under {name}."},
	{"when": [AFTERNOON], "hello": "Afternoon. Any chance of a room for tonight?",
		"arrive": "I can be there by {time}. Name's {name}."},
	{"when": [AFTERNOON], "hello": "Hello. I'm still a few hours out. Can you hold a room?",
		"arrive": "Say {time}. The name is {name}."},
	{"when": [EVENING], "hello": "Evening. I'm on the highway and I need a bed. Any room free?",
		"arrive": "I'll be there around {time}. {name}."},
	{"when": [EVENING, NIGHT], "hello": "Hi, sorry for the late call. Can I book for tonight?",
		"arrive": "I'll get there about {time}. It's {name}."},
	{"when": [NIGHT], "hello": "I know it's late. Can you still book me a room?",
		"arrive": "I'll be there near {time}. The name's {name}."},
	{"hello": "Hello, I'd like to reserve a room. One night.",
		"arrive": "Arriving about {time}. Name is {name}."},
	{"hello": "Hi. Is it possible to book ahead with you?",
		"arrive": "Around {time} should do. {name}."},
]

## A caller with a booking who cannot come.
const CANCELLATION: Array[Dictionary] = [
	{"a": "Hello? I booked a room for tonight under {name}.",
		"b": "Something came up. I need to cancel, I'm sorry."},
	{"when": [MORNING], "a": "Morning. This is {name}. I have a reservation with you.",
		"b": "My plans changed. Can you cancel it?"},
	{"when": [AFTERNOON], "a": "Hi, it's {name}. I booked a room earlier.",
		"b": "The car's giving trouble. I won't make it. Cancel it, please."},
	{"when": [EVENING, NIGHT], "a": "Hello. {name} here. I reserved a room for tonight.",
		"b": "I'm not going to make it. Sorry for the short notice."},
	{"a": "Hi, I'm {name}. It's about my booking.",
		"b": "I found somewhere closer. Could you cancel it?"},
]

## How a staying guest opens a service call.
const SERVICE_OPENERS: Array[Dictionary] = [
	{"text": "Hello, front desk? This is {room}."},
	{"text": "Hi, it's {room} calling."},
	{"text": "Hello? {room} here."},
	{"when": [MORNING], "text": "Morning. Sorry to bother you. {room} here."},
	{"when": [MORNING], "text": "Good morning, front desk. This is {room}."},
	{"when": [AFTERNOON], "text": "Afternoon. It's {room}."},
	{"when": [AFTERNOON], "text": "Hi again. {room} calling."},
	{"when": [EVENING], "text": "Evening. {room} here."},
	{"when": [EVENING, NIGHT], "text": "Hello, front desk? {room}. Sorry to ring so late."},
	{"when": [NIGHT], "text": "It's {room}. I know it's late."},
]

## What the guest asks for, by request type. Falls back to GuestManager.REQUEST_INFO[type]["call"].
const SERVICE_ASKS: Dictionary = {
	&"towels": ["Could you send up some extra towels?",
			"We're short on towels. Could someone bring a couple?",
			"Any chance of fresh towels in here?"],
	&"pillows": ["Could I get a couple of extra pillows?",
			"These pillows are flat. Could I get some more?",
			"Do you have spare pillows I could borrow?"],
	&"ice": ["Could someone bring a bucket of ice?",
			"Any chance of some ice up here?",
			"I'd love a bucket of ice, if the machine's working."],
	&"coffee": ["Could I get a pot of coffee sent over?",
			"Is there any coffee going? I'd take a pot.",
			"Could someone bring coffee? I'll pay for it."],
	&"cleaning": ["The room needs a quick clean, please.",
			"Could someone tidy up in here? It's a mess.",
			"Would you send someone to clean the room?"],
	&"maintenance": ["Something in the room is broken. Can someone take a look?",
			"The light in here keeps dying. Can someone look at it?",
			"Something's not working in here. Could you send someone?"],
	&"wakeup": ["Could you give me a wake-up call?",
			"Could I book a wake-up call, please?",
			"I need an alarm. Can you ring my room in the morning?"],
}


## Period of the day for a game minute (0 to 1440).
static func period(minute: int) -> StringName:
	var m: int = posmod(minute, 24 * 60)
	if m >= NIGHT_FROM or m < MORNING_FROM:
		return NIGHT
	if m >= EVENING_FROM:
		return EVENING
	if m >= AFTERNOON_FROM:
		return AFTERNOON
	return MORNING


## Indices of the variants that fit this period.
static func eligible(variants: Array, current: StringName) -> Array[int]:
	var out: Array[int] = []
	for i: int in variants.size():
		var when: Array = (variants[i] as Dictionary).get("when", [])
		if when.is_empty() or when.has(current):
			out.append(i)
	return out
