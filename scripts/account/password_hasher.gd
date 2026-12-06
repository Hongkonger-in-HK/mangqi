## Phase-1 password hash: random salt + SHA256(salt || password UTF-8). Never stores plaintext.
class_name MangqiPasswordHasher
extends RefCounted

const SALT_BYTE_LENGTH := 16

static func hash_password(password: String) -> Dictionary:
	## Returns { "salt": base64, "hash": base64 }.
	var salt: PackedByteArray = Crypto.new().generate_random_bytes(SALT_BYTE_LENGTH)
	var salt_b64 := Marshalls.raw_to_base64(salt)
	var hash_b64 := _compute_hash_base64(salt, password)
	return {"salt": salt_b64, "hash": hash_b64}

static func verify(password: String, salt_base64: String, expected_hash_base64: String) -> bool:
	if salt_base64.is_empty() or expected_hash_base64.is_empty():
		return false
	var salt := Marshalls.base64_to_raw(salt_base64)
	if salt.size() == 0:
		return false
	var actual := _compute_hash_base64(salt, password)
	return _fixed_time_equals(actual, expected_hash_base64)

static func _compute_hash_base64(salt: PackedByteArray, password: String) -> String:
	var password_bytes := password.to_utf8_buffer()
	var combined := PackedByteArray()
	combined.append_array(salt)
	combined.append_array(password_bytes)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(combined)
	var digest := ctx.finish()
	return Marshalls.raw_to_base64(digest)

static func _fixed_time_equals(a: String, b: String) -> bool:
	if a.length() != b.length():
		return false
	var diff := 0
	for i in a.length():
		diff |= a.unicode_at(i) ^ b.unicode_at(i)
	return diff == 0
