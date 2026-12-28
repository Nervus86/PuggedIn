local _,D=...
local PREFIX="GearscoreFEV"
local MAX_AGE,WAIT,COOLDOWN=90*86400,15,600
local SPACING,LIMIT=2,24
local index,attempts,pending,queue,queued={},{},{},{},{}
local lastSend,backoffUntil=-1000,0
local history={}
local stoppedReason
local consecutiveUnavailable=0
local dbCount=0
local diagnostics={attempts=0,sent=0,replies=0,updates=0,noReply=0,offline=0,throttled=0,failed=0,uncached=0,lastError="none"}
D.scoreDiagnostics=diagnostics
D.scoreStats={known=0,pending=0,unknown=0,queued=0,waiting=0}

function D.gsAvailable() return type(GearscoreForeverDB)=="table" end
local function fresh(e)
    return e and time()-e.t<(e.h==1 and 3600 or 86400)
end
function D.indexScores()
    local nextIndex,count={},0
    local db=GearscoreForeverDB
    local players=type(db)=="table" and db.players
    if type(players)=="table" then
        for _,p in pairs(players) do
            if type(p)=="table" and D.number(p.s,0)>0 and D.number(p.t,0)>=time()-MAX_AGE then
                local k=D.key(p.n)
                local old=k and nextIndex[k]
                if k then
                    if not old then count=count+1 end
                    if not old or p.t>old.t or (p.t==old.t and p.h~=1 and old.h==1) then nextIndex[k]=p end
                end
            end
        end
    end
    index,dbCount=nextIndex,count
end
function D.score(c)
    local e=c and index[c.key]
    if e and c.class and e.c and c.class~=e.c then return nil end
    return e
end
function D.queryEnabled()
    return D.db and D.db.autoScores and not stoppedReason and D.gsAvailable()
        and GearscoreForeverDB.shareScore~=false and C_ChatInfo
        and type(C_ChatInfo.SendAddonMessage)=="function"
end
function D.queryState()
    if not D.gsAvailable() then return "GearScore not installed" end
    if not D.db.autoScores then return "Cache only" end
    if GearscoreForeverDB.shareScore==false then return "GearScore sharing disabled" end
    if stoppedReason then return "Score requests paused" end
    if not C_ChatInfo or type(C_ChatInfo.SendAddonMessage)~="function" then return "Request API unavailable" end
    if GetTime()<backoffUntil then return ("Score queue cooling down (%ds)"):format(math.ceil(backoffUntil-GetTime())) end
    return "Automatic scores"
end
function D.clearQueries() queue,queued={},{} end
local function put(c)
    if not queued[c.key] then
        queued[c.key]=true
        queue[#queue+1]=c
    end
end
local function canQueue(c,now)
    local a=attempts[c.key]
    return not fresh(D.score(c)) and not pending[c.key]
        and (not a or a.state=="retry" or now-a.at>=COOLDOWN)
end
function D.queueScores(list)
    D.clearQueries()
    if not D.queryEnabled() then return end
    local now=GetTime()
    for k,a in pairs(attempts) do
        if not pending[k] and now-a.at>=COOLDOWN then attempts[k]=nil end
    end
    for _,c in ipairs(list) do
        if canQueue(c,now) then put(c) end
    end
end

function D.scoreState(c)
    local e=D.score(c)
    if e then return e.h==1 and "shared" or "inspected" end
    local a=attempts[c.key]
    if pending[c.key] then return "checking" end
    if D.queryEnabled() and queued[c.key] then return "queued" end
    if a then
        if a.state=="no_reply" or a.state=="offline" or a.state=="failed" or a.state=="uncached" then
            return a.state
        end
    end
    if not D.queryEnabled() then return "paused" end
    return "unknown"
end

local function stop(reason)
    stoppedReason=reason
    diagnostics.lastError=reason
    D.clearQueries()
    D.status(reason.." Use /pgi debug for details.")
end
function D.stopQueries() stop("The client blocked addon messages.") end

local function targets(c)
    if type(c.targets)=="table" and #c.targets>0 then return c.targets end
    local primary=c.name
    local alternate=D.normalName(primary)
    return alternate and alternate~=primary and {primary,alternate} or {primary}
end
-- Target-specific failures should not shut down every other candidate.
-- A second spelling is used only if it represents the same full character name.
local function offline(c,a)
    pending[c.key]=nil
    diagnostics.offline=diagnostics.offline+1
    diagnostics.lastError="Target unavailable"
    consecutiveUnavailable=consecutiveUnavailable+1
    local list=targets(c)
    if a.variant<#list then
        a.variant=a.variant+1
        a.state="retry";a.readyAt=GetTime()+4
        put(c)
    else
        a.state="offline"
    end
    if consecutiveUnavailable>=6 then
        stop("Repeated unavailable targets. Score queue stopped to avoid chat errors.")
    elseif consecutiveUnavailable>=3 then
        backoffUntil=math.max(backoffUntil,GetTime()+30)
    end
    D.dirty=true
end
local function throttle(c,a,reason,delay)
    pending[c.key]=nil
    diagnostics.throttled=diagnostics.throttled+1
    diagnostics.lastError=reason
    backoffUntil=math.max(backoffUntil,GetTime()+delay)
    a.transient=a.transient+1
    if a.transient<=1 then
        a.state="retry";a.readyAt=backoffUntil
        put(c)
    else
        a.state="failed"
        diagnostics.failed=diagnostics.failed+1
    end
    D.dirty=true
end
local function markFailed(c,a,reason)
    pending[c.key]=nil
    a.state="failed"
    diagnostics.failed=diagnostics.failed+1
    diagnostics.lastError=reason
    D.dirty=true
end

-- Code numbers are the documented SendAddonMessageResult values; prefer the
-- client's enum if present. A successful enqueue is not proof of delivery.
local function resultCode(name,n)
    local enum=Enum and Enum.SendAddonMessageResult
    return enum and enum[name] or n
end
local function transmit(c)
    local old=attempts[c.key]
    local retry=old and old.state=="retry"
    local a={
        c=c,at=GetTime(),stamp=time(),state="checking",
        variant=retry and old.variant or 1,
        transient=retry and old.transient or 0
    }
    local existing=D.score(c)
    a.baseline=existing and existing.t
    a.target=targets(c)[a.variant] or c.name
    attempts[c.key],pending[c.key]=a,a
    lastSend=a.at;history[#history+1]=a.at;diagnostics.attempts=diagnostics.attempts+1
    local ok,res=pcall(C_ChatInfo.SendAddonMessage,PREFIX,"Q","WHISPER",a.target)
    if ok and (res==nil or res==true or res==resultCode("Success",0)) then
        diagnostics.sent=diagnostics.sent+1
        -- CHAT_MSG_SYSTEM may have already marked this attempt unavailable.
    elseif pending[c.key]==a then
        if res==resultCode("TargetOffline",12) then
            offline(c,a)
        elseif res==resultCode("AddonMessageThrottle",3) or res==resultCode("ChannelThrottle",8) then
            throttle(c,a,"Addon-message throttled",20)
        elseif res==resultCode("AddOnMessageLockdown",11) then
            throttle(c,a,"Addon-message lockdown",30)
        elseif res==resultCode("InvalidPrefix",1) or res==resultCode("InvalidChatType",4)
            or res==resultCode("InvalidMessage",2) then
            markFailed(c,a,"SendAddonMessage result "..tostring(res))
            stop("GearScore addon-message API rejected the configuration (code "..tostring(res)..").")
        else
            markFailed(c,a,ok and ("SendAddonMessage result "..tostring(res)) or "SendAddonMessage raised an error")
            consecutiveUnavailable=consecutiveUnavailable+1
            if consecutiveUnavailable>=6 then stop("Repeated addon-message failures.")
            elseif consecutiveUnavailable>=3 then backoffUntil=math.max(backoffUntil,GetTime()+30) end
        end
    end
    D.dirty=true
end
function D.scoreSystemMessage(msg)
    msg=D.safe(msg)
    if type(msg)~="string" or not ERR_CHAT_PLAYER_NOT_FOUND_S then return end
    local now=GetTime()
    for _,a in pairs(pending) do
        if now-a.at<5 and msg==ERR_CHAT_PLAYER_NOT_FOUND_S:format(a.target) then
            offline(a.c,a); return
        end
    end
end
-- Observe replies solely for diagnostics. GearScore Forever owns validation
-- and cache writes; never assign an unvalidated remote score ourselves.
function D.scoreMessage(prefix,msg,channel,sender)
    prefix,msg,channel,sender=D.safe(prefix),D.safe(msg),D.safe(channel),D.safe(sender)
    if prefix~=PREFIX or channel~="WHISPER" or type(msg)~="string" then return end
    local name=msg:match("^G:Player%-[^:]+:%d+:%d+:[^:]+:%d+:[%d/]*:(.+)$")
    local k=D.key(name)
    local a=k and pending[k]
    local from=D.key(sender)
    if a and from and (from==k or (not from:find(" ",1,true) and k:match("^%S+")==from)) and not a.rawReply then
        a.rawReply=true
        diagnostics.replies=diagnostics.replies+1
        consecutiveUnavailable=0
        D.dirty=true
    end
end
local function resolvePending()
    local now=GetTime()
    for key,a in pairs(pending) do
        local e=D.score(a.c)
        if e and (not a.baseline or e.t>a.baseline) then
            pending[key]=nil
            a.state="received"
            diagnostics.updates=diagnostics.updates+1
            consecutiveUnavailable=0
        elseif now-a.at>=WAIT then
            pending[key]=nil
            if a.rawReply then
                a.state="uncached";diagnostics.uncached=diagnostics.uncached+1
            else
                a.state="no_reply";diagnostics.noReply=diagnostics.noReply+1
                -- A request that produced no client delivery error is distinct
                -- from a confirmed unavailable character.
                consecutiveUnavailable=0
            end
        end
    end
end
local function stats(list)
    local s={known=0,pending=0,unknown=0,queued=0,waiting=0}
    for _,c in ipairs(list) do
        local state=D.scoreState(c)
        if D.score(c) then s.known=s.known+1
        elseif state=="queued" then s.queued=s.queued+1;s.pending=s.pending+1
        elseif state=="checking" then s.waiting=s.waiting+1;s.pending=s.pending+1
        else s.unknown=s.unknown+1 end
    end
    D.scoreStats=s
end
local function choose(list,visible)
    local now=GetTime()
    local current,priority={},{}
    for _,c in ipairs(list) do
        if not (D.memberKeys and D.memberKeys[c.key]) and not D.pending[c.key] then current[c.key]=c end
    end
    for _,c in ipairs(visible or {}) do priority[c.key]=true end
    for i=#queue,1,-1 do
        local q=queue[i]
        if not current[q.key] or not canQueue(current[q.key],now) then
            queued[q.key]=nil;table.remove(queue,i)
        end
    end
    local first
    for i,q in ipairs(queue) do
        local a=attempts[q.key]
        if not a or a.state~="retry" or now>=(a.readyAt or 0) then
            first=first or i
            if priority[q.key] then first=i;break end
        end
    end
    if first then
        local q=table.remove(queue,first);queued[q.key]=nil
        return current[q.key]
    end
end
function D.scoreTick(list,active,visible)
    D.indexScores()
    resolvePending()
    local now=GetTime()
    if active and D.queryEnabled() and not D.inCombat() and #queue>0 and now>=backoffUntil and now-lastSend>=SPACING then
        while #history>0 and now-history[1]>=60 do table.remove(history,1) end
        if #history<LIMIT then
            local c=choose(list,visible)
            if c then transmit(c) end
        end
    end
    stats(list)
end

function D.resumeScores()
    stoppedReason=nil;consecutiveUnavailable=0
    D.queueScores(D.sortedCandidates(true))
    D.print("Score queue resumed; existing cooldown and rate limits kept.")
end
function D.printScoreDebug()
    D.indexScores()
    stats(D.candidates)
    local d,s=diagnostics,D.scoreStats
    local version=D.call(C_AddOns and C_AddOns.GetAddOnMetadata,"Gearscore_Forever","Version") or "unknown"
    D.print(("PuggedIn %s / GearScore %s - %s"):format(D.VERSION,version,D.queryState()))
    D.print(("Cache names: %d | candidates: %d | matched: %d | queue: %d | waiting: %d | unknown: %d"):format(dbCount,#D.candidates,s.known,s.queued,s.waiting,s.unknown))
    D.print(("Attempts: %d | enqueued: %d | replies: %d | new cached: %d | no reply: %d | unavailable: %d | throttled: %d | failures: %d | raw reply not cached: %d"):format(d.attempts,d.sent,d.replies,d.updates,d.noReply,d.offline,d.throttled,d.failed,d.uncached))
    D.print("Last issue: "..d.lastError..(stoppedReason and " | Paused: "..stoppedReason or ""))
end
function D.scoreTooltip(c,tip)
    local e=D.score(c)
    if e then
        tip:AddLine(("GearScore %.0f%s"):format(e.s,e.h==1 and " (shared)" or ""),0.32,0.87,0.74)
        if D.number(e.i) then tip:AddLine(("Average item level: %.0f"):format(e.i),0.8,0.8,0.8) end
        tip:AddLine("Recorded: "..D.age(e.t).." ago",0.6,0.65,0.7)
    else
        local state=D.scoreState(c)
        local labels={
            queued="Queued for automatic request",checking="Waiting for GearScore Forever",
            no_reply="No reply from this player",offline="Player unavailable for addon whisper",
            failed="Client refused this request",uncached="Reply received but no validated cache entry",
            paused="Requests disabled or paused",unknown="No GearScore available"
        }
        tip:AddLine(labels[state] or "Unknown score",0.65,0.7,0.75,true)
        tip:AddLine("Unknown does not mean zero GearScore.",0.65,0.7,0.75,true)
    end
end
