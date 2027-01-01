// Everything the game says.
export const SHOUT = {
    fall: ["Aaaah!", "Gnaaa!", "Oh-oh!", "Not agaaain!", "Bye!", "Who took the floor?"],
    hit: ["Uff!", "Brabba!", "Ey!", "My knees!", "Rude!"],
    bonk: ["Donk!", "Mpf!", "Since when?", "That was a wall."],
    flat: ["Pffft!", "Squik!", "I'm a stamp.", "Send me by mail."],
    boing: ["Huiii!", "Wasn't me!", "I can fly!"],
    eraser: ["Hehe!", "Oops!", "Tidy!"], bump: ["Hopp!", "Make way!"], spring: ["Boiiing!", "Byeee!"],
    gun: ["Say cheese!", "Nothing personal!", "Hold still!"], fart: ["Pardon!", "Beans.", "Wasn't me!", "Turbo!"], bolt: ["Zeus, please!", "Look up!", "Weather's changing!"],
    shot: ["Ow, my behind!", "Hey!", "Medic!"], zap: ["Bzzzt!", "Crispy.", "My hair!"], stink: ["Eugh!", "Who was that?!", "My eyes!"], dodge: ["Missed!", "Too slow!", "Ha, nope!"],
    no: ["Not here!"], fin: ["Yeah!", "Ha!", "Finally!", "Mamma!"]
}
// a: who did it, b: to whom
export const NEWS = {
    hit: ["{a} sent {b} flying", "{b} met a wave from {a}", "{a} says hello to {b}"],
    fall: ["{a} rubbed out the floor under {b}", "{b} fell for {a}'s eraser"],
    shot: ["{a} shot {b} in the behind", "{b} stopped a cork from {a}"],
    zap: ["{a} had {b} grilled", "{b} got a charge out of {a}"],
    stink: ["{b} smelled what {a} had for lunch", "{a} let one go. {b} found it"],
    dodge: ["{a} missed {b}", "{b} got away from {a}'s shot"]
}
export const NEWS_BY_YOU = {
    hit: ["You sent {b} flying", "{b} met your wave"],
    fall: ["You rubbed out the floor under {b}", "{b} fell for your eraser"],
    shot: ["You shot {b} in the behind", "Bullseye: {b}"],
    zap: ["You had {b} grilled", "Thunder delivered to {b}"],
    stink: ["{b} smelled your lunch", "{b} ran into your cloud"],
    dodge: ["{b} got away from your shot"]
}
export const NEWS_TO_YOU = {
    hit: ["{a} sent you flying", "That wave was from {a}"],
    fall: ["{a} rubbed out the floor under you", "You fell for {a}'s eraser"],
    shot: ["{a} shot you in the behind"],
    zap: ["{a} had you grilled", "That thunder was from {a}"],
    stink: ["That smell is from {a}", "{a} had beans. Now you know"],
    dodge: ["{a} missed you"]
}
export const HEAD = {
    first: ["Unstoppable. Mostly.", "Gravity asks for a rematch.", "Somebody check those shoes."],
    alone: ["You beat the machines. They're updating.", "First! The others are made of numbers."],
    middle: ["Solid. Like the wall you hit.", "Not first, not last, very alive.", "The podium was right there."],
    last: ["You got to see the whole track.", "The scenic route is also a route.", "Last, but with style."],
    none: ["The line won this one.", "You're still out there somewhere."]
}
export const AWARDS = [
    { k: "zap", min: 2, say: "{a} was struck {n} times and can charge phones now", you: "You were struck {n} times and can charge phones now" },
    { k: "shot", min: 2, say: "{a} caught {n} shots. With the behind", you: "You caught {n} shots. With your behind" },
    { k: "stink", min: 2, say: "{a} breathed in {n} clouds and wants fresh air", you: "You breathed in {n} clouds. Fresh air, anyone?" },
    { k: "dodge", min: 2, say: "{a} dodged {n} shots like in the movies", you: "You dodged {n} shots like in the movies" },
    { k: "mean", min: 2, say: "{a} brought down {n} others and feels fine", you: "You brought down {n} others and feel fine" },
    { k: "fall", min: 3, say: "{a} inspected {n} holes from the inside", you: "You inspected {n} holes from the inside" },
    { k: "flat", min: 2, say: "{a} was flattened {n} times and now fits in an envelope", you: "You were flattened {n} times and now fit in an envelope" },
    { k: "bonk", min: 2, say: "{a} tested {n} walls. All solid", you: "You tested {n} walls. All solid" },
    { k: "hit", min: 3, say: "{a} was knocked over {n} times. It's personal", you: "You were knocked over {n} times. It's personal" }
]
// rooms that are always there: whoever clicks first opens it, the others click the same name
export const PLACES = ["Thunder Road", "Neon Alley", "Midnight", "The Rooftop", "Storm Bay", "Skyline", "Blue Bridge", "Moonlight Mile", "Last Exit"]
// games against bots that are always on the list, with how many run in them. Whoever clicks one opens it
export const BOT_ROOMS = [["Robot Road", 3], ["Circuit City", 5], ["Laser Lane", 7], ["Pixel Park", 4], ["Volt Valley", 6]]
export function botsIn(name) { const r = BOT_ROOMS.find(r => r[0] === name); return r ? r[1] : -1 }
// "racing 3": what a room says about itself. A game is one for people as soon as two are in it
export function about(room) {
    const m = /^(racing|ready) (\d+)$/.exec(room.info || ""), n = room.players, bots = m ? Number(m[2]) : 0, own = botsIn(room.name) >= 0
    if (!n) return { bots: true, line: room.bots + " bots, waiting for you", short: room.bots + " waiting" }
    const on = m && m[1] === "racing"
    return { bots: own && n < 2, short: n + (on ? " racing" : " waiting"), line: n + (on ? " racing" : " getting ready") + (bots ? ", " + bots + (bots === 1 ? " bot" : " bots") : "") }
}
export const BOTS = ["Bolt", "Nova", "Turbo", "Luna", "Blaze", "Ruby", "Dash", "Echo"]
export function pick(list, n) { return list[Math.abs(Math.floor(n)) % list.length] }
export function fill(s, a, b, n) { return s.replace("{a}", a).replace("{b}", b).replace("{n}", n) }

// why the leaderboard is still empty; what the network itself says is never shown
export function boardLine(core, status, far) {
    if (!core) return "The leaderboard works inside Basecamp."
    if (status === "online") return far ? "Nobody is on it yet. Do a High Score Run and you're first." : "Nobody is on it yet. Beat one person and you're first."
    if (status.indexOf("delivery_module") >= 0 || status === "not available") return "The leaderboard needs the Delivery Module. Install it in Basecamp's Package Manager, then restart Basecamp. Racing works without it."
    if (/kademlia|libp2p/i.test(status)) return "The leaderboard needs the libp2p Module. Install it in Basecamp's Package Manager, then restart Basecamp. Racing works without it."
    if (/error|fail/i.test(status)) return "The leaderboard can't connect right now. It keeps trying, and racing works without it."
    return "Connecting..."
}
export function clock(s) { s = Math.round(s || 0); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
