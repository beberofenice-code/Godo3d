class_name RoomCode
## The six characters a friend types to find a room. On a local network the code is the address of the host, mixed up:
## so it works even where the router does not let phones find each other. The numbers that are left are rooms on the internet.

## No I, O, 0 and 1, which look alike.
const KEYS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const LENGTH := 6
const BITS := 30
const MASK := (1 << BITS) - 1
## Odd, so that it can be undone.
const MIX := 0x2545F491
## Numbers up to here are addresses: 192.168.x.x, 172.16.x.x to 172.31.x.x, 10.x.x.x.
const SMALL := 1 << 16
const MIDDLE := 1 << 20
const LARGE := 1 << 24
const ADDRESSES := SMALL + MIDDLE + LARGE
const PLACES := 1 << 25


## `salt` makes the code of each new room a different one.
static func make(address: String, salt: int) -> String:
	var number := _number(address)
	if number < 0:
		# Not a local address. The room can only be found in the list.
		number = ADDRESSES + absi(hash([address, salt])) % (PLACES - ADDRESSES)
	return _write((salt & 31) << 25 | number)


## One of 500 million. The server knows whose it is.
static func make_online() -> String:
	return _write(randi_range(0, 31) << 25 | randi_range(ADDRESSES, PLACES - 1))


## The address of the host. Empty if the code holds none.
static func address(code: String) -> String:
	if not is_whole(code):
		return ""
	var number := 0
	for i in LENGTH:
		number |= KEYS.find(code[i]) << 5 * i
	number = _unmix(number) & (PLACES - 1)
	if number < SMALL:
		return "192.168.%d.%d" % [number >> 8, number & 255]
	number -= SMALL
	if number < MIDDLE:
		return "172.%d.%d.%d" % [16 + (number >> 16), number >> 8 & 255, number & 255]
	number -= MIDDLE
	if number < LARGE:
		return "10.%d.%d.%d" % [number >> 16, number >> 8 & 255, number & 255]
	return ""


static func is_whole(code: String) -> bool:
	if code.length() != LENGTH:
		return false
	for key in code:
		if key not in KEYS:
			return false
	return true


static func _write(number: int) -> String:
	number = _mix(number)
	var code := ""
	for i in LENGTH:
		code += KEYS[number & 31]
		number >>= 5
	return code


## The dash is only shown, never typed.
static func shown(code: String) -> String:
	return code.left(2) + "-" + code.substr(2) if code else ""


static func _number(address_: String) -> int:
	var parts := Array(address_.split(".")).map(func(part: String) -> int: return part.to_int())
	if parts.size() != 4 or not address_.is_valid_ip_address():
		return -1
	var last: int = parts[2] << 8 | parts[3]
	if parts[0] == 192 and parts[1] == 168:
		return last
	if parts[0] == 172 and parts[1] >= 16 and parts[1] < 32:
		return SMALL + (parts[1] - 16 << 16 | last)
	if parts[0] == 10:
		return SMALL + MIDDLE + (parts[1] << 16 | last)
	return -1


static func _mix(number: int) -> int:
	number ^= number >> 15
	number = number * MIX & MASK
	return number ^ number >> 15


static func _unmix(number: int) -> int:
	number ^= number >> 15
	# The inverse of an odd number, by Newton.
	var back := MIX
	for i in 5:
		back = back * (2 - MIX * back) & MASK
	number = number * back & MASK
	return number ^ number >> 15
