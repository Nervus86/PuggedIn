local _,D=...

-- Classic GearScore weights by inventory slot. A two-handed weapon
-- occupies both hands. Round each item before applying hunter modifiers.
local weight={1,.5625,.75,0,1,.75,1,.75,.5625,.75,.5625,.5625,.5625,.5625,.5625,1,1,.3164}
local function points(level,quality)
    if quality==7 then quality=3 end
    if quality<=2 then
        local base=level<138 and (level-8)/2 or level-73
        return base*1.8618*(quality<2 and .005 or 1)
    elseif quality==3 then
        return (level<148 and (level-.75)/1.8 or (level-81.375)/.8125)*1.8618
    end
    local base=level<100 and (level-.25)/1.6275 or level<168 and (level-26)/1.2 or (level-91.45)/.65
    return base*1.8618*(quality>4 and 1.3 or 1)
end

local function equipment(class)
    local info=C_Item and C_Item.GetItemInfo or GetItemInfo
    local detailed=C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo
    if not info or not GetInventoryItemLink or not GetInventoryItemID then return end
    local total,sum,count,hands=0,0,0,0
    local twoHanded=false
    for slot=1,18 do
        if slot~=4 then
            local link=D.call(GetInventoryItemLink,"player",slot)
            if link then
                local _,_,quality,base,_,_,_,_,loc=D.call(info,link)
                local level=D.number(D.call(detailed,link),0)
                if level<=0 then level=D.number(base,0) end
                if not quality or not loc or level<=0 then return end
                local both=loc=="INVTYPE_2HWEAPON"
                local score=math.max(0,math.floor(points(level,quality)*(both and 2 or weight[slot])))
                if slot==16 or slot==17 then
                    hands=hands+score
                    twoHanded=twoHanded or both
                else
                    total=total+score*(class=="HUNTER" and slot==18 and 5.3224 or 1)
                end
                sum,count=sum+level,count+1
            elseif D.call(GetInventoryItemID,"player",slot) then
                return -- Never advertise a partial score while links load.
            end
        end
    end
    if count==0 then return end
    if twoHanded and D.call(GetInventoryItemLink,"player",17) then hands=hands/2 end
    return math.floor(total+hands*(class=="HUNTER" and .3164 or 1)),math.floor(sum/count)
end

D.specNames={
    WARRIOR={"Arms","Fury","Protection"},PALADIN={"Holy","Protection","Retribution"},
    HUNTER={"Beast Mastery","Marksmanship","Survival"},ROGUE={"Assassination","Combat","Subtlety"},
    PRIEST={"Discipline","Holy","Shadow"},SHAMAN={"Elemental","Enhancement","Restoration"},
    MAGE={"Arcane","Fire","Frost"},WARLOCK={"Affliction","Demonology","Destruction"},
    DRUID={"Balance","Feral Combat","Restoration"}
}

-- Forever places three talent panels side by side. Split at the two
-- widest internal gaps, ignoring isolated nodes outside the panels.
local function primaryTree()
    local id=D.call(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    local config=id and D.call(C_Traits and C_Traits.GetConfigInfo,id)
    if not config or not config.treeIDs then return 0 end
    local nodes,purchased={},0
    for _,tree in ipairs(config.treeIDs) do
        for _,key in ipairs(D.call(C_Traits.GetTreeNodes,tree) or {}) do
            local n=D.call(C_Traits.GetNodeInfo,id,key)
            local x=n and D.number(n.posX)
            if x and D.number(n.maxRanks,0)>0 then
                local ranks=D.number(n.ranksPurchased,0)
                purchased=purchased+ranks
                nodes[#nodes+1]={x=x,spent=ranks,active=math.max(D.number(n.activeRank,0),D.number(n.currentRank,0))}
            end
        end
    end
    table.sort(nodes,function(a,b) return a.x<b.x end)
    local gaps={}
    for i=5,#nodes-5 do
        local gap=nodes[i+1].x-nodes[i].x
        if gap>0 then gaps[#gaps+1]={after=i,width=gap} end
    end
    table.sort(gaps,function(a,b) return a.width>b.width end)
    if #gaps<2 or (gaps[3] and gaps[3].width==gaps[2].width) then return 0 end
    local a,b=gaps[1].after,gaps[2].after
    if a>b then a,b=b,a end
    if b-a<5 then return 0 end
    local totals={0,0,0}
    for i,node in ipairs(nodes) do
        local tree=i<=a and 1 or i<=b and 2 or 3
        totals[tree]=totals[tree]+(purchased>0 and node.spent or node.active)
    end
    local best=math.max(unpack(totals))
    for i,value in ipairs(totals) do
        if value==best and value>totals[i%3+1] and value>totals[(i+1)%3+1] then return i end
    end
    return 0
end

function D.playerProfile()
    local _,class=D.call(UnitClass,"player")
    if not D.specNames[class] then return end
    local score,level=equipment(class)
    if not score or score<=0 then return end
    local role=D.ownRole("player")
    return {s=score,i=level,c=class,role=role,tree=D.call(primaryTree) or 0}
end
