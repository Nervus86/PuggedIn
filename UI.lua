local _,D=...
local W,H=1266,650
local MAIN_WIDTH=W-260
local ROW_WIDTH=MAIN_WIDTH-10
-- Single source of geometry for both the candidate rows and their headers.
local columns={
    player={x=13,w=180},location={x=199,w=148},roles={x=355,w=111},
    level={x=467,w=39},score={x=511,w=70},ilvl={x=589,w=46},
    notes={x=647,w=242},invite={x=901,w=84}
}
local C={
    bg={0.038,0.055,0.079,1}, panel={0.063,0.088,0.12,1}, raised={0.095,0.126,0.164,1},
    border={0.15,0.20,0.26,1}, hover={0.16,0.23,0.29,1}, ink={0.93,0.96,0.98},
    muted={0.57,0.65,0.72}, accent={0.32,0.87,0.74,1}, darkText={0.025,0.14,0.14},
    note={0.96,0.89,0.74}, gold={1,0.79,0.38}, blue={0.49,0.74,1}, danger={1,0.43,0.43}
}
local ROLE_COLOR={TANK=C.blue,HEALER=C.accent,DAMAGER=C.gold,NONE=C.muted}
local function color(t,c) t:SetTextColor(c[1],c[2],c[3],c[4] or 1) end
local function rect(f,c,layer)
    local t=f:CreateTexture(nil,layer or "BACKGROUND")
    t:SetAllPoints(f);t:SetColorTexture(c[1],c[2],c[3],c[4] or 1)
    return t
end
local function edge(f,c)
    local anchors={{"TOPLEFT","TOPRIGHT",true},{"BOTTOMLEFT","BOTTOMRIGHT",true},
        {"TOPLEFT","BOTTOMLEFT",false},{"TOPRIGHT","BOTTOMRIGHT",false}}
    for _,a in ipairs(anchors) do
        local t=f:CreateTexture(nil,"BORDER")
        t:SetColorTexture(c[1],c[2],c[3],c[4] or 1)
        t:SetPoint(a[1]);t:SetPoint(a[2])
        if a[3] then t:SetHeight(1) else t:SetWidth(1) end
    end
end
local function place(f,parent,x,y,w,h)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);f:SetSize(w,h)
    return f
end
local function panel(parent,x,y,w,h,background)
    local f=place(CreateFrame("Frame",nil,parent),parent,x,y,w,h)
    rect(f,background or C.panel);edge(f,C.border)
    return f
end
local function font(parent,x,y,w,h,size,txt,col,align)
    local f=parent:CreateFontString(nil,"ARTWORK","GameFontHighlight")
    -- Use a native readable sans serif; retain the inherited font on clients without it.
    pcall(f.SetFont,f,"Fonts\\ARIALN.TTF",size,"")
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    f:SetWidth(w);f:SetHeight(h);f:SetJustifyH(align or "LEFT");f:SetJustifyV("MIDDLE")
    f:SetWordWrap(false);f:SetText(txt or "");color(f,col or C.ink)
    return f
end
local function button(parent,x,y,w,h,txt,onClick,primary)
    local b=place(CreateFrame("Button",nil,parent),parent,x,y,w,h)
    b.bg=rect(b,primary and C.accent or C.raised)
    edge(b,primary and C.accent or C.border)
    b.label=font(b,3,0,w-6,h,13,txt,primary and C.darkText or C.ink,"CENTER")
    b:SetScript("OnEnter",function(self) self.bg:SetColorTexture(unpack(primary and {0.52,0.96,0.86,1} or C.hover)) end)
    b:SetScript("OnLeave",function(self) self.bg:SetColorTexture(unpack(self.selected and C.hover or primary and C.accent or C.raised)) end)
    b:SetScript("OnClick",onClick)
    function b:SetText(s) self.label:SetText(s) end
    function b:Select(yes)
        self.selected=yes
        self.bg:SetColorTexture(unpack(yes and C.hover or primary and C.accent or C.raised))
        color(self.label,yes and C.accent or primary and C.darkText or C.ink)
    end
    return b
end
-- Native solid textures form a tiny down triangle, independent of font and
-- atlas availability. Keep it at the right edge, clear of long selector labels.
local function dropdownButton(parent,x,y,w,h,txt,onClick)
    local b=button(parent,x,y,w,h,txt,onClick,false)
    b.label:ClearAllPoints()
    b.label:SetPoint("TOPLEFT",b,"TOPLEFT",26,0)
    b.label:SetWidth(w-52)
    b.dropdownArrow={}
    for i=1,6 do
        local t=b:CreateTexture(nil,"ARTWORK")
        t:SetSize(13-2*i,1)
        t:SetPoint("CENTER",b,"RIGHT",-15,3.5-i)
        t:SetColorTexture(C.muted[1],C.muted[2],C.muted[3],1)
        b.dropdownArrow[i]=t
    end
    return b
end
-- Reference WoW's existing role atlas textures; no custom copies of game icons.
local roleAtlases={
    TANK={"groupfinder-icon-role-large-tank","UI-LFG-RoleIcon-Tank","roleicon-tiny-tank"},
    HEALER={"groupfinder-icon-role-large-healer","UI-LFG-RoleIcon-Healer","roleicon-tiny-healer"},
    DAMAGER={"groupfinder-icon-role-large-dps","UI-LFG-RoleIcon-DPS","roleicon-tiny-dps"}
}
local roleFallback={
    TANK={0,19/64,22/64,41/64},
    HEALER={20/64,39/64,1/64,20/64},
    DAMAGER={20/64,39/64,22/64,41/64}
}
local function setRoleIcon(t,role)
    if not roleAtlases[role] then t:Hide();t.pgiRole=nil;return end
    if t.pgiRole~=role then
        local applied=false
        if C_Texture and C_Texture.GetAtlasInfo and t.SetAtlas then
            for _,atlas in ipairs(roleAtlases[role]) do
                if D.call(C_Texture.GetAtlasInfo,atlas) then
                    local ok=pcall(t.SetAtlas,t,atlas,false)
                    if ok then applied=true;break end
                end
            end
        end
        if not applied then
            t:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
            local coords=roleFallback[role]
            t:SetTexCoord(coords[1],coords[2],coords[3],coords[4])
        end
        t.pgiRole=role
    end
    t:Show()
end
local function roleIcon(parent,x,y,size,role)
    local t=parent:CreateTexture(nil,"OVERLAY")
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetSize(size,size)
    setRoleIcon(t,role)
    return t
end
local function roleButton(parent,x,y,w,h,role,count,onClick)
    local b=button(parent,x,y,w,h,"",onClick)
    b.roleIcon=roleIcon(b,count and 7 or math.floor((w-22)/2),math.floor((h-22)/2),22,role)
    if count then
        b.label:ClearAllPoints()
        b.label:SetPoint("TOPLEFT",b,"TOPLEFT",30,0)
        b.label:SetWidth(w-31);b.label:SetHeight(h)
        b.label:SetJustifyH("CENTER")
    else
        b.label:Hide()
    end
    b:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText(D.roleLabel[role],1,1,1);GameTooltip:Show()
    end)
    b:HookScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
local function line(parent,x,y,w)
    local t=parent:CreateTexture(nil,"ARTWORK");t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,1);t:SetColorTexture(unpack(C.border))
end
local function edit(parent,x,y,w,h,value,onChanged)
    local e=place(CreateFrame("EditBox",nil,parent),parent,x,y,w,h)
    rect(e,C.bg);edge(e,C.border)
    e:SetFontObject(GameFontHighlightSmall);e:SetTextInsets(7,7,0,0);e:SetAutoFocus(false)
    e:SetNumeric(true);e:SetMaxLetters(4);e:SetText(tostring(value))
    e:SetScript("OnTextChanged",function(self,user)
        if user then onChanged(tonumber(self:GetText()) or 0) end
    end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return e
end
local function textEdit(parent,x,y,w,h,onChanged)
    local e=place(CreateFrame("EditBox",nil,parent),parent,x,y,w,h)
    rect(e,C.bg);edge(e,C.border)
    e:SetFontObject(GameFontHighlightSmall);e:SetTextInsets(7,7,0,0);e:SetAutoFocus(false)
    e:SetMaxLetters(80);e:SetText("")
    e:SetScript("OnTextChanged",function(self) onChanged(self:GetText() or "") end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return e
end
local function classColor(class)
    local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or ""]
    if c then return {c.r,c.g,c.b} end
    return C.ink
end
local f,menu,whisperOverlay,raidPlanOverlay,raidRosterOverlay,classMenu,historyOverlay
local stopScanInput
local requiredFunctions={
    {"Profile.lua","playerProfile"},
    {"Peers.lua","initPeers","peerTick","peerCommand","peerMessage"},
    {"Scores.lua","awaitingPeer","receivePeer","peerRepliesAllowed"},
    {"Recruit.lua","ownRole"},
    {"Recruit.lua","availableCandidates","excludedList","excludeCandidate","restoreExcluded","isExcluded"},
    {"Whisper.lua","openFreeWhisper"},
    {"History.lua","historyRoleKeys","historyRoleText"}
}
local runtimeFailed=false
local function runtimeReady()
    if runtimeFailed then return false end
    for _,module in ipairs(requiredFunctions) do
        for i=2,#module do
            if type(D[module[i]])~="function" then
                runtimeFailed=true
                D.print("Incomplete update: missing "..module[i].." in "..module[1]..". Synchronize the Lua files and /reload.")
                if stopScanInput then stopScanInput() end
                if f and f:IsShown() then f:Hide() end
                return false
            end
        end
    end
    return true
end
local candidateMenu,excludedMenu,excludedBtn
local openCandidateMenu,toggleExcludedMenu,refreshExcludedMenu
local function closeCandidatePopups(except)
    if candidateMenu and candidateMenu~=except then candidateMenu:Hide() end
    if excludedMenu and excludedMenu~=except then excludedMenu:Hide() end
end
local openHistory,historyBtn
local modeButtons,raidClassLabels={},{}
local groupTitle,raidPane,raidAverage,raidPending,raidConvert,raidPlanBtn,raidRosterBtn,classBtn
local rows,partyCards,roleButtons={}, {}, {}
local filters={}
local listCount,scoreCount,status,source,partyCount,refreshBtn,scanAutoBtn,bestBtn,dungeonBtn,sortBtn,unknownBtn,autoBtn,whisperBtn,empty
local sortModes={"SMART","GS","LEVEL","NEW"}
local sortNames={SMART="Recommended",GS="GearScore",LEVEL="Level",NEW="Newest"}
local VISIBLE=8
local function markDirty() closeCandidatePopups();D.state.offset=0;D.dirty=true end
local function roleText(r)
    local t={}
    for _,key in ipairs(D.roles) do if r[key] then t[#t+1]=D.roleLabel[key] end end
    return #t>0 and table.concat(t," / ") or "—"
end
local function showCandidateTip(row)
    local c=row.c
    if not c or D.inCombat() then return end
    GameTooltip:SetOwner(row,"ANCHOR_RIGHT")
    local cc=classColor(c.class)
    GameTooltip:SetText(c.name,cc[1],cc[2],cc[3])
    GameTooltip:AddLine(("Level %s · %s"):format(c.level or "?",c.className~="" and c.className or c.class or ""),1,1,1)
    GameTooltip:AddLine("Roles: "..roleText(c.roles),0.7,0.76,0.8,true)
    if c.spec~="" then GameTooltip:AddLine(c.spec,0.7,0.76,0.8) end
    GameTooltip:AddLine("Location:",0.57,0.65,0.72)
    GameTooltip:AddLine(c.area~="" and D.noteDisplay(c.area) or "Unavailable",0.7,0.76,0.8,true)
    if c.comment~="" then
        GameTooltip:AddLine("Group Finder note:",0.57,0.65,0.72)
        GameTooltip:AddLine(D.noteDisplay(c.comment),0.96,0.89,0.74,true)
    end
    D.scoreTooltip(c,GameTooltip)
    D.historyTooltip(c,GameTooltip)
    GameTooltip:AddLine("Right-click for player actions.",0.72,0.8,0.85,true)
    GameTooltip:Show()
end
local function createRow(parent,i)
    local r=place(CreateFrame("Button",nil,parent),parent,0,(i-1)*42,ROW_WIDTH,40)
    r.bg=rect(r,i%2==0 and C.panel or C.raised)
    local stripe=r:CreateTexture(nil,"ARTWORK")
    stripe:SetPoint("TOPLEFT",r,"TOPLEFT",0,0);stripe:SetSize(3,40);stripe:SetColorTexture(unpack(C.border))
    r.stripe=stripe
    r.name=font(r,columns.player.x,2,columns.player.w,20,15,"",C.ink)
    r.sub=font(r,columns.player.x,21,columns.player.w,15,11,"",C.muted)
    r.location=font(r,columns.location.x,3,columns.location.w,34,13,"",C.ink)
    r.location:SetWordWrap(true)
    if r.location.SetMaxLines then pcall(r.location.SetMaxLines,r.location,2) end
    if r.location.SetNonSpaceWrap then pcall(r.location.SetNonSpaceWrap,r.location,true) end
    r.roleIcons={}
    for i,role in ipairs(D.roles) do
        r.roleIcons[role]=roleIcon(r,columns.roles.x+(i-1)*32,7,26,role)
    end
    r.level=font(r,columns.level.x,0,columns.level.w,40,13,"",C.ink,"CENTER")
    r.score=font(r,columns.score.x,0,columns.score.w,40,15,"",C.gold,"RIGHT")
    r.ilvl=font(r,columns.ilvl.x,0,columns.ilvl.w,40,12,"",C.muted,"CENTER")
    r.notes=font(r,columns.notes.x,3,columns.notes.w,34,13,"",C.note)
    r.notes:SetWordWrap(true)
    if r.notes.SetMaxLines then pcall(r.notes.SetMaxLines,r.notes,2) end
    if r.notes.SetNonSpaceWrap then pcall(r.notes.SetNonSpaceWrap,r.notes,true) end
    r.invite=button(r,columns.invite.x,6,columns.invite.w,28,"Invite",function(self)
        local c=r.c
        if c and (not self.pressedKey or self.pressedKey==c.key) then D.invite(c,false)
        elseif self.pressedKey then D.status("The candidate list changed. Click the intended player again.") end
        self.pressedKey=nil
    end,false)
    r.invite:SetScript("OnMouseDown",function(self) self.pressedKey=r.c and r.c.key end)
    r:RegisterForClicks("LeftButtonUp","RightButtonUp")
    r:SetScript("OnMouseDown",function(self,key)
        if key=="RightButton" then self.menuPressedKey=self.c and self.c.key end
    end)
    r:SetScript("OnClick",function(self,key)
        if key=="RightButton" and self.c then
            local pressed=self.menuPressedKey;self.menuPressedKey=nil
            if not pressed or pressed==self.c.key then openCandidateMenu(self,i)
            else closeCandidatePopups();D.status("The candidate list changed. Right-click again.") end
        else closeCandidatePopups() end
    end)
    r:SetScript("OnEnter",function(self) self.bg:SetColorTexture(unpack(C.hover));showCandidateTip(self) end)
    r:SetScript("OnLeave",function(self) self.bg:SetColorTexture(unpack(i%2==0 and C.panel or C.raised));GameTooltip:Hide() end)
    return r
end
local function ownRoleTip(member)
    if not member.isSelf then return end
    local descriptions={
        finder="Auto: current Group Finder role",
        savedFinder="Auto: saved Group Finder role",
        group="Auto: assigned group role",
        manual="Manual: local PuggedIn role",
        multiple="Multiple Group Finder roles selected. Choose a recruitment role.",
        none="No Group Finder role selected.",
        unavailable="Group Finder role not available on this client."
    }
    GameTooltip:AddLine(descriptions[member.roleSource] or "Auto role",0.72,0.8,0.85,true)
    GameTooltip:AddLine("Click to cycle your role: Auto, Tank, Healer, DPS, Auto.",0.72,0.8,0.85,true)
end
local function createPartyCard(parent,i)
    local r=place(CreateFrame("Button",nil,parent),parent,12,105+(i-1)*51,196,45)
    r.bg=rect(r,C.raised)
    edge(r,C.border)
    r.index=font(r,8,2,23,41,12,tostring(i),C.muted,"CENTER")
    r.name=font(r,39,2,147,21,14,"",C.ink)
    r.roleIcon=roleIcon(r,39,24,16,nil)
    r.role=font(r,61,24,125,16,12,"",C.muted)
    r:RegisterForClicks("LeftButtonUp","RightButtonUp")
    r:SetScript("OnClick",function(self,key)
        if self.member then
            if key=="RightButton" then if D.historyEntry(self.member) then openHistory(self.member.key) end
            else D.cycleRole(self.member) end
        end
    end)
    r:SetScript("OnEnter",function(self)
        if not self.member then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(self.member.name,1,1,1)
        if self.member.isSelf then ownRoleTip(self.member)
        else GameTooltip:AddLine("Click to change the party role.",0.72,0.8,0.85,true) end
        D.scoreTooltip(self.member,GameTooltip);D.historyTooltip(self.member,GameTooltip);GameTooltip:Show()
    end)
    r:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return r
end
local menuList,menuOffset={},0
local menuRows={}
local function repaintMenu()
    if not menu then return end
    local q=(menu.search:GetText() or ""):lower()
    local filtered={}
    for _,item in ipairs(menuList) do if q=="" or item.name:lower():find(q,1,true) then filtered[#filtered+1]=item end end
    menuOffset=math.min(math.max(0,menuOffset),math.max(0,#filtered-10))
    for i,b in ipairs(menuRows) do
        local item=filtered[menuOffset+i];b.item=item
        b:SetShown(item~=nil)
        if item then b:SetText((item.level and item.level>0 and ("["..item.level.."]  ") or "")..item.name..(D.mode()=="RAID" and item.size and ("  ("..item.size.." players)") or ""));b:Select(item.id==D.char.activity) end
    end
    menu.count:SetText(#filtered.." activities · scroll")
end
local function toggleMenu()
    if menu and menu:IsShown() then menu:Hide();return end
    if classMenu then classMenu:Hide() end
    if not menu then
        menu=panel(f,248,112,386,384,C.bg)
        menu:SetFrameLevel(f:GetFrameLevel()+30);menu:EnableMouse(true);menu:EnableMouseWheel(true)
        menu.search=place(CreateFrame("EditBox",nil,menu),menu,10,10,366,30)
        rect(menu.search,C.raised);edge(menu.search,C.border)
        menu.search:SetFontObject(GameFontHighlight);menu.search:SetTextInsets(8,8,0,0);menu.search:SetAutoFocus(false)
        menu.search:SetScript("OnTextChanged",function() menuOffset=0;repaintMenu() end)
        menu.search:SetScript("OnEscapePressed",function(self) self:ClearFocus();menu:Hide() end)
        for i=1,10 do
            local b=button(menu,10,48+(i-1)*30,366,28,"",function(self)
                if self.item and D.selectActivity(self.item.id) then menu:Hide() end
            end)
            b.label:SetJustifyH("LEFT")
            menuRows[i]=b
        end
        menu.count=font(menu,12,350,360,25,11,"",C.muted)
        menu:SetScript("OnMouseWheel",function(_,d) menuOffset=menuOffset+(d>0 and -3 or 3);repaintMenu() end)
    end
    menuList=D.activities();menuOffset=0
    menu.search:SetText("");menu:Show();repaintMenu();menu.search:SetFocus()
end
local function switchSort()
    local at=1
    for i,m in ipairs(sortModes) do if m==D.state.sort then at=i end end
    D.state.sort=sortModes[at%#sortModes+1];markDirty()
end
-- Explicitly list each optional panel; ipairs would stop at the first nil.
local function closePanels(except)
    closeCandidatePopups(except)
    if menu and menu~=except then menu:Hide() end
    if whisperOverlay and whisperOverlay~=except then whisperOverlay:Hide() end
    if raidPlanOverlay and raidPlanOverlay~=except then raidPlanOverlay:Hide() end
    if raidRosterOverlay and raidRosterOverlay~=except then raidRosterOverlay:Hide() end
    if classMenu and classMenu~=except then classMenu:Hide() end
    if historyOverlay and historyOverlay~=except then historyOverlay:Hide() end
end
-- Context actions use an immutable name/key snapshot; a refreshed or sorted
-- results row may be recycled for somebody else while the menu is open.
openCandidateMenu=function(row,index)
    if D.inCombat() or not row.c or not openHistory then return end
    local c=row.c
    if candidateMenu and candidateMenu:IsShown() and candidateMenu.target and candidateMenu.target.key==c.key then
        candidateMenu:Hide();return
    end
    closePanels(candidateMenu);GameTooltip:Hide()
    if not candidateMenu then
        local m=panel(f,0,0,236,132,C.bg)
        candidateMenu=m
        m:SetFrameLevel(f:GetFrameLevel()+35);m:SetClampedToScreen(true);m:EnableMouse(true)
        m.heading=font(m,10,3,188,23,14,"",C.ink)
        button(m,205,4,23,22,"X",function() m:Hide() end)
        button(m,8,31,220,28,"Whisper",function()
            local target=m.target;m:Hide()
            if target then D.openFreeWhisper(target) end
        end)
        m.exclude=button(m,8,64,220,28,"Exclude from list",function()
            local target=m.target;m:Hide()
            if target then D.excludeCandidate(target);D.render() end
        end)
        m.history=button(m,8,97,220,28,"Player history",function()
            local target=m.target;m:Hide()
            if target and D.historyEntry(target.key) then openHistory(target.key) end
        end)
        m:Hide()
    end
    local m=candidateMenu
    m.target={name=c.name,key=c.key};m.anchor=row
    m.heading:SetText(c.name);color(m.heading,classColor(c.class))
    local hasHistory=D.historyEntry(c)~=nil
    m.history:SetShown(hasHistory);m:SetHeight(hasHistory and 132 or 99)
    m:ClearAllPoints()
    if index>=6 then m:SetPoint("BOTTOMLEFT",row,"TOPLEFT",13,3)
    else m:SetPoint("TOPLEFT",row,"BOTTOMLEFT",13,-3) end
    m:Show()
end
local EXCLUDED_VISIBLE=6
refreshExcludedMenu=function()
    if not excludedMenu or not excludedMenu:IsShown() then return end
    local m=excludedMenu
    local list=D.excludedList()
    if #list==0 then m:Hide();return end
    m.offset=math.min(math.max(0,m.offset),math.max(0,#list-EXCLUDED_VISIBLE))
    m.heading:SetText(("Excluded (%d)"):format(#list))
    local visible=math.min(#list,EXCLUDED_VISIBLE)
    for i,r in ipairs(m.rows) do
        local item=list[m.offset+i];r.item=item;r:SetShown(item~=nil)
        if item then r.player:SetText(item.name) end
    end
    m:SetHeight(34+visible*30+40)
    m.restoreAll:ClearAllPoints();m.restoreAll:SetPoint("TOPLEFT",m,"TOPLEFT",8,-(34+visible*30+4))
end
toggleExcludedMenu=function()
    if D.inCombat() or #D.excludedList()==0 then return end
    if excludedMenu and excludedMenu:IsShown() then excludedMenu:Hide();return end
    closePanels(excludedMenu);GameTooltip:Hide()
    if not excludedMenu then
        local m=panel(f,0,0,280,254,C.bg)
        excludedMenu=m
        m:SetFrameLevel(f:GetFrameLevel()+35);m:SetClampedToScreen(true);m:EnableMouse(true)
        m.heading=font(m,10,3,230,25,14,"",C.ink)
        button(m,249,4,23,22,"X",function() m:Hide() end)
        m.offset=0;m.rows={}
        local function scroll(_,delta)
            m.offset=m.offset+(delta>0 and -1 or 1);refreshExcludedMenu()
        end
        m:EnableMouseWheel(true);m:SetScript("OnMouseWheel",scroll)
        for i=1,EXCLUDED_VISIBLE do
            local r=place(CreateFrame("Frame",nil,m),m,8,34+(i-1)*30,264,28)
            r.player=font(r,4,0,180,28,13,"",C.ink)
            r.restore=button(r,188,1,76,26,"Restore",function()
                local item=r.item
                if item then D.restoreExcluded(item.key);D.render() end
            end)
            r:EnableMouseWheel(true);r:SetScript("OnMouseWheel",scroll)
            m.rows[i]=r
        end
        m.restoreAll=button(m,8,214,264,28,"Restore all",function() D.restoreExcluded();m:Hide();D.render() end,true)
        m:Hide()
    end
    excludedMenu.offset=0
    excludedMenu:ClearAllPoints();excludedMenu:SetPoint("TOPRIGHT",excludedBtn,"BOTTOMRIGHT",0,-3)
    excludedMenu:Show();refreshExcludedMenu()
end
-- One compact native-icon strip for both the list and the detail pane.
-- Known roles are always ordered Tank, Healer, DPS; unused slots are hidden.
local function historyRoleStrip(parent,x,y,w,h,tooltip)
    local strip=place(CreateFrame("Frame",nil,parent),parent,x,y,w,h)
    strip.icons={}
    for i=1,#D.roles do strip.icons[i]=roleIcon(strip,0,0,20,nil) end
    strip.unknown=font(strip,0,0,w,h,13,"—",C.muted,"CENTER")
    if tooltip then
        strip:EnableMouse(true)
        strip:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText("Roles played",1,1,1)
            GameTooltip:AddLine(D.historyRoleText(self.entry),0.75,0.82,0.88,true)
            GameTooltip:Show()
        end)
        strip:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    return strip
end
local function setHistoryRoleStrip(strip,e)
    local roles=D.historyRoleKeys(e)
    strip.entry=e
    strip.unknown:SetShown(#roles==0)
    for i,icon in ipairs(strip.icons) do
        local role=roles[i]
        setRoleIcon(icon,role)
        if role then
            icon:ClearAllPoints()
            icon:SetPoint("CENTER",strip,"CENTER",(i-(#roles+1)/2)*24,0)
        end
    end
end
local historySorts={"RECENT","RATING","VISITS","NAME"}
local historySortLabels={RECENT="Last played",RATING="My rating",VISITS="Most visits",NAME="Name"}
local HISTORY_VISIBLE=9
local function refreshHistory()
    if not historyOverlay or not historyOverlay:IsShown() then return end
    historyOverlay.refresh()
end
openHistory=function(key)
    if not f or D.inCombat() then return end
    if not f:IsShown() then f:Show() end
    closePanels(historyOverlay)
    GameTooltip:Hide()
    if not historyOverlay then
        local overlay=CreateFrame("Frame",nil,f)
        historyOverlay=overlay
        overlay:SetAllPoints(f);overlay:SetFrameLevel(f:GetFrameLevel()+40)
        overlay:EnableMouse(true);rect(overlay,{0,0,0,0.65})
        local dialog=panel(overlay,(W-1062)/2,46,1062,558,C.bg)
        dialog:SetFrameLevel(overlay:GetFrameLevel()+1);dialog:EnableMouse(true)
        font(dialog,16,6,460,32,22,"Player history")
        font(dialog,16,38,800,24,13,"Companions seen with you inside dungeons and raids. Ratings and comments are private.",C.muted)
        overlay.notice=font(dialog,16,527,1030,25,12,"",C.accent)
        local left=panel(dialog,16,72,610,446,C.panel)
        local right=panel(dialog,638,72,408,446,C.panel)
        local search=textEdit(left,10,10,376,32,function() end)
        search:SetMaxLetters(80)
        local placeholder=font(left,17,11,360,29,13,"Search name, comment, class or instance",C.muted)
        search:SetScript("OnEditFocusGained",function() placeholder:Hide() end)
        search:SetScript("OnEditFocusLost",function() placeholder:SetShown(search:GetText()=="") end)
        local order,offset="RECENT",0
        local selectedKey,loadingComment,confirmForget=nil,false,false
        local listRows,ratingButtons={},{}
        local listCount=font(left,10,47,590,19,12,"",C.muted)
        font(left,13,67,150,22,12,"PLAYER",C.muted)
        font(left,170,67,80,22,12,"ROLES",C.muted,"CENTER")
        font(left,254,67,64,22,12,"RATING",C.muted,"CENTER")
        font(left,325,67,52,22,12,"VISITS",C.muted,"CENTER")
        font(left,390,67,205,22,12,"LAST PLAYED",C.muted)
        local orderBtn
        local empty=font(left,14,195,582,60,14,"",C.muted,"CENTER")
        empty:SetWordWrap(true)
        local details=place(CreateFrame("Frame",nil,right),right,0,0,408,446)
        local name=font(details,14,10,380,30,22,"",C.ink)
        local info=font(details,14,43,150,20,13,"",C.muted)
        font(details,166,43,126,20,12,"Roles played",C.muted,"RIGHT")
        local detailRoles=historyRoleStrip(details,300,41,94,24,true)
        local last=font(details,14,68,380,23,14,"",C.ink)
        local visits=font(details,14,92,380,22,12,"",C.muted)
        line(details,14,121,380)
        local vote=font(details,14,129,380,22,14,"MY RATING",C.ink)
        local comment=place(CreateFrame("EditBox",nil,details),details,14,219,380,116)
        rect(comment,C.bg);edge(comment,C.border)
        local scroll=CreateFrame("ScrollFrame",nil,details)
        -- A native scroll frame with a multiline editbox keeps long notes usable.
        scroll:SetPoint("TOPLEFT",details,"TOPLEFT",14,-219);scroll:SetSize(380,116)
        comment:ClearAllPoints();comment:SetWidth(358);comment:SetHeight(116)
        comment:SetParent(scroll);scroll:SetScrollChild(comment)
        comment:SetPoint("TOPLEFT",scroll,"TOPLEFT",0,0)
        comment:SetFontObject(GameFontHighlight);comment:SetTextInsets(8,8,6,6)
        comment:SetMultiLine(true);comment:SetAutoFocus(false);comment:SetMaxLetters(500)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel",function(self,delta)
            local range=D.number(self:GetVerticalScrollRange(),0)
            self:SetVerticalScroll(math.max(0,math.min(range,D.number(self:GetVerticalScroll(),0)-delta*26)))
        end)
        comment:SetScript("OnCursorChanged",function(self,x,y,w,h)
            local top=D.number(scroll:GetVerticalScroll(),0)
            local cursor=-D.number(y,0)
            local height=D.number(h,16)
            if cursor<top then scroll:SetVerticalScroll(math.max(0,cursor-5))
            elseif cursor+height>top+116 then scroll:SetVerticalScroll(math.max(0,cursor+height-110)) end
        end)
        font(details,14,196,380,20,13,"PRIVATE COMMENT",C.muted)
        local count=font(details,14,339,380,20,12,"",C.muted)
        local hint=font(details,14,362,380,22,12,"",C.accent)
        local noSelection=font(right,14,175,380,60,15,"Select a player to leave a private rating and comment.",C.muted,"CENTER")
        noSelection:SetWordWrap(true)
        local forgetBtn
        local function current()
            return selectedKey and D.historyEntry(selectedKey) or nil
        end
        local function updateEditor()
            local e=current()
            local rating=D.historyRating(e)
            vote:SetText(rating==0 and "MY RATING · Unrated" or ("MY RATING · %d / 5"):format(rating))
            for n,b in ipairs(ratingButtons) do
                b:Select(n<=rating)
                local tint=n<=rating and C.gold or C.muted
                b.star:SetVertexColor(tint[1],tint[2],tint[3],n<=rating and 1 or 0.6)
            end
            count:SetText(("%d / 500 bytes"):format(#(comment:GetText() or "")))
            hint:SetText(e and "Saved automatically" or "")
        end
        local function metadata()
            local e=current()
            details:SetShown(e~=nil);noSelection:SetShown(e==nil)
            if not e then return end
            name:SetText(e.name);color(name,classColor(e.class))
            info:SetText(D.classLabel(e.class))
            setHistoryRoleStrip(detailRoles,e)
            last:SetText("Last: "..(D.clean(e.lastInstance)~="" and D.clean(e.lastInstance) or "Unknown instance"))
            visits:SetText(("%d visits · %s"):format(D.historyVisits(e),D.historyAge(e.lastSeen)))
        end
        local repaint
        local function resetForget()
            confirmForget=false
            if forgetBtn then forgetBtn:SetText("Forget") end
        end
        local function loadEditor()
            resetForget()
            loadingComment=true
            comment:SetText(D.historyComment(current()))
            loadingComment=false
            scroll:SetVerticalScroll(0)
            updateEditor();metadata()
        end
        local function selectPlayer(key)
            comment:ClearFocus()
            selectedKey=key
            overlay.notice:SetText("")
            loadEditor()
            if repaint then repaint() end
        end
        local function saveEdit(rating,text)
            if not current() then return false end
            resetForget()
            if not D.historySet(selectedKey,rating,text) then
                hint:SetText("Unable to save: player no longer available.")
                return false
            end
            overlay.notice:SetText("")
            updateEditor()
            return true
        end
        for n=1,5 do
            local value=n
            local b=button(details,14+(n-1)*53,155,47,32,tostring(n),function()
                if saveEdit(value,comment:GetText() or "") and repaint then repaint() end
            end)
            b.ratingValue=n
            b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",b,"TOPLEFT",4,0);b.label:SetWidth(17)
            b.star=b:CreateTexture(nil,"ARTWORK")
            b.star:SetSize(16,16);b.star:SetPoint("CENTER",b,"CENTER",9,0)
            b.star:SetTexture("Interface\\AddOns\\PuggedIn\\Media\\Star.tga")
            ratingButtons[n]=b
        end
        button(details,287,155,107,32,"Clear rating",function()
            if saveEdit(0,comment:GetText() or "") and repaint then repaint() end
        end)
        comment:SetScript("OnTextChanged",function(self)
            local text=self:GetText() or ""
            local bounded=D.historyLimitComment(text)
            if bounded~=text then
                local cursor=D.number(D.call(self.GetCursorPosition,self))
                local previous=loadingComment
                loadingComment=true
                self:SetText(bounded)
                if cursor then D.call(self.SetCursorPosition,self,math.min(cursor,#bounded)) end
                loadingComment=previous
                text=bounded
            end
            -- Allow the multiline child to grow inside the native scroll frame.
            local lines=0
            for lineText in (text.."\n"):gmatch("(.-)\n") do
                lines=lines+math.max(1,math.ceil(#lineText/43))
            end
            self:SetHeight(math.max(116,lines*18+16))
            -- Programmatic loads when switching players must never overwrite
            -- either record. Actual edits update SavedVariables immediately.
            if not loadingComment and current() then
                saveEdit(D.historyRating(current()),text)
            else
                updateEditor()
            end
        end)
        comment:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        forgetBtn=button(details,242,392,152,38,"Forget",function()
            if not current() then return end
            if not confirmForget then
                confirmForget=true;forgetBtn:SetText("Confirm forget")
                overlay.notice:SetText("Click Confirm forget again to delete this player's saved history locally.")
                return
            end
            if D.historyForget(selectedKey) then
                selectedKey=nil;loadEditor();repaint()
                overlay.notice:SetText("Player history removed.")
            end
        end)
        for i=1,HISTORY_VISIBLE do
            local r=place(CreateFrame("Button",nil,left),left,10,91+(i-1)*35,590,34)
            r.bg=rect(r,i%2==0 and C.panel or C.raised)
            r.name=font(r,5,0,150,20,14,"",C.ink)
            r.sub=font(r,5,19,150,14,11,"",C.muted)
            r.historyRoles=historyRoleStrip(r,160,0,80,34,false)
            r.rating=font(r,244,0,64,34,13,"",C.gold,"CENTER")
            r.visits=font(r,315,0,52,34,13,"",C.ink,"CENTER")
            r.last=font(r,380,0,205,34,12,"",C.muted)
            r:SetScript("OnClick",function(self) if self.item then selectPlayer(self.item.key) end end)
            r:SetScript("OnEnter",function(self)
                if not self.item then return end
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(self.item.entry.name,1,1,1)
                D.historyTooltip({key=self.item.key},GameTooltip);GameTooltip:Show()
            end)
            r:SetScript("OnLeave",function() GameTooltip:Hide() end)
            r:EnableMouseWheel(true)
            r:SetScript("OnMouseWheel",function(_,d) offset=offset+(d>0 and -3 or 3);repaint() end)
            listRows[i]=r
        end
        local page=font(left,92,410,426,27,12,"",C.muted,"CENTER")
        button(left,10,408,74,28,"Previous",function() offset=offset-HISTORY_VISIBLE;repaint() end)
        button(left,526,408,74,28,"Next",function() offset=offset+HISTORY_VISIBLE;repaint() end)
        repaint=function()
            local items,total=D.historyList(search:GetText(),order)
            offset=math.min(math.max(0,offset),math.max(0,#items-HISTORY_VISIBLE))
            listCount:SetText(("%d / %d players"):format(#items,total))
            orderBtn:SetText("Sort: "..historySortLabels[order])
            page:SetText(#items>0 and ("%d–%d of %d"):format(offset+1,math.min(#items,offset+HISTORY_VISIBLE),#items) or "0 players")
            empty:SetShown(#items==0)
            empty:SetText(total==0 and "No players recorded yet. History is collected when you are together inside an instance." or "No matching players.")
            for i,r in ipairs(listRows) do
                local item=items[i+offset];r.item=item;r:SetShown(item~=nil)
                if item then
                    local e=item.entry
                    r.name:SetText(e.name);color(r.name,classColor(e.class))
                    r.sub:SetText(D.classLabel(e.class)..(D.historyComment(e)~="" and " · note" or ""))
                    setHistoryRoleStrip(r.historyRoles,e)
                    local rating=D.historyRating(e)
                    r.rating:SetText(rating>0 and rating.."/5" or "—")
                    r.visits:SetText(tostring(D.historyVisits(e)))
                    r.last:SetText(D.clean(e.lastInstance).." · "..D.historyAge(e.lastSeen))
                    r.bg:SetColorTexture(unpack(selectedKey==item.key and C.hover or i%2==0 and C.panel or C.raised))
                end
            end
            metadata()
            overlay.revision=D.historyRevision or 0
        end
        orderBtn=button(left,394,10,206,32,"",function()
            local index=1
            for i,v in ipairs(historySorts) do if v==order then index=i end end
            order=historySorts[index%#historySorts+1];offset=0;repaint()
        end)
        search:SetScript("OnTextChanged",function()
            placeholder:SetShown(search:GetText()=="");offset=0;repaint()
        end)
        left:EnableMouseWheel(true)
        left:SetScript("OnMouseWheel",function(_,d) offset=offset+(d>0 and -3 or 3);repaint() end)
        button(dialog,940,12,104,30,"Close",function() overlay:Hide() end)
        overlay:SetScript("OnHide",function()
            search:ClearFocus();comment:ClearFocus()
            confirmForget=false;forgetBtn:SetText("Forget")
        end)
        overlay.select=function(k)
            k=k or selectedKey
            search:SetText("");offset=0
            local items=D.historyList("",order)
            if k then
                for i,item in ipairs(items) do if item.key==k then offset=math.max(0,i-1);break end end
            end
            selectPlayer(k and D.historyEntry(k) and k or nil)
            repaint()
        end
        overlay.refresh=function()
            if overlay.revision~=(D.historyRevision or 0) then repaint() end
        end
        overlay:Hide()
    end
    historyOverlay:Show()
    historyOverlay.select(key)
end

local function openRaidPlan()
    if not f or D.mode()~="RAID" or D.inCombat() then return end
    closePanels(raidPlanOverlay)
    if not raidPlanOverlay then
        local overlay=CreateFrame("Frame",nil,f)
        raidPlanOverlay=overlay
        overlay:SetAllPoints(f);overlay:SetFrameLevel(f:GetFrameLevel()+40)
        overlay:EnableMouse(true);rect(overlay,{0,0,0,0.65})
        local dialog=panel(overlay,(W-500)/2,147,500,340,C.bg)
        overlay.dialog=dialog;dialog:EnableMouse(true)
        dialog:SetFrameLevel(overlay:GetFrameLevel()+1)
        font(dialog,18,8,460,32,22,"Raid composition")
        font(dialog,18,42,464,22,12,"Choose a target size and adjust the role counts.",C.muted)
        local fields,buttons={},{}
        local function validate()
            local p={}
            for _,role in ipairs(D.roles) do p[role]=tonumber(fields[role]:GetText()) end
            return D.validRaidPlan(dialog.size,p),p
        end
        local function refresh()
            local ok,p=validate()
            local total=(p.TANK or 0)+(p.HEALER or 0)+(p.DAMAGER or 0)
            dialog.total:SetText(("Assigned seats: %s / %d"):format(total,dialog.size))
            color(dialog.total,ok and C.accent or C.danger)
            local cap=D.activeActivitySize()
            if cap and dialog.size>cap then
                dialog.help:SetText("Selected activity exposes a maximum of "..cap.." players.")
                color(dialog.total,C.danger)
                return false,p
            end
            dialog.help:SetText(ok and "These are recruitment targets, not enforced in-game roles." or "Role counts must add up to the selected raid size.")
            return ok,p
        end
        local function choose(size,reset)
            dialog.size=size
            local plan=reset and D.raidPresets[size] or D.raidPlan(size)
            for _,r in ipairs(D.roles) do fields[r]:SetText(tostring(plan[r])) end
            for n,b in pairs(buttons) do b:Select(n==size) end
            refresh()
        end
        for i,size in ipairs(D.raidSizes) do
            local target=size
            buttons[size]=button(dialog,18+(i-1)*158,74,148,34,tostring(size).." players",function() choose(target,false) end)
        end
        for i,role in ipairs(D.roles) do
            local x=18+(i-1)*158
            roleIcon(dialog,x,126,22,role)
            font(dialog,x+29,126,119,22,14,D.roleLabel[role],C.ink)
            fields[role]=edit(dialog,x,154,148,34,0,function() refresh() end)
            fields[role]:SetMaxLetters(2)
        end
        dialog.total=font(dialog,18,207,464,28,18,"",C.accent)
        dialog.help=font(dialog,18,238,464,22,12,"",C.muted)
        dialog.choose=choose
        button(dialog,18,288,100,34,"Cancel",function() overlay:Hide() end)
        button(dialog,128,288,148,34,"Reset preset",function() choose(dialog.size,true) end)
        button(dialog,300,288,182,34,"Save composition",function()
            local ok,p=refresh()
            if D.inCombat() then return end
            if ok and D.setRaidPlan(dialog.size,p) then
                D.status(("Raid planned for %d players."):format(dialog.size))
                overlay:Hide(); D.render()
            end
        end,true)
        overlay:SetScript("OnHide",function() for _,field in pairs(fields) do field:ClearFocus() end end)
        overlay:Hide()
    end
    raidPlanOverlay.dialog.choose(D.char.raidSize,false)
    raidPlanOverlay:Show()
end

local function refreshRaidRoster()
    if not raidRosterOverlay or not raidRosterOverlay:IsShown() then return end
    local overlay=raidRosterOverlay
    local groups,unknown=D.raidSubgroups()
    overlay.summary:SetText(("%d / %d players   ·   %d pending   ·   %s"):format(D.groupCount,D.groupSize(),
        D.pendingCount,D.groupScoreAverage and ("Avg GS "..math.floor(D.groupScoreAverage+0.5).." ("..D.groupScoreKnown.." known)") or "No cached GearScore"))
    for i=1,8 do
        local g=groups[i]
        overlay.groups[i].heading:SetText(("GROUP %d   ·   %d/5"):format(i,#g))
        for j,r in ipairs(overlay.groups[i].rows) do
            local m=g[j];r.member=m
            if m then
                r.name:SetText(m.name);color(r.name,classColor(m.class))
                setRoleIcon(r.roleIcon,m.role)
                local e=D.score(m)
                r.gs:SetText(e and tostring(math.floor(e.s)) or "—")
            else
                r.name:SetText("Open");color(r.name,C.muted)
                setRoleIcon(r.roleIcon,nil);r.gs:SetText("")
            end
        end
    end
    overlay.unknown=unknown
    overlay.pending:SetText(("%d roster entries without subgroup · %d invited"):format(#unknown,D.pendingCount))
    overlay.hint:SetText(D.inRaid and "Click a member to set their local recruitment role." or "Party members are in Group 1 until the party becomes a raid.")
end
local function openRaidRoster()
    if not f or D.mode()~="RAID" or D.inCombat() then return end
    closePanels(raidRosterOverlay)
    if not raidRosterOverlay then
        local overlay=CreateFrame("Frame",nil,f)
        raidRosterOverlay=overlay
        overlay:SetAllPoints(f);overlay:SetFrameLevel(f:GetFrameLevel()+40)
        overlay:EnableMouse(true);rect(overlay,{0,0,0,0.65})
        local dialog=panel(overlay,(W-1062)/2,46,1062,558,C.bg)
        dialog:SetFrameLevel(overlay:GetFrameLevel()+1);dialog:EnableMouse(true)
        font(dialog,16,6,460,32,22,"Raid roster")
        overlay.summary=font(dialog,16,38,800,24,14,"",C.accent)
        button(dialog,940,12,104,30,"Close",function() overlay:Hide() end)
        overlay.groups={}
        for i=1,8 do
            local x=16+((i-1)%4)*259
            local y=70+math.floor((i-1)/4)*213
            local g=panel(dialog,x,y,252,205,C.panel)
            g.heading=font(g,9,3,234,25,12,"",C.muted)
            g.rows={}
            for j=1,5 do
                local r=place(CreateFrame("Button",nil,g),g,7,30+(j-1)*34,238,32)
                r.bg=rect(r,C.raised)
                r.roleIcon=roleIcon(r,6,6,20,nil)
                r.name=font(r,33,1,145,30,13,"",C.ink)
                r.gs=font(r,179,1,51,30,12,"",C.gold,"RIGHT")
                r:RegisterForClicks("LeftButtonUp","RightButtonUp")
                r:SetScript("OnClick",function(self,key)
                    if self.member then
                        if key=="RightButton" then if D.historyEntry(self.member) then openHistory(self.member.key) end
                        else D.cycleRole(self.member);refreshRaidRoster() end
                    end
                end)
                r:SetScript("OnEnter",function(self)
                    if not self.member then return end
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetText(self.member.name,1,1,1)
                    GameTooltip:AddLine(D.classLabel(self.member.class).." · "..D.roleLabel[self.member.role],0.8,0.85,0.9)
                    ownRoleTip(self.member)
                    GameTooltip:AddLine("Click to change local recruitment role.",0.72,0.8,0.85)
                    D.scoreTooltip(self.member,GameTooltip);D.historyTooltip(self.member,GameTooltip);GameTooltip:Show()
                end)
                r:SetScript("OnLeave",function() GameTooltip:Hide() end)
                g.rows[j]=r
            end
            overlay.groups[i]=g
        end
        overlay.hint=font(dialog,16,498,1026,23,12,"",C.muted)
        local details=place(CreateFrame("Button",nil,dialog),dialog,16,523,1026,26)
        overlay.pending=font(details,0,0,1026,26,13,"",C.note)
        details:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Roster details",1,1,1)
            for _,m in ipairs(overlay.unknown or {}) do GameTooltip:AddLine(m.name.." · subgroup unavailable",0.9,0.9,0.9) end
            local pending={}
            for _,p in pairs(D.pending) do pending[#pending+1]=p end
            table.sort(pending,function(a,b) return a.at<b.at end)
            for _,p in ipairs(pending) do GameTooltip:AddLine(p.name.." · invited ("..D.roleLabel[p.role]..")",1,0.79,0.38) end
            if #pending==0 and #(overlay.unknown or {})==0 then GameTooltip:AddLine("No pending invites or unknown subgroups.") end
            GameTooltip:Show()
        end)
        details:SetScript("OnLeave",function() GameTooltip:Hide() end)
        overlay:Hide()
    end
    raidRosterOverlay:Show();refreshRaidRoster()
end
local function toggleClassMenu(parent)
    if classMenu and classMenu:IsShown() then classMenu:Hide();return end
    closePanels(classMenu)
    if not classMenu then
        classMenu=panel(parent,405,110,224,310,C.bg)
        classMenu:SetFrameLevel(f:GetFrameLevel()+30);classMenu:EnableMouse(true)
        local classes={"ALL"}
        for _,c in ipairs(D.classes) do classes[#classes+1]=c end
        classMenu.buttons={}
        for i,c in ipairs(classes) do
            local class=c
            local b=button(classMenu,6,6+(i-1)*30,212,28,c=="ALL" and "All classes" or D.classLabel(c),function()
                D.state.class=class;markDirty();classMenu:Hide()
            end)
            if c~="ALL" then color(b.label,classColor(c)) end
            classMenu.buttons[c]=b
        end
        classMenu:Hide()
    end
    for c,b in pairs(classMenu.buttons) do b:Select(D.state.class==c) end
    classMenu:Show()
end

local function openWhisperSettings()
    if not f or not D.db then return end
    if not f:IsShown() then f:Show() end
    closePanels(whisperOverlay)
    if not whisperOverlay then
        local overlay=CreateFrame("Frame",nil,f)
        whisperOverlay=overlay
        overlay:SetAllPoints(f);overlay:SetFrameLevel(f:GetFrameLevel()+40)
        overlay:EnableMouse(true);rect(overlay,{0,0,0,0.6})
        local dialog=panel(overlay,(W-580)/2,100,580,420,C.bg)
        overlay.dialog=dialog
        dialog:SetFrameLevel(overlay:GetFrameLevel()+1);dialog:EnableMouse(true)
        font(dialog,18,8,500,30,22,"Invite whisper")
        font(dialog,18,40,548,22,12,"One recruitment message only after a manual group invite.",C.muted)
        local function refreshPreview()
            local eligible=D.sortedCandidates(false)
            local c=eligible[1] or {name="Adventurer"}
            local role=eligible[1] and D.fit(c) or "DAMAGER"
            local msg,problem=D.composeInviteWhisper(c,role,dialog.template:GetText())
            dialog.enabledBtn:SetText(dialog.enabled and "Whisper on invite: ON" or "Whisper on invite: OFF")
            dialog.enabledBtn:Select(dialog.enabled)
            dialog.preview:SetText(msg~="" and msg or "Enter a recruitment message.")
            dialog.count:SetText(("%d / 255 bytes"):format(#msg));color(dialog.count,problem and C.danger or C.muted)
            if problem=="too_long" then dialog.validation:SetText("Message is too long. Shorten it before saving.")
            elseif problem=="empty" then dialog.validation:SetText("No message will be sent with an empty template.")
            elseif not dialog.enabled then dialog.validation:SetText("Whisper is disabled.")
            else dialog.validation:SetText("Preview uses current dungeon and a sample candidate.") end
            return problem
        end
        dialog.refresh=refreshPreview
        dialog.enabledBtn=button(dialog,16,72,268,34,"",function() dialog.enabled=not dialog.enabled;refreshPreview() end)
        font(dialog,296,72,268,34,13,"Signature: (via PuggedIn)",C.muted,"CENTER")
        font(dialog,16,115,548,18,13,"RECRUITMENT MESSAGE",C.muted)
        local input=place(CreateFrame("EditBox",nil,dialog),dialog,16,137,548,75)
        dialog.template=input
        rect(input,C.raised);edge(input,C.border)
        input:SetFontObject(GameFontHighlight);input:SetTextInsets(8,8,5,5)
        input:SetMultiLine(true);input:SetAutoFocus(false);input:SetMaxLetters(255)
        input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        font(dialog,16,216,548,23,11,"Variables: {name}  {dungeon}  {activity}  {role}  {addon}",C.muted)
        font(dialog,16,247,350,18,13,"MESSAGE PREVIEW",C.muted)
        dialog.count=font(dialog,387,244,176,22,11,"",C.muted,"RIGHT")
        local previewPanel=panel(dialog,16,269,548,79,C.panel)
        dialog.preview=font(previewPanel,10,8,528,62,14,"",C.ink)
        dialog.preview:SetWordWrap(true)
        if dialog.preview.SetNonSpaceWrap then pcall(dialog.preview.SetNonSpaceWrap,dialog.preview,true) end
        dialog.validation=font(dialog,16,350,548,20,11,"",C.muted)
        button(dialog,16,378,100,30,"Cancel",function() overlay:Hide() end)
        button(dialog,126,378,126,30,"Reset message",function()
            dialog.template:SetText(D.defaultInviteTemplate);refreshPreview()
        end)
        button(dialog,370,376,194,33,"Save settings",function()
            local problem=refreshPreview()
            if dialog.enabled and problem then return end
            D.db.whisperEnabled=dialog.enabled
            D.db.whisperTemplate=dialog.template:GetText()
            D.status("Invite whisper settings saved.")
            overlay:Hide();D.render()
        end,true)
        input:SetScript("OnTextChanged",function() refreshPreview() end)
        overlay:SetScript("OnHide",function() input:ClearFocus() end)
        overlay:Hide()
    end
    local dialog=whisperOverlay.dialog
    dialog.enabled=D.db.whisperEnabled
    dialog.template:SetText(D.db.whisperTemplate)
    dialog.refresh();whisperOverlay:Show()
end
D.openWhisperSettings=openWhisperSettings
-- Keep the layout builders separate to stay within older Lua closure limits.
local function buildRecruitPanel(parent)
    local main=panel(parent,246,68,MAIN_WIDTH,524)
    font(main,12,5,340,26,19,"Find players")
    listCount=font(main,MAIN_WIDTH-254,5,242,26,13,"",C.muted,"RIGHT")
    excludedBtn=button(main,MAIN_WIDTH-500,5,220,26,"Excluded (0)",toggleExcludedMenu)
    excludedBtn:Hide()
    dungeonBtn=dropdownButton(main,12,37,MAIN_WIDTH-376,34,"",toggleMenu)
    scanAutoBtn=button(main,MAIN_WIDTH-354,37,136,34,"Auto Scan: OFF",function()
        D.toggleAutoScan();if stopScanInput then stopScanInput() end;D.render()
    end)
    scanAutoBtn:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText("Auto Scan",1,1,1)
        GameTooltip:AddLine("After 15 seconds, refresh on the next real gameplay key or world click. Pauses in combat, when closed, or when editing another panel.",0.72,0.8,0.85,true)
        GameTooltip:AddLine("Scan players always remains available.",0.72,0.8,0.85,true)
        GameTooltip:Show()
    end)
    scanAutoBtn:HookScript("OnLeave",function() GameTooltip:Hide() end)
    refreshBtn=button(main,MAIN_WIDTH-208,37,196,34,"Scan players",function() D.scan(false);if stopScanInput then stopScanInput() end;D.render() end,true)
    local chips={{"ALL","All",63},{"NEEDED","Needed",80},{"TANK","Tank",70},{"HEALER","Healer",76},{"DAMAGER","DPS",64}}
    local x=12
    for _,v in ipairs(chips) do
        local role=v[1]
        if role=="TANK" or role=="HEALER" or role=="DAMAGER" then
            filters[role]=roleButton(main,x,80,v[3],30,role,false,function() D.state.role=role;markDirty() end)
        else
            filters[role]=button(main,x,80,v[3],30,v[2],function() D.state.role=role;markDirty() end)
        end
        x=x+v[3]+5
    end
    classBtn=dropdownButton(main,405,80,MAIN_WIDTH-618,30,"Class: All",function() toggleClassMenu(main) end)
    sortBtn=button(main,MAIN_WIDTH-200,80,188,30,"",switchSort)
    font(main,12,117,43,27,12,"Min GS",C.muted)
    edit(main,58,118,54,24,D.db.minGS,function(v) D.db.minGS=math.min(9999,v);markDirty() end)
    font(main,129,117,51,27,12,"Min level",C.muted)
    edit(main,184,118,44,24,D.db.minLevel,function(v) D.db.minLevel=math.min(60,v);markDirty() end)
    unknownBtn=button(main,246,116,167,28,"",function() D.db.unknown=not D.db.unknown;markDirty() end)
    font(main,431,117,65,27,12,"Find notes",C.muted)
    local noteBox=textEdit(main,500,118,MAIN_WIDTH-722,24,function(v) D.state.noteFilter=D.note(v);markDirty() end)
    noteBox:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText("Search notes")
        GameTooltip:AddLine("Only plain notes can be searched. Protected Group Finder notes are rendered by WoW and remain visible.",1,1,1,true)
        GameTooltip:Show()
    end)
    noteBox:SetScript("OnLeave",function() GameTooltip:Hide() end)
    button(main,MAIN_WIDTH-217,118,24,24,"X",function() noteBox:SetText(""); D.state.noteFilter=""; markDirty() end)
    scoreCount=font(main,MAIN_WIDTH-187,116,175,28,11,"",C.muted,"RIGHT")
    line(main,10,151,MAIN_WIDTH-20)
    local function heading(key,label,col,align)
        local c=columns[key]
        return font(main,5+c.x,153,c.w,20,11,label,col or C.muted,align)
    end
    heading("player","PLAYER")
    heading("location","LOCATION")
    heading("roles","ROLES")
    heading("level","LVL",C.muted,"CENTER")
    heading("score","GEARSCORE",C.muted,"RIGHT")
    heading("ilvl","ILVL",C.muted,"CENTER")
    heading("notes","GROUP FINDER NOTES",C.note)
    local list=place(CreateFrame("Frame",nil,main),main,5,175,ROW_WIDTH,336)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel",function(_,d)
        closeCandidatePopups()
        D.state.offset=math.max(0,D.state.offset+(d>0 and -3 or 3));D.dirty=true
    end)
    for i=1,VISIBLE do
        rows[i]=createRow(list,i)
        rows[i]:EnableMouseWheel(true)
        rows[i]:SetScript("OnMouseWheel",function(_,d) closeCandidatePopups();D.state.offset=math.max(0,D.state.offset+(d>0 and -3 or 3));D.dirty=true end)
    end
    empty=font(list,10,100,ROW_WIDTH-20,60,17,"Choose a dungeon and scan.",C.muted,"CENTER")
end
local function build()
    f=CreateFrame("Frame","PuggedInFrame",UIParent)
    f:SetSize(W,H);f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true)
    local uW,uH=UIParent:GetWidth(),UIParent:GetHeight()
    if uW and uH and uW>0 and uH>0 then f:SetScale(math.min(1,(uW-30)/W,(uH-30)/H)) end
    f:SetMovable(true);f:EnableMouse(true);rect(f,C.bg);edge(f,C.border)
    local head=place(CreateFrame("Frame",nil,f),f,0,0,W,56)
    rect(head,C.panel)
    local logo=head:CreateTexture(nil,"ARTWORK")
    logo:SetSize(40,40);logo:SetPoint("TOPLEFT",head,"TOPLEFT",14,-8);logo:SetTexture(D.ICON_PATH)
    font(head,63,5,280,29,25,"PuggedIn",C.ink)
    font(head,64,34,280,15,11,"PVE RECRUITMENT",C.muted)
    for i,mode in ipairs({"DUNGEON","RAID"}) do
        local target=mode
        modeButtons[mode]=button(head,330+(i-1)*104,12,98,32,mode=="RAID" and "Raids" or "Dungeons",function()
            if D.setMode(target) then closePanels();D.render() end
        end)
    end
    historyBtn=button(head,538,12,98,32,"History",function() openHistory() end)
    source=font(head,W-460,8,390,40,13,"",C.accent,"RIGHT")
    button(head,W-49,12,34,32,"X",function() f:Hide() end)
    head:EnableMouse(true);head:RegisterForDrag("LeftButton")
    head:SetScript("OnDragStart",function() f:StartMoving() end)
    head:SetScript("OnDragStop",function()
        f:StopMovingOrSizing()
        local p,_,rp,x,y=f:GetPoint()
        D.char.pos={p=p,rp=rp,x=x,y=y}
    end)
    local p=D.char.pos
    if type(p)=="table" and type(p.p)=="string" and type(p.rp)=="string" and type(p.x)=="number" and type(p.y)=="number" then f:SetPoint(p.p,UIParent,p.rp,p.x,p.y) else f:SetPoint("CENTER") end
    if UISpecialFrames then table.insert(UISpecialFrames,"PuggedInFrame") end
    local side=panel(f,14,68,220,524)
    groupTitle=font(side,12,9,130,25,19,"Your party")
    partyCount=font(side,148,9,60,25,15,"",C.accent,"RIGHT")
    for i,role in ipairs(D.roles) do
        local b=roleButton(side,12+(i-1)*66,48,62,42,role,true,function() D.state.role=role;markDirty() end)
        roleButtons[role]=b
    end
    for i=1,5 do partyCards[i]=createPartyCard(side,i) end
    raidPane=place(CreateFrame("Frame",nil,side),side,12,100,196,267)
    raidAverage=font(raidPane,0,0,196,23,15,"",C.gold)
    raidPending=font(raidPane,0,24,196,20,12,"",C.muted)
    line(raidPane,0,48,196)
    font(raidPane,0,51,196,20,12,"CLASS MIX",C.muted)
    for i,class in ipairs(D.classes) do
        raidClassLabels[class]=font(raidPane,math.floor((i-1)/5)*99,74+((i-1)%5)*20,97,20,12,"",C.ink)
    end
    raidPlanBtn=button(raidPane,0,180,95,33,"Composition",openRaidPlan)
    raidRosterBtn=button(raidPane,101,180,95,33,"Roster",openRaidRoster)
    raidConvert=button(raidPane,0,226,196,30,"Convert to raid",D.convertRaid)
    raidPane:Hide()
    line(side,12,369,196)
    font(side,12,376,196,21,12,"RECRUITMENT",C.muted)
    bestBtn=button(side,12,402,196,39,"Invite recommended",D.inviteBest,true)
    autoBtn=button(side,12,449,112,30,"",function()
        D.db.autoScores=not D.db.autoScores
        D.queueScores(D.sortedCandidates(true));D.dirty=true
    end)
    autoBtn.share=button(side,128,449,80,30,"",function()
        D.peerCommand(D.db.shareProfile and "share off" or "share on")
        D.dirty=true
    end)
    autoBtn.share:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Share profile with PuggedIn")
        GameTooltip:AddLine("Reply to direct requests with your class, GearScore, item level, role and main talent tree.",1,1,1,true)
        GameTooltip:AddLine("Your public addon version is exchanged separately.",0.7,0.8,0.8,true)
        GameTooltip:Show()
    end)
    autoBtn.share:SetScript("OnLeave",function() GameTooltip:Hide() end)
    whisperBtn=button(side,12,485,196,29,"",openWhisperSettings,false)
    buildRecruitPanel(f)
    line(f,14,601,W-28)
    status=font(f,16,607,W-125,31,13,"",C.muted)
    font(f,W-90,607,72,31,11,"v"..D.VERSION,C.muted,"RIGHT")
    f:SetScript("OnShow",function()
        if not runtimeReady() then return end
        D.indexScores();D.updateParty();D.dirty=true;D.render()
    end)
    f:SetScript("OnHide",function() D.resetAutoScanTimer();if stopScanInput then stopScanInput() end;closePanels() end)
    f:Hide()
end
local function updateScanButton()
    if not refreshBtn then return end
    if D.db.autoScan then
        local remaining=D.autoScanSeconds()
        refreshBtn:SetText("Scan players ("..(remaining~=nil and tostring(remaining) or "paused")..")")
    else
        refreshBtn:SetText(D.searching() and "Searching…" or "Scan players")
    end
end
function D.render()
    if not runtimeReady() then return end
    if not f or not f:IsShown() or D.inCombat() then return end
    D.dirty=false
    local list=D.sortedCandidates(false)
    D.state.offset=math.min(math.max(0,D.state.offset),math.max(0,#list-VISIBLE))
    dungeonBtn:SetText(D.activityName())
    updateScanButton()
    scanAutoBtn:SetText(D.db.autoScan and "Auto Scan: ON" or "Auto Scan: OFF")
    scanAutoBtn:Select(D.db.autoScan)
    local available=D.availableCandidates()
    local total=#available
    listCount:SetText(("%d / %d candidates"):format(#list,total))
    local excludedCount=#D.excludedList()
    excludedBtn:SetText(("Excluded (%d)"):format(excludedCount))
    excludedBtn:SetShown(excludedCount>0)
    refreshExcludedMenu()
    local stats=D.scoreStats
    scoreCount:SetText(("%d GS · %d pending · %d ?"):format(stats.known,stats.pending,stats.unknown))
    source:SetText(("%s  ·  %d sent / %d replies"):format(D.queryState(),D.scoreDiagnostics.sent,D.scoreDiagnostics.replies))
    color(source,D.queryEnabled() and C.accent or C.muted)
    sortBtn:SetText("Sort: "..sortNames[D.state.sort])
    unknownBtn:SetText(D.db.unknown and "Unknown GS: show" or "Unknown GS: hide")
    unknownBtn:Select(D.db.unknown)
    autoBtn:SetText(D.db.autoScores and "Auto GS: ON" or "Auto GS: OFF")
    autoBtn.share:SetText(D.db.shareProfile and "Share: ON" or "Share: OFF")
    autoBtn.share:Select(D.db.shareProfile==true)
    autoBtn:Select(D.db.autoScores)
    whisperBtn:SetText(D.db.whisperEnabled and "Whisper settings: ON" or "Whisper settings: OFF")
    whisperBtn:Select(D.db.whisperEnabled)
    for key,b in pairs(filters) do b:Select(D.state.role==key) end
    local raid=D.mode()=="RAID"
    for mode,b in pairs(modeButtons) do b:Select(D.mode()==mode) end
    historyBtn:Select(historyOverlay and historyOverlay:IsShown() or false)
    refreshHistory()
    classBtn:SetText("Class: "..(D.state.class=="ALL" and "All" or D.classLabel(D.state.class)))
    groupTitle:SetText(raid and "Your raid" or "Your party")
    partyCount:SetText(("%d / %d"):format(D.groupCount or #D.members,D.groupSize()))
    raidPane:SetShown(raid)
    if raid then
        raidAverage:SetText(D.groupScoreAverage and ("Avg GS %d (%d known)"):format(math.floor(D.groupScoreAverage+0.5),D.groupScoreKnown) or "Avg GS — (no cache)")
        raidPending:SetText(("%d pending · %d unassigned"):format(D.pendingCount,D.unassigned))
        for _,class in ipairs(D.classes) do
            local label=raidClassLabels[class]
            local n=D.classCounts[class] or 0
            label:SetText(D.classLabel(class)..": "..n)
            color(label,n>0 and classColor(class) or C.muted)
        end
        raidConvert:SetShown(not D.inRaid)
        raidConvert:SetAlpha(D.canConvertRaid() and 1 or 0.55)
        refreshRaidRoster()
    end
    for role,b in pairs(roleButtons) do
        b:SetText(("%d/%d"):format((D.filled[role] or 0)+(D.reserved[role] or 0),D.capacity[role]))
        b:Select(D.state.role==role)
    end
    local pending={}
    for _,p in pairs(D.pending) do pending[#pending+1]=p end
    table.sort(pending,function(a,b) return a.at<b.at end)
    for i,card in ipairs(partyCards) do
        card:SetShown(not raid)
        local m=D.members[i];card.member=not raid and m or nil
        local p=pending[i-#D.members]
        if m then
            card.name:SetText(m.name);color(card.name,classColor(m.class))
            local e=D.score(m)
            setRoleIcon(card.roleIcon,m.role)
            if m.isSelf then
                if m.role=="NONE" then
                    card.role:SetText("Auto: set role")
                else
                    local label=m.roleSource=="manual" and "Manual" or "Auto"
                    card.role:SetText(label..(e and (" · GS "..math.floor(e.s)) or (" · "..D.roleLabel[m.role])))
                end
            else
                card.role:SetText(m.role=="NONE" and "Set role" or e and ("GS "..math.floor(e.s)) or "")
            end
            color(card.role,ROLE_COLOR[m.role])
            card.bg:SetColorTexture(unpack(C.raised))
        elseif p then
            card.name:SetText(p.name);color(card.name,C.gold)
            setRoleIcon(card.roleIcon,p.role);card.role:SetText("Invited · "..math.max(0,math.ceil(45-(GetTime()-p.at))).."s");color(card.role,C.muted)
        else
            card.name:SetText("Open seat");color(card.name,C.muted)
            setRoleIcon(card.roleIcon,nil);card.role:SetText("Available");color(card.role,C.muted);card.bg:SetColorTexture(unpack(C.panel))
        end
    end
    local can=D.canInvite()
    bestBtn:SetAlpha(can and 1 or 0.58)
    for i,row in ipairs(rows) do
        local c=list[D.state.offset+i];row.c=c;row:SetShown(c~=nil)
        if c then
            row.name:SetText(c.name);color(row.name,classColor(c.class))
            local played=D.historyEntry(c)
            row.sub:SetText(played and D.historySummary(played) or (c.spec~="" and c.spec or c.className))
            row.location:SetText(c.area~="" and D.noteDisplay(c.area) or "—")
            color(row.location,c.area~="" and C.ink or C.muted)
            color(row.sub,played and C.accent or C.muted)
            local role=D.fit(c)
            for _,r in ipairs(D.roles) do
                row.roleIcons[r]:SetAlpha(c.roles[r] and 1 or 0.15)
            end
            row.stripe:SetColorTexture(unpack(role and ROLE_COLOR[role] or C.border))
            row.level:SetText(c.level or "—")
            local e=D.score(c);local state=D.scoreState(c)
            if e then
                row.score:SetText(("%.0f%s"):format(e.s,e.h==1 and "*" or ""));color(row.score,e.h==1 and C.accent or C.gold)
                row.ilvl:SetText(D.number(e.i) and ("%.0f"):format(e.i) or "—")
            else
                local label={queued="Queued",checking="Waiting",no_reply="No reply",offline="Offline",failed="Failed",uncached="No cache",paused="Paused"}
                row.score:SetText(label[state] or "—");color(row.score,C.muted)
                row.ilvl:SetText("—")
            end
            row.notes:SetText(c.comment~="" and D.noteDisplay(c.comment) or "—")
            color(row.notes,c.comment~="" and C.note or C.muted)
            row.invite:SetText(D.db.whisperEnabled and "Invite + msg" or "Invite")
            row.invite:SetAlpha(can and 1 or 0.52)
        end
    end
    if candidateMenu and candidateMenu:IsShown() then
        local anchor,target=candidateMenu.anchor,candidateMenu.target
        if not anchor or not anchor.c or not target or anchor.c.key~=target.key then candidateMenu:Hide() end
    end
    empty:SetShown(#list==0)
    if total==0 and #D.candidates>0 then empty:SetText("All candidates excluded. Use Excluded to restore players.")
    elseif total==0 then empty:SetText(D.searching() and "Searching Group Finder…" or (raid and "Choose a raid and scan." or "Choose a dungeon and scan."))
    else empty:SetText("No players match the current filters.") end
    local age=D.lastResultAge()
    local protected=false
    if D.state.noteFilter~="" then
        for _,c in ipairs(available) do if D.protectedNote(c.comment) then protected=true;break end end
    end
    status:SetText((protected and "Protected notes cannot be searched; shown anyway.   ·   " or "")..
        D.state.status..(age and ("   ·   "..age.."s since scan") or ""))
end
function D.toggle()
    if not runtimeReady() then return end
    if not f then return end
    if f:IsShown() then f:Hide() else f:Show() end
end
-- Input-gated refresh. Only native hardware callbacks can invoke a scheduled
-- search; OnUpdate only manages the countdown and whether a listener is needed.
local scanKeyFrame,scanKeyActive,keyboardUnavailable
local mouseHooked,mouseHookAttempted=false,false
local function recruitmentActive()
    if not f or not f:IsShown() or D.inCombat() then return false end
    if D.call(f.IsVisible,f)==false then return false end
    for _,panel in pairs({menu,classMenu,historyOverlay,raidPlanOverlay,raidRosterOverlay,whisperOverlay,candidateMenu,excludedMenu}) do
        if panel:IsShown() then return false end
    end
    if LFGListFrame and D.call(LFGListFrame.IsVisible,LFGListFrame) then return false end
    return true
end
local function typingInGame()
    return not not (D.call(GetCurrentKeyBoardFocus) or D.call(ChatEdit_GetActiveWindow))
end
stopScanInput=function()
    if scanKeyFrame and scanKeyActive then
        -- Hide first so the frame cannot consume input if keyboard methods
        -- become restricted during combat. Propagation always stays enabled.
        scanKeyFrame:Hide()
        if not D.inCombat() then pcall(scanKeyFrame.EnableKeyboard,scanKeyFrame,false) end
        scanKeyActive=false
    end
end
local function onScanHardwareInput()
    if not runtimeReady() then return end
    if not recruitmentActive() or typingInGame() or not D.autoScanReady() then return end
    -- Do not store, reinterpret or consume the pressed key / clicked button.
    -- A genuine input event can attempt the usual native search exactly once.
    local ok,err=pcall(D.autoScanFromInput)
    stopScanInput()
    if not ok then
        D.db.autoScan=false;D.resetAutoScanTimer()
        D.status("Auto Scan stopped: input-triggered search failed. Use Scan players.")
        D.print("Auto Scan error: "..tostring(err))
    end
    updateScanButton()
end
local function syncScanInput(ready)
    if not ready or typingInGame() then stopScanInput();return end
    -- Hook world clicks once; this hook never consumes mouse events and its
    -- callback is inert unless Auto Scan is enabled and eligible.
    if not mouseHookAttempted then
        mouseHookAttempted=true
        if WorldFrame and type(WorldFrame.HookScript)=="function" then
            mouseHooked=pcall(WorldFrame.HookScript,WorldFrame,"OnMouseDown",onScanHardwareInput)
        end
    end
    local fallback=mouseHooked and "Auto Scan ready. Click in the world or use Scan players (keyboard unavailable)."
        or "Auto Scan ready. Use Scan players (input listening unavailable)."
    if keyboardUnavailable then
        if D.state.status:find("Auto Scan ready.",1,true) and D.state.status~=fallback then D.status(fallback) end
        return
    end
    local function noKeyboard()
        keyboardUnavailable=true
        scanKeyFrame:Hide()
        D.status(fallback)
    end
    if scanKeyActive then return end
    if not scanKeyFrame then
        scanKeyFrame=CreateFrame("Frame",nil,UIParent)
        scanKeyFrame:Hide()
        scanKeyFrame:SetScript("OnKeyDown",onScanHardwareInput)
    end
    if type(scanKeyFrame.SetPropagateKeyboardInput)~="function" or type(scanKeyFrame.EnableKeyboard)~="function" then
        noKeyboard();return
    end
    local ok=pcall(scanKeyFrame.SetPropagateKeyboardInput,scanKeyFrame,true)
    local propagation=type(scanKeyFrame.GetPropagateKeyboardInput)=="function"
        and D.call(scanKeyFrame.GetPropagateKeyboardInput,scanKeyFrame) or nil
    if not ok or (type(scanKeyFrame.GetPropagateKeyboardInput)=="function" and propagation~=true and propagation~=1) then
        noKeyboard();return
    end
    -- Only enable a keyboard listener after the client confirms that normal
    -- gameplay key bindings will continue to receive their events.
    if pcall(scanKeyFrame.EnableKeyboard,scanKeyFrame,true) then
        scanKeyFrame:Show();scanKeyActive=true
    else
        noKeyboard()
    end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","LFG_LIST_SEARCH_RESULTS_RECEIVED",
    "LFG_LIST_SEARCH_RESULT_UPDATED","LFG_LIST_SEARCH_FAILED","LFG_LIST_ROLE_UPDATE","PLAYER_ROLES_ASSIGNED","CHAT_MSG_SYSTEM","CHAT_MSG_ADDON",
    "ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","GLOBAL_MOUSE_DOWN"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent",function(_,event,...)
    if not runtimeReady() then return end
    local ok,err=pcall(function(...)
        if event=="PLAYER_LOGIN" then
            D.initDB();D.initPeers();D.indexScores();D.updateParty();build();D.buildMinimap()
            D.print("Ready. Click the minimap icon or type /pgi to open PuggedIn.")
        elseif not D.db then return
        elseif event=="PLAYER_ENTERING_WORLD" then D.buildMinimap();D.historyTick(true)
        elseif event=="GROUP_ROSTER_UPDATE" then D.updateParty();D.historyTick(true);D.dirty=true
        elseif event=="LFG_LIST_ROLE_UPDATE" or event=="PLAYER_ROLES_ASSIGNED" then
            D.updateParty()
            if event=="PLAYER_ROLES_ASSIGNED" then D.historyTick(true) end
            D.dirty=true
        elseif event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" then D.resultsReceived()
        elseif event=="LFG_LIST_SEARCH_RESULT_UPDATED" then D.resultChanged()
        elseif event=="LFG_LIST_SEARCH_FAILED" then D.searchFailed()
        elseif event=="CHAT_MSG_SYSTEM" then D.scoreSystemMessage(...)
        elseif event=="CHAT_MSG_ADDON" then D.scoreMessage(...)
        elseif event=="GLOBAL_MOUSE_DOWN" then
            for _,popup in pairs({candidateMenu,excludedMenu}) do
                if popup:IsShown() and D.call(popup.IsMouseOver,popup)==false then popup:Hide() end
            end
        elseif event=="PLAYER_REGEN_DISABLED" then
            closeCandidatePopups()
            D.autoScanTick(false);stopScanInput();if f and f:IsShown() then updateScanButton() end
        elseif event=="PLAYER_REGEN_ENABLED" then D.buildMinimap();D.resultChanged();D.dirty=true
        else
            local addon,func=...
            if addon==D.NAME then D.blockedAction(func);if not D.db.autoScan then stopScanInput() end end
        end
    end,...)
    if not ok then D.print("Event error: "..tostring(err)) end
end)
local acc,reported=0,false
events:SetScript("OnUpdate",function(_,dt)
    acc=acc+dt
    if acc<0.5 or not D.db then return end
    if not runtimeReady() then return end
    acc=0
    -- History tracking does not depend on the recruitment window being open;
    -- read-only instance/roster observations also run during combat.
    local ok,err=pcall(function()
        D.peerTick()
        D.historyTick()
        local active=f and f:IsShown() and not D.inCombat()
        if not active then
            D.autoScanTick(false);stopScanInput()
            if f and f:IsShown() then updateScanButton() end
            return
        end
        D.recruitTick()
        local ready=D.autoScanTick(recruitmentActive())
        syncScanInput(ready)
        local shown,visible=D.sortedCandidates(false),{}
        local offset=math.min(math.max(0,D.state.offset),math.max(0,#shown-VISIBLE))
        for i=1,VISIBLE do if shown[offset+i] then visible[#visible+1]=shown[offset+i] end end
        D.scoreTick(D.availableCandidates(),D.activeResults(),visible)
        D.render()
    end)
    if not ok and not reported then reported=true;D.print("Update error: "..tostring(err)) end
end)
function PuggedIn_OnAddonCompartmentClick() D.toggle() end
SLASH_PUGGEDIN1="/pgi"
SLASH_PUGGEDIN2="/puggedin"
SlashCmdList.PUGGEDIN=function(msg)
    if not runtimeReady() then return end
    if D.peerCommand(msg) then D.dirty=true;return end
    if msg=="status" or msg=="debug" then
        D.printScoreDebug();D.printRecruitDebug()
    elseif msg=="retry" then
        D.resumeScores()
    elseif msg=="whisper" then
        openWhisperSettings()
    elseif msg=="minimap" then
        D.toggleMinimap()
    elseif msg=="history" then
        openHistory()
    elseif msg=="raid" or msg=="dungeon" then
        if f then
            if not f:IsShown() then f:Show() end
            D.setMode(msg=="raid" and "RAID" or "DUNGEON");closePanels();D.render()
        end
    elseif msg=="composition" then
        if f and D.mode()=="RAID" then if not f:IsShown() then f:Show() end;openRaidPlan() end
    elseif msg=="roster" then
        if f and D.mode()=="RAID" then if not f:IsShown() then f:Show() end;openRaidRoster() end
    else D.toggle() end
end
