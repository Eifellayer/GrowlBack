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
local target
function UnitExists() return target ~= nil end
function UnitIsPlayer() return true end
function UnitName() return target, "Berg" end
-- Guild, friends and Battle.net friends by ID. A secret value stands for data the client hides.
local SECRET, guild, friends, account, inGuild, rosterRequests = {}, {}, {}, nil, true, 0
function issecretvalue(value) return value == SECRET end
function IsInGuild() return inGuild end
function GetNumGuildMembers() return #guild end
function GetGuildRosterInfo(i) return "Somebody",nil,nil,nil,nil,nil,nil,nil,true,nil,nil,nil,nil,false,nil,nil,guild[i] end
C_GuildInfo = { GuildRoster = function() rosterRequests = rosterRequests + 1 end }
C_FriendList = { IsFriend = function(guid) return friends[guid] or false end }
C_BattleNet = { GetAccountInfoByGUID = function() return account end }
UIParent, UISpecialFrames = {}, {}
function hooksecurefunc() end
function print(s) messages[#messages + 1] = s end
SlashCmdList = {}
-- Simulate an existing installation with the removed option enabled.
GrowlBackDB = { nearby = true }
C_ChatInfo = { PerformEmote = function(token, target) sent[#sent + 1] = {token, target} end }
C_Timer = { After = function(_, fn) queued[#queued + 1] = fn end }
C_AddOns = { GetAddOnMetadata = function() return "1.3.0" end }
Settings = { RegisterAddOnCategory = noOp, RegisterCanvasLayoutCategory = noOp }
local widgets = {}
function CreateFrame(kind, _, parent)
    local f = setmetatable({ kind = kind, parent = parent, shown = true, scripts = {}, text = "" }, {__index = function() return noOp end})
    widgets[#widgets + 1] = f
    function f:RegisterEvent(event) if event == "CHAT_MSG_TEXT_EMOTE" then eventFrame = self end end
    function f:SetScript(name, fn) self.scripts[name] = fn; if name == "OnEvent" then self.handler = fn end end
    function f:CreateFontString() return CreateFrame("Text", nil, self) end
    function f:CreateTexture() return CreateFrame("Texture", nil, self) end
    function f:SetText(text) self.text = text end
    function f:GetText() return self.text end
    function f:SetShown(shown) assert(type(shown) == "boolean", "SetShown needs a boolean"); self.shown = shown end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    return f
end
local function visible(w)
    while w and w ~= UIParent do
        if not w.shown then return false end
        w = w.parent
    end
    return true
end
-- The nth visible button with this label.
local function find(label, n)
    for _, w in ipairs(widgets) do
        if w.kind == "Text" and w.text == label and w.parent.kind == "Button" and visible(w) then
            n = (n or 1) - 1
            if n == 0 then return w.parent end
        end
    end
end
local function press(label, n) assert(find(label, n), "no button " .. label).scripts.OnClick() end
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

------------------------------------------------------------------------
-- guild, friends and answers for single players
------------------------------------------------------------------------
db.debug, db.formOnly = false, false
assert(db.purrFriends == true and #db.people == 0, "defaults for friends")
local function pet(name, guid)
    now = now + 400
    emit(name .. " pets you.", name .. " streichelt Euch.", name:match("^%S+"), guid or ("Player-" .. name))
end
local function answerOf(name, guid)
    local before = #sent
    pet(name, guid)
    return sent[before + 1] and sent[before + 1][1]
end
assert(answerOf("Emma Stein") == "GROWL", "stranger")
assert(rosterRequests >= 2, "guild list is requested")
guild = { "Player-Other", "Player-Emma Stein" }
assert(answerOf("Emma Stein") == "PURR", "guild member")
assert(answerOf("Emma Holz") == "GROWL", "same first name, not in the guild")
inGuild = false
assert(answerOf("Emma Stein") == "GROWL", "without a guild")
friends["Player-Finn See"] = true
assert(answerOf("Finn See") == "PURR", "friend")
account = { isFriend = true, isBattleTagFriend = false }
assert(answerOf("Gerd Tal") == "PURR", "Battle.net friend")
account = { isFriend = false, isBattleTagFriend = false }
assert(answerOf("Gerd Tal") == "GROWL", "known account, but no friend")
account = SECRET
assert(answerOf("Gerd Tal") == "GROWL", "hidden account")
account = nil
friends["Player-Hidden One"] = SECRET
assert(answerOf("Hidden One") == "GROWL", "hidden friend list")
local isFriend = C_FriendList.IsFriend
C_FriendList.IsFriend = function() error("friend list not loaded") end
assert(answerOf("Finn See") == "GROWL", "a failing friend list does not stop the growl")
C_FriendList.IsFriend = isFriend
emit("You pet Finn.", "Ihr streichelt Finn.", "Self", "Player-self")
assert(answerOf("Finn See") == "PURR", "petted before still gets the purr")
db.purrFriends = false
assert(answerOf("Finn See") == nil, "switched off: petted before gets nothing")
db.purrFriends = true

-- Own lines come first, the full name before the first name.
db.people = { { name = "Finn", trigger = "PET", answer = "GROWL" }, { name = "finn see", trigger = "PET", answer = "LICK" },
    { name = "Öre", trigger = "WAVE", answer = "KISS" } }
assert(answerOf("Finn See") == "LICK", "full name")
assert(answerOf("Finn Berg") == "GROWL", "first name")
assert(answerOf("Finnja Berg") == "GROWL" and answerOf("Finn Seemann") == "GROWL", "only whole names")
db.others = false
now = now + 400
local before = #sent
emit("öre Al waves at you.", "öre Al winkt Euch zu.", "öre")
assert(#sent == before + 1 and sent[#sent][1] == "KISS", "own line for another emote, accent and capital letter")
db.others = true

-- The window: add, change, remove.
db.people = {}
SlashCmdList.GROWLBACK("")
press(de and "Spieler" or "Players")
local input
for _, w in ipairs(widgets) do if w.kind == "EditBox" then input = w end end
local function add(name) input.text = name; input.scripts.OnEnterPressed() end
add("  Kara   Moor ")
assert(#db.people == 1 and db.people[1].name == "Kara Moor" and db.people[1].trigger == "PET" and db.people[1].answer == "PURR", "added line")
assert(input.text == "", "field is emptied")
add("   ")
assert(#db.people == 1, "empty name")
add("kara moor")
assert(#db.people == 2 and db.people[2].trigger == "WAVE", "second line of the same player takes the next emote")
press(de and "Winken, Grüßen" or "Waving, greeting")
assert(not find(de and "Streicheln" or "Petting"), "an emote that has a line is not offered")
press(de and "Ohrfeige" or "Slapping")
assert(db.people[2].trigger == "SLAP", "emote changed")
press(de and "Schnurren" or "Purr")
press(de and "Knurren" or "Growl")
assert(db.people[1].answer == "GROWL", "answer changed")
target = "Bodo"
press(de and "Mein Ziel" or "Add my target")
assert(db.people[1].name == "Bodo Berg", "target with surname, sorted")
target = SECRET
press(de and "Mein Ziel" or "Add my target")
assert(#db.people == 3, "hidden target name")
for i = 1, 6 do add("Zoe" .. i) end
assert(#db.people == 9 and find("<") and not find(">"), "second page after the ninth line")
press("x", 2) -- the first one closes the window
assert(#db.people == 8 and not find("<"), "removing the last line of a page leads back")
press("x", 2)
assert(#db.people == 7 and db.people[1].name == "Kara Moor", "first line removed")

-- Broken saved lines are dropped when loading.
db.people = { "x", { name = "A" }, { name = "B", trigger = "PET", answer = "NOPE" }, { name = "C", trigger = "PET", answer = "" } }
eventFrame.handler(eventFrame, "ADDON_LOADED", "GrowlBack")
assert(#db.people == 1 and db.people[1].name == "C", "broken lines")
assert(answerOf("C D") == nil, "no answer for this player")
io.write("PASS: " .. locale .. " mocked emote and diagnostics tests\n")
