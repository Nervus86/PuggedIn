local _,D=...
local lastScan=-1000
local AUTO_SCAN_INTERVAL=15
local MIN_SCAN_INTERVAL=8
local nextAutoAt
local autoReadyAnnounced=false
local searchIsAuto=false
local lastInvite=-1000
local canRead=false
local resultsAt
local searchAt,searchCategory
local waiting=false
local action
local blocked=false
local activityList={}
local needRead=false
local function listInfo(id)
    return D.call(C_LFGList and C_LFGList.GetActivityInfoTable,id)
end
-- Discover category IDs using the client's category list. On clients without
-- this method, use the conventional Dungeon (2) / Raid (3) IDs, but never
-- search an empty or mismatched category.
function D.categoryID(mode)
    mode=mode or D.mode()
    local fallback=mode=="RAID" and 3 or 2
    local ids=D.call(C_LFGList and C_LFGList.GetAvailableCategories)
    if type(ids)~="table" then return fallback end
    local available=false
    local localized
    if mode=="RAID" then localized=RAIDS or RAID else localized=DUNGEONS end
    local english=mode=="RAID" and "raids" or "dungeons"
    for _,id in ipairs(ids) do
        id=D.number(id)
        if id then
            local info=D.call(C_LFGList.GetLfgCategoryInfo,id)
            local label=type(info)=="table" and D.safe(info.name)
            if type(label)=="string" and (label==localized or label:lower()==english) then return id end
            if id==fallback then
                -- A different localized label is not evidence that the ID
                -- is wrong; a clearly identified dungeon/raid mismatch is.
                local other
                if mode=="RAID" then other=DUNGEONS else other=RAIDS or RAID end
                local otherEnglish=mode=="RAID" and "dungeons" or "raids"
                available=not (type(label)=="string" and (label==other or label:lower()==otherEnglish))
            end
        end
    end
    return available and fallback or nil
end
function D.activitySize(info)
    if type(info)~="table" then return nil end
    local n=D.number(info.maxNumPlayers) or D.number(info.maxPlayers) or D.number(info.maxGroupSize)
    return D.raidPresets[n] and n or nil
end
function D.activeActivitySize()
    return D.mode()=="RAID" and D.char.activity~=0 and D.activitySize(listInfo(D.char.activity)) or nil
end
function D.activities()
    local category=D.categoryID()
    local allName=D.mode()=="RAID" and "All raids" or "All dungeons"
    local out={{id=0,name=allName}}
    activityList={}
    if not category then return out end
    local ids=D.call(C_LFGList and C_LFGList.GetAvailableActivities,category)
    if type(ids)=="table" then
        local items={}
        for _,id in ipairs(ids) do
            id=D.number(id)
            local info=id and listInfo(id)
            if type(info)=="table" then
                local actual=D.number(info.categoryID)
                local name=D.clean(info.fullName or info.shortName)
                if name~="" and (not actual or actual==category) then
                    items[#items+1]={id=id,name=name,level=D.number(info.minLevelSuggestion,0),size=D.activitySize(info)}
                end
            end
        end
        table.sort(items,function(a,b) if a.level==b.level then return a.name<b.name end return a.level<b.level end)
        for _,item in ipairs(items) do out[#out+1]=item end
    end
    activityList=out
    return out
end
function D.activityName()
    if D.char.activity==0 then return D.mode()=="RAID" and "All raids" or "All dungeons" end
    local i=listInfo(D.char.activity)
    return i and D.clean(i.fullName or i.shortName) or (D.mode()=="RAID" and "Selected raid" or "Selected dungeon")
end
local function resetSearch()
    D.candidates={}; D.clearQueries(); canRead=false; resultsAt=nil; waiting=false; needRead=false
    D.state.offset=0;activityList={};searchCategory=nil;nextAutoAt=nil;autoReadyAnnounced=false;searchIsAuto=false
end
function D.setMode(mode)
    if D.inCombat() or (mode~="DUNGEON" and mode~="RAID") or D.mode()==mode then return false end
    if waiting then D.status("Wait for the current search to finish.");return false end
    D.char.activities[D.mode()]=D.char.activity
    D.char.mode=mode;D.char.activity=D.char.activities[mode] or 0
    local cap=D.activeActivitySize()
    if cap and D.char.raidSize>cap then D.char.raidSize=cap end
    D.refreshCapacity()
    resetSearch()
    D.state.role="ALL";D.state.class="ALL"
    D.updateParty()
    D.status("Choose "..(mode=="RAID" and "a raid" or "a dungeon").." and scan.")
    return true
end
function D.selectActivity(id)
    if D.inCombat() or waiting then D.status("Wait for the current search to finish, or leave combat.");return false end
    if type(id)~="number" then return false end
    if id~=0 then
        local found=false
        for _,a in ipairs(D.activities()) do if a.id==id then found=true;break end end
        if not found then D.status("Activity unavailable for this mode.");return false end
    end
    D.char.activity=id;D.char.activities[D.mode()]=id
    if D.mode()=="RAID" and id~=0 then
        local size=D.activitySize(listInfo(id))
        if size then D.setRaidPlan(size,D.raidPlan(size)) end
    end
    resetSearch()
    D.status("Ready to scan "..D.activityName()..".")
    return true
end
local function roles(p,assigned)
    local r={}
    if type(p)=="table" then
        r.TANK=D.safe(p.tank)==true
        r.HEALER=D.safe(p.healer)==true
        r.DAMAGER=D.safe(p.dps)==true
    end
    if not(r.TANK or r.HEALER or r.DAMAGER) and D.roleLabel[assigned] and assigned~="NONE" then r[assigned]=true end
    return r
end
local function matches(info)
    local ids=D.safe(info.activityIDs)
    if type(ids)~="table" then
        local id=D.number(info.activityID)
        if id then ids={id} else return false end
    end
    local category=searchCategory or D.categoryID()
    if not category then return false end
    for _,id in ipairs(ids) do
        id=D.number(id)
        if id and (D.char.activity==0 or id==D.char.activity) then
            local a=listInfo(id)
            local actual=type(a)=="table" and D.number(a.categoryID)
            if actual==category then return true end
            if not actual then
                for _,known in ipairs(activityList) do if known.id==id and id~=0 then return true end end
            end
        end
    end
    return false
end
local function read(id)
    local info=D.call(C_LFGList.GetSearchResultInfo,id)
    if type(info)~="table" or D.number(info.numMembers)~=1 or D.safe(info.hasSelf) or D.safe(info.isDelisted) or not matches(info) then return nil end
    local p=D.call(C_LFGList.GetSearchResultPlayerInfo,id,1)
    if type(p)~="table" then p={} end
    local playerName,leaderName=D.name(p.name),D.name(info.leaderName)
    local name=playerName or leaderName
    -- The two name fields describe the same person for a solo listing.
    -- Prefer the full spelling when the other field only contains the first name.
    local a,b=D.normalName(playerName),D.normalName(leaderName)
    if a and b and not a:find(" ",1,true) and b:find(" ",1,true)
        and a:lower()==b:match("^%S+"):lower() then name=leaderName end
    local key=D.key(name)
    if not key then return nil end
    local targets,seenTargets={},{}
    local function addTarget(n)
        if n and D.key(n)==key and not seenTargets[n] then
            targets[#targets+1]=n;seenTargets[n]=true
        end
    end
    addTarget(name);addTarget(leaderName);addTarget(D.normalName(name))
    local c={id=id,name=name,key=key,targets=targets,level=D.number(p.level),class=D.safe(p.classFilename),
        className=D.clean(p.className),spec=D.clean(p.specName),area=D.note(p.areaName),
        roles=roles(D.safe(p.lfgRoles),D.safe(p.assignedRole)),age=D.number(info.age,0),comment=D.note(info.comment)}
    if not (c.roles.TANK or c.roles.HEALER or c.roles.DAMAGER) and C_LFGList.GetSearchResultMemberInfo then
        local role,class,className,spec=D.call(C_LFGList.GetSearchResultMemberInfo,id,1)
        c.roles=roles(nil,role); c.class=c.class or class
        if c.className=="" then c.className=D.clean(className) end
        if c.spec=="" then c.spec=D.clean(spec) end
    end
    return c
end
local function currentlyIgnored(name)
    local f=C_FriendList and C_FriendList.IsIgnored
    return D.call(f,name)==true
end
function D.readResults()
    if not canRead or D.inCombat() then return end
    local count,ids=D.call(C_LFGList.GetSearchResults)
    if type(ids)~="table" then D.status("No readable results. Scan again."); return end
    local result,seen={},{}
    for _,id in ipairs(ids) do
        id=D.number(id)
        local c=id and read(id)
        if c and not seen[c.key] and not currentlyIgnored(c.name) then
            seen[c.key]=true; result[#result+1]=c
        end
    end
    D.candidates=result
    D.indexScores()
    D.updateParty()
    D.queueScores(D.sortedCandidates(true))
    D.status(("%d solo players found%s."):format(#result,type(count)=="number" and count>#ids and " (server limited results)" or ""))
end
local function languages()
    local t={}
    for _,s in ipairs({"enUS","deDE","frFR","itIT","esES","esMX","ptBR","ruRU","koKR","zhCN","zhTW"}) do t[s]=true end
    local avail=D.call(C_LFGList.GetAvailableLanguageSearchFilter)
    if type(avail)=="table" then
        for k,v in pairs(avail) do
            local locale=type(k)=="string" and k or type(v)=="string" and v
            if locale and locale:match("^%a%a%u%u$") then t[locale]=true end
        end
    end
    return t
end
-- Automatic searches use exactly the same activity, API and safety checks
-- as manual scans. Never bypass a protected/blocked client action.
local function disableAutoScan(message)
    D.db.autoScan=false;D.resetAutoScanTimer()
    D.status("Auto Scan disabled: "..message.." Use Scan players.")
end
function D.resetAutoScanTimer()
    nextAutoAt=nil;autoReadyAnnounced=false
end
-- Read the scheduler's actual deadline instead of maintaining a second timer.
function D.autoScanSeconds()
    if not D.db.autoScan or not nextAutoAt or D.inCombat() then return nil end
    return math.max(0,math.ceil(nextAutoAt-GetTime()))
end
local function retryAutoScan(message)
    -- Ordinary failed / throttled searches are recoverable. Keep Auto Scan
    -- enabled, but wait a full interval after failure before trying again.
    nextAutoAt=GetTime()+AUTO_SCAN_INTERVAL
    autoReadyAnnounced=false
    D.status("Auto Scan: "..message.." Retrying in "..AUTO_SCAN_INTERVAL.."s.")
end
function D.toggleAutoScan()
    if D.db.autoScan then
        D.db.autoScan=false;D.resetAutoScanTimer()
        D.status("Auto Scan disabled. Click Scan players to refresh.")
        return
    end
    D.db.autoScan=true;D.resetAutoScanTimer()
    if D.inCombat() then D.status("Auto Scan enabled. Waiting for combat to end.");return end
    local now=GetTime()
    if waiting then
        -- An existing request is already the first scan. Never overlap it.
        nextAutoAt=math.max(now,lastScan+AUTO_SCAN_INTERVAL)
        D.status("Auto Scan enabled. Waiting for the current search.")
        return
    end
    -- Begin on the actual button click, not fifteen seconds later. If the
    -- ordinary manual cooldown still applies, start at its earliest expiry.
    nextAutoAt=math.max(now,lastScan+MIN_SCAN_INTERVAL)
    if now>=nextAutoAt then D.scan(false)
    else D.status("Auto Scan enabled. Waiting for the search cooldown.") end
end
function D.scan(automatic)
    automatic=automatic==true
    if automatic and not D.db.autoScan then return end
    local function unavailable(message)
        if D.db.autoScan then disableAutoScan(message) else D.status(message) end
    end
    if D.inCombat() then D.status("Scan after combat."); return end
    if waiting then return end
    local now=GetTime()
    if now<lastScan+MIN_SCAN_INTERVAL then D.status("Next scan in "..math.ceil(lastScan+MIN_SCAN_INTERVAL-now).."s."); return end
    if not C_LFGList or type(C_LFGList.Search)~="function" then unavailable("Group Finder API unavailable."); return end
    local category=D.categoryID()
    local activities=D.activities()
    if not category or #activities<=1 then unavailable("No "..(D.mode()=="RAID" and "raid" or "dungeon").." activities exposed by Group Finder.");return end
    if D.char.activity~=0 then
        local found=false
        for _,a in ipairs(activities) do if a.id==D.char.activity then found=true;break end end
        if not found then unavailable("Selected activity is unavailable. Choose another activity.");return end
    end
    local only=D.char.activity~=0 and {D.char.activity} or nil
    waiting=true; canRead=false; needRead=false; searchAt=now;searchCategory=category; lastScan=now; blocked=false
    searchIsAuto=automatic
    if D.db.autoScan then
        nextAutoAt=now+AUTO_SCAN_INTERVAL
        autoReadyAnnounced=false
    end
    D.clearQueries(); D.status("Searching Group Finder…")
    action="search"
    local ok,res=pcall(C_LFGList.Search,category,0,0,languages(),false,nil,only)
    action=nil
    if blocked then
        -- The event handler may already have disabled Auto Scan. Never
        -- retry a protected action or replace its diagnostic with a throttle.
        waiting=false;canRead=false;searchIsAuto=false
        if D.db.autoScan then disableAutoScan("Search blocked by the client.") end
        return
    end
    if not ok then
        waiting=false;canRead=false;searchIsAuto=false
        unavailable("Search API could not be called. Try manually with the game’s Group Finder closed.")
        return
    end
    if res==false then
        waiting=false;canRead=false;searchIsAuto=false
        if D.db.autoScan then retryAutoScan("Search refused or throttled.")
        else D.status("Search refused. Try again in a few seconds.") end
    end
end
function D.autoScanReady()
    if not D.db.autoScan or not nextAutoAt or waiting or D.inCombat() then return false end
    local now=GetTime()
    return now>=nextAutoAt and now>=lastScan+MIN_SCAN_INTERVAL
end
function D.autoScanTick(active)
    if not D.db.autoScan or not active or D.inCombat() then
        D.resetAutoScanTimer();return false
    end
    local now=GetTime()
    if not nextAutoAt then nextAutoAt=math.max(now,lastScan+AUTO_SCAN_INTERVAL) end
    if now>=nextAutoAt and now<lastScan+MIN_SCAN_INTERVAL then nextAutoAt=lastScan+MIN_SCAN_INTERVAL end
    local ready=D.autoScanReady()
    -- A timer may make a search eligible, but must never invoke the search.
    -- The next real keyboard or world-click callback can start the request.
    if ready and not autoReadyAnnounced then
        autoReadyAnnounced=true
        D.status("Auto Scan ready. Press a gameplay key, click in the world, or use Scan players.")
    end
    return ready
end
function D.autoScanFromInput()
    if not D.autoScanReady() then return false end
    D.scan(true)
    return true
end
function D.resultsReceived()
    if not waiting then
        -- Result IDs are shared with the native finder. Do not silently invite using obsolete IDs.
        if canRead or resultsAt then
            canRead=false; D.clearQueries(); D.status("Another search changed results. Scan again.")
        end
        return
    end
    waiting=false; canRead=true; resultsAt=GetTime()
    if not searchIsAuto then D.state.offset=0 end
    searchIsAuto=false
    if D.inCombat() then needRead=true else D.readResults() end
end
function D.resultChanged() if canRead and not waiting then needRead=true end end
function D.searchFailed()
    if waiting then
        waiting=false;canRead=false;searchIsAuto=false
        if D.db.autoScan then retryAutoScan("Search failed, timed out or was throttled.")
        else D.status("Search failed or was throttled. Try again in a few seconds.") end
    end
end
function D.activeResults() return canRead and not waiting and resultsAt and GetTime()-resultsAt<180 and not D.inCombat() end
function D.searching() return waiting end
function D.lastResultAge() return resultsAt and math.floor(GetTime()-resultsAt) end
function D.blockedAction(fn)
    blocked=true
    if action=="search" or tostring(fn):find("Search") then
        waiting=false;canRead=false;searchIsAuto=false
        if D.db.autoScan then disableAutoScan("Search blocked by the client.");return end
    end
    if action=="convert" or tostring(fn):find("ConvertToRaid") then
        D.status("Raid conversion blocked by the client.");return
    end
    if action=="invite" or tostring(fn):find("Invite") then
        for k,p in pairs(D.pending) do if GetTime()-p.at<2 then D.pending[k]=nil end end
    elseif tostring(fn):find("SendAddonMessage") then D.stopQueries() end
    D.status("The client blocked an action. Try manually after combat.")
end
-- Read the roles selected in the Forever Group Finder, not the roles
-- a player's class is capable of filling. Never alter the native selection.
local function finderSelection(value,source)
    if type(value)~="table" then return nil,nil end
    local tank,healer,dps=D.safe(value.tank),D.safe(value.healer),D.safe(value.dps)
    if type(tank)~="boolean" or type(healer)~="boolean" or type(dps)~="boolean" then return nil,nil end
    local n=(tank and 1 or 0)+(healer and 1 or 0)+(dps and 1 or 0)
    if n==1 then return tank and "TANK" or healer and "HEALER" or "DAMAGER",source end
    if n>1 then return nil,"multiple" end
    return nil,"none"
end
function D.selectedFinderRole()
    local api=C_LFGListRoles
    local role,source=finderSelection(D.call(api and api.GetRoles),"finder")
    if source then return role,source end
    role,source=finderSelection(D.call(api and api.GetSavedRoles),"savedFinder")
    if source then return role,source end
    -- Older clients may expose the premade finder role selection here.
    role,source=finderSelection(D.call(C_LFGList and C_LFGList.GetRoles),"finder")
    if source then return role,source end
    return nil,"unavailable"
end
local function ownRole(unit)
    local manual=D.char.myRole
    if manual=="TANK" or manual=="HEALER" or manual=="DAMAGER" then return manual,"manual" end
    local role,source=D.selectedFinderRole()
    if role then return role,source end
    local assigned=D.call(UnitGroupRolesAssigned,unit)
    if assigned~="NONE" and D.roleLabel[assigned] then return assigned,"group" end
    return "NONE",source
end
function D.updateParty()
    local members,names={},{}
    local selfKey=D.key(D.unitName("player"))
    local inRaid=D.call(IsInRaid)==true
    local reported=D.number(D.call(GetNumGroupMembers),0)
    local function add(unit,subgroup,raidName,raidClass)
        local name=D.unitName(unit) or D.name(raidName)
        local key=D.key(name)
        if not key or names[key] then return end
        local _,class=D.call(UnitClass,unit)
        class=class or raidClass
        local isSelf=unit=="player" or key==selfKey or D.call(UnitIsUnit,unit,"player")==true
        local role,roleSource
        if isSelf then
            role,roleSource=ownRole(unit)
        else
            local assigned=D.char.roles[key] or D.call(UnitGroupRolesAssigned,unit)
            role=D.roleLabel[assigned] and assigned or "NONE"
            -- Keep accepted invite roles without overriding a chosen or native role.
            local p=D.pending[key]
            if role=="NONE" and not D.char.roles[key] and p and p.role~="NONE" and D.roleLabel[p.role] then
                role=p.role;D.char.roles[key]=role
            end
        end
        members[#members+1]={name=name,key=key,class=class,unit=unit,role=role,subgroup=subgroup,isSelf=isSelf,roleSource=roleSource}
        names[key]=true
    end
    if inRaid then
        for i=1,math.min(40,math.max(0,reported)) do
            local name,_,group,_,_,class=D.call(GetRaidRosterInfo,i)
            group=D.number(group)
            if group and (group<1 or group>8 or group~=math.floor(group)) then group=nil end
            add("raid"..i,group,name,class)
        end
        -- A partially available raid roster must not inflate open capacity.
        if #members==0 then add("player",nil) end
    else
        add("player",1)
        for i=1,math.min(4,D.number(D.call(GetNumSubgroupMembers),0)) do add("party"..i,1) end
    end
    local now=GetTime()
    for key,p in pairs(D.pending) do if names[key] or now-p.at>=45 then D.pending[key]=nil end end
    D.members,D.memberKeys=members,names
    D.groupCount=math.max(#members,reported,not inRaid and 1 or 0)
    D.inRaid=inRaid
    D.rosterIncomplete=inRaid and (reported<1 or #members<reported) or false
    local filled={TANK=0,HEALER=0,DAMAGER=0}
    local reserved={TANK=0,HEALER=0,DAMAGER=0}
    local pendingCount=0
    local counts={}
    local scoreSum,known=0,0
    for _,m in ipairs(members) do
        if filled[m.role] then filled[m.role]=filled[m.role]+1 end
        if m.class then counts[m.class]=(counts[m.class] or 0)+1 end
        local e=D.score(m)
        if e and D.number(e.s,0)>0 then scoreSum=scoreSum+e.s;known=known+1 end
    end
    for _,p in pairs(D.pending) do pendingCount=pendingCount+1; if reserved[p.role] then reserved[p.role]=reserved[p.role]+1 end end
    D.filled,D.reserved,D.pendingCount=filled,reserved,pendingCount
    D.classCounts=counts;D.groupScoreKnown=known;D.groupScoreAverage=known>0 and scoreSum/known or nil
    D.unassigned=math.max(0,D.groupCount-filled.TANK-filled.HEALER-filled.DAMAGER)
end
function D.raidSubgroups()
    local groups,unknown={},{}
    for i=1,8 do groups[i]={} end
    for _,m in ipairs(D.members) do
        local g=m.subgroup and groups[m.subgroup]
        if g and #g<5 then g[#g+1]=m else unknown[#unknown+1]=m end
    end
    return groups,unknown
end
function D.canConvertRaid()
    return D.mode()=="RAID" and not D.inCombat() and not D.call(IsInRaid) and D.call(IsInGroup)
        and D.call(UnitIsGroupLeader,"player") and type(C_PartyInfo and C_PartyInfo.ConvertToRaid or ConvertToRaid)=="function"
end
function D.convertRaid()
    if not D.canConvertRaid() then D.status("Form a party first. Only the leader can convert it to a raid.");return false end
    action="convert";blocked=false
    local ok,res=pcall(C_PartyInfo and C_PartyInfo.ConvertToRaid or ConvertToRaid)
    action=nil
    if not ok or res==false or blocked then D.status("Raid conversion refused by the client.");return false end
    D.updateParty(); D.status("Raid conversion requested.");return true
end
function D.open(role) return math.max(0,(D.capacity[role] or 0)-(D.filled[role] or 0)-(D.reserved[role] or 0)) end
-- Session only. Keep the original results intact so restore needs no scan.
local excludedPlayers={}
function D.isExcluded(c)
    local key=type(c)=="table" and c.key or D.key(c)
    return key~=nil and excludedPlayers[key]~=nil
end
function D.excludedList()
    local list={}
    for key,name in pairs(excludedPlayers) do list[#list+1]={key=key,name=name} end
    table.sort(list,function(a,b) return a.key<b.key end)
    return list
end
function D.availableCandidates()
    if not next(excludedPlayers) then return D.candidates end
    local list={}
    for _,c in ipairs(D.candidates) do
        if not D.isExcluded(c) then list[#list+1]=c end
    end
    return list
end
local function refreshExclusions(message)
    D.state.offset=0
    D.queueScores(D.sortedCandidates(true))
    D.status(message)
end
function D.excludeCandidate(c)
    if D.inCombat() or not c or not c.key or D.key(c.name)~=c.key then return end
    excludedPlayers[c.key]=c.name
    refreshExclusions("Excluded "..c.name.." for this session.")
end
function D.restoreExcluded(key)
    if D.inCombat() then return end
    if key then
        local name=excludedPlayers[key]
        if not name then return end
        excludedPlayers[key]=nil
        refreshExclusions("Restored "..name..".")
    else
        excludedPlayers={}
        refreshExclusions("Restored all excluded players.")
    end
end
function D.fit(c)
    if D.isExcluded(c) then return end
    for _,role in ipairs(D.roles) do if c.roles[role] and D.open(role)>0 then return role end end
end
function D.cycleRole(member)
    if not member or D.inCombat() then return end
    if member.isSelf then
        local order={AUTO="TANK",TANK="HEALER",HEALER="DAMAGER",DAMAGER="AUTO"}
        D.char.myRole=order[D.char.myRole] or "AUTO"
    else
        local order={NONE="TANK",TANK="HEALER",HEALER="DAMAGER",DAMAGER="NONE"}
        D.char.roles[member.key]=order[member.role] or "NONE"
    end
    D.updateParty(); D.dirty=true
end
function D.sortedCandidates(all)
    local out={}
    local f=D.state.role
    local noteFilter=D.state.noteFilter:lower():match("^%s*(.-)%s*$")
    for _,c in ipairs(D.availableCandidates()) do
        local e=D.score(c)
        local level=c.level or 0
        local excluded=D.memberKeys and D.memberKeys[c.key]
        local scoreOK=e and e.s>=D.db.minGS or not e and D.db.unknown
        -- Never treat an opaque note as searchable text. Keep protected
        -- rows visible when a keyword is entered, rather than silently hide them.
        local notesOK=noteFilter=="" or D.protectedNote(c.comment) or c.comment:lower():find(noteFilter,1,true)~=nil
        if not excluded and not D.pending[c.key] and (all or ((f=="ALL" or (f=="NEEDED" and D.fit(c)) or c.roles[f])
            and (D.state.class=="ALL" or D.state.class==c.class) and level>=D.db.minLevel and scoreOK and notesOK)) then out[#out+1]=c end
    end
    local rank={TANK=1,HEALER=2,DAMAGER=3}
    table.sort(out,function(a,b)
        local ea,eb=D.score(a),D.score(b)
        local sa,sb=ea and ea.s or -1,eb and eb.s or -1
        local mode=D.state.sort
        if mode=="SMART" or all then
            local ra,rb=rank[D.fit(a)] or 9,rank[D.fit(b)] or 9
            if ra~=rb then return ra<rb end
        elseif mode=="LEVEL" and (a.level or 0)~=(b.level or 0) then return (a.level or 0)>(b.level or 0)
        elseif mode=="NEW" and a.age~=b.age then return a.age<b.age end
        if sa~=sb then return sa>sb end
        if (a.level or 0)~=(b.level or 0) then return (a.level or 0)>(b.level or 0) end
        if a.age~=b.age then return a.age<b.age end
        return a.key<b.key
    end)
    return out
end
function D.canInvite()
    if not D.activeResults() then return false,"Scan to refresh candidates." end
    local inRaid=D.call(IsInRaid)==true
    if inRaid and D.mode()~="RAID" then return false,"Switch to Raid mode to recruit for this group." end
    if D.call(IsInGroup) or inRaid then
        if not D.call(UnitIsGroupLeader,"player") and not (inRaid and D.call(UnitIsGroupAssistant,"player")) then
            return false,"Only the group leader or a raid assistant can invite."
        end
    end
    if D.rosterIncomplete then return false,"Waiting for a complete raid roster." end
    local limit=D.groupSize()
    local cap=D.activeActivitySize()
    if cap then limit=math.min(limit,cap) end
    local occupied=(D.groupCount or #D.members)+(D.pendingCount or 0)
    if occupied>=limit then return false,"All planned seats are filled or reserved." end
    if not inRaid and occupied>=5 then return false,D.mode()=="RAID" and "Convert the party to a raid before inviting more players." or "All five seats are filled or reserved." end
    if GetTime()-lastInvite<2 then return false,"Wait a moment before the next invite." end
    return true
end
function D.invite(c,smart)
    if D.isExcluded(c) then return end
    D.updateParty()
    local ok,why=D.canInvite()
    if not ok then D.status(why);return end
    if not c or D.memberKeys[c.key] or D.pending[c.key] then return end
    local current=read(c.id)
    if not current or current.key~=c.key then D.status("Listing changed; scan again.");return end
    local role=D.fit(current)
    if smart and not role then D.status("No suitable open role.");return end
    local invite=C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit
    if type(invite)~="function" then D.status("Invite API unavailable.");return end
    action="invite";blocked=false
    local success,response=pcall(invite,current.name)
    action=nil
    if success and response~=false and not blocked then
        D.pending[c.key]={name=c.name,role=role or "NONE",at=GetTime()}
        lastInvite=GetTime();D.updateParty()
        -- The invite has been requested, not necessarily accepted/delivered.
        -- Its seat remains reserved regardless of chat success.
        action="whisper";blocked=false
        local outcome=D.sendInviteWhisper(current,role)
        action=nil
        if blocked then outcome="refused" end
        local suffix=outcome~="off" and (" "..(D.whisperStatus[outcome] or "")) or ""
        D.status("Invitation requested for "..c.name.."."..suffix)
    else D.status("Invitation refused by the client.") end
end
function D.inviteBest()
    for _,c in ipairs(D.sortedCandidates(false)) do
        if D.fit(c) then D.invite(c,true);return end
    end
    D.status("No matching candidate for an open role.")
end
function D.printRecruitDebug()
    local cat=D.categoryID()
    local activities=D.activities()
    D.updateParty()
    D.print(("Mode: %s | category: %s | activities: %d | selected: %s"):format(D.mode(),tostring(cat or "unavailable"),math.max(0,#activities-1),D.activityName()))
    local role,roleSource=D.selectedFinderRole()
    local selected,selectedSource=ownRole("player")
    D.print(("My role: %s (%s) | Group Finder: %s (%s) | setting: %s"):format(
        tostring(selected),tostring(selectedSource),tostring(role or "NONE"),tostring(roleSource),tostring(D.char.myRole)))
    local remaining=D.autoScanSeconds()
    D.print(("Auto Scan: %s | next: %s | search: %s | status: %s"):format(
        D.db.autoScan and "ON" or "OFF",remaining~=nil and (remaining.."s") or "paused/off",
        waiting and "waiting" or D.autoScanReady() and "awaiting player input" or "idle",D.state.status))
    D.print(("Roster: %d/%d | %d pending | %d unassigned | %s"):format(D.groupCount,D.groupSize(),D.pendingCount,D.unassigned,D.inRaid and "raid" or "party/solo"))
    local ids=D.call(C_LFGList and C_LFGList.GetAvailableCategories)
    if type(ids)=="table" then
        local labels={}
        for _,id in ipairs(ids) do
            id=D.number(id)
            if id then
                local info=D.call(C_LFGList.GetLfgCategoryInfo,id)
                local name=type(info)=="table" and D.clean(info.name) or "?"
                labels[#labels+1]=tostring(id)..": "..name
            end
        end
        D.print("Client categories: "..(#labels>0 and table.concat(labels," | ") or "(none)"))
    else D.print("Client category enumeration unavailable; checking conventional category IDs.") end
    if D.mode()=="RAID" then
        local size=D.activeActivitySize()
        D.print(("Raid target: %d | activity size: %s | subgroup roster: %s"):format(D.groupSize(),tostring(size or "not exposed"),D.rosterIncomplete and "incomplete" or "available"))
    end
end
function D.recruitTick()
    if waiting and GetTime()-searchAt>15 then D.searchFailed() end
    if needRead and canRead and not D.inCombat() then needRead=false;D.readResults() end
    D.updateParty()
    if resultsAt and canRead and GetTime()-resultsAt>=180 then
        canRead=false; D.clearQueries(); D.status("Results expired. Scan to refresh.")
    end
end
