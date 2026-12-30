local _,D=...
D.peerPrefix="PuggedIn1"
local reports,replied={},{}
local announced,nextNotice,lastReply=false,0,-100
local DAY=86400

local function version(v)
    if type(v)~="string" then return end
    local a,b=v:match("^(%d+)%.(%d+)%.0$")
    if a and #a<=3 and #b<=3 and tostring(tonumber(a))==a and tostring(tonumber(b))==b then
        return tonumber(a)*1000+tonumber(b)
    end
end
-- Development builds participate in scoring but never announce a release.
D.wireVersion=version(D.VERSION) and D.VERSION or "-"

function D.initPeers()
    local chat=C_ChatInfo
    local result=D.call(chat and chat.RegisterAddonMessagePrefix,D.peerPrefix)
    D.peersReady=chat and type(chat.SendAddonMessage)=="function" and
        (result==true or result==0 or
         D.call(chat.IsAddonMessagePrefixRegistered,D.peerPrefix)==true)
end

local function observe(sender,v)
    local mine,other=version(D.VERSION),version(v)
    if not mine or not other or other<=mine or math.floor(other/1000)>math.floor(mine/1000)+1 then return end
    if D.db.updates==false or announced then return end
    local oldest,count=nil,0
    for key,report in pairs(reports) do
        count=count+1
        if not oldest or report.at<reports[oldest].at then oldest=key end
    end
    if count>=50 and not reports[sender] then reports[oldest]=nil end
    reports[sender]={at=time(),number=other,label=v}
end

function D.peerTick()
    if announced or D.db.updates==false or not next(reports) or D.inCombat() or GetTime()<nextNotice then return end
    nextNotice=GetTime()+5
    local now,ordered=time(),{}
    for key,r in pairs(reports) do
        if now-r.at>=DAY then reports[key]=nil else ordered[#ordered+1]=r end
    end
    if #ordered<2 then return end
    table.sort(ordered,function(a,b) return a.number>b.number end)
    local agreed=ordered[math.max(2,math.ceil(#ordered/3))]
    local last=D.db.updateNotice
    if last and now-last.at<DAY and last.number>=agreed.number then return end
    announced=true
    D.db.updateNotice={at=now,number=agreed.number}
    D.print("Players are using version "..agreed.label..". Check CurseForge or Wago for updates.")
end

-- Only answer direct queries. No guild, party or public broadcasts.
local function reply(sender,key)
    local now=GetTime()
    if D.inCombat() or now-lastReply<2 or (replied[key] and now-replied[key]<60) then return end
    for k,t in pairs(replied) do if now-t>=60 then replied[k]=nil end end
    lastReply,replied[key]=now,now
    local message="R:"..D.wireVersion
    local p=D.db.shareProfile and D.playerProfile()
    if p then
        message=table.concat({message,p.c,p.s,p.i,p.role,p.tree},":")
    elseif D.wireVersion=="-" then return end
    D.call(C_ChatInfo.SendAddonMessage,D.peerPrefix,message,"WHISPER",sender)
end

function D.peerMessage(msg,channel,sender)
    if not D.peersReady or channel~="WHISPER" or type(msg)~="string" or #msg>80 then return end
    local key=D.key(sender)
    if not key or key==D.key(D.unitName("player")) then return end
    local kind,v,body=msg:match("^([QR]):([%d%.%-]+)(.*)$")
    if v~="-" and not version(v) then return end
    if kind=="Q" and body=="" then
        observe(key,v)
        if D.peerRepliesAllowed() then reply(sender,key) end
    elseif kind=="R" and D.awaitingPeer(key) then
        if body=="" then observe(key,v);D.receivePeer(key);return end
        local class,s,i,role,tree=body:match("^:([A-Z]+):(%d+):(%d+):([A-Z]+):([0-3])$")
        s,i,tree=tonumber(s),tonumber(i),tonumber(tree)
        if not D.specNames[class] or not D.roleLabel[role] or s<1 or s>10000 or i<1 or i>500 then return end
        if D.receivePeer(key,{c=class,s=s,i=i,role=role,spec=D.specNames[class][tree],t=time(),h=1,peer=true}) then
            observe(key,v)
        end
    end
end

function D.peerCommand(msg)
    if msg=="profile" then
        local p=D.playerProfile()
        if not p then D.print("Equipment data unavailable. Try again shortly.");return end
        D.print(("GS %d | iLvl %d | %s | %s"):format(p.s,p.i,D.roleLabel[p.role],D.specNames[p.c][p.tree] or "Unknown spec"))
    elseif msg=="share on" or msg=="share off" then
        D.db.shareProfile=msg=="share on"
    elseif msg=="updates on" or msg=="updates off" then
        D.db.updates=msg=="updates on"
        reports={}
    else return false end
    D.print(("Profile sharing: %s | Update notices: %s | Peer protocol: %s"):format(
        D.db.shareProfile and "ON" or "OFF",D.db.updates==false and "OFF" or "ON",D.peersReady and "ready" or "unavailable"))
    return true
end
