local _,D=...
-- Private, account-wide (per realm) observations. No requests or transmitted
-- ratings. A visit is one continuous dungeon/raid instance visit, not a clear.
local INTERVAL,RESUME_WINDOW,COMMENT_MAX=5,1800,500
local lastPoll=-math.huge
local function realmKey()
    local realm=D.clean(D.call(GetRealmName))
    return realm~="" and realm:lower() or "unknown-realm"
end
local function records()
    if not D.db then return nil end
    if type(D.db.historyByRealm)~="table" then D.db.historyByRealm={} end
    local realm=realmKey()
    if type(D.db.historyByRealm[realm])~="table" then D.db.historyByRealm[realm]={} end
    return D.db.historyByRealm[realm],realm
end
local function validEntry(key,e)
    return type(e)=="table" and type(key)=="string" and D.key(e.name)==key
end
function D.historyEntry(player)
    local key=type(player)=="table" and player.key or D.key(player)
    local db=records()
    local e=db and key and db[key]
    return validEntry(key,e) and e or nil
end
function D.historyRating(e)
    local n=type(e)=="table" and D.number(e.rating,0) or 0
    return n>=1 and n<=5 and n==math.floor(n) and n or 0
end
function D.historyVisits(e)
    return math.max(0,math.floor(D.number(e and e.visits,0)))
end
-- Preserve all observed roles, not just the most recent one. Older saved
-- entries only had .role; include it without inferring any missing roles.
function D.historyRoleKeys(e)
    local list={}
    if type(e)~="table" then return list end
    for _,role in ipairs(D.roles) do
        if e.role==role or (type(e.roles)=="table" and e.roles[role]==true) then
            list[#list+1]=role
        end
    end
    return list
end
function D.historyRoleText(e)
    local labels={}
    for _,role in ipairs(D.historyRoleKeys(e)) do labels[#labels+1]=D.roleLabel[role] end
    return #labels>0 and table.concat(labels," / ") or "Unknown"
end
local function rememberRole(e,role)
    if not D.roleLabel[role] or role=="NONE" then return end
    if type(e.roles)~="table" then e.roles={} end
    -- Migrate the single old role before replacing the last-known role.
    if D.roleLabel[e.role] and e.role~="NONE" then e.roles[e.role]=true end
    e.roles[role]=true
    e.role=role
end
-- Keep the draft and persisted text within the same UTF-8 byte limit.
-- Do not remove trailing whitespace in the live editor while the user types.
function D.historyLimitComment(s)
    s=D.safe(s)
    if type(s)~="string" then return "" end
    if #s<=COMMENT_MAX then return s end
    local n=COMMENT_MAX
    while n>0 and s:byte(n+1) and s:byte(n+1)>=128 and s:byte(n+1)<192 do n=n-1 end
    return s:sub(1,n)
end
-- Treat user-entered notes as plain text, never as WoW markup or protected strings.
local function safeComment(s)
    s=D.safe(s)
    if type(s)~="string" then return "" end
    s=s:gsub("|",""):gsub("\r\n","\n"):gsub("\r","\n"):gsub("[%z\1-\8\11\12\14-\31\127]"," "):gsub("^%s+",""):gsub("%s+$","")
    return (D.historyLimitComment(s):gsub("%s+$",""))
end
function D.historyComment(e)
    return safeComment(type(e)=="table" and e.comment or "")
end
function D.historySet(key,rating,comment)
    local db=records()
    local e=db and db[key]
    rating=D.number(rating)
    if not validEntry(key,e) or not rating or rating<0 or rating>5 or rating~=math.floor(rating) then return false end
    local text=safeComment(comment)
    if e.rating==rating and e.comment==text then return true end
    e.rating=rating
    e.comment=text
    D.historyRevision=(D.historyRevision or 0)+1
    D.dirty=true
    return true
end
function D.historyForget(key)
    local db,realm=records()
    if not db or not validEntry(key,db[key]) then return false end
    db[key]=nil
    local visit=D.char and D.char.historyVisit
    if type(visit)=="table" and visit.realm==realm then
        if type(visit.forgotten)~="table" then visit.forgotten={} end
        visit.forgotten[key]=true -- do not recreate while still on this visit
    end
    D.historyRevision=(D.historyRevision or 0)+1
    D.dirty=true
    return true
end
function D.historyList(query,sortMode)
    local db=records() or {}
    query=type(query)=="string" and query:lower():match("^%s*(.-)%s*$") or ""
    local out,total={},0
    for key,e in pairs(db) do
        if validEntry(key,e) then
            total=total+1
            if query=="" or e.name:lower():find(query,1,true) or D.historyComment(e):lower():find(query,1,true)
                or D.clean(e.lastInstance):lower():find(query,1,true) or D.classLabel(type(e.class)=="string" and e.class or nil):lower():find(query,1,true) then
                out[#out+1]={key=key,entry=e}
            end
        end
    end
    table.sort(out,function(a,b)
        local x,y=a.entry,b.entry
        local xr,yr=D.historyRating(x),D.historyRating(y)
        if sortMode=="RATING" and xr~=yr then return xr>yr end
        if sortMode=="VISITS" and D.historyVisits(x)~=D.historyVisits(y) then return D.historyVisits(x)>D.historyVisits(y) end
        if sortMode=="NAME" and a.key~=b.key then return a.key<b.key end
        local xt,yt=D.number(x.lastSeen,0),D.number(y.lastSeen,0)
        if xt~=yt then return xt>yt end
        return a.key<b.key
    end)
    return out,total
end
function D.historyAge(t)
    t=D.number(t)
    if not t or t<=0 then return "Unknown" end
    local age=D.age(t)
    return age=="now" and "just now" or age.." ago"
end
function D.historySummary(e)
    if not e then return "" end
    local r=D.historyRating(e)
    return ("%s · %d %s"):format(r>0 and ("%d/5"):format(r) or "Unrated",D.historyVisits(e),D.historyVisits(e)==1 and "visit" or "visits")
end
function D.historyTooltip(c,tip)
    local e=D.historyEntry(c)
    if not e then return end
    tip:AddLine(" ")
    tip:AddLine("Your history: "..D.historySummary(e),0.32,0.87,0.74,true)
    tip:AddLine("Roles played: "..D.historyRoleText(e),0.75,0.82,0.88,true)
    local activity=D.clean(e.lastInstance)
    if activity~="" then tip:AddLine("Last: "..activity.." · "..D.historyAge(e.lastSeen),0.75,0.82,0.88,true) end
    local comment=D.historyComment(e)
    if comment~="" then tip:AddLine(comment,0.96,0.89,0.74,true) end
    tip:AddLine("Right-click to edit your private rating and note.",0.62,0.70,0.77,true)
end
local function instance()
    local inside,kind=D.call(IsInInstance)
    if inside==false or (inside==true and kind~="party" and kind~="raid" and type(kind)=="string") then return nil,true end
    if inside~=true or (kind~="party" and kind~="raid") then return nil,false end
    local name,_,difficulty,_,_,_,_,mapID=D.call(GetInstanceInfo)
    name=D.clean(name)
    if name=="" then name=D.clean(D.call(GetRealZoneText)) end
    if name=="" then return nil,false end
    return {name=name,kind=kind,signature=kind..":"..tostring(D.number(mapID) or name)..":"..tostring(D.number(difficulty,0))},false
end
local function visible(unit)
    -- Only count a player who the local game can actually see or place within
    -- group range. Merely being invited or in the remote roster is not enough.
    if D.call(UnitIsConnected,unit)==false then return false end
    return D.call(UnitIsVisible,unit)==true or D.call(UnitInRange,unit)==true
end
function D.historyTick(force)
    if not D.db or not D.char or type(GetTime)~="function" then return end
    local now=GetTime()
    if not force and now-lastPoll<INTERVAL then return end
    lastPoll=now
    local info,definiteOutside=instance()
    if definiteOutside then D.char.historyVisit=nil;return end
    if not info then return end
    local db,realm=records()
    local stamp=time()
    local visit=D.char.historyVisit
    local previous=type(visit)=="table" and D.number(visit.lastSample)
    if type(visit)~="table" or visit.realm~=realm or visit.signature~=info.signature or not previous
        or stamp<previous or stamp-previous>RESUME_WINDOW or type(visit.seen)~="table" then
        visit={realm=realm,signature=info.signature,lastSample=stamp,seen={},forgotten={}}
        D.char.historyVisit=visit
    end
    visit.lastSample=stamp
    if type(visit.forgotten)~="table" then visit.forgotten={} end
    local ownKey=D.key(D.unitName("player"))
    if not ownKey then return end
    local raid=D.call(IsInRaid)==true
    local n=raid and D.number(D.call(GetNumGroupMembers),0) or D.number(D.call(GetNumSubgroupMembers),0)
    local limit=raid and 40 or 4
    local changed=false
    for i=1,math.min(limit,math.max(0,n)) do
        local unit=(raid and "raid" or "party")..i
        if D.call(UnitIsUnit,unit,"player")~=true and visible(unit) then
            local name=D.unitName(unit)
            local key=D.key(name)
            if key and key~=ownKey and not visit.forgotten[key] then
                local _,class=D.call(UnitClass,unit)
                local role=D.call(UnitGroupRolesAssigned,unit)
                local e=db[key]
                if not validEntry(key,e) then
                    e={name=name,firstSeen=stamp,visits=0,rating=0,comment=""}
                    db[key]=e
                    -- A record explicitly absent from the DB is a fresh record.
                    visit.seen[key]=nil
                end
                if not visit.seen[key] then
                    e.visits=D.historyVisits(e)+1
                    visit.seen[key]=true
                end
                e.name=name;e.lastSeen=stamp;e.lastInstance=info.name;e.lastKind=info.kind
                if type(class)=="string" then e.class=class end
                rememberRole(e,role)
                changed=true
            end
        end
    end
    if changed then
        D.historyRevision=(D.historyRevision or 0)+1
        D.dirty=true
    end
end
