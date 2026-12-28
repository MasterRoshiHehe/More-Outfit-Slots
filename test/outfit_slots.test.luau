-- Offline tests for outfit_slots.luau: a fake native layer records every call.
local M = require("./build/outfit_slots_mod")
local LUCIA, JASON, MANDY = 0xD058819F, 0x072B3FF4, 0x12345678

local pass, fail = 0, 0
local function check(name, cond)
	if cond then pass += 1 else fail += 1; print("FAIL " .. name) end
end

local state
local function fresh(opts)
	state = { calls = {}, logs = {}, ch = opts.ch or LUCIA, coll = opts.coll or 7, copy_ped = opts.copy_ped ~= false,
		copy_slot = opts.copy_slot ~= false, active = opts.active or 0, reset = opts.reset ~= false, ped = opts.ped or "ped1" }
	M.hooks.log = function(t) table.insert(state.logs, t) end
	M.hooks.native = function(name, sig, ...)
		table.insert(state.calls, { name = name, sig = sig, args = { ... } })
		if name == "PLAYER::PLAYER_PED_ID" then return state.ped end
		if name == "PLAYER::_GET_PLAYER_CHARACTER_HASH" then return state.ch end
		if name == "PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH" then return state.active end
		if name == "MISC::_REQUEST_OUTFIT_COLLECTION" then return state.coll end
		if name == "MISC::_COPY_PED_OUTFIT_TO_COLLECTION" then return state.copy_ped end
		if name == "MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT" then return state.copy_slot end
		if name == "MISC::_RELEASE_OUTFIT_COLLECTION" then return nil end
		if name == "PERSCHAR::_RESET_STORED_PERSCHAR_OUTFIT" then return state.reset end
		error("unexpected native " .. name)
	end
end
local function names()
	local t = {}
	for _, c in state.calls do table.insert(t, c.name) end
	return table.concat(t, " ")
end
local function find(name)
	for _, c in state.calls do if c.name == name then return c end end
	return nil
end

-- slot table matches the catalog (catalog_sp.zmt, item +0x30)
fresh({ active = 0x89DB5AEC })
local l = M.list()
check("list ok", l.ok == true and l.who == "Lucia" and #l.rows == 5)
local want = { "workout", "swim", "bathrobe", "underwear", "nightwear" }
for i, id in want do check("row " .. id, l.rows[i].id == id) end
check("underwear worn now", l.rows[4].wearing == true and l.rows[1].wearing == false)
check("no Story row", (function() for _, r in l.rows do if r.label == "Story" then return false end end return true end)())

-- save: the four natives in order, with the slot of Workout Wear
fresh({})
local r = M.save("workout")
check("save ok", r.ok == true)
check("save order", names() == "PLAYER::PLAYER_PED_ID PLAYER::_GET_PLAYER_CHARACTER_HASH MISC::_REQUEST_OUTFIT_COLLECTION MISC::_COPY_PED_OUTFIT_TO_COLLECTION MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT MISC::_RELEASE_OUTFIT_COLLECTION")
local c = find("MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT")
check("perschar args", c.sig == "u32,i32,u32->b" and c.args[1] == LUCIA and c.args[2] == 7 and c.args[3] == 0x41E5E6B6)
local p = find("MISC::_COPY_PED_OUTFIT_TO_COLLECTION")
check("ped args", p.sig == "h,i32->b" and p.args[1] == "ped1" and p.args[2] == 7)
check("release same list", find("MISC::_RELEASE_OUTFIT_COLLECTION").args[1] == 7)

-- each slot hash
local slots = { swim = 0x44A72B72, bathrobe = 0xE2C176D8, underwear = 0x89DB5AEC, nightwear = 0x1116FCCB }
for id, h in slots do
	fresh({}); M.save(id)
	check("slot " .. id, find("MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT").args[3] == h)
end

-- Jason
fresh({ ch = JASON }); r = M.save("swim")
check("jason", r.ok and find("MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT").args[1] == JASON)

-- refusals
fresh({ coll = 0x7FFFFFFF }); r = M.save("workout")
check("no free list", r.ok == false and find("MISC::_COPY_PED_OUTFIT_TO_COLLECTION") == nil and find("MISC::_RELEASE_OUTFIT_COLLECTION") == nil)
fresh({ copy_ped = false }); r = M.save("workout")
check("ped copy fails", r.ok == false and find("MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT") == nil and find("MISC::_RELEASE_OUTFIT_COLLECTION") ~= nil)
fresh({ copy_slot = false }); r = M.save("workout")
check("slot copy refused", r.ok == false and find("MISC::_RELEASE_OUTFIT_COLLECTION") ~= nil)
fresh({}); r = M.save("story")
check("unknown id", r.ok == false and #state.calls == 0)
fresh({ ch = MANDY }); r = M.save("workout")
check("other character", r.ok == false and find("MISC::_REQUEST_OUTFIT_COLLECTION") == nil)
fresh({ ped = "" }); r = M.save("workout")
check("no ped", r.ok == false and find("MISC::_REQUEST_OUTFIT_COLLECTION") == nil)
fresh({ ch = MANDY }); l = M.list()
check("list other character", l.ok == false and #l.rows == 0)

-- reset
fresh({}); r = M.reset("nightwear")
local rs = find("PERSCHAR::_RESET_STORED_PERSCHAR_OUTFIT")
check("reset ok", r.ok == true and rs.sig == "u32,u32,buf->b" and rs.args[1] == LUCIA and rs.args[2] == 0x1116FCCB and typeof(rs.args[3]) == "buffer" and buffer.len(rs.args[3]) == 8)
fresh({ reset = false }); r = M.reset("nightwear")
check("reset refused", r.ok == false)
fresh({}); r = M.reset("nope")
check("reset unknown", r.ok == false and #state.calls == 0)

-- phone-kit call queue: answered on the tick, unknown calls left for others
fresh({})
M.on_call({ id = 1, app = "outfit-slots", fn = "outfit_slots.save", args = { { id = "bathrobe" } } })
M.on_call({ id = 2, app = "outfit-slots", fn = "outfit_slots.list", args = {} })
M.on_call({ id = 3, app = "skate", fn = "skate.menu", args = {} })
check("queued natives wait for the tick", #state.calls == 0)
local replies = {}
M.run(function(x) table.insert(replies, x) end)
check("two replies", #replies == 2 and replies[1].id == 1 and replies[1].ok and replies[1].v.ok and replies[2].id == 2)
check("bathrobe slot via call", find("MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT").args[3] == 0xE2C176D8)
replies = {}
M.run(function(x) table.insert(replies, x) end)
check("queue empty after run", #replies == 0)
-- a native that throws: answered as a failure, not a crash
M.hooks.native = function() error("boom") end
M.on_call({ id = 9, fn = "outfit_slots.save", args = { { id = "swim" } } })
M.run(function(x) table.insert(replies, x) end)
check("native error answered", #replies == 1 and replies[1].ok == true and replies[1].v.ok == false)

print(string.format("%d passed, %d failed", pass, fail))
if fail > 0 then error("tests failed") end
