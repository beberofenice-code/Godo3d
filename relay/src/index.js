// The rooms of BetterToBeOut on the internet, for friends who are not on the same Wi-Fi. A Cloudflare Worker.
//
// Every room is one Durable Object, found by its code. It knows nothing of the game: it passes on what the phones say to
// each other and stores nothing. When the host is gone, so is the room.
//
// A phone opens a WebSocket to /room/<CODE> with these headers:
//   X-Version  of this protocol
//   X-As       host or guest
//   X-Key      made up by the phone. Whoever comes back with it sits in the same seat again.
//   X-Got      the number of the last frame it has heard
//   X-Back     1 if it was in this room before
// The first answer is text: {"id", "got", "new", "peers": [[id, away], ...]}. From then on both sides send frames:
//   u32 number  each side counts its own, from 1. 0 is only a sign of life, and is answered at once.
//   u32 got     the last number heard from the other side
//   any number of packets: u8 to (or from), u8 how, u32 length, the bytes
// "how" is Godot's transfer mode in the lower two bits, and the channel above them. What must arrive is kept until it is
// confirmed, and sent again when the line was cut. Anything else is left out while the line is jammed.
// To or from 0 is the room itself, see CAME to KICK.

const VERSION = "1";
const CODE = /^[A-HJ-NP-Z2-9]{6}$/;
const KEY = /^[0-9a-f]{32}$/;
const MUST_ARRIVE = 2;

// What the room says: one of these, and whom it is about.
const CAME = 1, LEFT = 2, AWAY = 3, BACK = 4;
// What the host says to the room.
const KICK = 9;

// Why a line is closed for good. After any other end the phone calls again.
const BYE = 4000, NO_ROOM = 4001, FULL = 4002, TAKEN = 4003, KICKED = 4004, HOST_GONE = 4005, BAD = 4006, OLD = 4007, MOVED = 4008;

// Three play. A few more can come in, so that the host can tell them that the room is full.
const SEATS = 6;
const IDS = 250;
// All in ms. Silent for so long, and the others are told that he is away.
const SILENT = 6000;
// Then his seat is his for so long. The phones themselves are less patient during a match.
const WAITS = 300_000;
// A frame that is not confirmed after so long: the line is jammed.
const LATE = 1000;
const CONFIRMS = 200;
const LONGEST = 12 * 3600_000;
// An empty room waits so long for the phones to hang up.
const LINGERS = 20_000;
// In bytes.
const KEEPS = 1 << 20;
const FRAME = 1 << 18;
const RATE = 100_000;
const BURST = 1_500_000;


export default {
	async fetch(request, env) {
		const [, what, code] = new URL(request.url).pathname.split("/");
		if (what !== "room" || !CODE.test(code ?? ""))
			return new Response("The rooms of BetterToBeOut\n");
		if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket")
			return new Response("Only the game can open this\n", { status: 426 });
		return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(request);
	},
};


// One phone, and what is on the way to it.
class Seat {
	constructor(id, key, now) {
		this.id = id;
		this.key = key;
		this.socket = null;
		this.away = false;
		this.heardAt = now;
		this.saidAt = 0;
		this.number = 0;
		this.got = 0;
		// Not confirmed yet, the oldest first: {number, at, size, frame}. Without a frame it is not worth sending again.
		this.flying = [];
		this.kept = 0;
		this.packets = [];
		this.mustArrive = false;
		this.may = BURST;
		this.mayAt = now;
	}

	put(from, how, bytes) {
		this.packets.push([from, how, bytes]);
		this.mustArrive ||= (how & 3) === MUST_ARRIVE;
	}

	flush(now) {
		const { packets, mustArrive } = this;
		if (!packets.length)
			return;
		this.packets = [];
		this.mustArrive = false;
		if (!mustArrive && (!this.socket || this.isJammed(now)))
			return;
		const size = packets.reduce((sum, [, , bytes]) => sum + 6 + bytes.length, 8);
		const frame = new Uint8Array(size);
		const view = new DataView(frame.buffer);
		view.setUint32(0, ++this.number, true);
		let at = 8;
		for (const [from, how, bytes] of packets) {
			view.setUint8(at, from);
			view.setUint8(at + 1, how);
			view.setUint32(at + 2, bytes.length, true);
			frame.set(bytes, at + 6);
			at += 6 + bytes.length;
		}
		this.flying.push({ number: this.number, at: now, size, frame: mustArrive ? frame : null });
		if (mustArrive)
			this.kept += size;
		this.send(frame, now);
	}

	send(frame, now) {
		if (!this.socket)
			return;
		new DataView(frame.buffer).setUint32(4, this.got, true);
		this.saidAt = now;
		try {
			this.socket.send(frame);
		} catch {
			// Just closed. Its last event is on the way.
		}
	}

	sign(now) {
		this.send(new Uint8Array(8), now);
	}

	confirm(got) {
		while (this.flying.length && this.flying[0].number <= got) {
			const { frame, size } = this.flying.shift();
			if (frame)
				this.kept -= size;
		}
	}

	isJammed(now) {
		return this.flying.length > 0 && now - this.flying[0].at > LATE;
	}

	// Everything that must arrive and may not have.
	again(now) {
		this.flying = this.flying.filter((one) => one.frame);
		for (const one of this.flying) {
			one.at = now;
			this.send(one.frame, now);
		}
	}

	// False if it sends far more than the game ever would.
	allows(size, now) {
		this.may = Math.min(BURST, this.may + (now - this.mayAt) * RATE / 1000) - size;
		this.mayAt = now;
		return this.may > 0;
	}

	close(why) {
		const socket = this.socket;
		this.socket = null;
		try {
			socket?.close(why, "");
		} catch {
			// Closed already.
		}
	}
}


export class Room {
	constructor(state) {
		this.state = state;
		this.seats = new Map();
		// Every line until both ends have hung up, also those that nobody sits at any more.
		this.lines = new Set();
		this.next = 2;
		this.since = 0;
		// Somebody came or went.
		this.busyAt = 0;
		this.timer = null;
	}

	async fetch(request) {
		const [phone, socket] = Object.values(new WebSocketPair());
		socket.accept();
		socket.binaryType = "arraybuffer";
		this.lines.add(socket);
		socket.addEventListener("close", () => this.lines.delete(socket));
		const why = this.enter(socket, request.headers);
		if (why)
			socket.close(why, "");
		this.busyAt = Date.now();
		this.watch();
		return new Response(null, { status: 101, webSocket: phone });
	}

	// 0, or why he cannot come in.
	enter(socket, headers) {
		const now = Date.now();
		const key = headers.get("X-Key") ?? "";
		if (headers.get("X-Version") !== VERSION)
			return OLD;
		if (!KEY.test(key))
			return BAD;
		let seat = [...this.seats.values()].find((one) => one.key === key);
		const isNew = !seat;
		if (isNew) {
			const isHost = headers.get("X-As") === "host";
			if (isHost && this.seats.has(1))
				return TAKEN;
			if (!isHost && (!this.seats.has(1) || headers.get("X-Back") === "1"))
				return NO_ROOM;
			if (!isHost && (this.seats.size >= SEATS || this.next > IDS))
				return FULL;
			seat = new Seat(isHost ? 1 : this.next++, key, now);
			this.tell(CAME, seat.id, now);
			this.seats.set(seat.id, seat);
			if (isHost)
				this.since = now;
		}
		// Whatever still comes in on his old line has been sent again on this one.
		seat.close(MOVED);
		seat.socket = socket;
		seat.heardAt = now;
		socket.addEventListener("message", (event) => {
			if (seat.socket === socket)
				this.hear(seat, event.data);
		});
		socket.addEventListener("close", (event) => this.onClosed(seat, socket, event.code));
		socket.addEventListener("error", () => this.onClosed(seat, socket, 1006));
		const peers = [...this.seats.values()].filter((one) => one !== seat).map((one) => [one.id, one.away]);
		socket.send(JSON.stringify({ id: seat.id, got: seat.got, new: isNew, peers }));
		if (!isNew) {
			seat.confirm(Number(headers.get("X-Got")) || 0);
			seat.again(now);
			this.wake(seat, now);
		}
		return 0;
	}

	hear(seat, data) {
		const now = Date.now();
		if (typeof data === "string" || data.byteLength < 8 || data.byteLength > FRAME || !seat.allows(data.byteLength, now))
			return this.leave(seat, BAD);
		const view = new DataView(data);
		const number = view.getUint32(0, true);
		seat.heardAt = now;
		seat.confirm(view.getUint32(4, true));
		this.wake(seat, now);
		if (number === 0)
			return seat.sign(now);
		// Heard before the line was cut.
		if (number <= seat.got)
			return;
		seat.got = number;
		let at = 8;
		while (at + 6 <= data.byteLength) {
			const to = view.getUint8(at), how = view.getUint8(at + 1), size = view.getUint32(at + 2, true);
			if (at + 6 + size > data.byteLength)
				return this.leave(seat, BAD);
			const bytes = new Uint8Array(data, at + 6, size);
			at += 6 + size;
			if (to !== 0)
				this.seats.get(to)?.put(seat.id, how, bytes);
			else if (seat.id === 1 && bytes[0] === KICK && bytes[1] !== 1 && this.seats.has(bytes[1]))
				this.leave(this.seats.get(bytes[1]), KICKED);
		}
		this.flush(now);
		if (now - seat.saidAt > CONFIRMS)
			seat.sign(now);
	}

	flush(now) {
		for (const seat of [...this.seats.values()]) {
			seat.flush(now);
			if (seat.kept > KEEPS)
				this.leave(seat, BAD);
		}
	}

	// To everybody but the one it is about.
	tell(what, id, now) {
		for (const seat of this.seats.values())
			if (seat.id !== id)
				seat.put(0, MUST_ARRIVE, new Uint8Array([what, id]));
		this.flush(now);
	}

	wake(seat, now) {
		if (seat.away) {
			seat.away = false;
			this.tell(BACK, seat.id, now);
		}
	}

	onClosed(seat, socket, code) {
		try {
			socket.close(1000, "");
		} catch {
			// Closed on both ends.
		}
		if (seat.socket !== socket)
			return;
		seat.socket = null;
		if (code === BYE)
			this.leave(seat, BYE);
		else
			this.miss(seat);
	}

	miss(seat) {
		if (!seat.away) {
			seat.away = true;
			this.tell(AWAY, seat.id, Date.now());
		}
	}

	// For good. With the host everybody has to go.
	leave(seat, why) {
		if (this.seats.get(seat.id) !== seat)
			return;
		seat.flush(Date.now());
		this.seats.delete(seat.id);
		seat.close(why);
		if (seat.id !== 1)
			this.tell(LEFT, seat.id, Date.now());
		else
			for (const other of [...this.seats.values()])
				this.leave(other, HOST_GONE);
		if (!this.seats.size)
			this.next = 2;
		this.busyAt = Date.now();
	}

	// Looks after the room every second. That does not keep it: Cloudflare forgets a room about a minute after its last line
	// was closed. A host who is out to send the code, and whose phone closed the line, gets it anew under the same code.
	watch() {
		this.timer ??= setTimeout(() => {
			this.timer = null;
			if (this.seats.size || this.lines.size)
				this.watch();
			this.look();
		}, 1000);
	}

	look() {
		const now = Date.now();
		for (const seat of [...this.seats.values()]) {
			if (now - seat.heardAt > WAITS || now - this.since > LONGEST)
				this.leave(seat, BYE);
			else if (now - seat.heardAt > SILENT)
				this.miss(seat);
		}
		// A phone that sleeps does not hang up, and an empty room would stay in memory as long as its line, on the clock all day.
		if (!this.seats.size && this.lines.size && now - this.busyAt > LINGERS)
			this.state.abort("The room is empty, but a phone has not hung up");
	}
}
