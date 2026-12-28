local _,D=...
local sentAt={}
local COOLDOWN=300
local LIMIT=255

function D.openFreeWhisper(c)
    local name=c and D.name(c.name)
    if not name or D.inCombat() then return end
    local open=ChatFrame_SendTell or (ChatFrameUtil and ChatFrameUtil.SendTell)
    if type(open)~="function" or not pcall(open,name) then
        D.status("Cannot open the whisper editor.")
    end
end

local function cleanMessage(s)
    if type(s)~="string" then return "" end
    return (s:gsub("[%c]"," "):gsub("|",""):gsub("^%s+",""):gsub("%s+$",""))
end

-- Construct the literal recruitment message. Never send just an attribution.
-- Values are replaced in one pass so a player/activity cannot introduce tokens.
function D.composeInviteWhisper(candidate,role,template)
    local name=D.normalName(candidate and candidate.name) or "adventurer"
    local activity=D.activityName and D.activityName() or ""
    if activity=="All raids" or activity=="Selected raid" then activity="a raid"
    elseif activity=="" or activity=="All dungeons" or activity=="Selected dungeon" then activity="a dungeon run" end
    local vars={
        name=cleanMessage(name),
        dungeon=cleanMessage(activity),
        activity=cleanMessage(activity),
        role=D.roleLabel[role] and role~="NONE" and D.roleLabel[role] or "your preferred role",
        addon="PuggedIn"
    }
    local msg=cleanMessage(template)
    msg=msg:gsub("{([%a_]+)}",function(key) return vars[key] or "{"..key.."}" end)
    msg=cleanMessage(msg)
    -- Keep exactly one trailing signature, including for previously edited templates.
    while msg:match("%(via PuggedIn%)$") do
        msg=cleanMessage((msg:gsub("%s*%(via PuggedIn%)$","")))
    end
    if msg=="" then return "","empty" end
    msg=msg.." (via PuggedIn)"
    if #msg>LIMIT then return msg,"too_long" end
    return msg,nil
end

-- Called only in the same manual click handler as a successful invite API call.
-- No chat sends from listing refresh, score requests, timers or preview UI.
function D.sendInviteWhisper(c,role)
    if not D.db.whisperEnabled then return "off" end
    if D.inCombat() or not c or not c.key or not D.name(c.name) then return "refused" end
    local now=GetTime()
    if sentAt[c.key] and now-sentAt[c.key]<COOLDOWN then return "cooldown" end
    local msg,problem=D.composeInviteWhisper(c,role,D.db.whisperTemplate)
    if problem then return problem end
    local fn=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if type(fn)~="function" then return "unavailable" end
    for key,t in pairs(sentAt) do if now-t>=COOLDOWN then sentAt[key]=nil end end
    -- Record the attempt before sending so a refused/ambiguous delivery or
    -- repeated invite cannot cause additional whispers to the same player.
    sentAt[c.key]=now
    local ok,result=pcall(fn,msg,"WHISPER",nil,c.name)
    return ok and result~=false and "requested" or "refused"
end

D.whisperStatus={
    requested="Whisper requested.",
    off="Whisper disabled.",
    cooldown="Whisper skipped (already contacted recently).",
    refused="Whisper refused; invitation was still requested.",
    unavailable="Whisper API unavailable.",
    empty="Whisper skipped (empty template).",
    too_long="Whisper skipped (message exceeds 255 bytes)."
}
