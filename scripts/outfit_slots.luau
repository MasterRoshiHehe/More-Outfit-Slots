--!strict
-- Outfit Slots 0.1.0: save what you wear into the wardrobe's own Workout Wear, Swimwear, Bathrobe, Underwear and
-- Nightwear rows, from the "Outfit Slots" phone app (scripts\phone_kit\apps\outfit-slots). Story is left alone.
--
-- Each of those five rows is an outfit the game keeps in a slot of its own for each character, like the saved
-- outfits (catalog: item 5A9A00A4 Workout Wear -> slot 41E5E6B6, and so on). Saving copies what the character
-- wears into that slot with the game's own MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT, the same engine code
-- the game uses to fill these slots. Reset puts the game's outfit back (PERSCHAR::_RESET_STORED_PERSCHAR_OUTFIT).
-- The game keeps the slots in the save, so a change stays once the game has saved.
--
-- No hooks, no game memory. Needs phone-kit 0.3.0 (phone_kit_runtime.luau).

local VERSION = "0.1.0"
local LUCIA, JASON = 0xD058819F, 0x072B3FF4
local NAMES = { [LUCIA] = "Lucia", [JASON] = "Jason" }

local SLOTS = {
	{ id = "workout", label = "Workout Wear", slot = 0x41E5E6B6 },
	{ id = "swim", label = "Swimwear", slot = 0x44A72B72 },
	{ id = "bathrobe", label = "Bathrobe", slot = 0xE2C176D8 },
	{ id = "underwear", label = "Underwear", slot = 0x89DB5AEC },
	{ id = "nightwear", label = "Nightwear", slot = 0x1116FCCB },
}
local BY_ID = {}
for _, s in SLOTS do
	BY_ID[s.id] = s
end

local OutfitSlots = {}
-- Tests replace these.
OutfitSlots.hooks = {
	native = nil :: any, -- function(name, sig, ...) -> value; nil = vise.native.call
	log = nil :: any,
}

local function log(text: string)
	local f = OutfitSlots.hooks.log
	if f then
		f(text)
	else
		vise.log("outfit_slots: " .. text)
	end
end

local function call(name: string, sig: string, ...: any): any
	local f = OutfitSlots.hooks.native or vise.native.call
	local ok, v = pcall(f, name, sig, ...)
	if ok then
		return v
	end
	log(name .. " failed: " .. tostring(v))
	return nil
end

local function valid_handle(h: any): boolean
	if type(h) ~= "string" or h == "" then
		return false
	end
	if OutfitSlots.hooks.native then
		return true
	end
	local ok, v = pcall(vise.native.handle_valid, h)
	return ok and v == true
end

-- The player character and its ped, or an error text.
local function player(): (number?, any, string?)
	local ped = call("PLAYER::PLAYER_PED_ID", "->h")
	if not valid_handle(ped) then
		return nil, nil, "no player right now"
	end
	local ch = call("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
	if type(ch) ~= "number" or NAMES[ch] == nil then
		return nil, nil, "only Lucia and Jason have these outfits"
	end
	return ch, ped, nil
end

local function active_slot(ch: number): number?
	local v = call("PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,u32->u32", ch, 0)
	return if type(v) == "number" then v else nil
end

function OutfitSlots.list(): any
	local ch, _, why = player()
	if ch == nil then
		return { ok = false, msg = why, rows = {} }
	end
	local now = active_slot(ch)
	local rows = {}
	for _, s in SLOTS do
		table.insert(rows, { id = s.id, label = s.label, wearing = now == s.slot })
	end
	return { ok = true, who = NAMES[ch], rows = rows }
end

function OutfitSlots.save(id: any): any
	local s = BY_ID[id]
	if s == nil then
		return { ok = false, msg = "unknown outfit " .. tostring(id) }
	end
	local ch, ped, why = player()
	if ch == nil then
		return { ok = false, msg = why }
	end
	local c = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
	if type(c) ~= "number" or c % 65536 == 65535 then
		return { ok = false, msg = "the game has no free outfit list right now, try again" }
	end
	local done = false
	if call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", ped, c) == true then
		done = call("MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT", "u32,i32,u32->b", ch, c, s.slot) == true
	end
	call("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c)
	log(string.format("save %s (%08X) for %s: %s", s.label, s.slot, NAMES[ch], if done then "done" else "refused"))
	if not done then
		return { ok = false, msg = "the game did not take the outfit" }
	end
	return { ok = true, msg = string.format("%s: saved what %s wears now", s.label, NAMES[ch]) }
end

function OutfitSlots.reset(id: any): any
	local s = BY_ID[id]
	if s == nil then
		return { ok = false, msg = "unknown outfit " .. tostring(id) }
	end
	local ch, _, why = player()
	if ch == nil then
		return { ok = false, msg = why }
	end
	local out = buffer.create(8) -- the native writes a 4-byte value here
	local done = call("PERSCHAR::_RESET_STORED_PERSCHAR_OUTFIT", "u32,u32,buf->b", ch, s.slot, out) == true
	log(string.format("reset %s (%08X) for %s: %s", s.label, s.slot, NAMES[ch], if done then "done" else "refused"))
	if not done then
		return { ok = false, msg = "the game did not reset it" }
	end
	return { ok = true, msg = string.format("%s: the game's outfit is back", s.label) }
end

-- ---- phone-kit calls --------------------------------------------------------------------
-- phone_kit.call events arrive outside the script tick, where natives can't run: queue them.
local queued = {}
local FNS = {
	["outfit_slots.list"] = function(_) return OutfitSlots.list() end,
	["outfit_slots.save"] = function(a) return OutfitSlots.save(a and a.id) end,
	["outfit_slots.reset"] = function(a) return OutfitSlots.reset(a and a.id) end,
}

function OutfitSlots.on_call(msg: any)
	if type(msg) ~= "table" or type(msg.id) ~= "number" or FNS[msg.fn] == nil then
		return
	end
	table.insert(queued, msg)
end

function OutfitSlots.run(reply: (any) -> ())
	if #queued == 0 then
		return
	end
	local list = queued
	queued = {}
	for _, m in list do
		local args = if type(m.args) == "table" then m.args[1] else nil
		local ok, v = pcall(FNS[m.fn], args)
		if not ok then
			log(m.fn .. " failed: " .. tostring(v))
		end
		reply({ id = m.id, ok = ok, v = if ok then v else tostring(v) })
	end
end

if vise and vise.events and vise.on_tick and not OutfitSlots.hooks.native then
	vise.events.on("phone_kit.call", OutfitSlots.on_call)
	vise.on_tick(function(_dt: number)
		if #queued > 0 and vise.native.available() then
			OutfitSlots.run(function(r) vise.events.emit("phone_kit.reply", r) end)
		end
	end)
	log("version " .. VERSION .. " loaded")
end

