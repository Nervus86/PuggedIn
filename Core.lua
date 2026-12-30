local addon, D = ...
D.NAME, D.VERSION = addon, "0.9.0"
D.ICON_PATH="Interface\\AddOns\\PuggedIn\\Media\\Icon.tga"
D.roles = {"TANK", "HEALER", "DAMAGER"}
D.roleLabel = {TANK="Tank", HEALER="Healer", DAMAGER="DPS", NONE="Unassigned"}
D.capacity = {TANK=1, HEALER=1, DAMAGER=3}
D.raidSizes={10,20,40}
D.raidPresets={
    [10]={TANK=2,HEALER=2,DAMAGER=6},
    [20]={TANK=2,HEALER=4,DAMAGER=14},
    [40]={TANK=4,HEALER=9,DAMAGER=27},
}
D.classes={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
D.classLabels={WARRIOR="Warrior",PALADIN="Paladin",HUNTER="Hunter",ROGUE="Rogue",PRIEST="Priest",
    SHAMAN="Shaman",MAGE="Mage",WARLOCK="Warlock",DRUID="Druid"}
function D.classLabel(c)
    return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c] or D.classLabels[c] or c or "Unknown"
end
D.defaultInviteTemplate="Hey {name}! I'm putting together a group for {dungeon}. Would you like to join as {role}?"
D.candidates, D.pending, D.members = {}, {}, {}
D.state = {status="Choose a dungeon and scan.", role="ALL", class="ALL", offset=0, sort="SMART", noteFilter=""}
function D.safe(v)
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, v)
        if not ok or secret then return nil end
    end
    return v
end
function D.call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok,a,b,c,d,e,f,g,h,i,j = pcall(fn,...)
    if ok then return D.safe(a),D.safe(b),D.safe(c),D.safe(d),D.safe(e),D.safe(f),D.safe(g),D.safe(h),D.safe(i),D.safe(j) end
end
function D.inCombat() return InCombatLockdown and InCombatLockdown() end
function D.name(s)
    s=D.safe(s)
    if type(s)~="string" then return nil end
    s=s:gsub("%s+"," "):gsub("^ ",""):gsub(" $","")
    if s=="" or #s>80 or s:find("[|%c]") then return nil end
    return s
end
function D.normalName(s)
    s=D.name(s)
    if not s then return nil end
    local a,b=s:match("^([^- ]+)%-([^- ]+)$")
    return a and (a.." "..b) or s
end
function D.key(s)
    s=D.normalName(s)
    return s and s:lower()
end
function D.unitName(unit)
    local a,b=D.call(UnitName,unit)
    if type(a)~="string" then return nil end
    if type(b)=="string" and b~="" and not a:find(" ",1,true) and not a:find("-",1,true) then a=a.." "..b end
    return D.name(a)
end
function D.number(n, fallback)
    n=D.safe(n)
    if type(n)~="number" or n~=n or n==math.huge or n==-math.huge then return fallback end
    return n
end
function D.mode() return D.char and D.char.mode=="RAID" and "RAID" or "DUNGEON" end
function D.groupSize() return D.mode()=="RAID" and D.char.raidSize or 5 end
function D.validRaidPlan(size,plan)
    if not D.raidPresets[size] or type(plan)~="table" then return false end
    local sum=0
    for _,role in ipairs(D.roles) do
        local n=D.number(plan[role])
        if not n or n<0 or n>size or n~=math.floor(n) then return false end
        sum=sum+n
    end
    return sum==size
end
function D.raidPlan(size)
    local p=D.char and D.char.raidPlans[size]
    if not D.validRaidPlan(size,p) then p=D.raidPresets[size] end
    if not p then return nil end
    return {TANK=p.TANK,HEALER=p.HEALER,DAMAGER=p.DAMAGER}
end
function D.refreshCapacity()
    D.capacity=D.mode()=="RAID" and D.raidPlan(D.char.raidSize) or {TANK=1,HEALER=1,DAMAGER=3}
end
function D.setRaidPlan(size,plan)
    if not D.char or D.inCombat() or not D.validRaidPlan(size,plan) then return false end
    local cap=D.activeActivitySize and D.activeActivitySize()
    if cap and size>cap then return false end
    D.char.raidSize=size
    D.char.raidPlans[size]={TANK=plan.TANK,HEALER=plan.HEALER,DAMAGER=plan.DAMAGER}
    D.refreshCapacity()
    if D.updateParty then D.updateParty() end
    D.dirty=true
    return true
end
function D.initDB()
    if type(PuggedInDB)~="table" then PuggedInDB={} end
    if type(PuggedInCharDB)~="table" then PuggedInCharDB={} end
    D.db, D.char = PuggedInDB, PuggedInCharDB
    if type(D.db.historyByRealm)~="table" then D.db.historyByRealm={} end
    if type(D.db.minimapVisible)~="boolean" then D.db.minimapVisible=true end
    D.db.minimapAngle=D.number(D.db.minimapAngle,225)%360
    if type(D.db.autoScores)~="boolean" then D.db.autoScores=true end
    if D.db.shareProfile==nil then D.db.shareProfile=true end
    if type(D.db.autoScan)~="boolean" then D.db.autoScan=false end
    if type(D.db.unknown)~="boolean" then D.db.unknown=true end
    if type(D.db.minGS)~="number" then D.db.minGS=0 end
    if type(D.db.minLevel)~="number" then D.db.minLevel=0 end
    if type(D.db.whisperEnabled)~="boolean" then D.db.whisperEnabled=true end
    D.db.whisperAttribution=nil -- Remove the obsolete v0.5.1 setting.
    if type(D.db.whisperTemplate)~="string" then D.db.whisperTemplate=D.defaultInviteTemplate end
    if type(D.char.activity)~="number" then D.char.activity=0 end
    if type(D.char.activities)~="table" then D.char.activities={DUNGEON=D.char.activity,RAID=0} end
    for _,mode in ipairs({"DUNGEON","RAID"}) do
        D.char.activities[mode]=D.number(D.char.activities[mode],0)
    end
    if D.char.mode~="RAID" then D.char.mode="DUNGEON" end
    if D.call(IsInRaid) then D.char.mode="RAID" end
    D.char.activity=D.char.activities[D.char.mode]
    if not D.raidPresets[D.char.raidSize] then D.char.raidSize=10 end
    if type(D.char.raidPlans)~="table" then D.char.raidPlans={} end
    for _,size in ipairs(D.raidSizes) do
        if not D.validRaidPlan(size,D.char.raidPlans[size]) then D.char.raidPlans[size]=D.raidPlan(size) end
    end
    if D.call(IsInRaid) and D.number(D.call(GetNumGroupMembers),0)>D.char.raidSize then
        local n=D.number(D.call(GetNumGroupMembers),0)
        D.char.raidSize=n<=20 and 20 or 40
    end
    D.refreshCapacity()
    D.state.status=D.mode()=="RAID" and "Choose a raid and scan." or "Choose a dungeon and scan."
    if type(D.char.roles)~="table" then D.char.roles={} end
    -- Own recruitment role follows the client's Group Finder until the
    -- player explicitly chooses a local role. Other members' settings stay unchanged.
    if D.char.myRole~="TANK" and D.char.myRole~="HEALER" and D.char.myRole~="DAMAGER" then
        D.char.myRole="AUTO"
    end
end
function D.status(s) D.state.status=s; D.dirty=true end
function D.print(s) print("|cff54dfbdPuggedIn|r: "..tostring(s)) end
function D.age(t)
    local s=math.max(0,time()-t)
    if s<60 then return "now" elseif s<3600 then return math.floor(s/60).."m"
    elseif s<86400 then return math.floor(s/3600).."h" else return math.floor(s/86400).."d" end
end
function D.clean(s)
    s=D.safe(s)
    if type(s)~="string" then return "" end
    return s:gsub("|",""):gsub("[%c]"," "):sub(1,150)
end

-- Group Finder notes can be opaque Kstrings. The game can render these
-- unchanged, but addon code cannot read their decoded content.
function D.protectedNote(s)
    return type(s)=="string" and s:match("^|K[^|]+|k$")~=nil
end
function D.note(s)
    s=D.safe(s)
    if type(s)~="string" then return "" end
    if D.protectedNote(s) then return s end
    return (s:gsub("[%c]", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end
function D.noteDisplay(s)
    if D.protectedNote(s) then return s end
    return (s:gsub("|", "||"))
end
