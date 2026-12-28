local _, D = ...

local DEFAULT_ANGLE=225
local function angle()
    return D.number(D.db.minimapAngle, DEFAULT_ANGLE)%360
end

local function position(button)
    local r=math.rad(angle())
    local w,h=Minimap:GetWidth(),Minimap:GetHeight()
    if not w or w<=0 then w=140 end
    if not h or h<=0 then h=140 end
    button:ClearAllPoints()
    button:SetPoint("CENTER",Minimap,"CENTER",math.cos(r)*(w/2+5),math.sin(r)*(h/2+5))
end

local function updateDrag(button)
    local x,y=GetCursorPosition()
    local cx,cy=Minimap:GetCenter()
    local scale=Minimap:GetEffectiveScale()
    if not x or not y or not cx or not cy or not scale or scale<=0 then return end
    local dx,dy=x/scale-cx,y/scale-cy
    if dx==0 and dy==0 then return end
    local r
    if math.atan2 then r=math.atan2(dy,dx)
    elseif dx==0 then r=dy>0 and math.pi/2 or -math.pi/2
    else
        r=math.atan(dy/dx)
        if dx<0 then r=r+math.pi end
    end
    D.db.minimapAngle=math.deg(r)%360
    position(button)
end

function D.buildMinimap()
    if D.minimapButton or not D.db or not Minimap then return end
    if D.inCombat() then return end
    local button=CreateFrame("Button","PuggedInMinimapButton",Minimap)
    D.minimapButton=button
    button:SetSize(28,28)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel()+8)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local texture=button:CreateTexture(nil,"ARTWORK")
    texture:SetAllPoints(button)
    texture:SetTexture(D.ICON_PATH)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight","ADD")
    button:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("PuggedIn",1,1,1)
        GameTooltip:AddLine("Left-click: open / close",0.9,0.9,0.9)
        GameTooltip:AddLine("Right-click: invite whisper settings",0.9,0.9,0.9)
        GameTooltip:AddLine("Drag: move along the minimap",0.65,0.85,1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function()
        GameTooltip:Hide()
    end)
    local dragging,lastDrag=false,-math.huge
    button:SetScript("OnDragStart",function(self)
        dragging=true
        GameTooltip:Hide()
        self:SetScript("OnUpdate",updateDrag)
        updateDrag(self)
    end)
    button:SetScript("OnDragStop",function(self)
        if dragging then updateDrag(self) end
        dragging=false;lastDrag=GetTime()
        self:SetScript("OnUpdate",nil)
    end)
    button:SetScript("OnHide",function(self)
        dragging=false
        self:SetScript("OnUpdate",nil)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    button:SetScript("OnClick",function(self,key)
        if dragging or GetTime()-lastDrag<0.2 then return end
        if key=="RightButton" then
            if D.openWhisperSettings then D.openWhisperSettings() end
        elseif key=="LeftButton" then D.toggle() end
    end)
    if Minimap.HookScript then
        Minimap:HookScript("OnSizeChanged",function() position(button) end)
    end
    position(button)
    button:SetShown(D.db.minimapVisible)
end

function D.toggleMinimap()
    if not D.db then return end
    D.db.minimapVisible=not D.db.minimapVisible
    D.buildMinimap()
    if D.minimapButton then D.minimapButton:SetShown(D.db.minimapVisible) end
    D.print(D.db.minimapVisible and "Minimap icon enabled." or "Minimap icon hidden. Type /pgi minimap to restore it.")
end
