extends RefCounted
## Standard QR version 2-L, byte mode, mask zero. Only short ASCII room invitations.
const N := 25

static func multiply(a: int, b: int) -> int:
	var x := 0
	for bit in range(7,-1,-1):
		x = (x << 1) ^ ((x >> 7) * 0x11d)
		if b & (1 << bit):
			x ^= a
	return x

static func image(text: String) -> Image:
	assert(text.length() <= 32)
	var data := PackedByteArray([0x40 | (text.length() >> 4)])
	var carry := text.length() & 15
	for b in text.to_ascii_buffer():
		data.append((carry << 4) | (b >> 4))
		carry = b & 15
	data.append(carry << 4)
	var pad := 236
	while data.size() < 34:
		data.append(pad)
		pad ^= 253
	var divisor := PackedByteArray([216,194,159,111,199,94,95,113,157,193])
	var ecc := PackedByteArray()
	ecc.resize(10)
	for b in data:
		var factor := b ^ ecc[0]
		for i in range(10):
			ecc[i] = (ecc[i+1] if i < 9 else 0) ^ multiply(factor, divisor[i])
	data.append_array(ecc)
	data.append(0)
	var grid := PackedInt32Array()
	grid.resize(N*N)
	grid.fill(-1)
	for i in range(N):
		grid[6*N+i] = 1 - i%2
		grid[i*N+6] = 1 - i%2
	for center in [Vector2i(3,3),Vector2i(21,3),Vector2i(3,21),Vector2i(18,18)]:
		var small: bool = center.y == 18
		var r := 2 if small else 4
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				var pos: Vector2i = center + Vector2i(x,y)
				if Rect2i(0,0,N,N).has_point(pos):
					var d := maxi(absi(x),absi(y))
					grid[pos.y*N+pos.x] = int(d != 1 if small else d != 2 and d != 4)
	for i in range(15):
		var bit := (0x77c4 >> i) & 1
		if i < 8:
			grid[(i if i < 6 else i+1)*N+8] = bit
			grid[8*N+N-1-i] = bit
		else:
			grid[8*N+(7 if i == 8 else 14-i)] = bit
			grid[(N-15+i)*N+8] = bit
	grid[(N-8)*N+8] = 1
	var index := 0
	var up := true
	for col in range(24,0,-2):
		var right := col if col > 6 else col-1
		for row in range(N):
			var y := N-1-row if up else row
			for x in [right,right-1]:
				if grid[y*N+x] < 0:
					var bit := (data[index >> 3] >> (7-index%8)) & 1
					grid[y*N+x] = bit ^ int((x+y)%2 == 0)
					index += 1
		up = not up
	var img := Image.create(N+8,N+8,false,Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in range(N):
		for x in range(N):
			if grid[y*N+x]:
				img.set_pixel(x+4,y+4,Color.BLACK)
	img.resize(264,264,Image.INTERPOLATE_NEAREST)
	return img
