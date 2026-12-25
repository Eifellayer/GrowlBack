-- Mocked WoW event/API regression test. Run with Lua 5.1 from the repository root.
local locale = arg[1] or "enUS"
local de = locale == "deDE"
local eventFrame, now, form, combat = nil, 100, 1, false
local sent, queued, messages = {}, {}, {}
local function noOp() end
function GetLocale() return locale end
function GetTime() return now end
function UnitGUID() return "Player-self" end
function InCombatLockdown() return combat end
function UnitIsDeadOrGhost() return false end
function IsStealthed() return false end
function GetShapeshiftFormID() return form end
function UnitExists() return false end
function UnitIsPlayer() return false end
function hooksecurefunc() end
function print(s) messages[#messages + 1] = s end
SlashCmdList = {}
-- Simulate an existing installation with the removed option enabled.
GrowlBackDB = { nearby = true }
C_ChatInfo = { PerformEmote = function(token, target) sent[#sent + 1] = {token, target} end }
C_Timer = { After = function(_, fn) queued[#queued + 1] = fn end }
C_AddOns = { GetAddOnMetadata = function() return "1.2.2" end }
Settings = { RegisterAddOnCategory = noOp, RegisterCanvasLayoutCategory = noOp }
function CreateFrame()
    local f = setmetatable({}, {__index = function() return noOp end})
    function f:RegisterEvent(event) if event == "CHAT_MSG_TEXT_EMOTE" then eventFrame = self end end
    function f:SetScript(name, fn) if name == "OnEvent" then self.handler = fn end end
    return f
end
assert(loadfile("GrowlBack/GrowlBack.lua"))("GrowlBack")
assert(eventFrame, "chat event not registered")
eventFrame.handler(eventFrame, "ADDON_LOADED", "GrowlBack")
local db = GrowlBackDB
assert(SLASH_GROWLBACK1 == "/growlback" and SLASH_GROWLBACK2 == nil, "only one chat command")
assert(db.debug == false and db.nearby == nil, "defaults and migration")
local function emit(english, german, name, guid)
    eventFrame.handler(eventFrame, "CHAT_MSG_TEXT_EMOTE", de and german or english, name,
        nil,nil,nil,nil,nil,nil,nil,nil,nil,guid or "Player-other")
    local q = queued; queued = {}
    for _, fn in ipairs(q) do fn() end
end
local function expect(n, token, target)
    assert(#sent == n, "expected " .. n .. " emotes, got " .. #sent)
    if token then assert(sent[n][1] == token and sent[n][2] == target, "unexpected response") end
end
emit("Alice pets you.", "Alice streichelt Euch.", "Alice")
expect(1,"GROWL","Alice")
emit("Bob waves at you.", "Bob winkt Euch zu.", "Bob")
expect(2,"WAVE","Bob") -- separate cooldown
emit("Carl pets you.", "Carl streichelt Euch.", "Carl")
expect(2)
now = now + 30
db.debug = true
local unrelatedLogs, unrelatedSamples = #db.log, db.sampleCount
emit("Carl waves.", "Carl winkt.", "Carl")
expect(2) -- no untargeted reactions
db.nearby = true
emit("Carl waves.", "Carl winkt.", "Carl")
expect(2) -- an obsolete option cannot enable nearby reactions
emit("Carl pets Alice.", "Carl streichelt Alice.", "Carl")
expect(2) -- petting other players is not petting us
emit("Carl waves at Alice.", "Carl winkt Alice zu.", "Carl")
expect(2)
assert(#db.log == unrelatedLogs and db.sampleCount == unrelatedSamples, "unrelated emotes must not be collected")
emit("Carl waves at you.", "Carl winkt Euch zu.", "Carl")
expect(3,"WAVE","Carl")
now = now + 30
emit("Carl waves at you.", "Carl winkt Euch zu.", "Carl")
expect(3) -- repeat suppression
db.formOnly = true; form = 0
emit("Dara pets you.", "Dara streichelt Euch.", "Dara")
expect(3)
form = 1; combat = true
emit("Dara pets you.", "Dara streichelt Euch.", "Dara")
expect(3)
combat = false
emit("Dara pets you.", "Dara streichelt Euch.", "Dara")
expect(4,"GROWL","Dara")
now = now + 30
emit("You pet Dara.", "Ihr streichelt Dara.", "Self", "Player-self")
emit("Dara pets you.", "Dara streichelt Euch.", "Dara")
expect(4) -- spare previously petted player
db.debug = true
local logCount, sampleCount = #db.log, db.sampleCount
SlashCmdList.GROWLBACK("preview")
SlashCmdList.GROWLBACK("status")
expect(4)
assert(#queued == 0 and #db.log == logCount and db.sampleCount == sampleCount, "preview must be read-only")
assert(#messages > 0, "diagnostics did not print")
io.write("PASS: " .. locale .. " mocked emote and diagnostics tests\n")
