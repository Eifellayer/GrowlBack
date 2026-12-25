-- Growl Back: answers with an emote when another player uses one on you, above all with /growl to petting.

local ADDON = ...
local german = GetLocale() == "deDE"
local function T(english, deutsch) return german and deutsch or english end

local DEFAULTS = {
    enabled = true, others = true, formOnly = false, sparePetted = true, pause = 10, debug = false, -- opt-in for new installations
    answers = {},           -- [trigger] = emote token or "" for none; only what differs from TRIGGERS
}
local DELAY = 1             -- seconds until the answer, so it reads like a reaction
-- Seconds between two answers. Never 0, so two such addons cannot set each other off without end.
local PAUSES = { 5, 10, 15, 20, 30, 45, 60, 120, 300 }
local REPEAT = 300          -- the same player gets the same answer again only after this time, except growls for petting
local LOG_LINES = 1000
local SHOW_LINES = 15       -- printed by /growlback log
local SAMPLES = 300         -- different sentences kept to learn the wording of the game

-- What to react to: key, names, preset answer, and how the words of the sentence begin. Emotes arrive as
-- finished sentences in the language of the client. Names start with a capital letter, verbs do not.
local TRIGGERS = {
    { key = "PET", en = "Petting", de = "Streicheln", answer = "GROWL",
        words = { en = { "pets", "pats" }, de = { "streichel", "tätschel", "krault" } } },
    { key = "WAVE", en = "Waving, greeting", de = "Winken, Grüßen", answer = "WAVE",
        words = { en = { "waves", "greets" }, de = { "wink", "begrüß" } } },
    { key = "BOW", en = "Bowing", de = "Verbeugen", answer = "BOW",
        words = { en = { "bows" }, de = { "verbeug", "verneig" } } },
    { key = "SALUTE", en = "Saluting", de = "Salutieren", answer = "SALUTE",
        words = { en = { "salutes" }, de = { "grüß", "salutier" } } },
    { key = "HUG", en = "Hugging, cuddling", de = "Umarmen, Kuscheln", answer = "HUG",
        words = { en = { "hugs", "cuddles", "snuggles" }, de = { "umarm", "kuschel", "knuddel", "schmieg" } } },
    { key = "KISS", en = "Kissing", de = "Küssen", answer = "BLUSH",
        words = { en = { "kiss" }, de = { "küss", "Kuss" } } },
    { key = "THANK", en = "Thanking", de = "Danken", answer = "NOD",
        words = { en = { "thanks" }, de = { "dank", "bedank" } } },
    { key = "LAUGH", en = "Laughing", de = "Lachen, Kichern", answer = "",
        words = { en = { "laughs", "giggles" }, de = { "lach", "kicher" } } },
    { key = "WINK", en = "Winking, flirting", de = "Zwinkern, Flirten", answer = "WINK",
        words = { en = { "winks", "flirts" }, de = { "zwinker", "flirt" } } },
    { key = "POKE", en = "Poking, tickling", de = "Knuffen, Kitzeln", answer = "GROWL",
        words = { en = { "pokes", "tickles" }, de = { "knuff", "geknuff", "stups", "kitzel" } } },
    { key = "BITE", en = "Licking, biting", de = "Lecken, Beißen", answer = "GROWL",
        words = { en = { "licks", "bites" }, de = { "leck", "beiß" } } },
    { key = "SLAP", en = "Slapping", de = "Ohrfeige", answer = "ROAR",
        words = { en = { "slaps" }, de = { "ohrfeig", "Ohrfeige" } } },
    { key = "GROWL", en = "Growling, roaring", de = "Knurren, Brüllen", answer = "GROWL",
        words = { en = { "growls", "roars" }, de = { "knurr", "brüll" } } },
    { key = "DANCE", en = "Dancing", de = "Tanzen", answer = "",
        words = { en = { "dances" }, de = { "tanz" } } },
    { key = "JOKE", en = "Telling a joke", de = "Witz erzählen", answer = "LAUGH",
        words = { en = { "joke" }, de = { "Witz" } } },
    { key = "CHEER", en = "Cheering, applauding", de = "Jubeln, Applaudieren", answer = "BOW",
        words = { en = { "cheers", "applauds" }, de = { "jubel", "bejubel", "applaudier" } } },
}
-- The answers to choose from: emote token, names.
local ANSWERS = {
    { "GROWL", "Growl", "Knurren" }, { "ROAR", "Roar", "Brüllen" }, { "PURR", "Purr", "Schnurren" },
    { "PET", "Pet", "Streicheln" }, { "LICK", "Lick", "Lecken" }, { "BITE", "Bite", "Beißen" },
    { "WAVE", "Wave", "Winken" }, { "BOW", "Bow", "Verbeugen" }, { "SALUTE", "Salute", "Salutieren" },
    { "NOD", "Nod", "Nicken" }, { "THANK", "Thank", "Danken" }, { "SHRUG", "Shrug", "Schulterzucken" },
    { "HUG", "Hug", "Umarmen" }, { "CUDDLE", "Cuddle", "Kuscheln" }, { "KISS", "Kiss", "Küssen" },
    { "LAUGH", "Laugh", "Lachen" }, { "GIGGLE", "Giggle", "Kichern" }, { "WINK", "Wink", "Zwinkern" },
    { "BLUSH", "Blush", "Erröten" }, { "SIGH", "Sigh", "Seufzen" }, { "CHEER", "Cheer", "Jubeln" },
    { "POKE", "Poke", "Knuffen" }, { "SLAP", "Slap", "Ohrfeige" }, { "DANCE", "Dance", "Tanzen" },
}
local ANSWER_NAMES = { [""] = T("nothing", "nichts") }
for _, answer in ipairs(ANSWERS) do ANSWER_NAMES[answer[1]] = T(answer[2], answer[3]) end
local ANIMAL_SOUNDS = { GROWL = true, ROAR = true, PURR = true }

local ME = { euch = true, dich = true, dir = true, you = true }
-- GetShapeshiftFormID: cat, travel, aquatic, bear, dire bear, flight, swift flight, moonkin
local ANIMAL_FORMS = { [1] = true, [3] = true, [4] = true, [5] = true, [8] = true, [27] = true, [29] = true, [31] = true }

local db
-- Petting has a cooldown of its own, so that a wave never costs the growl.
local lastGrowl, lastOther  -- time of the last answer to petting and to other emotes
local answered = {}         -- [player and answer] = time
local pettedByMe = {}       -- lower case first names, until logout or /reload

local function say(text) print("|cffe9a04aGrowl Back:|r " .. text) end

local function isSecret(value) return issecretvalue ~= nil and issecretvalue(value) end

-- Emotes directed at the player and our own reactions; stays on this computer.
local function log(text)
    if not db.debug then return end
    table.insert(db.log, (date and date("%d.%m. %H:%M:%S ") or "") .. text)
    while #db.log > LOG_LINES do table.remove(db.log, 1) end
end

local function firstName(name) return name:match("^[^%s%-]+") end

-- The trigger whose words come first in the sentence; nil for an unknown emote.
local function findTrigger(text)
    for word in text:gmatch("[^%s%p]+") do
        for _, trigger in ipairs(TRIGGERS) do
            for _, start in ipairs(trigger.words[german and "de" or "en"]) do
                if word:sub(1, #start) == start then return trigger end
            end
        end
    end
end

local function speaksToMe(text)
    -- Some sentences put the target first: "Ihr werdet von ... geknufft."
    if german and text:find("^Ihr ") then return true end
    for word in text:gmatch("[^%s%p]+") do
        if ME[word:lower()] then return true end
    end
    return false
end

-- Collects the wording of the game without the name of the sender.
local function keepSample(text, sender)
    if not db.debug then return end
    local first = firstName(sender)
    if first then text = text:gsub(first:gsub("%W", "%%%0"), "X", 1) end
    local words = text:match("^X.-%s(%l.*)$") or text
    if not db.samples[words] then
        if db.sampleCount >= SAMPLES then return end
        db.sampleCount = db.sampleCount + 1
    end
    db.samples[words] = (db.samples[words] or 0) + 1
end

-- Whom the player petted, by hand or through another addon. The sentence in the chat tells it, and
-- so does the call of the emote, which does not depend on the language.
local OWN_PETTING = german and { "streichel", "tätschel", "krault" } or { "you pet ", "you pat ", "you gently pat " }
local function noteOwnEmote(text)
    text = text:lower()
    for _, words in ipairs(OWN_PETTING) do
        if text:find(words, 1, true) then
            for word in text:gmatch("[^%s%p]+") do pettedByMe[word] = true end
            return
        end
    end
end

local function noteOwnCall(token, name)
    if isSecret(token) or isSecret(name) or type(token) ~= "string" then return end
    token = token:upper()
    if token ~= "PET" and token ~= "PAT" then return end
    if (not name or name == "") and UnitExists("target") and UnitIsPlayer("target") then name = UnitName("target") end
    if isSecret(name) or type(name) ~= "string" then return end
    local first = firstName(name)
    if first then pettedByMe[first:lower()] = true end
end

local function pettedBefore(sender)
    if not db.sparePetted then return false end
    local first = firstName(sender)
    return first ~= nil and pettedByMe[first:lower()] == true
end

local function answerTo(trigger) return db.answers[trigger.key] or trigger.answer end

-- Why this answer is not given right now; nil when it is fine.
local function whyQuiet(token)
    if not db.enabled then return T("switched off", "ausgeschaltet") end
    if InCombatLockdown() then return T("in combat", "im Kampf") end
    if UnitIsDeadOrGhost("player") then return T("dead", "tot") end
    if IsStealthed() then return T("stealthed", "am Schleichen") end
    if db.formOnly and ANIMAL_SOUNDS[token] and not ANIMAL_FORMS[GetShapeshiftFormID() or 0] then return T("not in animal form", "nicht in Tierform") end
    local locked = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()
    if isSecret(locked) or locked then return T("the game locks the chat", "das Spiel sperrt gerade den Chat") end
end

local function pauseLeft(petting)
    local last = lastOther
    if petting then last = lastGrowl end
    return last and math.max(0, db.pause - (GetTime() - last)) or 0
end

local function perform(token, name)
    local ok, problem = pcall(C_ChatInfo and C_ChatInfo.PerformEmote or DoEmote, token, name)
    log(ANSWER_NAMES[token] .. (ok and T(" sent to ", " abgeschickt an ") .. (name or T("nobody", "niemanden"))
        or T(" failed: ", " fehlgeschlagen: ") .. tostring(problem)))
    return ok
end

-- Why this emote gets no answer; nil when it does.
local function whyNoAnswer(trigger, token, sender, addressed)
    local petting = trigger.key == "PET"
    if not addressed then return T("not at me", "gilt nicht mir") end
    if not petting and not db.others then return T("other emotes are switched off", "andere Emotes sind ausgeschaltet") end
    if token == "" then return T("no answer chosen", "keine Antwort gewählt") end
    local why = whyQuiet(token)
    if why then return why end
    if petting and pettedBefore(sender) then return T("I petted this player before", "habe ich vorher selbst gestreichelt") end
end

local function onEmote(text, sender, guid)
    if isSecret(text) or isSecret(sender) or isSecret(guid) then return end
    if type(text) ~= "string" or type(sender) ~= "string" then return end
    if guid == UnitGUID("player") then
        log(T("own emote: ", "eigenes Emote: ") .. text)
        noteOwnEmote(text)
        return
    end
    local addressed = speaksToMe(text)
    -- Never answer or collect emotes directed at other players or no one.
    if not addressed then return end
    keepSample(text, sender)
    local trigger = findTrigger(text)
    if not trigger then
        log(text .. T(" - unknown emote", " - unbekanntes Emote"))
        return
    end

    local token, petting = answerTo(trigger), trigger.key == "PET"
    local why = whyNoAnswer(trigger, token, sender, addressed)
    local left = pauseLeft(petting)
    if not why and left > 0 then why = T("cooldown, %d s left", "Pause, noch %d s"):format(math.ceil(left)) end
    local key, now = sender .. token, GetTime()
    -- Keeps two such addons from greeting each other forever.
    local once = not petting or token == "PET"
    if not why and once and answered[key] and now - answered[key] < REPEAT then
        why = T("same answer to this player a moment ago", "diesem Spieler gerade erst so geantwortet")
    end
    log(text .. (why and T(" - no answer: ", " - keine Antwort: ") .. why or T(" - answer: ", " - Antwort: ") .. ANSWER_NAMES[token]))
    if why then return end
    if petting then lastGrowl = now else lastOther = now end
    answered[key] = now
    C_Timer.After(DELAY, function()
        local changed = whyNoAnswer(trigger, token, sender, addressed)
        if changed then log(T("no answer after all: ", "doch keine Antwort: ") .. changed) return end
        -- The emote finds players nearby by their first name alone.
        perform(token, firstName(sender))
    end)
end

local function showLog()
    if not db.debug then say(T("the debug log is off.", "Das Debug-Log ist aus.")) end
    if #db.log == 0 then say(T("nothing noted yet.", "Noch nichts mitgeschrieben.")) end
    for i = math.max(1, #db.log - SHOW_LINES + 1), #db.log do print(db.log[i]) end
end

local function test()
    if not perform("GROWL") then say(T("the game refused the growl.", "Das Spiel hat das Knurren abgelehnt.")) end
end

local function onOff(value) return value and T("on", "an") or T("off", "aus") end

-- Diagnostics read the existing settings. No emote, cooldown or saved-log state is changed.
local function showStatus()
    say(T("Enabled", "Aktiv") .. ": " .. onOff(db.enabled)
        .. " | " .. T("Others", "Andere Emotes") .. ": " .. onOff(db.others)
        .. " | " .. T("Debug log", "Debug-Log") .. ": " .. onOff(db.debug)
        .. " | " .. T("Cooldown", "Pause") .. ": " .. db.pause .. " s")
end

local function preview()
    showStatus()
    say(T("Dry run: sample emotes only. No emotes will be sent.", "Trockenlauf mit Beispiel-Emotes. Es werden keine Emotes gesendet."))
    local examples = {
        { en = "Exampleplayer pets you.", de = "Beispielspieler streichelt Euch." },
        { en = "Exampleplayer waves at you.", de = "Beispielspieler winkt Euch zu." },
        { en = "Exampleplayer waves.", de = "Beispielspieler winkt." },
        { en = "Exampleplayer pets someone.", de = "Beispielspieler streichelt jemanden." },
    }
    for _, example in ipairs(examples) do
        local text = T(example.en, example.de)
        local trigger, addressed = findTrigger(text), speaksToMe(text)
        if not trigger then
            say(text .. " — " .. T("unknown emote", "unbekanntes Emote"))
        else
            local token = answerTo(trigger)
            local reason = whyNoAnswer(trigger, token, "Exampleplayer", addressed)
            local left = pauseLeft(trigger.key == "PET")
            if not reason and left > 0 then reason = T("cooldown, %d s left", "Pause, noch %d s"):format(math.ceil(left)) end
            say(text .. " — " .. (reason or (T("would answer: ", "würde antworten: ") .. ANSWER_NAMES[token])))
        end
    end
    say(T("Only emotes directed at you can trigger a reply.", "Nur Emotes, die dir gelten, können eine Antwort auslösen."))
end

------------------------------------------------------------------------
-- window
------------------------------------------------------------------------
local WIDTH, HEIGHT = 440, 548
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GOLD, LIGHT = { 1, 0.82, 0 }, { 1, 1, 1 }
local RED, RED_HOVER, CHOSEN = { 0.42, 0.05, 0.03, 1 }, { 0.60, 0.09, 0.05, 1 }, { 0.45, 0.34, 0.10, 1 }

local window
local page = "general"      -- "general", "answers" or "pick"
local picking               -- the trigger whose answer is being chosen
local refreshers = {}
local function onRefresh(func) refreshers[#refreshers + 1] = func end
local function refresh() for _, func in ipairs(refreshers) do func() end end

local function box(kind, parent, x, y, width, height)
    local frame = CreateFrame(kind, nil, parent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetPoint("TOPLEFT", x, y)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    frame:SetBackdropColor(0.05, 0.04, 0.03, 0.85)
    frame:SetBackdropBorderColor(0.65, 0.55, 0.35, 1)
    return frame
end

local function write(parent, words, x, y, font, color, width)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    text:SetPoint("TOPLEFT", x, y)
    text:SetJustifyH("LEFT")
    if width then text:SetWidth(width) end
    text:SetTextColor(unpack(color or LIGHT))
    text:SetText(words)
    return text
end

-- A button that is highlighted while isChosen() is true.
local function button(parent, words, x, y, width, onClick, isChosen, height)
    local frame = box("Button", parent, x, y, width, height or 26)
    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("CENTER", 0, 0)
    label:SetText(words)
    local function paint(hover)
        frame:SetBackdropColor(unpack(isChosen and isChosen() and CHOSEN or hover and RED_HOVER or RED))
    end
    onRefresh(function() paint(false) end)
    frame:SetScript("OnEnter", function() paint(true) end)
    frame:SetScript("OnLeave", function() paint(false) end)
    frame:SetScript("OnClick", function() onClick() refresh() end)
    return frame, label
end

local function check(parent, words, key, y)
    local frame = box("Button", parent, 24, y, 22, 22)
    local mark = frame:CreateTexture(nil, "OVERLAY")
    mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    mark:SetPoint("TOPLEFT", -3, 3)
    mark:SetPoint("BOTTOMRIGHT", 3, -3)
    onRefresh(function() mark:SetShown(db[key]) end)
    frame:SetScript("OnClick", function() db[key] = not db[key] refresh() end)
    write(parent, words, 54, y - 4)
end

-- To the next longer or shorter pause of the list.
local function stepPause(up)
    local chosen = up and PAUSES[#PAUSES] or PAUSES[1]
    for i = 1, #PAUSES do
        local value = PAUSES[up and i or #PAUSES + 1 - i]
        if up and value > db.pause or not up and value < db.pause then chosen = value break end
    end
    db.pause = chosen
end

local function stateText()
    local why = whyQuiet(answerTo(TRIGGERS[1]))
    if why then return T("Quiet right now: ", "Gerade still: ") .. why end
    local left = pauseLeft(true)
    if left > 0 then return T("Next growl possible in %d s", "Nächstes Knurren möglich in %d s"):format(math.ceil(left)) end
    return T("Ready to growl", "Bereit zum Knurren")
end

local function generalPage(parent)
    check(parent, T("Growl Back switched on", "Growl Back eingeschaltet"), "enabled", -104)
    check(parent, T("Answer other emotes too, not only petting", "Auch auf andere Emotes antworten, nicht nur aufs Streicheln"), "others", -138)
    write(parent, T("Only reacts to emotes directed at you.", "Reagiert nur auf Emotes, die dir gelten."), 24, -177, "GameFontHighlightSmall", nil, 392)

    write(parent, T("Growl when?", "Wann knurren?"), 24, -218)
    button(parent, T("Always", "Immer"), 140, -212, 100, function() db.formOnly = false end, function() return not db.formOnly end)
    button(parent, T("Only in animal form", "Nur in Tierform"), 248, -212, 168, function() db.formOnly = true end, function() return db.formOnly end)
    local explained = write(parent, "", 140, -244, "GameFontHighlightSmall", nil, 276)
    onRefresh(function()
        explained:SetText(db.formOnly and T("Growls as an animal, not in your normal shape.", "Knurrt als Tier, aber nicht in normaler Gestalt.")
            or T("Growls as an animal and in your normal shape.", "Knurrt als Tier und auch in normaler Gestalt."))
    end)
    check(parent, T("Not at players I petted myself", "Nicht bei Spielern, die ich selbst gestreichelt habe"), "sparePetted", -274)

    write(parent, T("Cooldown after an answer", "Pause nach jeder Antwort"), 24, -320)
    button(parent, "-", 248, -314, 30, function() stepPause(false) end)
    local seconds = write(parent, "", 282, -320, nil, GOLD, 60)
    seconds:SetJustifyH("CENTER")
    onRefresh(function() seconds:SetText(db.pause .. " s") end)
    button(parent, "+", 346, -314, 30, function() stepPause(true) end)
    write(parent, T("Counts separately for petting and for all other emotes.", "Zählt fürs Streicheln und für alle anderen Emotes getrennt."),
        24, -346, "GameFontHighlightSmall", nil, 392)

    check(parent, T("Write debug log for my emote reactions", "Debug-Log für eigene Emote-Reaktionen"), "debug", -376)
    button(parent, T("Growl now", "Jetzt knurren"), 24, -418, 190, test)
    button(parent, T("Show log in the chat", "Log im Chat zeigen"), 222, -418, 194, showLog)

    button(parent, T("Dry-run preview", "Vorschau ohne Emote"), 24, -450, 392, preview)

    local state = write(parent, "", 24, -495, nil, GOLD, WIDTH - 48)
    local wait = 0
    parent:SetScript("OnUpdate", function(_, elapsed)
        wait = wait - elapsed
        if wait > 0 then return end
        wait = 0.2
        state:SetText(stateText())
    end)
end

local function answersPage(parent)
    write(parent, T("When somebody uses this on me:", "Wenn das jemand bei mir macht:"), 24, -98, "GameFontHighlightSmall")
    write(parent, T("I answer with:", "antworte ich mit:"), 236, -98, "GameFontHighlightSmall")
    for i, trigger in ipairs(TRIGGERS) do
        local y = -118 - (i - 1) * 25
        write(parent, T(trigger.en, trigger.de), 24, y - 4)
        local _, label = button(parent, "", 232, y, 184, function() picking, page = trigger, "pick" end, nil, 23)
        onRefresh(function() label:SetText(ANSWER_NAMES[answerTo(trigger)]) end)
    end
end

-- Emotes this client does not know are left out. Without the list of the game all are offered.
local function knownEmotes()
    local known, count = {}, 0
    for i = 1, 1000 do
        local token = _G["EMOTE" .. i .. "_TOKEN"]
        if token then known[token] = true count = count + 1 end
    end
    return count > 0 and known or nil
end

local function pickPage(parent)
    local title = write(parent, "", 24, -104, nil, GOLD, 392)
    onRefresh(function()
        if picking then title:SetText(T("My answer to: ", "Meine Antwort auf: ") .. T(picking.en, picking.de)) end
    end)
    local known, place = knownEmotes(), 0
    local function offer(token)
        button(parent, ANSWER_NAMES[token], 24 + place % 3 * 132, -134 - math.floor(place / 3) * 32, 128, function()
            db.answers[picking.key] = token
            page = "answers"
        end, function() return picking ~= nil and answerTo(picking) == token end)
        place = place + 1
    end
    for _, answer in ipairs(ANSWERS) do
        if not known or known[answer[1]] then offer(answer[1]) end
    end
    offer("")
    button(parent, T("Back", "Zurück"), 24, -478, 128, function() page = "answers" end)
end

local function createWindow()
    window = CreateFrame("Frame", "GrowlBackWindow", UIParent, "BackdropTemplate")
    window:SetSize(WIDTH, HEIGHT)
    window:SetPoint("CENTER", 0, 0)
    window:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", tile = true, tileSize = 32,
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    window:SetFrameStrata("DIALOG")
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    if UISpecialFrames then table.insert(UISpecialFrames, "GrowlBackWindow") end   -- Escape closes it

    write(window, "Growl Back", 24, -22, "GameFontNormalLarge", GOLD)
    button(window, "x", WIDTH - 50, -18, 26, function() window:Hide() end)
    button(window, T("General", "Allgemein"), 24, -56, 190, function() page = "general" end, function() return page == "general" end)
    button(window, T("Answers", "Antworten"), 222, -56, 194, function() page = "answers" end, function() return page ~= "general" end)
    for name, fill in pairs({ general = generalPage, answers = answersPage, pick = pickPage }) do
        local parent = CreateFrame("Frame", nil, window)
        parent:SetPoint("TOPLEFT", 0, 0)
        parent:SetSize(WIDTH, HEIGHT)
        fill(parent)
        onRefresh(function() parent:SetShown(page == name) end)
    end
    window:Hide()
end

local function toggleWindow()
    if not window then createWindow() end
    window:SetShown(not window:IsShown())
    refresh()
end

-- A page in the game's own settings that leads here.
local function addSettingsPage()
    local panel = CreateFrame("Frame")
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(220, 26)
    open:SetPoint("TOPLEFT", 16, -16)
    open:SetText(T("Open Growl Back", "Growl Back öffnen"))
    open:SetScript("OnClick", toggleWindow)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "Growl Back"))
end

SLASH_GROWLBACK1 = "/growlback"
SLASH_GROWLBACK2 = "/knurrback"
SlashCmdList.GROWLBACK = function(input)
    local command = input:lower():match("^%s*(%S*)")
    if command == "on" or command == "an" or command == "off" or command == "aus" then
        db.enabled = command == "on" or command == "an"
        refresh()
        say(db.enabled and T("switched on.", "Eingeschaltet.") or T("switched off.", "Ausgeschaltet."))
    elseif command == "log" then
        showLog()
    elseif command == "test" then
        test()
    elseif command == "status" then
        showStatus()
    elseif command == "preview" or command == "vorschau" then
        preview()
    else
        toggleWindow()
    end
end

if C_ChatInfo and C_ChatInfo.PerformEmote then hooksecurefunc(C_ChatInfo, "PerformEmote", noteOwnCall) end
if DoEmote then hooksecurefunc("DoEmote", noteOwnCall) end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("CHAT_MSG_TEXT_EMOTE")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        GrowlBackDB = type(GrowlBackDB) == "table" and GrowlBackDB or {}
        db = GrowlBackDB
        for key, value in pairs(DEFAULTS) do
            if type(db[key]) ~= type(value) then db[key] = type(value) == "table" and {} or value end
        end
        db.nearby = nil -- retire the old setting even if previously enabled
        for key, token in pairs(db.answers) do
            if not ANSWER_NAMES[token] then db.answers[key] = nil end
        end
        db.log = type(db.log) == "table" and db.log or {}
        db.samples = type(db.samples) == "table" and db.samples or {}
        db.sampleCount = 0
        for _ in pairs(db.samples) do db.sampleCount = db.sampleCount + 1 end
        -- The window works without it, should this client build its settings differently.
        local ok, problem = pcall(addSettingsPage)
        if not ok then log("settings page: " .. tostring(problem)) end
        log(T("loaded, version ", "geladen, Version ") .. tostring(C_AddOns and C_AddOns.GetAddOnMetadata(ADDON, "Version")))
    elseif db then
        local text, sender = ...
        onEmote(text, sender, (select(12, ...)))
    end
end)
