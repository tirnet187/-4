-- Kuwerty Hub | Amulet Street | WindUI edition
if game.PlaceId ~= 116750055341696 then warn("[Kuwerty Hub] Unsupported place"); return end
-- Kuwerty Hub | Amulet Street Auto Gameplay
-- F8 toggles. Exclusive Auto Play / DIG; VIP admission and temporary collision handling.
local P = game:GetService("Players").LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local R = RS:WaitForChild("ShopRemotes")
local Act = R:WaitForChild("Act") :: RemoteFunction
local Push = R:WaitForChild("Push") :: RemoteEvent
local Look = R:WaitForChild("Look") :: RemoteEvent
local plot:any,counter:any,props:any,seat:any,tray:any,scanner:any,live:any,shelf:any,safe:any
local shopReady=false
local function refreshShop():boolean
    local id=P:GetAttribute("Plot")
    local plots=workspace:FindFirstChild("Plots")
    local assigned=if id~=nil and plots then plots:FindFirstChild("Plot"..tostring(id)) else nil
    plot=assigned and assigned:FindFirstChild("ShopScene")
    counter=plot and plot:FindFirstChild("Counter")
    props=plot and plot:FindFirstChild("Props")
    local function part(parent:any,group:string,name:string):any
        local g=parent and parent:FindFirstChild(group)
        local v=g and g:FindFirstChild(name)
        return if v and v:IsA("BasePart") then v else nil
    end
    seat=part(counter,"Chair","Seat");tray=part(counter,"PendingTray","Base")
    scanner=part(props,"Scanner","Body");live=part(props,"LiveSet","Table")
    shelf=part(counter,"ReturnShelf","Base");safe=part(props,"Safe","Body")
    shopReady=seat~=nil and tray~=nil
    return shopReady
end
refreshShop()
local cfg = {BuyTier = "common", BuyTierMode = "minimum", AutoNewPlayer = false, SmartStaff = true, MinBuy = 1, MaxBuy = 1000, AutoShowroom = false, AutoHaggle = false, HagglePct = 10, AutoBudget = false, Reserve = 2500, Buy = true, Sell = true, Open = true, Customer = true, Eye = true, Self = true, Scan = true, Cert = true, Store = true, AutoExpand = false, AutoGear = false, UpgradePriority = "ขยายร้านก่อน", Gear_scanSpeed = true, Gear_scanSlots = true, Gear_sign = true, Gear_tray = true, Gear_ringLight = true, Gear_liveSpeed = true, Gear_safeCap = true, AutoDig = false, AutoShovelBuy = false, AutoShovelEquip = false, AutoShovelRepair = false, AutoHire = false, Hire_host = true, Hire_runner = true, Hire_front = true, Hire_seller = true, Hire_clerk = true, FastLook = true, DirectWalk = true, AntiAFK = true, EyeWindow = true, EyeHighlight = true}
local loadModule: any = require
local lab = loadModule(RS:WaitForChild("AmuletLab"))
local shopConfig = loadModule(RS:WaitForChild("ShopConfig"))
local digConfig = loadModule(RS:WaitForChild("DigConfig"))
local function equal(a: any,b: any): boolean
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function classify(item: any): (boolean?,string)
    local model = lab.Models[item.Model]
    local spec = item.Spec
    if not model or not spec or type(spec.Features)~="table" then return nil,"ข้อมูลไม่ครบ" end
    local f = spec.Features
    local ref = lab.Genuine(item.Model).Features
    if model.Mesh then
        if type(f.Variant)~="string" then return nil,"ไม่พบพิมพ์" end
        if f.Variant ~= ref.Variant then return false,"พิมพ์ผิด: "..f.Variant end
        if f.Proc ~= nil and not equal(f.Proc,ref.Proc) then return false,"ตำหนิผิว/พิมพ์ผิด" end
    end
    for k,v in pairs(ref) do
        if f[k]==nil then return nil,"ขาดข้อมูล "..tostring(k) end
        if not equal(f[k],v) then return false,"ตำหนิผิด: "..tostring(k) end
    end
    for k in pairs(f) do
        if ref[k]==nil then return nil,"พบข้อมูลพิมพ์เพิ่มเติม "..tostring(k) end
    end
    return true,"ตรงกับพิมพ์แท้"
end
local env = getgenv()
-- Bundled mobile-ready Kuwerty Hub dashboard.
local previous = env.TwoK
local previousCtl = env.MoyAutoGameplay
local initialFarm = previous and previous.Flags and previous.Flags.Farm == true or false
local initialPaused = previous ~= nil -- pause on replacement; F8 resumes
if previous and previous.Flags then
    for k,v in pairs(cfg) do
        if type(previous.Flags[k]) == type(v) then (cfg :: any)[k] = previous.Flags[k] end
    end
end
if initialFarm then cfg.AutoDig=false end
cfg.HagglePct=10
-- The master switch exclusively owns all shop gameplay subfeatures.
local gameplayKeys={"Open","Customer","Eye","Self","Scan","Cert","Buy","Sell","Store","FastLook","DirectWalk","AutoHaggle","AutoShowroom"}
local function setGameplayFlags(v:boolean)
    for _,key in ipairs(gameplayKeys) do (cfg::any)[key]=v end
end
setGameplayFlags(initialFarm)
local function setDigFlags(v:boolean)
    cfg.AutoDig=v
    cfg.AutoShovelBuy=v
    cfg.AutoShovelEquip=v
    cfg.AutoShovelRepair=v
end
setDigFlags(cfg.AutoDig)
local gearKeys={"Gear_scanSlots","Gear_scanSpeed","Gear_liveSpeed","Gear_ringLight","Gear_sign","Gear_tray","Gear_safeCap"}
local function setGearFlags(v:boolean)
    cfg.AutoGear=v
    for _,key in ipairs(gearKeys) do (cfg::any)[key]=v end
end
setGearFlags(cfg.AutoGear)
local oldStats = {}
if previousCtl then
    for _,k in ipairs({"Real","Fake","Unknown","SelfCorrect","SelfWrong","UpgradeCount","Accepted","Attempts","LastVerdict","LastReason"}) do oldStats[k]=previousCtl[k] end
end
-- Kuwerty Hub UI layer: WindUI adapter. Exposes the same calls the gameplay code already uses.
local WINDUI_URL = "https://raw.githubusercontent.com/Footagesus/WindUI/b7d150e8825dee115f9ce00bca25a1147bede421/dist/main.lua"
-- To use the fork instead, replace the line above with its raw dist/main.lua URL.
local UI: any = (function()
    local preview = env.__KuwertyWindow
    if preview then pcall(function() preview:Destroy() end); env.__KuwertyWindow = nil end
    local loader, err = loadstring(game:HttpGet(WINDUI_URL))
    assert(loader, tostring(err))
    local WindUI: any = loader()
    assert(WindUI and WindUI.CreateWindow, "WindUI unavailable")
    local TITLE = "Kuwerty Hub | ถนนพระเครื่อง"
    local Window: any = WindUI:CreateWindow({
        Title = TITLE,
        Folder = "KuwertyHub",
        Size = UDim2.fromOffset(580, 460),
        Theme = "Dark",
    })
    env.__KuwertyWindow = Window
    pcall(function() Window:SetToggleKey(Enum.KeyCode.LeftAlt) end)
    local u: any = {Visible = true, Window = Window, OnClose = nil}
    local statusTag: any = nil
    local lastStatus = ""
    pcall(function() statusTag = Window:Tag({Title = "Ready", Color = Color3.fromHex("#7c3aed")}) end)
    local function applyStatus(text: string)
        if text == lastStatus then return end
        lastStatus = text
        if statusTag then pcall(function() statusTag:SetTitle(text) end) end
    end
    -- Silent set (Prism's Set(v,true)) must not fire the user callback; creation must not either.
    local function guard()
        return {expect = nil, untilT = os.clock() + 0.6}
    end
    local function muted(g: any, v: any): boolean
        return os.clock() < g.untilT and (g.expect == nil or g.expect == v)
    end
    local function makeSection(tab: any, title: string): any
        local sec: any = {}
        local parent: any = tab
        pcall(function()
            local s = tab:Section({Title = title})
            if s and s.Toggle then parent = s end
        end)
        function sec:Toggle(o: any): any
            local g = guard(); g.expect = o.Default
            local h: any = {Value = o.Default == true}
            local native: any
            native = parent:Toggle({Title = o.Name, Value = o.Default == true, Callback = function(v: boolean)
                h.Value = v
                if muted(g, v) then return end
                if o.Callback then o.Callback(v) end
            end})
            function h:Set(v: boolean, silent: boolean?)
                h.Value = v
                if silent then g.expect = v; g.untilT = os.clock() + 0.4 end
                pcall(function() native:Set(v) end)
            end
            function h:Get() return h.Value end
            return h
        end
        function sec:Dropdown(o: any): any
            local g = guard(); g.expect = o.Default
            local h: any = {Value = o.Default}
            parent:Dropdown({Title = o.Name, Values = o.Options, Value = o.Default, Callback = function(v: any)
                if type(v) == "table" then v = v[1] end
                h.Value = v
                if muted(g, v) then return end
                if o.Callback then o.Callback(v) end
            end})
            function h:Get() return h.Value end
            return h
        end
        function sec:Slider(o: any): any
            local g = guard(); g.expect = o.Default
            local h: any = {Value = o.Default}
            local native: any
            native = parent:Slider({Title = o.Name .. (o.Suffix and (" (" .. o.Suffix:gsub("%s", "") .. ")") or ""), Step = o.Step, Value = {Min = o.Min, Max = o.Max, Default = o.Default}, Callback = function(v: number)
                h.Value = v
                if muted(g, v) then return end
                if o.Callback then o.Callback(v) end
            end})
            function h:Set(v: number, silent: boolean?)
                h.Value = v
                if silent then g.expect = v; g.untilT = os.clock() + 0.4 end
                pcall(function() native:Set(v) end)
            end
            function h:Get() return h.Value end
            return h
        end
        return sec
    end
    function u.Tab(self: any, name: string): any
        local tab: any = Window:Tab({Title = name})
        local t: any = {}
        function t:Section(title: string): any return makeSection(tab, title) end
        return t
    end
    function u.Toggle(self: any, show: boolean?)
        local yes = if show == nil then not self.Visible else show
        self.Visible = yes
        pcall(function() if yes then Window:Open() else Window:Close() end end)
    end
    function u.SetTitle(self: any, _name: string) end
    function u.SetStatus(self: any, s: string) applyStatus(s) end
    function u.AddSettingsTab(self: any) end
    function u.Notify(self: any, o: any)
        pcall(function() WindUI:Notify({Title = o.Title, Content = o.Text, Duration = o.Duration or 4}) end)
    end
    function u.Update(self: any, s: any, ctl: any, paused: boolean, _cfg: any)
        local cash = s and tonumber(s.Cash) or 0
        applyStatus((paused and "พักระบบ" or tostring(ctl.Status)) .. " | ฿" .. string.format("%.0f", cash) .. " | ขุด " .. tostring(ctl.DigSuccess or 0))
    end
    function u.Destroy(self: any)
        pcall(function() Window:Destroy() end)
    end
    pcall(function()
        Window:OnDestroy(function() if u.OnClose then u.OnClose() end end)
    end)
    return u
end)()
assert(UI and UI.Tab and UI.Toggle and UI.SetTitle, "Kuwerty Hub UI unavailable")
if env.TwoK and env.TwoK.Stop then pcall(env.TwoK.Stop) end
local old = env.MoyAutoGameplay
if old and old.Stop then old.Stop() end
local Hub: any = {Running=true, Flags=cfg, Conns={}, UI=UI}
Hub.Flags.Farm = initialFarm
env.TwoK = Hub
UI:SetTitle("Kuwerty Hub")
local alive = true
local connections: {RBXScriptConnection} = {}
local cleanup: (() -> ())? = nil
local STATE = {
    connect = function(signal: RBXScriptSignal, fn: (...any) -> ()) table.insert(connections,signal:Connect(fn)) end,
    onCleanup = function(fn: () -> ()) cleanup = fn end,
    alive = function() return alive end,
}
local function rare(v: any): boolean
    local m = lab.Models[v.Model]
    return not m or m.Tier=="legend" or m.Tier=="ancient"
end
local running = initialFarm
local data: any = nil
local lastStateAt=0
local helloPending=false
local function tutorialActive():boolean return data~=nil and data.Tutorial~=nil and data.Tutorial.Active==true end
local function readyToPlay():boolean return data~=nil and shopReady and not tutorialActive() end
local status = "Starting"
local attempts = oldStats.Attempts or 0
local accepted = oldStats.Accepted or 0
local lastAction = ""
local lastError = ""
local ctl: any = {Enabled=running and not initialPaused, Status=status, Accepted=accepted, Attempts=attempts, LastAction="", LastError=""}
env.MoyAutoGameplay = ctl
ctl.Classify = classify
ctl.Real = oldStats.Real or 0
ctl.Fake = oldStats.Fake or 0
ctl.Unknown = oldStats.Unknown or 0
ctl.SelfCorrect = oldStats.SelfCorrect or 0
ctl.SelfWrong = oldStats.SelfWrong or 0
ctl.LastVerdict = oldStats.LastVerdict or ""
ctl.LastReason = oldStats.LastReason or ""
ctl.Stop = function()
    alive = false
    Hub.Running = false
    for _,conn in ipairs(connections) do conn:Disconnect() end
    if cleanup then cleanup() end
end
local function report(s: string)
    local changed = status ~= s
    status = s
    ctl.Status = s
    if changed and Hub.Running then pcall(function() UI:SetStatus(s) end) end
end
local paused = initialPaused
local modeEpoch=0
local tutorialEpoch=0
local tutorialRunEpoch=-1
local returnPending=false
local returnNext=0
ctl.ReturnShop={Pending=false,Attempts=0,Arrivals=0,LastSeconds=0,Speed=0}
local farmToggle:any=nil
local newPlayerToggle:any=nil
local smartStaffToggle:any=nil
local digToggle:any=nil
local featureToggles:any={}
local gearToggle:any=nil
local function setGear(v:boolean)
    setGearFlags(v)
    if gearToggle then gearToggle:Set(v,true) end
end
ctl.SetGear=setGear
local function setNewPlayer(v:boolean)
    if cfg.AutoNewPlayer~=v then
        tutorialEpoch+=1
        cfg.AutoNewPlayer=v
        if v and not running and not cfg.AutoDig and not cfg.AutoGear and not cfg.AutoExpand and not cfg.AutoHire then paused=false end
    end
    ctl.NewPlayerEnabled=cfg.AutoNewPlayer
    if newPlayerToggle then newPlayerToggle:Set(cfg.AutoNewPlayer,true) end
end
ctl.SetNewPlayer=setNewPlayer
ctl.NewPlayerEnabled=cfg.AutoNewPlayer
local function setSmartStaff(v:boolean)
    cfg.SmartStaff=v
    ctl.SmartStaffEnabled=v
    if smartStaffToggle then smartStaffToggle:Set(v,true) end
end
ctl.SetSmartStaff=setSmartStaff
ctl.SmartStaffEnabled=cfg.SmartStaff
local cancelDigInput:()->()=function() end
local function setFarm(v: boolean)
    modeEpoch+=1
    if v then
        local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        returnPending=seat~=nil and (cfg.AutoDig or (rt~=nil and rt:IsA("BasePart") and (rt.Position-seat.Position).Magnitude>35))
        returnNext=0
        ctl.ReturnShop.Pending=returnPending
        setDigFlags(false)
        cancelDigInput()
        if digToggle then digToggle:Set(false,true) end
        paused=false
    end
    running = v
    ctl.Enabled = v and not paused
    Hub.Flags.Farm = v
    setGameplayFlags(v)
    ctl.HaggleStatus=v and "เปิด • รอลูกค้า" or "ปิด Auto Play"
    ctl.ShowroomStatus=v and "เปิด • รอตรวจตู้โชว์" or "ปิด Auto Play"
    if not v then
        returnPending=false;ctl.ReturnShop.Pending=false
        if not (cfg.AutoNewPlayer and tutorialActive()) then
            local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
            local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
            if h and rt and rt:IsA("BasePart") then h:MoveTo(rt.Position);h:Move(Vector3.zero) end
        end
    end
    if farmToggle then farmToggle:Set(v,true) end
    report(v and "กำลังทำงาน" or "หยุดการทำงาน")
end
local function setDig(v:boolean)
    modeEpoch+=1
    if v then setFarm(false);paused=false end
    setDigFlags(v)
    if not v then
        cancelDigInput()
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        local root=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        if h and root and root:IsA("BasePart") then h:MoveTo(root.Position);h:Move(Vector3.zero) end
    end
    if digToggle then digToggle:Set(v,true) end
end
ctl.SetDig=setDig
-- Diagnostic controls share the same pause and FARM state as the UI.
ctl.SetFarm = setFarm
ctl.SetPaused = function(v:boolean)
    modeEpoch+=1
    if paused~=v then tutorialEpoch+=1 end
    paused=v
    if v then cancelDigInput() end
    ctl.Enabled=running and not paused
    if paused then
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        if h and rt and rt:IsA("BasePart") then h:MoveTo(rt.Position);h:Move(Vector3.zero) end
    end
    report(paused and "พักระบบ • F8 เล่นต่อ" or "กำลังทำงาน")
end
ctl.Snapshot=function() return data end
ctl.ActionOK={}
ctl.ActionRejected={}
Hub.Stop = function()
    if not Hub.Running then return end
    ctl.Stop()
    pcall(function() UI:Destroy() end)
end
STATE.connect(Push.OnClientEvent,function(kind, payload)
    if kind == "state" and type(payload)=="table" then data = payload;lastStateAt=os.clock()
    elseif kind == "verdict" and type(payload)=="table" then
        if payload.Right then ctl.SelfCorrect += 1 else ctl.SelfWrong += 1 end
        print("[Kuwerty Eye] Server verdict",payload.Right,payload.Genuine)
    end
end)
STATE.connect(UIS.InputBegan,function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.F8 then
        if running or cfg.AutoNewPlayer or cfg.AutoExpand or cfg.AutoGear or cfg.AutoDig or cfg.AutoHire or cfg.AutoShovelBuy or cfg.AutoShovelEquip or cfg.AutoShovelRepair or cfg.AutoShowroom then
            ctl.SetPaused(not paused)
        end
    end
end)
STATE.onCleanup(function()
    running = false
    ctl.Enabled = false
    Hub.Flags.Farm=false
    setGameplayFlags(false)
    setDigFlags(false)
    setGearFlags(false)
    report("Stopped")
    local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if h then h:Move(Vector3.zero) end
end)
local tutorialBusy=false
local function tutorialCanRun():boolean
    return cfg.AutoNewPlayer and not paused and STATE.alive() and shopReady and tutorialActive()
end
local function active(): boolean
    if tutorialBusy then return tutorialCanRun() and tutorialRunEpoch==tutorialEpoch end
    return running and ctl.Enabled and not paused and STATE.alive() and readyToPlay()
end
-- Acknowledge only the game's daily profit report while Auto Play is active.
ctl.ReportsClosed=0
local lastReportClick=-100
local function closeDailyReport():boolean
    if not active() or os.clock()-lastReportClick<1 then return false end
    local shop=P.PlayerGui:FindFirstChild("ShopClient")
    local canvas=shop and shop:FindFirstChild("UIKitCanvas")
    local panel=canvas and canvas:FindFirstChild("Report")
    if not panel or not panel:IsA("GuiObject") or not panel.Visible then return false end
    if shop and shop:IsA("ScreenGui") and not shop.Enabled then return false end
    local body=panel:FindFirstChild("Body")
    local button=body and body:FindFirstChild("OK")
    local label=button and button:FindFirstChild("Label")
    if not button or not button:IsA("GuiButton") or not button.Visible or not label or not label:IsA("TextLabel") or label.Text~="รับทราบ" then return false end
    lastReportClick=os.clock()
    local listeners:any=(getconnections::any)(button.Activated)
    local invoked=false
    for _,conn in ipairs(listeners) do
        if not active() then break end
        if conn.Function then
            local ok=pcall(conn.Function)
            invoked=invoked or ok
        end
    end
    if invoked then
        task.wait(.3)
        if not panel.Visible then ctl.ReportsClosed+=1;return true end
    end
    return false
end
task.spawn(function()
    while STATE.alive() do
        local ok,err=pcall(closeDailyReport)
        if not ok then ctl.LastError=tostring(err) end
        task.wait(.4)
    end
end)
local function upgradeActive(): boolean
    return not paused and STATE.alive() and readyToPlay() and (cfg.AutoExpand or cfg.AutoGear)
end
local function extraActive(): boolean
    return not paused and STATE.alive() and readyToPlay() and (cfg.AutoDig or cfg.AutoHire)
end
local function waitFor(t: number): boolean
    local start = os.clock()
    repeat task.wait(0.1) until not active() or os.clock()-start >= t
    return active()
end
local remotePending=false
local customerVerbs={self=true,machine=true,handBack=true,buy=true,buyPost=true,pass=true,haggle=true}
ctl.FastTiming={Confirmed=0,Fallback=0,LastWait=0,TotalWait=0,Count=0}
local function captureCustomerAction(name:string,arg:any):any
    if not customerVerbs[name] or tutorialBusy or type(arg)~="table" or type(arg.i)~="number" then return nil end
    local c=data and data.Customer
    local v=c and c.Items and c.Items[arg.i]
    if not c or not v then return nil end
    return {customer=c.Id,index=arg.i,id=v.Id,stage=v.Stage,ask=v.Ask,postAsk=v.PostAsk}
end
local function customerAcknowledged(old:any):boolean
    local c=data and data.Customer
    if not data then return false end
    if not c or c.Id~=old.customer then return true end
    local v=c.Items and c.Items[old.index]
    return not v or v.Id~=old.id or v.Stage~=old.stage or v.Ask~=old.ask or v.PostAsk~=old.postAsk
end
local function waitCustomerUpdate(old:any)
    local started=os.clock()
    repeat
        if not active() then break end
        if customerAcknowledged(old) then break end
        task.wait(.05)
    until os.clock()-started>=.8
    local elapsed=os.clock()-started
    local m=ctl.FastTiming
    m.Count+=1;m.LastWait=elapsed;m.TotalWait+=elapsed
    if customerAcknowledged(old) then m.Confirmed+=1 else m.Fallback+=1 end
end
local function action(name: string, arg: any?): boolean
    if remotePending or helloPending then return false end
    local isUpgrade = name=="upgrade" or name=="buyUp"
    local isDig = name=="digBuy" or name=="digEquip" or name=="digRepair"
    if isDig and not cfg.AutoDig then return false end
    local isExtra = name=="hire" or isDig
    if isUpgrade then
        if not upgradeActive() then return false end
    elseif isExtra then
        local requiredTutorialHire=name=="hire" and arg=="host" and tutorialBusy and active() and data and data.Tutorial and data.Tutorial.Step==6
        if not extraActive() and not requiredTutorialHire then return false end
    elseif not active() then return false end
    attempts += 1
    lastAction = name
    ctl.Attempts = attempts
    ctl.LastAction = name
    local customerBefore=captureCustomerAction(name,arg)
    remotePending=true
    local ok, yes, why = pcall(function() return Act:InvokeServer(name,arg) end)
    remotePending=false
    if ok and yes then
        accepted += 1
        ctl.ActionOK[name]=(ctl.ActionOK[name] or 0)+1
        ctl.Accepted = accepted
        ctl.LastError = ""
        print("[Kuwerty Auto] OK",name)
        if customerBefore and cfg.FastLook then waitCustomerUpdate(customerBefore)
        elseif isUpgrade or isExtra then task.wait(0.8) else waitFor(0.8) end
        return true
    end
    ctl.ActionRejected[name]=(ctl.ActionRejected[name] or 0)+1
    lastError = tostring(ok and why or yes)
    ctl.LastError = lastError
    warn("[Kuwerty Auto] Rejected",name,lastError)
    if isUpgrade or isExtra then task.wait(3) else waitFor(3) end
    return false
end
-- Normal Humanoid navigation. No teleport or speed modification.
local Pathfinding=game:GetService("PathfindingService")
local function walkNearImpl(point:Vector3,reach:number,enabled:()->boolean,normalOnly:boolean?):boolean
    if not enabled() then return false end
    local ch=P.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    if not ch or not hum or not rt or not rt:IsA("BasePart") or hum.Health<=0 then return false end
    local root=rt :: BasePart
    local function valid():boolean
        return enabled() and P.Character==ch and root.Parent~=nil and hum.Health>0
    end
    local function stop()
        if root.Parent and hum.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
    end
    if hum.Sit then
        hum.Sit=false
        local deadline=os.clock()+1.5
        repeat task.wait(.1) until not valid() or not hum.Sit or os.clock()>=deadline
        if not valid() or hum.Sit then return false end
    end
    local targetRange=math.max(2,math.min(reach-0.7,6.5))
    if (root.Position-point).Magnitude<=targetRange then return true end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={ch};ray.RespectCanCollide=true
    local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={ch};overlap.RespectCanCollide=true
    local height=hum.HipHeight+root.Size.Y/2
    if hum.RigType==Enum.HumanoidRigType.R6 then local leg=ch:FindFirstChild("Left Leg");if leg and leg:IsA("BasePart") then height+=leg.Size.Y end end
    -- Direct movement first. Only use pathfinding if the direct trip cannot finish.
    local useDirect=normalOnly==true or cfg.DirectWalk
    if useDirect and valid() then
        local begin=root.Position
        local saved:{[BasePart]:boolean}={}
        local connection:RBXScriptConnection?=nil
        local ok=pcall(function()
            connection=game:GetService("RunService").Stepped:Connect(function()
                if not valid() or not useDirect then return end
                for _,v in ipairs(ch:GetDescendants()) do
                    if v:IsA("BasePart") and v.CanCollide then
                        if saved[v]==nil then saved[v]=true end
                        v.CanCollide=false
                    end
                end
            end)
            local timeout=os.clock()+math.clamp((begin-point).Magnitude/math.max(hum.WalkSpeed,1)*1.6+3,3,60)
            local nextMove=0
            local progressAt=os.clock()
            local progress=root.Position
            repeat
                if os.clock()>=nextMove then hum:MoveTo(point);nextMove=os.clock()+4 end
                task.wait(.08)
                if (root.Position-progress).Magnitude>=1 then progress=root.Position;progressAt=os.clock() end
                if (root.Position-point).Magnitude<=targetRange then
                    local blocked=false
                    for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(root.Position),Vector3.new(2.2,3.8,2.2),overlap)) do
                        if ob.CanCollide then blocked=true;break end
                    end
                    if not blocked then break end
                end
            until not valid() or not useDirect or os.clock()>timeout or os.clock()-progressAt>2.2 or root.Position.Y<math.min(begin.Y,point.Y)-5
        end)
        if connection then connection:Disconnect() end
        for part,value in pairs(saved) do if part.Parent then part.CanCollide=value end end
        stop()
        task.wait(.2)
        if ok and valid() and (root.Position-point).Magnitude<=targetRange then
            ctl.DirectWalkCount=(ctl.DirectWalkCount or 0)+1
            return true
        end
        ctl.DirectWalkFailed=(ctl.DirectWalkFailed or 0)+1
        if not valid() then return false end
    end
    -- Leaving a seat can place the avatar above the walkable floor. Walk off it normally first.
    local under=workspace:Raycast(root.Position,-Vector3.yAxis*(height+1),ray)
    if under and (under.Instance:IsA("Seat") or under.Instance.Name=="Seat") then
        local exits:{{pos:Vector3,score:number}}={}
        for i=0,7 do
            local angle=i*math.pi/4
            local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
            local x=root.Position+dir*5
            local hit=workspace:Raycast(x+Vector3.yAxis*2,-Vector3.yAxis*14,ray)
            if hit and hit.Normal.Y>.85 and hit.Instance.Name:lower():find("floor",1,true) and not workspace:Raycast(root.Position,dir*5,ray) then
                local pos=hit.Position+Vector3.yAxis*.1
                local standing=hit.Position+Vector3.yAxis*(height+.08)
                local blocked=false
                for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                    if ob~=hit.Instance then blocked=true;break end
                end
                if not blocked then table.insert(exits,{pos=pos,score=(standing-point).Magnitude}) end
            end
        end
        table.sort(exits,function(a,b) return a.score<b.score end)
        if exits[1] then
            hum:MoveTo(exits[1].pos)
            local t=os.clock()+2.5
            repeat task.wait(.1) until not valid() or os.clock()>t or ((root.Position-exits[1].pos)*Vector3.new(1,0,1)).Magnitude<1.5
            stop()
            if not valid() then return false end
            task.wait(.2)
        end
    end
    local candidates:{ {pos:Vector3,score:number} }={}
    for _,radius in ipairs({3.5,4.5,5.5}) do
        for i=0,7 do
            local angle=i*math.pi/4
            local x=point+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
            local hit=workspace:Raycast(x+Vector3.yAxis*5,-Vector3.yAxis*16,ray)
            if hit and hit.Normal.Y>.85 then
                local standing=hit.Position+Vector3.yAxis*(height+.08)
                if (standing-point).Magnitude<=targetRange then
                    local blocked=false
                    for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                        if ob~=hit.Instance then blocked=true;break end
                    end
                    if not blocked then table.insert(candidates,{pos=hit.Position+Vector3.yAxis*.1,score=(standing-root.Position).Magnitude}) end
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.score<b.score end)
    local deadline=os.clock()+math.clamp((root.Position-point).Magnitude/math.max(hum.WalkSpeed,1)*3+15,18,90)
    for i=1,math.min(#candidates,10) do
        if not valid() or os.clock()>deadline then break end
        local path=Pathfinding:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
        local ok=pcall(function() path:ComputeAsync(root.Position,candidates[i].pos) end)
        if ok and path.Status==Enum.PathStatus.Success then
            local waypoints=path:GetWaypoints()
            local blocked=false
            local index=1
            local conn=path.Blocked:Connect(function(n) if n>=index then blocked=true end end)
            for j,wp in ipairs(waypoints) do
                index=j
                if not valid() or blocked or os.clock()>deadline then break end
                if (root.Position-point).Magnitude<=targetRange then break end
                if wp.Action==Enum.PathWaypointAction.Jump then hum.Jump=true end
                hum:MoveTo(wp.Position)
                local t=os.clock()+math.clamp((root.Position-wp.Position).Magnitude/math.max(hum.WalkSpeed,1)*2+1,2,7)
                repeat
                    task.wait(.1)
                    local d=root.Position-wp.Position
                    if Vector3.new(d.X,0,d.Z).Magnitude<=2 and math.abs(d.Y)<=height+3 then break end
                until not valid() or blocked or os.clock()>t or os.clock()>deadline or (root.Position-point).Magnitude<=targetRange
                local d=root.Position-wp.Position
                if Vector3.new(d.X,0,d.Z).Magnitude>2.5 and (root.Position-point).Magnitude>targetRange then break end
            end
            conn:Disconnect()
            path:Destroy()
            if valid() and (root.Position-point).Magnitude<=targetRange then
                stop();ctl.WalkCount=(ctl.WalkCount or 0)+1;return true
            end
        else
            path:Destroy()
        end
        stop()
    end
    stop()
    return false
end
-- Temporary auto-travel speed; restore the player's original speed after every trip.
local AUTO_WALK_BONUS=2
local function walkNear(point:Vector3,reach:number,enabled:()->boolean,normalOnly:boolean?):boolean
    if not enabled() then return false end
    local ch=P.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not root:IsA("BasePart") or hum.Health<=0 then return false end
    if (root.Position-point).Magnitude<=math.max(2,math.min(reach-.7,6.5)) and not hum.Sit then return true end
    local oldSpeed=hum.WalkSpeed
    hum.WalkSpeed=oldSpeed+AUTO_WALK_BONUS
    ctl.LastAutoWalkSpeed=hum.WalkSpeed
    local ok,result=pcall(walkNearImpl,point,reach,enabled,normalOnly==true)
    if hum.Parent then hum.WalkSpeed=oldSpeed end
    if not ok then
        if root.Parent and hum.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
        ctl.LastError=tostring(result)
        return false
    end
    return result==true
end
local walkCleanup:(()->())?=nil
local function shopWalk(part:BasePart):boolean
    if not active() then return false end
    local char=P.Character
    local h=char and char:FindFirstChildOfClass("Humanoid")
    local r=char and char:FindFirstChild("HumanoidRootPart")
    if not char or not h or not r or not r:IsA("BasePart") then return false end
    if h.SeatPart then h.Sit=false;h.Jump=true;task.wait(.4) end
    local radius=if part==shelf then 10 else 6.5
    local target=part.Position
    if (r.Position-target).Magnitude<=radius and not h.SeatPart then return true end
    local flat=Vector3.new(r.Position.X-target.X,0,r.Position.Z-target.Z)
    if flat.Magnitude<.01 then return false end
    local dest=Vector3.new(target.X,r.Position.Y,target.Z)+flat.Unit*(radius-1)
    local original:{[BasePart]:boolean}={}
    for _,v in ipairs(char:GetDescendants()) do
        if v:IsA("BasePart") then original[v]=v.CanCollide end
    end
    local conn:RBXScriptConnection?=nil
    local function restore()
        if conn then conn:Disconnect();conn=nil end
        for v,value in pairs(original) do if v.Parent then v.CanCollide=value end end
        if r.Parent and h.Parent then h:MoveTo(r.Position);h:Move(Vector3.zero) end
    end
    walkCleanup=restore
    local ok,err=pcall(function()
        conn=game:GetService("RunService").Stepped:Connect(function()
            for v in pairs(original) do if v.Parent then v.CanCollide=false end end
        end)
        h:MoveTo(dest)
        local t=os.clock()
        while active() and P.Character==char and os.clock()-t<4 do
            if (shelf and r.Position.Y<shelf.Position.Y-1.4) or (r.Position-target).Magnitude<=radius then break end
            task.wait(.1)
        end
    end)
    restore()
    walkCleanup=nil
    task.wait(.25)
    if not ok then ctl.LastError=tostring(err) end
    return ok and active() and not h.SeatPart and (r.Position-target).Magnitude<=radius
end
local priorWalkStop=ctl.Stop
ctl.Stop=function() if walkCleanup then walkCleanup() end;priorWalkStop() end
local guard=R:FindFirstChild("GuardAlert")
if guard and guard:IsA("RemoteEvent") then
    STATE.connect(guard.OnClientEvent,function()
        if active() or (cfg.AutoDig and extraActive()) then
            if walkCleanup then walkCleanup() end
            setFarm(false)
            setDig(false)
            report("หยุด • เกมแจ้งเตือน")
        end
    end)
end
local function near(part:BasePart):boolean
    if not active() or not part or not part.Parent then return false end
    local ok=walkNear(part.Position,7,active,true)
    if not ok and active() then report("ไม่พบทางเดินไป "..part.Name) end
    return ok
end
local function returnShopStep():boolean
    if not active() or not returnPending or not seat then return false end
    if os.clock()<returnNext then return true end
    local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
    if not rt or not rt:IsA("BasePart") then return true end
    if (rt.Position-seat.Position).Magnitude<=8 then
        returnPending=false;ctl.ReturnShop.Pending=false;ctl.ReturnShop.Arrivals+=1
        report("กลับถึงร้านแล้ว")
        return false
    end
    ctl.ReturnShop.Attempts+=1
    report("กำลังเดินกลับร้าน")
    local epoch=modeEpoch
    local started=os.clock()
    local ok=walkNear(seat.Position,9,function() return active() and modeEpoch==epoch and returnPending end,true)
    ctl.ReturnShop.LastSeconds=os.clock()-started
    ctl.ReturnShop.Speed=ctl.LastAutoWalkSpeed or 0
    if not active() or modeEpoch~=epoch then return true end
    if ok then
        returnPending=false;ctl.ReturnShop.Pending=false;ctl.ReturnShop.Arrivals+=1
        report("กลับถึงร้านแล้ว")
    else
        returnNext=os.clock()+2
        report("กลับร้านไม่ถึง • รอลองเส้นทางใหม่")
    end
    return true
end
local function approachPrompt(part:BasePart,pr:ProximityPrompt,name:string):boolean
    local ch=P.Character
    local h=ch and ch:FindFirstChildOfClass("Humanoid")
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    if not ch or not h or not rt or not rt:IsA("BasePart") then return false end
    local root=rt :: BasePart
    local function valid():boolean return active() and P.Character==ch and pr.Parent~=nil and pr.Enabled and h.Health>0 end
    local function shown():boolean
        local gui=P.PlayerGui:FindFirstChild("Prompt_"..name)
        return gui~=nil and (root.Position-part.Position).Magnitude<=pr.MaxActivationDistance
    end
    if shown() and not h.Sit then return true end
    if h.SeatPart or h.Sit then h.Sit=false;h.Jump=true;task.wait(.5) end
    if not valid() then return false end
    if shown() then return true end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={ch};ray.RespectCanCollide=true
    local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={ch};overlap.RespectCanCollide=true
    local candidates:{{pos:Vector3,score:number}}={}
    local height=h.HipHeight+root.Size.Y/2
    if h.RigType==Enum.HumanoidRigType.R6 then local leg=ch:FindFirstChild("Left Leg");if leg and leg:IsA("BasePart") then height+=leg.Size.Y end end
    for _,radius in ipairs({4.5,5.5,3.5}) do
        for i=0,7 do
            local angle=i*math.pi/4
            local pt=part.Position+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
            local hit=workspace:Raycast(pt+Vector3.yAxis*5,-Vector3.yAxis*16,ray)
            if hit and hit.Normal.Y>.85 then
                local stand=hit.Position+Vector3.yAxis*(height+.08)
                local blocked=false
                for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                    if ob~=hit.Instance then blocked=true;break end
                end
                if not blocked and (stand-part.Position).Magnitude<=pr.MaxActivationDistance-.5 then
                    local competitor=seat and (stand-seat.Position).Magnitude or math.huge
                    local targetDist=(stand-part.Position).Magnitude
                    local penalty=if competitor<targetDist+1 then 30 else 0
                    table.insert(candidates,{pos=hit.Position+Vector3.yAxis*.1,score=(root.Position-stand).Magnitude+penalty})
                end
            end
        end
    end
    table.sort(candidates,function(a,b)return a.score<b.score end)
    local untilAt=os.clock()+18
    for i=1,math.min(6,#candidates) do
        if not valid() or os.clock()>=untilAt then break end
        local dest=candidates[i].pos+Vector3.yAxis*height
        walkNear(dest,2.8,function() return valid() and not shown() end,true)
        if valid() and shown() then return true end
        if not valid() or os.clock()>=untilAt then break end
        local path=Pathfinding:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
        local ok=pcall(function()path:ComputeAsync(root.Position,candidates[i].pos)end)
        if ok and path.Status==Enum.PathStatus.Success then
            for _,wp in ipairs(path:GetWaypoints()) do
                if not valid() or shown() or os.clock()>=untilAt then break end
                if wp.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
                h:MoveTo(wp.Position)
                local t=os.clock()+3
                repeat task.wait(.1) until not valid() or shown() or os.clock()>=t or ((root.Position-wp.Position)*Vector3.new(1,0,1)).Magnitude<1.5
            end
        end
        path:Destroy()
        if root.Parent then h:MoveTo(root.Position);h:Move(Vector3.zero) end
        if valid() and shown() then return true end
    end
    return valid() and shown()
end
local function prompt(part: BasePart, name: string): boolean
    if not part or not part.Parent then return false end
    local pr = part:FindFirstChild(name,true)
    if not pr or not pr:IsA("ProximityPrompt") or not pr.Enabled then return false end
    if not approachPrompt(part,pr,name) or not active() then return false end
    if name=="TakePrompt" and not tutorialBusy and ctl.StaffDelegation and ctl.StaffDelegation(data).Runner then return false end
    pr:InputHoldBegin()
    local ok=waitFor(math.max(.1,pr.HoldDuration)+.4)
    pcall(function() pr:InputHoldEnd() end)
    if not ok then return false end
    return waitFor(.5)
end
local function sit(): boolean
    local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if not seat or not seat.Parent then return false end
    if h and h.SeatPart == seat then return true end
    if not near(seat) then report("Cannot reach chair"); return false end
    local pr = seat:FindFirstChild("SitPrompt",true)
    if not pr then pr = counter.Chair:FindFirstChild("SitPrompt",true) end
    if pr and pr:IsA("ProximityPrompt") and pr.Enabled then
        pr:InputHoldBegin()
        local held=waitFor(math.max(.1,pr.HoldDuration)+.2)
        pcall(function() pr:InputHoldEnd() end)
        if not held then return false end
    elseif h then
        h:MoveTo(seat.Position)
    end
    waitFor(1)
    return h ~= nil and h.SeatPart == seat
end
local function idsWhere(items: any, pred: (any)->boolean): {any}
    local ids = {}
    for _,v in pairs(items or {}) do
        if v.Id and pred(v) then table.insert(ids,v.Id) end
    end
    return ids
end
local function atStation(part: BasePart, verb: string, ids: {any})
    if #ids > 0 then
        if near(part) then
            if verb=="collectScanner" then
                local wanted={}
                for _,id in ipairs(ids) do wanted[id]=true end
                ids=idsWhere(data and data.Scans,function(v) return v.Done and wanted[v.Id]==true and (tutorialBusy or not ctl.StaffOwnsScan or not ctl.StaffOwnsScan(data,v)) end)
            end
            if #ids>0 then action(verb,{ids=ids}) end
        else report("Cannot reach "..verb) end
        return true
    end
    return false
end
local upgradeCooldown = 0
ctl.UpgradeCount = oldStats.UpgradeCount or 0
ctl.UpgradeStatus = "ปิดระบบอัปเกรด"
local gearOrder = {"scanSlots","scanSpeed","liveSpeed","ringLight","sign","tray","safeCap"}
-- Auto budget: manual values stay intact; effective limits follow the latest cash.
local starterReserveDefault=cfg.Reserve==2500
local function budgetPlan(s:any):any
    if not cfg.AutoBudget then
        local cash=s and tonumber(s.Cash)
        local starter=starterReserveDefault and cfg.Reserve==2500 and s and (tonumber(s.Level) or 0)<=2 and cash~=nil and cash>=0
        local reserve=if starter then math.min(cfg.Reserve,math.ceil((cash or 0)*.30)) else cfg.Reserve
        return {min=cfg.MinBuy,max=cfg.MaxBuy,reserve=reserve,ready=true,starter=starter==true}
    end
    local cash=s and tonumber(s.Cash)
    if not cash or cash~=cash or cash==math.huge or cash==-math.huge then return {min=1,max=0,reserve=0,ready=false} end
    cash=math.max(0,math.floor(cash))
    local reserve=math.min(5000000,math.ceil(cash*.30))
    local max=math.max(0,math.min(5000000,math.floor(cash*.50),cash-reserve))
    return {min=1,max=max,reserve=reserve,cash=cash,ready=true}
end
ctl.BudgetPlan=budgetPlan
local function reserveFor(s:any):number
    local p=budgetPlan(s)
    return p.ready and p.reserve or math.huge
end

local function upgradePlan(s: any): (string?,any?,string)
    if not s or (s.Tutorial and s.Tutorial.Active) then return nil,nil,"รอผ่านบทสอน" end
    local budget = math.max(0,(s.Cash or 0)-reserveFor(s))
    local nextStage = s.Next
    local stageReady = cfg.AutoExpand and nextStage and not nextStage.Blocked and (s.Level or 0)>= (nextStage.Level or math.huge)
    local function gearPlan(): (string?,any?,string)
        if not cfg.AutoGear then return nil,nil,"ปิดอัปเกรดอุปกรณ์" end
        for _,id in ipairs(gearOrder) do
            local u = shopConfig.UpgradeById[id]
            if u and Hub.Flags["Gear_"..id] then
                local level = (s.Up or {})[id] or 0
                if level < shopConfig.UpgradeCap(u,s.Stage) then
                    local cost = shopConfig.UpgradePrice(u,level)
                    if cost<=budget then return "buyUp",id,u.Name.." ฿"..tostring(cost) end
                end
            end
        end
        return nil,nil,"อุปกรณ์เต็มหรือเงินไม่พอ"
    end
    if cfg.UpgradePriority=="อุปกรณ์ก่อน" then
        local verb,arg,desc=gearPlan()
        if verb then return verb,arg,desc end
    end
    if stageReady then
        if nextStage.Cost<=budget then return "upgrade",nil,nextStage.Name.." ฿"..tostring(nextStage.Cost) end
        if cfg.UpgradePriority=="ขยายร้านก่อน" then
            return nil,nil,"เก็บเงินขยายร้าน: ขาด ฿"..tostring(math.max(0,nextStage.Cost-budget))
        end
    end
    local verb,arg,desc=gearPlan()
    if verb then return verb,arg,desc end
    if cfg.AutoExpand then
        if not nextStage then return nil,nil,"ร้านขั้นสูงสุดแล้ว" end
        if nextStage.Blocked then return nil,nil,"ยังไม่ผ่านเงื่อนไขตู้โชว์" end
        if not stageReady then return nil,nil,"เลเวลยังไม่ถึง" end
        return nil,nil,"เก็บเงินขยายร้าน"
    end
    return nil,nil,desc
end
ctl.UpgradePlan = upgradePlan
local function tryUpgrade(s: any): boolean
    if not upgradeActive() then return false end
    if os.clock()<upgradeCooldown then return false end
    local verb,arg,desc=upgradePlan(s)
    ctl.UpgradeStatus=desc
    if not verb then return false end
    upgradeCooldown=os.clock()+12
    report("อัปเกรด: "..desc)
    if action(verb,arg) then
        ctl.UpgradeCount+=1
        UI:Notify({Title="อัปเกรดสำเร็จ",Text=desc,Duration=4})
        upgradeCooldown=os.clock()+5
    end
    return true
end
-- Staff and excavation, sharing the same main worker.
local extraNext,digNext,staffNext,shovelNext=0,0,0,0
local digFails=0
local digCooldown:{[Instance]:number}={}
local activeDigPrompt:ProximityPrompt?=nil
local digKeyHeld=false
ctl.DigStatus="ปิดระบบขุด";ctl.DigSuccess=0;ctl.DigAttempts=0;ctl.HireCount=0;ctl.ShovelStatus="รอข้อมูล";ctl.Boxes=0
STATE.connect(Push.OnClientEvent,function(kind,payload)
    if kind=="digChest" then ctl.Boxes+=1;ctl.DigStatus="ได้รับผลขุด / กล่อง" end
end)
local digWalkCleanup:(()->())?=nil
ctl.DigWalk={Attempts=0,Reached=0,Restored=0,Active=false}
local function stopDigInput()
    if activeDigPrompt then pcall(function() (activeDigPrompt :: ProximityPrompt):InputHoldEnd() end);activeDigPrompt=nil end
    if digKeyHeld then pcall(function() keyrelease(0x45) end);digKeyHeld=false end
end
cancelDigInput=function()
    stopDigInput()
    if digWalkCleanup then digWalkCleanup() end
end
local priorStop=ctl.Stop
ctl.Stop=function() cancelDigInput();priorStop() end
local function extraWait(t:number,digOnly:boolean?):boolean
    local deadline=os.clock()+t
    repeat
        if not extraActive() or (digOnly and not cfg.AutoDig) then stopDigInput();return false end
        task.wait(.08)
    until os.clock()>=deadline
    return true
end
local function promptPoint(pr:ProximityPrompt):Vector3?
    local a=pr.Parent
    if a and a:IsA("Attachment") then return a.WorldPosition end
    if a and a:IsA("BasePart") then return a.Position end
    return nil
end
-- DIG uses regular pathfinding and the same temporary +2 walking bonus as FARM.
local function walkExtra(point:Vector3,reach:number,onlyDig:boolean?):boolean
    local epoch=modeEpoch
    local function enabled() return extraActive() and modeEpoch==epoch and (not onlyDig or cfg.AutoDig) end
    if not enabled() then return false end
    if not onlyDig then return walkNear(point,reach,enabled,true) end
    local char=P.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not root:IsA("BasePart") or hum.Health<=0 then return false end
    ctl.DigWalk.Attempts+=1
    ctl.DigWalk.Active=true
    ctl.DigWalk.Speed=hum.WalkSpeed+2
    local originalSpeed=hum.WalkSpeed
    local cancelled=false
    local function restore()
        if cancelled then return end
        cancelled=true
        if hum.Parent then hum.WalkSpeed=originalSpeed end
        if hum.Parent and root.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
        ctl.DigWalk.Active=false
        ctl.DigWalk.Restored+=1
    end
    digWalkCleanup=restore
    local ok=walkNear(point,reach,function() return not cancelled and enabled() end,true)
    local arrived=ok and not cancelled and enabled()
    restore()
    digWalkCleanup=nil
    if arrived then ctl.DigWalk.Reached+=1 end
    return arrived
end
local function staffPlan(s:any):any
    if not s or not s.Staff or not cfg.AutoHire then return nil end
    local wages=0
    for _,v in ipairs(shopConfig.Staff) do if (s.Staff.Hired or {})[v.Id] then wages+=shopConfig.StaffWage(v,s.Stage) end end
    local budget=(s.Cash or 0)-reserveFor(s)-(s.Staff.Owed or 0)-wages*2
    for _,id in ipairs({"host","runner","seller","front","clerk"}) do
        for _,v in ipairs(shopConfig.Staff) do
            if v.Id==id and Hub.Flags["Hire_"..id] and not (s.Staff.Hired or {})[id] and (s.Stage or 0)>=(v.Stage or 1) and (s.Level or 0)>=(v.Level or 1) and budget>=shopConfig.StaffWage(v,s.Stage)*2 then return v end
        end
    end
    return nil
end
ctl.StaffPlan=staffPlan
local function staffTick(s:any):boolean
    if not cfg.AutoHire or os.clock()<staffNext then return false end
    local v=staffPlan(s);if not v then return false end
    staffNext=os.clock()+12;report("จ้างพนักงาน: "..v.Name)
    if action("hire",v.Id) then ctl.HireCount+=1;UI:Notify({Title="จ้างสำเร็จ",Text=v.Name.." • "..v.Role,Duration=4}) end
    return true
end
local function shovelPlan(s:any):(string?,string?,string)
    if not s or not s.Dig then return nil,nil,"รอข้อมูลพลั่ว" end
    local d=s.Dig;local owned=d.Own or {};local best:any=nil
    for _,v in ipairs(digConfig.Shovels) do if owned[v.Key] and (not best or v.Index>best.Index) then best=v end end
    if cfg.AutoShovelBuy then for i=#digConfig.Shovels,1,-1 do local v=digConfig.Shovels[i];if not v.Robux and v.Price>0 and not owned[v.Key] and (not best or v.Index>best.Index) and (s.Cash or 0)-v.Price>=reserveFor(s) then return "digBuy",v.Key,"ซื้อ "..v.Name end end end
    if cfg.AutoShovelEquip and best and d.Equip~=best.Key then return "digEquip",best.Key,"สวม "..best.Name end
    local equipped=d.Equip and digConfig.ByKey[d.Equip]
    if cfg.AutoShovelRepair and equipped and equipped.Repair>0 and (d.Dur or {})[equipped.Key]==0 and (s.Cash or 0)-equipped.Repair>=reserveFor(s) then return "digRepair",equipped.Key,"ซ่อม "..equipped.Name end
    return nil,nil,equipped and equipped.Name or "ยังไม่ได้ใส่พลั่ว"
end
ctl.ShovelPlan=shovelPlan
local function shovelTick(s:any):boolean
    if not cfg.AutoDig or os.clock()<shovelNext then return false end
    local verb,id,desc=shovelPlan(s);ctl.ShovelStatus=desc
    if not verb or not id then return false end
    shovelNext=os.clock()+12
    local uncle=workspace:FindFirstChild("DigUncle");local pr=uncle and uncle:FindFirstChild("UnclePrompt",true)
    if not pr or not pr:IsA("ProximityPrompt") then report("ไม่พบร้านพลั่ว");return false end
    local pt=promptPoint(pr)
    if not pt or not walkExtra(pt,pr.MaxActivationDistance,true) then report("เข้าร้านพลั่วไม่ได้");return true end
    report(desc)
    if action(verb,id) then shovelNext=os.clock()+5;UI:Notify({Title="พลั่ว",Text=desc.." สำเร็จ",Duration=4}) end
    return true
end
local function diggingGui():Instance?
    local g=P.PlayerGui:FindFirstChild("DigGui");return g and g:FindFirstChild("DigPanel",true)
end
local digClicked:{[Instance]:number}={}
local digRewardUntil=0
local function activateDigButton(button:GuiButton)
    if not cfg.AutoDig or not extraActive() or not button.Visible then return end
    if os.clock()-(digClicked[button] or -100)<.7 then return end
    digClicked[button]=os.clock()
    local signals:any={button.Activated,button.MouseButton1Click}
    for _,signal in ipairs(signals) do
        local found=false
        local listeners:any=(getconnections::any)(signal)
        for _,conn in ipairs(listeners) do
            if conn.Function then found=true;pcall(conn.Function) end
        end
        if found then return end
    end
end
local function digResultStep()
    if not cfg.AutoDig or not extraActive() then return end
    local g=P.PlayerGui:FindFirstChild("DigGui")
    local chest=g and g:FindFirstChild("DigChest",true)
    local reveal=g and g:FindFirstChild("DigReveal",true)
    if chest then
        digRewardUntil=os.clock()+35
        if chest:IsA("GuiButton") then
            for _,v in ipairs(chest:GetDescendants()) do
                if v:IsA("TextLabel") and v.Text=="แตะที่ไหนก็ได้เพื่อเปิด!" then activateDigButton(chest);break end
            end
        end
    end
    if reveal then
        digRewardUntil=os.clock()+35
        if reveal:IsA("GuiButton") then activateDigButton(reveal) end
    end
    if os.clock()<digRewardUntil then
        for _,name in ipairs({"CaseOpen","ShopCaseOpen"}) do
            local case=P.PlayerGui:FindFirstChild(name)
            if case then
                for _,v in ipairs(case:GetDescendants()) do
                    if v:IsA("TextButton") and v.Text=="เยี่ยม!" then activateDigButton(v);break end
                    if v:IsA("TextLabel") and v.Text=="เยี่ยม!" and v.Parent and v.Parent:IsA("GuiButton") then activateDigButton(v.Parent);break end
                end
            end
        end
    end
    for v in pairs(digClicked) do if not v.Parent then digClicked[v]=nil end end
end
local function resultGui():boolean
    local g=P.PlayerGui:FindFirstChild("DigGui")
    return (g~=nil and (g:FindFirstChild("DigChest",true)~=nil or g:FindFirstChild("DigReveal",true)~=nil)) or P.PlayerGui:FindFirstChild("CaseOpen")~=nil
end
-- DIG: choose a real reachable prompt and count only confirmed state updates.
local function digState(s:any):(number?,number?,string?)
    local d=s and s.Dig
    if not d or type(d.Equip)~="string" then return nil,nil,nil end
    return tonumber(d.Stats and d.Stats.Digs),tonumber(d.Dur and d.Dur[d.Equip]),d.Equip
end
local function digReady(s:any):boolean
    local n,dur,equip=digState(s)
    return n~=nil and equip~=nil and dur~=nil and (dur==-1 or dur>0)
end
local function digDelta(before:number?,after:number?):number
    if before==nil or after==nil or after<=before then return 0 end
    return after-before
end
local function selectDig()
    local folder=workspace:FindFirstChild("DigMounds")
    local ch=P.Character
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    local counts={total=0,eligible=0,rejectedGround=0,cooldown=0}
    if not folder or not ch or not rt or not rt:IsA("BasePart") then return nil,nil,nil,counts end
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances={ch,folder}
    ray.RespectCanCollide=true
    local target:ProximityPrompt?=nil
    local targetPt:Vector3?=nil
    local targetMound:Instance?=nil
    local best=math.huge
    for _,m in ipairs(folder:GetChildren()) do
        local pr=m:FindFirstChild("DigPrompt",true)
        if pr and pr:IsA("ProximityPrompt") and pr.Enabled then
            counts.total+=1
            local pt=promptPoint(pr)
            local hit=pt and workspace:Raycast(pt+Vector3.yAxis*40,-Vector3.yAxis*100,ray)
            if not pt or not hit or pt.Y-hit.Position.Y < -2 or pt.Y-hit.Position.Y > 8 then
                counts.rejectedGround+=1
            elseif (digCooldown[m] or 0)>os.clock() then
                counts.cooldown+=1
            else
                counts.eligible+=1
                local d=(pt-rt.Position).Magnitude
                if d<best then target=pr;targetPt=pt;targetMound=m;best=d end
            end
        end
    end
    return target,targetPt,targetMound,counts
end
ctl.DigQA=function(testWalk:boolean?)
    local pr,pt,m,counts=selectDig()
    local walkOK:boolean?=nil
    if testWalk and pr and pt and not cfg.AutoDig and not active() then
        walkOK=walkNearImpl(pt,pr.MaxActivationDistance,function() return STATE.alive() and not cfg.AutoDig and not active() end,true)
    end
    local n,dur,equip=digState(data)
    return {version="DIG-QA-2",counts=counts,target=m and m:GetAttribute("Id"),hold=pr and pr.HoldDuration,range=pr and pr.MaxActivationDistance,walkOK=walkOK,
        ready=digReady(data),digs=n,durability=dur,equip=equip,autoEnabled=cfg.AutoDig,
        tests={confirmed=digDelta(76,77)==1,unchanged=digDelta(76,76)==0,missing=digDelta(76,nil)==0,
        exhausted=not digReady({Dig={Equip="stone",Dur={stone=0},Stats={Digs=76}}}),
        unlimited=digReady({Dig={Equip="wood",Dur={wood=-1},Stats={Digs=76}}})}}
end
local useKeyboardNext=false
ctl.DigAdvance={Attempts=0,Reached=0,Overlap=0}
local function digAdvance(previousMound:Instance)
    if not cfg.AutoDig or not extraActive() or not digReady(data) then return end
    if shovelPlan(data) then return end
    local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if not h or h.WalkSpeed<=0 or diggingGui() then return end
    if previousMound.Parent then digCooldown[previousMound]=os.clock()+10 end
    local pr,pt,m=selectDig()
    if not pr or not pt or not m then return end
    ctl.DigAdvance.Attempts+=1
    if resultGui() then ctl.DigAdvance.Overlap+=1 end
    ctl.DigStatus="เดินไปกองดินถัดไป";report(ctl.DigStatus)
    if walkExtra(pt,pr.MaxActivationDistance,true) then
        ctl.DigAdvance.Reached+=1
    elseif cfg.AutoDig and extraActive() and m.Parent then
        digCooldown[m]=os.clock()+8
    end
end
local function digTick(s:any):boolean
    if not cfg.AutoDig or os.clock()<digNext then return false end
    if resultGui() then ctl.DigStatus="รอเปิดกล่อง / ผลขุดอัตโนมัติ";return true end
    if not digReady(data or s) then ctl.DigStatus="รอข้อมูล / พลั่วหมด";digNext=os.clock()+5;return false end
    for old in pairs(digCooldown) do if old.Parent==nil then digCooldown[old]=nil end end
    local pr,pt,m=selectDig()
    if not pr or not pt or not m then ctl.DigStatus="รอกองดินที่เข้าถึงได้";digNext=os.clock()+3;return false end
    ctl.DigStatus="เดินไปกองดิน";report(ctl.DigStatus)
    if not walkExtra(pt,pr.MaxActivationDistance,true) then
        digCooldown[m]=os.clock()+8;digNext=os.clock()+1;ctl.DigStatus="เดินไม่ถึงกองดิน";return true
    end
    local ch=P.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local current=promptPoint(pr)
    if not root or not root:IsA("BasePart") or not current or not pr.Parent or not pr.Enabled or not cfg.AutoDig or not extraActive() or not digReady(data) then return true end
    if (root.Position-current).Magnitude>pr.MaxActivationDistance-.2 then
        digCooldown[m]=os.clock()+3;digNext=os.clock()+1;ctl.DigStatus="อยู่นอกระยะขุด";return true
    end
    local before=digState(data)
    if before==nil then return true end
    ctl.DigAttempts+=1;ctl.DigStatus="กำลังขุด";report(ctl.DigStatus)
    local started=false
    local triggered=false
    local id=m:GetAttribute("Id")
    local promptConn=pr.Triggered:Connect(function() triggered=true end)
    local focus=false
    pcall(function() focus=isrbxactive() end)
    if useKeyboardNext and focus then
        digKeyHeld=pcall(function() keypress(0x45) end)
    end
    if not digKeyHeld then
        activeDigPrompt=pr
        pcall(function() pr:InputHoldBegin() end)
    end
    local holdEnd=os.clock()+math.max(.2,pr.HoldDuration)+.35
    repeat
        if ch and ch:GetAttribute("Digging")==id then started=true end
        if not cfg.AutoDig or not extraActive() or P.Character~=ch then break end
        task.wait(.08)
    until os.clock()>=holdEnd or not pr.Parent
    stopDigInput()
    promptConn:Disconnect()
    local deadline=os.clock()+15
    local success=false
    repeat
        local after=digState(data)
        local delta=digDelta(before,after)
        if delta>0 then
            ctl.DigSuccess+=delta;success=true;ctl.DigStatus="ขุดสำเร็จ";report(ctl.DigStatus);break
        end
        if ch and ch:GetAttribute("Digging")==id then started=true end
        if not STATE.alive() or not cfg.AutoDig or not extraActive() then break end
        task.wait(.15)
    until os.clock()>=deadline
    if success then
        digFails=0;useKeyboardNext=false
        digAdvance(m)
    else
        digFails+=1
        useKeyboardNext=not started and not triggered
        ctl.DigStatus=(started or triggered) and "ยังไม่พบผลจากเกม" or "ปุ่มขุดไม่เริ่มทำงาน"
        report(ctl.DigStatus)
        if m.Parent then digCooldown[m]=os.clock()+5 end
    end
    digNext=os.clock()+(success and 0 or (digFails>=2 and 8 or 2))
    if resultGui() then ctl.DigStatus="รอเกมเปิดกล่องและปิดผลขุด" end
    return true
end
local Market = loadModule(RS:WaitForChild("ShopMarket"))
local showroomNext=0
local function showroomWorth(s:any,v:any):number?
    if not v or not v.Model or not lab.Models[v.Model] then return nil end
    local ok,price=pcall(Market.price,s.Market,v.Model)
    if not ok or type(price)~="number" then price=lab.Models[v.Model].Price end
    if type(price)~="number" then return nil end
    return math.floor(price*shopConfig.CondMult(v.Condition or 60)/10+.5)*10
end
local function showroomPlan(s:any):any
    local sr=s and s.Showroom
    if not sr or not sr.Unlocked then return {status="ตู้โชว์ยังไม่ปลดล็อก"} end
    if type(sr.Groups)~="table" or type(sr.Items)~="table" or type(s.Safe)~="table" then return {status="รอข้อมูลตู้โชว์"} end
    local best:any=nil
    local safeCount=0
    for _,v in pairs(s.Safe) do
        safeCount+=1
        if v.Genuine==true and not v.Raw and not v.Lock and type(v.Id)=="string" then
            local price=showroomWorth(s,v)
            if price and price>0 and (not best or price>best.price or (price==best.price and v.Id<best.id)) then best={id=v.Id,price=price,model=v.Model} end
        end
    end
    if not best then return {status="รอพระแท้ที่ผ่านเครื่องตรวจในเซฟ"} end
    local occupied={}
    local lowest:any=nil
    for _,v in pairs(sr.Items) do
        if type(v.Slot)=="number" then
            occupied[v.Slot]=true
            if sr.Groups[v.Slot]=="main" and not v.Lock then
                local price=showroomWorth(s,v)
                if price and (not lowest or price<lowest.price or (price==lowest.price and v.Slot<lowest.slot)) then lowest={slot=v.Slot,price=price,id=v.Id} end
            end
        end
    end
    local free=0
    for i=1,sr.Slots or 0 do if sr.Groups[i]=="main" and not occupied[i] then free+=1 end end
    if free>0 then return {verb="showPut",arg={Ids={best.id},Group="main"},price=best.price,status="นำพระ ฿"..best.price.." เข้าตู้",id=best.id} end
    if lowest and best.price>lowest.price and safeCount<(s.SafeCap or 0) then
        return {verb="showTake",arg=lowest.slot,status="สลับ ฿"..lowest.price.." เป็น ฿"..best.price,price=best.price,oldPrice=lowest.price,id=lowest.id}
    end
    return {status="ตู้หลักจัดพระราคาสูงสุดแล้ว หรือเซฟเต็ม"}
end
ctl.ShowroomPlan=showroomPlan
ctl.ShowroomStatus="ปิดระบบจัดตู้โชว์"
local function showroomTick(s:any):boolean
    if not active() or not cfg.AutoShowroom or os.clock()<showroomNext then return false end
    local plan=showroomPlan(s)
    ctl.ShowroomStatus=plan.status
    if not plan.verb then showroomNext=os.clock()+5;return false end
    showroomNext=os.clock()+5
    report(plan.status)
    if action(plan.verb,plan.arg) then
        showroomNext=os.clock()+2
        ctl.ShowroomStatus="ส่งคำสั่งสำเร็จ • ตรวจข้อมูลใหม่"
    else
        showroomNext=os.clock()+10
        ctl.ShowroomStatus="เกมไม่อนุญาต • รอลองใหม่"
    end
    return true
end

local function extraTick(s:any):boolean
    if not extraActive() or not s or (s.Tutorial and s.Tutorial.Active) then return false end
    if resultGui() and cfg.AutoDig then ctl.DigStatus="รอเกมเปิดกล่องอัตโนมัติ";return true end
    if diggingGui() and cfg.AutoDig then report("รอจบมินิเกมขุด");return true end
    if os.clock()<extraNext then return false end
    if staffTick(s) then extraNext=os.clock()+2;return true end
    if shovelTick(s) then extraNext=os.clock()+2;return true end
    return digTick(s)
end
local haggleSeen={}
local haggleCustomer=nil
ctl.HaggleStatus="ปิดระบบต่อราคา"
local buyTierOrder:{[string]:number}={common=1,good=2,rare=3,vrare=4,legend=5,ancient=6}
local function buyTierAllowed(item:any):boolean
    local model=item and lab.Models[item.Model]
    local rank=model and buyTierOrder[model.Tier]
    local selected=buyTierOrder[cfg.BuyTier]
    if not rank or not selected then return false end
    if cfg.BuyTierMode=="exact" then return rank==selected end
    return cfg.BuyTierMode=="minimum" and rank>=selected
end
ctl.BuyTierAllowed=buyTierAllowed
local function buyAllowed(s:any,verdict:boolean?,price:number?,item:any):boolean
    local p=budgetPlan(s)
    return p.ready and cfg.Buy and verdict==true and buyTierAllowed(item) and price~=nil and price>=p.min and price<=p.max and (s.Cash or 0)-price>=p.reserve
end
local function hagglePlan(s:any,c:any,v:any,i:number,verdict:boolean?,attempted:boolean):number?
    if not cfg.AutoHaggle or attempted or not cfg.Buy or verdict~=true or not s.Cases or not s.Cases.Unlocked then return nil end
    if c.Intent=="cert" or c.Intent=="pickup" or (v.Stage~="post" and (v.Stage~="offer" or c.Intent~="sell")) then return nil end
    if type(c.Patience)=="number" and c.Patience<=1 then return nil end
    local price=tonumber(if v.Stage=="post" then v.PostAsk else v.Ask)
    local pct=tonumber(cfg.HagglePct)
    if not price or (pct~=5 and pct~=10 and pct~=20) then return nil end
    local allowed=false
    for _,n in ipairs(s.Cases.Haggle or {5,10,20}) do if n==pct then allowed=true end end
    if not allowed then return nil end
    local proposed=math.floor(price*(1-pct/100)/10+.5)*10
    if proposed>=price or not buyAllowed(s,verdict,proposed,v) then return nil end
    return pct
end
ctl.HagglePlan=hagglePlan

local vipRetry=0
local function vipWaiting(s:any):boolean
    if not s or not s.Cases or s.Cases.Accepting==false then return false end
    for _,v in pairs(s.Cases.Lounge or {}) do
        if (v.Kind=="vip" or v.Kind=="escalated") and (v.Left or 0)>0 then return true end
    end
    return false
end
local function leaveSeat()
    local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if h and (h.SeatPart or h.Sit) then h.Sit=false;h.Jump=true;task.wait(.4) end
end
local function admitVIP()
    if os.clock()<vipRetry then return end
    vipRetry=os.clock()+12
    report("รับลูกค้า VIP / ลูกค้าส่งต่อ")
    sit()
    local t=os.clock()
    repeat
        if data and data.Customer and data.Customer.Id then break end
        task.wait(.15)
    until not active() or os.clock()-t>8
    if data and data.Customer then report("รับลูกค้าแล้ว • นั่งตรวจพระ") end
end
local trayRetry=0
ctl.Tray={Attempts=0,Success=0,Failures=0,Status="รอถาด"}
local function takePending(s:any):boolean
    if os.clock()<trayRetry then return false end
    if not tray or not tray.Parent then ctl.Tray.Status="รอถาดโหลด";trayRetry=os.clock()+4;return false end
    local before=#(s.Pending or {})
    local carryBefore=#(s.Carry and s.Carry.Items or {})
    ctl.Tray.Attempts+=1
    report("รับถาดพระ")
    local held=prompt(tray,"TakePrompt")
    local untilAt=os.clock()+2
    repeat
        local now=data
        if now and (#(now.Pending or {})<before or #(now.Carry and now.Carry.Items or {})>carryBefore) then
            ctl.Tray.Success+=1;ctl.Tray.Status="รับถาดสำเร็จ";trayRetry=0;return true
        end
        if not held or not active() then break end
        task.wait(.15)
    until os.clock()>=untilAt
    ctl.Tray.Failures+=1;trayRetry=os.clock()+5
    ctl.Tray.Status=held and "ยังไม่ได้รับถาด • รอลองใหม่" or "ยังเข้าถึงถาดไม่ได้ • รอลองใหม่"
    report(ctl.Tray.Status)
    return true
end
local function staffReady(s:any,id:string):boolean
    if not cfg.SmartStaff then return false end
    local staff=s and s.Staff
    if not staff or not (staff.Hired or {})[id] then return false end
    if (tonumber(staff.Owed) or 0)>0 then return false end
    if id=="clerk" then return s.Clerk~=nil and s.Clerk.Active==true end
    local status=(staff.Status or {})[id]
    if type(status)~="string" or status=="" then return false end
    local lower=string.lower(status)
    for _,word in ipairs({"หยุด","พัก","ไม่ทำงาน","ไม่พอ","ค้างจ่าย","ลาออก","เลิกงาน","ปิดร้าน","ไม่ได้จ้าง","paused","inactive","unpaid","disabled","off duty"}) do
        if string.find(lower,word,1,true) then return false end
    end
    return true
end
local function staffOwnsPending(s:any):boolean
    return staffReady(s,"runner") and s.Staff.RunnerRaw==true
end
local function staffOwnsScan(s:any,v:any):boolean
    if not v or not v.Done then return false end
    if v.Kind=="cert" then return staffReady(s,"front") end
    if v.Kind=="buy" then return staffReady(s,"seller") end
    return false
end
ctl.StaffDelegation=function(s:any)
    return {Runner=staffOwnsPending(s),Front=staffReady(s,"front"),Seller=staffReady(s,"seller"),Clerk=staffReady(s,"clerk"),Host=staffReady(s,"host")}
end
ctl.StaffOwnsScan=staffOwnsScan
local function needsOwner(s:any):boolean
    -- A staffed counter is distinct from the owner queue; escalated cases use vipWaiting.
    return not (s and s.Staff and (s.Staff.Hired or {}).clerk and s.Clerk and s.Clerk.Active==true)
end
ctl.NeedsOwner=needsOwner
ctl.SeatedOwnerMode=true
ctl.SeatStatus=function() local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid");return {Seated=h~=nil and seat~=nil and h.SeatPart==seat,HasSeat=seat~=nil} end
local function tick()
    local s = data
    if not s then report("Waiting for state"); return end
    if s.Tutorial and s.Tutorial.Active then
        report("Tutorial "..tostring(s.Tutorial.Step).."/"..tostring(s.Tutorial.Total)..": "..tostring(s.Tutorial.Text))
        return
    end
    if not s.Open then
        report("ร้านปิด")
        if cfg.Open then action("setOpen",true) end
        return
    end
    if cfg.Customer and not s.Customer and vipWaiting(s) and os.clock()>=vipRetry then
        admitVIP()
        return
    end
    if cfg.Customer and s.Customer then
        -- Customer is the owner queue, distinct from Clerk.
        if not sit() then report("รอนั่งส่องพระ");return end
        if not data or not data.Customer or data.Customer.Id~=s.Customer.Id then return end
        s=data
        local c=s.Customer
        if haggleCustomer~=c.Id then haggleCustomer=c.Id;table.clear(haggleSeen) end
        for i,v in ipairs(c.Items or {}) do
            if v.Stage == "offer" or v.Stage == "return" or v.Stage == "post" then
                local intent = c.Intent
                local verdict: boolean?, reason: string = nil,"ปิดระบบแยกพระ"
                if cfg.Eye then verdict,reason = classify(v) end
                local word = if verdict==nil then "ไม่แน่ใจ" elseif verdict then "แท้" else "เก๊"
                ctl.LastVerdict = word
                ctl.LastReason = reason
                if verdict==nil then ctl.Unknown+=1 elseif verdict then ctl.Real+=1 else ctl.Fake+=1 end
                local model = lab.Models[v.Model]
                local know = (s.Know or {})[v.Model] or 0
                local bookNeed = model and shopConfig.BookNeed(model) or math.huge
                local canSelf = cfg.Self and verdict~=nil and know>=bookNeed and ctl.SelfWrong==0
                local verb = nil
                local ask = if v.Stage=="post" then v.PostAsk else v.Ask
                local price = tonumber(ask)
                local affordable = buyAllowed(s,verdict,price,v)
                local haggleKey=tostring(v.Id or i)
                local discount=hagglePlan(s,c,v,i,verdict,haggleSeen[haggleKey]==true)
                if v.Stage == "return" then
                    if not cfg.Cert then report("รอเปิดระบบคืนใบเซอร์"); return end
                    verb="handBack"
                elseif v.Stage == "offer" and intent ~= "sell" then
                    if canSelf then verb="self" elseif cfg.Scan then verb="machine" else report("รอเปิดระบบเครื่องตรวจ"); return end
                elseif discount then verb="haggle"
                elseif affordable then verb=if v.Stage=="post" then "buyPost" else "buy"
                else verb="pass" end
                print("[Kuwerty Eye]",v.Model,word,reason,"book",know,bookNeed,"->",verb)
                report("Inspect "..tostring(v.Model).." | "..word.." -> "..verb)
                Look:FireServer(i)
                local t = os.clock()
                if not waitFor(cfg.FastLook and 3.1 or 3.25) then return end
                local now = data and data.Customer
                if not now or now.Id~=c.Id or not now.Items[i] or now.Items[i].Stage~=v.Stage then return end
                local args: any = {i=i,dt=os.clock()-t}
                local currentItem=now.Items[i]
                if verb=="haggle" then
                    local pct=hagglePlan(data,now,currentItem,i,verdict,haggleSeen[haggleKey]==true)
                    if not pct then return end
                    haggleSeen[haggleKey]=true
                    args={i=i,pct=pct}
                    ctl.HaggleStatus="เสนอส่วนลด "..pct.."%"
                    local success=action("haggle",args)
                    ctl.HaggleStatus=success and "ส่งข้อเสนอแล้ว • ตรวจราคาล่าสุด" or "ข้อเสนอไม่สำเร็จ • ไม่ต่อซ้ำ"
                    return
                elseif verb=="buy" or verb=="buyPost" then
                    local currentPrice=tonumber(if currentItem.Stage=="post" then currentItem.PostAsk else currentItem.Ask)
                    if not buyAllowed(data,verdict,currentPrice,currentItem) then return end
                end
                if verb=="self" then args.v=verdict end
                local ok = action(verb,args)
                if not ok and verb=="self" and cfg.Scan and active() then
                    local latest = data and data.Customer
                    if latest and latest.Id==c.Id and latest.Items[i] and latest.Items[i].Stage=="offer" then
                        action("machine",{i=i,dt=os.clock()-t})
                    end
                end
                return
            end
        end
        local done=true
        for _,v in pairs(c.Items or {}) do if v.Stage~="done" then done=false;break end end
        if done then report("Customer finished");action("dismiss");return end
    end
    local carry = s.Carry and s.Carry.Items or {}
    local raw = idsWhere(carry,function(v) return not v.Done end)
    local ready = idsWhere(s.Scans,function(v) return v.Done and not staffOwnsScan(s,v) end)
    local cert = idsWhere(carry,function(v) return v.Done and v.Kind=="cert" end)
    local sell = idsWhere(carry,function(v)
        return cfg.Sell and v.Done and v.Kind=="buy" and v.Genuine==true and not v.Lock and not rare(v)
    end)
    local store = idsWhere(carry,function(v)
        return v.Done and v.Kind=="buy" and (v.Genuine~=true or not cfg.Sell or rare(v)) and not v.Lock
    end)
    if shelf and cfg.Cert and #cert > 0 then report("Return shelf"); atStation(shelf,"toShelf",cert); return end
    if live and #sell > 0 then report("List live"); atStation(live,"listLive",sell); return end
    if safe and cfg.Store and #store > 0 and #(s.Safe or {}) < (s.SafeCap or 20) then report("Store scanned items"); atStation(safe,"toSafe",store); return end
    if scanner and cfg.Scan and #raw > 0 and #(s.Scans or {}) < (s.Slots or 1) then report("Load scanner"); atStation(scanner,"loadScanner",raw); return end
    if scanner and cfg.Scan and #ready > 0 and #carry < (s.CarryMax or 6) then report("Collect scanner"); atStation(scanner,"collectScanner",ready); return end
    if cfg.Scan and not staffOwnsPending(s) and #(s.Pending or {}) > 0 and #carry < (s.CarryMax or 6) then if takePending(s) then return end end
    if #carry >= (s.CarryMax or 6) then report("Carry full; pause for manual review"); return end
    if showroomTick(data or s) then return end
    if cfg.Customer then
        if not sit() then report("รอเข้าถึงเก้าอี้ส่องพระ");return end
        if vipWaiting(s) then report("นั่งรอลูกค้า VIP")
        elseif s.Customer then report("นั่งรอลูกค้า / ผลตรวจ")
        elseif #(s.Scans or {})>0 then report("นั่งรอผลเครื่องตรวจ "..tostring(#s.Scans).." องค์")
        elseif #carry>0 then report("นั่งรอช่องว่างสำหรับพระที่ถือ")
        else report("นั่งรอส่องพระ • พนักงานทำงานของตนเอง") end
    else report("หยุดรับลูกค้า") end
end
-- Single worker. Watchdog observes it without duplicating in-flight requests.
local watchdog:any={Checks=0,Restarts=0,Recoveries=0,LastBeat=os.clock(),BusySince=0,Status="พร้อม",Stale=false}
ctl.Watchdog=watchdog
local worker:thread?=nil
local recoveryPending=false
local recoveryEpoch=-1
local recoveryMode=""
local lastMode=""
local tutorialNext=0
ctl.TutorialAuto={Attempts=0,Accepted=0,Last=""}
local function tutorialAction(verb:string,arg:any?):boolean
    if not tutorialActive() or not active() then return false end
    ctl.TutorialAuto.Attempts+=1;ctl.TutorialAuto.Last=verb
    local ok=action(verb,arg)
    if ok then ctl.TutorialAuto.Accepted+=1 end
    return ok
end
local function tutorialTick(s:any)
    if not active() or os.clock()<tutorialNext then return end
    tutorialNext=os.clock()+2
    local t=s.Tutorial
    local step=tonumber(t.Step)
    local button=t.Button
    local carry=s.Carry and s.Carry.Items or {}
    local customer=s.Customer
    local item=customer and customer.Items and customer.Items[1]
    if step==1 then
        ctl.TutorialAuto.Last="sit";sit();return
    end
    if step==2 and item and item.Stage~="done" then
        Look:FireServer(1);tutorialAction("tutorialInspect",1);return
    end
    if (step==3 or step==4) and item and item.Stage~="done" then
        if button=="สมุด" then
            Look:FireServer(1);tutorialAction("tutorialBook");return
        end
        local verb=if step==3 and button=="รับเช่า" then "buy" elseif step==4 and button=="ไม่เอา" then "pass" else nil
        if verb then
            local id=customer.Id;Look:FireServer(1);local started=os.clock()
            if not waitFor(3.3) then return end
            local now=data
            if now and now.Tutorial and now.Tutorial.Step==step and now.Tutorial.Button==button and now.Customer and now.Customer.Id==id then
                tutorialAction(verb,{i=1,dt=os.clock()-started})
            end
        end
        return
    end
    if step==5 or step==6 or step==7 then
        if step==6 and s.Staff and not (s.Staff.Hired or {}).host then
            for _,v in ipairs(shopConfig.Staff) do
                if v.Id=="host" and (s.Level or 0)>=(v.Level or 1) and (s.Stage or 0)>=(v.Stage or 1) and (s.Cash or 0)>=shopConfig.StaffWage(v,s.Stage)*2 then
                    tutorialAction("hire","host");return
                end
            end
            ctl.TutorialAuto.Last="waitHost";return
        end
        local raw=idsWhere(carry,function(v)return not v.Done end)
        local ready=idsWhere(s.Scans,function(v)return v.Done end)
        local sell=idsWhere(carry,function(v)return v.Done and v.Kind=="buy" and v.Genuine==true end)
        local cert=idsWhere(carry,function(v)return v.Done and v.Kind=="cert" end)
        if step==7 and shelf and #cert>0 then ctl.TutorialAuto.Last="toShelf";atStation(shelf,"toShelf",cert);return end
        if step==6 and live and #sell>0 then ctl.TutorialAuto.Last="listLive";atStation(live,"listLive",sell);return end
        if scanner and #raw>0 and #(s.Scans or {})<(s.Slots or 1) then ctl.TutorialAuto.Last="loadScanner";atStation(scanner,"loadScanner",raw);return end
        if scanner and #ready>0 then ctl.TutorialAuto.Last="collectScanner";atStation(scanner,"collectScanner",ready);return end
        if tray and #(s.Pending or {})>0 and #carry<(s.CarryMax or 6) then ctl.TutorialAuto.Last="TakePrompt";takePending(s);return end
        if step<7 then return end
        if not sit() then return end
        if not item or item.Stage=="done" then return end
        local verb=if button=="ส่งคืน" and item.Stage=="return" then "handBack" elseif item.Stage=="offer" and customer.Intent~="sell" then "machine" else nil
        if verb then
            Look:FireServer(1);local started=os.clock()
            if not waitFor(3.3) then return end
            local now=data
            if now and now.Tutorial and now.Tutorial.Step==7 and now.Customer and now.Customer.Id==customer.Id then tutorialAction(verb,{i=1,dt=os.clock()-started}) end
        end
    end
end
local function startWorker()
    worker=task.spawn(function()
        local waiting=false
        watchdog.LastBeat=os.clock()
        while STATE.alive() do
            watchdog.LastBeat=os.clock()
            refreshShop()
            ctl.ShopReady=shopReady;ctl.TutorialActive=tutorialActive();ctl.NewPlayerSupport=true
            if not data or tutorialActive() or not shopReady then
                waiting=true
                if not data then report("รอโหลดข้อมูลผู้เล่น")
                elseif tutorialActive() then local t=data.Tutorial;report("บทสอน "..tostring(t.Step).."/"..tostring(t.Total).." | "..tostring(t.Text))
                    if tutorialCanRun() then
                        tutorialRunEpoch=tutorialEpoch
                        tutorialBusy=true
                        local ok,err=pcall(tutorialTick,data)
                        tutorialBusy=false
                        if not ok then ctl.LastError=tostring(err);task.wait(2) end
                    end
                else report("รอร้านและอุปกรณ์โหลด") end
            elseif waiting then
                waiting=false;report(paused and "พักระบบ • F8 เล่นต่อ" or (running and "กำลังทำงาน" or "พร้อมใช้งาน"))
            end
            if readyToPlay() and (active() or upgradeActive() or extraActive()) then
                watchdog.BusySince=os.clock()
                local ok, err = pcall(function()
                    if active() and returnShopStep() then return end
                    if active() and data and cfg.Customer and (data.Customer or vipWaiting(data)) then tick();return end
                    if extraActive() and data and extraTick(data) then return end
                    if upgradeActive() and data and tryUpgrade(data) then return end
                    if active() then tick() end
                end)
                watchdog.BusySince=0
                if not ok then ctl.LastError = tostring(err);stopDigInput();warn("[Kuwerty Auto]",err);task.wait(3) end
            end
            watchdog.LastBeat=os.clock()
            if recoveryPending then
                recoveryPending=false
                if modeEpoch==recoveryEpoch and ((recoveryMode=="DIG" and cfg.AutoDig and not running) or (recoveryMode=="FARM" and running and not cfg.AutoDig)) then
                    ctl.SetPaused(false);watchdog.Recoveries+=1
                end
            end
            task.wait(cfg.FastLook and 0.2 or 0.6)
        end
    end)
end
local function workSignature(s:any): (string,boolean)
    if not s then return "no-state",false end
    local parts={tostring(s.Open),"staff:"..tostring(staffOwnsPending(s))..":"..tostring(staffReady(s,"front"))..":"..tostring(staffReady(s,"seller"))}
    local actionable=not s.Open or vipWaiting(s)
    if cfg.Customer then
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        if not h or h.SeatPart~=seat then actionable=true end
    end
    if s.Customer then
        table.insert(parts,tostring(s.Customer.Id))
        for _,v in pairs(s.Customer.Items or {}) do
            table.insert(parts,tostring(v.Id or v.Model)..":"..tostring(v.Stage))
            if v.Stage=="offer" or v.Stage=="return" or v.Stage=="post" then actionable=true end
        end
    end
    for _,v in pairs(s.Scans or {}) do
        table.insert(parts,"scan:"..tostring(v.Id)..":"..tostring(v.Done))
        if v.Done and not staffOwnsScan(s,v) and cfg.Scan then actionable=true end
    end
    for _,v in pairs(s.Carry and s.Carry.Items or {}) do
        table.insert(parts,"carry:"..tostring(v.Id)..":"..tostring(v.Done))
        actionable=true
    end
    for _,v in pairs(s.Pending or {}) do
        table.insert(parts,"pending:"..tostring(v.Id))
        if cfg.Scan and not staffOwnsPending(s) then actionable=true end
    end
    table.sort(parts)
    return table.concat(parts,"|"),actionable
end
ctl.WatchdogPlan=workSignature
local function digSignature(s:any):(string,boolean,string)
    if not s or not s.Dig then return "no-state",false,"รอข้อมูลขุด" end
    local n,dur,equip=digState(s)
    local verb=shovelPlan(s)
    local reward=resultGui()
    local panel=diggingGui()~=nil
    local signature=table.concat({tostring(n),tostring(dur),tostring(equip),tostring(reward),tostring(panel)}, "|")
    if reward then return signature,true,"รอเปิด / ปิดผลขุด" end
    if panel then return signature,true,"รอผลมินิเกมขุด" end
    if verb then return signature,true,"จัดการพลั่ว" end
    if not digReady(s) then return signature,false,"รอพลั่วพร้อม" end
    local pr=selectDig()
    if not pr then return signature,false,"รอกองดินที่เข้าถึงได้" end
    return signature,true,"ขุดต่อเนื่อง"
end
ctl.DigWatchdogPlan=digSignature
local lastSignature=""
local lastProgress=os.clock()
startWorker()
task.spawn(function()
    local nextHello=0
    while STATE.alive() do
        if not helloPending and not remotePending and os.clock()>=nextHello and (not data or os.clock()-lastStateAt>45) then
            nextHello=os.clock()+8;helloPending=true
            task.spawn(function()
                pcall(function() Act:InvokeServer("hello") end)
                helloPending=false
            end)
        end
        task.wait(1)
    end
end)
task.spawn(function()
    while STATE.alive() do
        task.wait(5)
        if not STATE.alive() then break end
        watchdog.Checks+=1
        local now=os.clock()
        local mode=if cfg.AutoDig then "DIG" elseif running then "FARM" else "OFF"
        watchdog.Mode=mode
        if mode~=lastMode then lastMode=mode;lastSignature="";lastProgress=now end
        if not readyToPlay() then
            lastProgress=now;lastSignature="";watchdog.Stale=false
            watchdog.Status=if tutorialActive() then "รอผ่านบทสอน" else "รอข้อมูล / ร้าน"
            continue
        end
        if mode=="OFF" or (paused and not recoveryPending) then
            lastProgress=now
            watchdog.Status="หยุด / พัก"
            watchdog.Stale=false
            continue
        end
        if worker and coroutine.status(worker)=="dead" and not remotePending then
            watchdog.Restarts+=1
            watchdog.Status="เริ่มลูปใหม่หลังลูปเดิมจบ"
            startWorker()
        elseif watchdog.BusySince>0 and now-watchdog.BusySince>(mode=="DIG" and 50 or 45) then
            watchdog.Stale=true
            if remotePending then
                watchdog.Status="รอเซิร์ฟเวอร์ตอบ • ไม่ส่งคำสั่งซ้ำ"
            elseif not recoveryPending then
                recoveryPending=true
                recoveryMode=mode
                if walkCleanup then walkCleanup() end
                ctl.SetPaused(true)
                recoveryEpoch=modeEpoch
                watchdog.Status="หยุดการเดิน / ขุด • รอลูปเดิมคืนการควบคุม"
            end
        else
            local signature,work,detail
            if mode=="DIG" then signature,work,detail=digSignature(data)
            else signature,work=workSignature(data);detail="มีงาน • ลูปทำงาน"
                if returnPending and seat then
                    local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
                    signature="return:"..tostring(rt and rt:IsA("BasePart") and math.floor((rt.Position-seat.Position).Magnitude/4) or -1)
                    work=true;detail="ตรวจการเดินกลับร้าน"
                end
            end
            if signature~=lastSignature then lastSignature=signature;lastProgress=now end
            watchdog.Stale=work and now-lastProgress>30
            if watchdog.Stale then
                watchdog.Status="มีงานค้าง • ตรวจซ้ำตามลูป"
                if mode=="DIG" and watchdog.BusySince==0 and not remotePending and not resultGui() and not diggingGui() then
                    -- Retry selection, not an unconfirmed server-side action.
                    digNext=0
                    lastProgress=now
                    watchdog.Recoveries+=1
                end
            elseif work then watchdog.Status=detail
            else watchdog.Status=mode=="DIG" and detail or "รอตามปกติ" end
        end
    end
end)
local Farm = UI:Tab("FARM")
local Main = Farm:Section("ระบบเล่นอัตโนมัติ")
farmToggle=Main:Toggle({Name="เล่นอัตโนมัติ",Default=running,Callback=setFarm})
newPlayerToggle=Main:Toggle({Name="ช่วยผู้เล่นใหม่อัตโนมัติ",Default=cfg.AutoNewPlayer,Callback=setNewPlayer})
smartStaffToggle=Main:Toggle({Name="แบ่งงานพนักงานอัตโนมัติ",Default=cfg.SmartStaff,Callback=setSmartStaff})
local function flag(section: any, name: string, desc: string, key: string)
    featureToggles[key]=section:Toggle({Name=name,Default=Hub.Flags[key],Callback=function(v: boolean) Hub.Flags[key]=v end})
end
local Trade = UI:Tab("TRADE")
local T = Trade:Section("รับเช่าและปล่อยเช่า")
local buyTierLabels={"Common","Good","Rare","Very Rare","Legend","Ancient"}
local buyTierKeys={Common="common",Good="good",Rare="rare",["Very Rare"]="vrare",Legend="legend",Ancient="ancient"}
local defaultBuyTier="Common"
for label,key in pairs(buyTierKeys) do if key==cfg.BuyTier then defaultBuyTier=label end end
if not buyTierOrder[cfg.BuyTier] then cfg.BuyTier="common" end
if cfg.BuyTierMode~="exact" then cfg.BuyTierMode="minimum" end
T:Dropdown({Name="ระดับพระที่จะรับซื้อ",Options=buyTierLabels,Default=defaultBuyTier,Callback=function(v:string)
    if buyTierKeys[v] then cfg.BuyTier=buyTierKeys[v] end
end})
T:Dropdown({Name="เงื่อนไขระดับรับซื้อ",Options={"ระดับที่เลือกขึ้นไป","เฉพาะระดับที่เลือก"},Default=cfg.BuyTierMode=="exact" and "เฉพาะระดับที่เลือก" or "ระดับที่เลือกขึ้นไป",Callback=function(v:string)
    if v=="เฉพาะระดับที่เลือก" then cfg.BuyTierMode="exact" elseif v=="ระดับที่เลือกขึ้นไป" then cfg.BuyTierMode="minimum" end
end})
local budgetSliders={}
local function manualBudget(key:string,v:number)
    if not cfg.AutoBudget then if key=="Reserve" then starterReserveDefault=false end;cfg[key]=math.clamp(math.floor(v),key=="Reserve" and 0 or 1,5000000) end
end
budgetSliders.MinBuy=T:Slider({Name="ราคาซื้อขั้นต่ำ",Min=1,Max=5000000,Step=1,Default=cfg.MinBuy,Suffix=" ฿",Callback=function(v:number) manualBudget("MinBuy",v) end})
budgetSliders.MaxBuy=T:Slider({Name="ราคาซื้อสูงสุด",Min=1,Max=5000000,Step=1,Default=cfg.MaxBuy,Suffix=" ฿",Callback=function(v:number) manualBudget("MaxBuy",v) end})
budgetSliders.Reserve=T:Slider({Name="เงินสำรองขั้นต่ำ",Min=0,Max=5000000,Step=1,Default=cfg.Reserve,Suffix=" ฿",Callback=function(v:number) manualBudget("Reserve",v) end})
local function syncBudget()
    local p=budgetPlan(data)
    if not p.ready then return end
    local vals={MinBuy=p.min,MaxBuy=math.max(1,p.max),Reserve=p.reserve}
    for k,v in pairs(vals) do local slider=budgetSliders[k];if slider:Get()~=v then slider:Set(v,true) end end
end
ctl.BudgetSliders=budgetSliders
T:Dropdown({Name="รูปแบบงบซื้อ",Options={"กำหนดเอง","คำนวณตามยอดเงิน"},Default=cfg.AutoBudget and "คำนวณตามยอดเงิน" or "กำหนดเอง",Callback=function(v:string) cfg.AutoBudget=v=="คำนวณตามยอดเงิน";syncBudget() end})
task.spawn(function()
    while STATE.alive() do
        if cfg.AutoBudget then pcall(syncBudget) end
        task.wait(.5)
    end
end)
local Upgrade = UI:Tab("UPGRADE")
local U = Upgrade:Section("อัปเกรดอัตโนมัติ")
flag(U,"ขยายร้านอัตโนมัติ","ตรวจเงิน เลเวล และเงื่อนไขตู้โชว์","AutoExpand")
gearToggle=U:Toggle({Name="อัปเกรดอุปกรณ์อัตโนมัติ",Default=cfg.AutoGear,Callback=setGear})
U:Dropdown({Name="ลำดับความสำคัญ",Options={"ขยายร้านก่อน","อุปกรณ์ก่อน"},Default=cfg.UpgradePriority,Callback=function(v: string) cfg.UpgradePriority=v end})
local Dig=UI:Tab("DIG")
local D=Dig:Section("ขุดพระและเปิดกล่อง")
digToggle=D:Toggle({Name="ขุดพระอัตโนมัติ",Default=cfg.AutoDig,Callback=setDig})
task.spawn(function()
    while STATE.alive() do
        local ok,err=pcall(digResultStep)
        if not ok then ctl.LastError=tostring(err) end
        task.wait(.25)
    end
end)
local Staff=UI:Tab("STAFF")
local ST=Staff:Section("ระบบจ้างพนักงาน")
flag(ST,"จ้างพนักงานอัตโนมัติ","ตรวจเลเวลและเงินสำรองก่อนจ้าง","AutoHire")
local SJ=Staff:Section("เลือกพนักงาน")
flag(SJ,"น้องแพร • คนไลฟ์","ดูแลการไลฟ์ขายพระ","Hire_host")
flag(SJ,"น้องต้น • คนยกถาด","ปลดล็อกร้านระดับ 2","Hire_runner")
flag(SJ,"เจ๊แต๋ว • ผู้ช่วยไลฟ์","ปลดล็อกร้านระดับ 2","Hire_seller")
flag(SJ,"น้องมิว • เด็กหน้าร้าน","ปลดล็อกร้านระดับ 3","Hire_front")
flag(SJ,"น้องเมย์ • ลูกน้องหน้าร้าน","ปลดล็อกร้านระดับ 3","Hire_clerk")
-- MISC: Anti-AFK + Amulet Eye (real/fake labels + highlight). Own function scope: main chunk is near the 200-local limit.
xpcall(function()
    local VirtualUser=game:GetService("VirtualUser")
    local CoreGui=game:GetService("CoreGui")
    local Misc=UI:Tab("MISC")
    local MS=Misc:Section("ระบบเสริม")
    MS:Toggle({Name="Anti-AFK (กันหลุดเมื่อไม่ขยับ)",Default=cfg.AntiAFK,Callback=function(v:boolean) cfg.AntiAFK=v end})
    local windowToggle:any=nil
    local eyeSetWindow:any=nil
    windowToggle=MS:Toggle({Name="หน้าต่างมองพระ LIVE (กด F7 เปิด/ปิด)",Default=cfg.EyeWindow,Callback=function(v:boolean) if eyeSetWindow then eyeSetWindow(v,true) else cfg.EyeWindow=v end end})
    MS:Toggle({Name="ไฮไลท์พระในฉาก (เก๊=แดง แท้=เขียว)",Default=cfg.EyeHighlight,Callback=function(v:boolean) cfg.EyeHighlight=v end})

    -- ===== Anti-AFK =====
    local function nudge()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0,0))
        end)
    end
    STATE.connect(P.Idled,function() if cfg.AntiAFK then nudge() end end)
    task.spawn(function()
        while STATE.alive() do
            task.wait(50) -- backup nudge in case Idled does not fire
            if cfg.AntiAFK then nudge() end
        end
    end)

    -- ===== Amulet Eye : live window (drag / collapse / close) =====
    local TIER_TH={common="ธรรมดา",good="ดี",rare="หายาก",vrare="หายากมาก",legend="ตำนาน",ancient="โบราณ"}
    local TIER_COL={
        common=Color3.fromRGB(190,190,200),good=Color3.fromRGB(110,236,179),rare=Color3.fromRGB(80,160,255),
        vrare=Color3.fromRGB(190,100,255),legend=Color3.fromRGB(255,198,109),ancient=Color3.fromRGB(255,120,90)}
    local COL_FAKE,COL_REAL,COL_UNK=Color3.fromRGB(255,90,90),Color3.fromRGB(110,236,179),Color3.fromRGB(255,198,109)
    local C={bg=Color3.fromRGB(22,14,39),surface=Color3.fromRGB(39,28,62),purple=Color3.fromRGB(177,91,255),
        cyan=Color3.fromRGB(66,220,255),white=Color3.fromRGB(247,239,255),muted=Color3.fromRGB(179,166,204)}
    local function hex(c:Color3):string
        return string.format("#%02x%02x%02x",math.floor(c.R*255+.5),math.floor(c.G*255+.5),math.floor(c.B*255+.5))
    end
    local function esc(s:any):string
        return (tostring(s):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"))
    end
    local function modelName(id:any):string
        local m=lab.Models[id]
        if m then
            for _,k in ipairs({"Name","Title","ThName","Label","DisplayName"}) do
                if type(m[k])=="string" and m[k]~="" then return m[k] end
            end
        end
        return tostring(id)
    end
    local function verdictOf(v:any):(string,Color3,string)
        local ok,verdict,reason=pcall(classify,v)
        if not ok then return "ไม่แน่ใจ",COL_UNK,"ตรวจไม่ได้" end
        if verdict==nil then return "ไม่แน่ใจ",COL_UNK,tostring(reason) end
        if verdict then return "พระแท้",COL_REAL,tostring(reason) end
        return "พระปลอม",COL_FAKE,tostring(reason)
    end
    local function refPrice(s:any,v:any):string
        local ok,p=pcall(function() return showroomWorth(s,v) end)
        if ok and type(p)=="number" then return "฿"..string.format("%.0f",p) end
        return "฿—"
    end
    local function mk(class:string,parent:any,props:any):any
        local o=Instance.new(class)
        for k,v in pairs(props or {}) do (o::any)[k]=v end
        o.Parent=parent
        return o
    end
    local function round(o:any,n:number) mk("UICorner",o,{CornerRadius=UDim.new(0,n)}) end

    local host:any=nil
    pcall(function() if gethui then host=gethui() end end)
    host=host or CoreGui
    pcall(function() local o=host:FindFirstChild("KuwertyEye");if o then o:Destroy() end end)
    local gui=mk("ScreenGui",nil,{Name="KuwertyEye",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=50})
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
    gui.Parent=host
    local worldFolder=mk("Folder",gui,{Name="World"})

    local panel=mk("Frame",gui,{Name="EyePanel",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,110),
        Size=UDim2.fromOffset(290,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=C.bg,BackgroundTransparency=.04,
        Visible=cfg.EyeWindow==true,Active=true})
    round(panel,14)
    mk("UIStroke",panel,{Color=C.purple,Thickness=1.5,Transparency=.2})
    mk("UIListLayout",panel,{SortOrder=Enum.SortOrder.LayoutOrder})
    local header=mk("Frame",panel,{Name="Header",Size=UDim2.new(1,0,0,40),BackgroundColor3=C.surface,LayoutOrder=1})
    round(header,14)
    mk("TextLabel",header,{BackgroundTransparency=1,Position=UDim2.fromOffset(14,0),Size=UDim2.new(1,-90,1,0),
        Text="KUWERTY | มองพระ LIVE",Font=Enum.Font.SourceSansBold,TextSize=18,TextColor3=C.white,TextXAlignment=Enum.TextXAlignment.Left})
    local minBtn=mk("TextButton",header,{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-46,.5,0),Size=UDim2.fromOffset(30,28),
        BackgroundColor3=C.bg,Text="−",Font=Enum.Font.SourceSansBold,TextSize=22,TextColor3=C.cyan,AutoButtonColor=true})
    round(minBtn,8)
    local closeBtn=mk("TextButton",header,{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-10,.5,0),Size=UDim2.fromOffset(30,28),
        BackgroundColor3=C.bg,Text="×",Font=Enum.Font.SourceSansBold,TextSize=22,TextColor3=COL_FAKE,AutoButtonColor=true})
    round(closeBtn,8)

    local body=mk("Frame",panel,{Name="Body",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=2})
    mk("UIPadding",body,{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
    mk("UIListLayout",body,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
    local statusLbl=mk("TextLabel",body,{LayoutOrder=1,BackgroundTransparency=1,Size=UDim2.new(1,0,0,22),Text="● รอลูกค้า",
        Font=Enum.Font.SourceSansBold,TextSize=17,TextColor3=C.muted,TextXAlignment=Enum.TextXAlignment.Left})
    local sumRow=mk("Frame",body,{LayoutOrder=2,BackgroundTransparency=1,Size=UDim2.new(1,0,0,54)})
    mk("UIGridLayout",sumRow,{CellSize=UDim2.new(1/3,-6,1,0),CellPadding=UDim2.fromOffset(8,0),SortOrder=Enum.SortOrder.LayoutOrder})
    local function tile(order:number):any
        local t=mk("TextLabel",sumRow,{LayoutOrder=order,BackgroundColor3=C.surface,RichText=true,Text="",Font=Enum.Font.SourceSans,
            TextSize=15,TextColor3=C.white})
        round(t,10)
        return t
    end
    local tileReal,tileFake,tileUnk=tile(1),tile(2),tile(3)
    local function setTile(t:any,label:string,n:number,col:Color3)
        t.Text=string.format("<font size=\"13\" color=\"%s\">%s</font>\n<font size=\"24\" color=\"%s\"><b>%d</b></font>",hex(C.muted),label,hex(col),n)
    end
    local list=mk("ScrollingFrame",body,{LayoutOrder=3,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),BorderSizePixel=0,
        ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y})
    mk("UIListLayout",list,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
    local totalLbl=mk("TextLabel",body,{LayoutOrder=4,BackgroundTransparency=1,Size=UDim2.new(1,0,0,18),Text="",
        Font=Enum.Font.SourceSans,TextSize=14,TextColor3=C.muted,TextXAlignment=Enum.TextXAlignment.Left})

    local function makeRow(i:number,s:any,v:any)
        local word,col,reason=verdictOf(v)
        local m=lab.Models[v.Model]
        local tier=m and m.Tier or "common"
        local tcol=TIER_COL[tier] or COL_UNK
        local row=mk("TextLabel",list,{LayoutOrder=i,Size=UDim2.new(1,-8,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=C.surface,
            RichText=true,TextWrapped=true,Font=Enum.Font.SourceSans,TextSize=16,TextColor3=C.white,TextXAlignment=Enum.TextXAlignment.Left,
            Text=string.format("<font color=\"%s\"><b>#%d %s • อ้างอิง %s</b></font>\n<b>%s</b>\n<font color=\"%s\">%s</font> • %s",
                hex(col),i,word,refPrice(s,v),esc(modelName(v.Model)),hex(tcol),TIER_TH[tier] or esc(tier),esc(reason))})
        round(row,10)
        mk("UIPadding",row,{PaddingTop=UDim.new(0,7),PaddingBottom=UDim.new(0,7),PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,8)})
        mk("Frame",row,{Size=UDim2.new(0,4,1,-12),Position=UDim2.fromOffset(5,6),BackgroundColor3=col,BorderSizePixel=0})
        return word,col
    end

    -- Dragging (mouse + touch) by the header
    local dragging,dragStart,startPos=false,Vector2.zero,panel.Position
    header.InputBegan:Connect(function(input:InputObject)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            dragging=true;dragStart=Vector2.new(input.Position.X,input.Position.Y);startPos=panel.Position
            input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end)
        end
    end)
    STATE.connect(UIS.InputChanged,function(input:InputObject)
        if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
            local d=Vector2.new(input.Position.X,input.Position.Y)-dragStart
            panel.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
        end
    end)
    local collapsed=false
    minBtn.Activated:Connect(function()
        collapsed=not collapsed
        body.Visible=not collapsed
        minBtn.Text=collapsed and "+" or "−"
    end)
    local function setWindow(v:boolean,fromToggle:boolean?)
        cfg.EyeWindow=v
        panel.Visible=v
        if not fromToggle and windowToggle then pcall(function() windowToggle:Set(v,true) end) end
    end
    closeBtn.Activated:Connect(function() setWindow(false) end)
    STATE.connect(UIS.InputBegan,function(input:InputObject,gp:boolean)
        if not gp and input.KeyCode==Enum.KeyCode.F7 then setWindow(not cfg.EyeWindow) end
    end)
    eyeSetWindow=setWindow

    -- Best-effort world highlight: find an Instance under the shop scene tagged with the item id.
    local function findWorld(v:any):any
        if v.Id==nil then return nil end
        local id=tostring(v.Id)
        local root=plot or workspace
        for _,d in ipairs(root:GetDescendants()) do
            if d:IsA("Model") or d:IsA("BasePart") then
                if d.Name==id or tostring(d:GetAttribute("ItemId"))==id or tostring(d:GetAttribute("Id"))==id then return d end
            end
        end
        return nil
    end
    local marks:any={}
    local function clearMarks()
        for _,m in pairs(marks) do pcall(function() m.hl:Destroy() end);pcall(function() m.bb:Destroy() end) end
        table.clear(marks)
    end
    local function ensureMark(i:number,v:any,word:string,col:Color3)
        local key=tostring(v.Id or i)
        local m=marks[key]
        if m and m.target and m.target:IsDescendantOf(workspace) then return end
        if m then pcall(function() m.hl:Destroy() end);pcall(function() m.bb:Destroy() end);marks[key]=nil end
        local target=findWorld(v)
        if not target then return end
        local hl=mk("Highlight",worldFolder,{Adornee=target,FillColor=col,OutlineColor=col,FillTransparency=.45,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop})
        local bb=mk("BillboardGui",worldFolder,{Adornee=target,AlwaysOnTop=true,Size=UDim2.fromOffset(120,26),StudsOffset=Vector3.new(0,2.5,0)})
        mk("TextLabel",bb,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Font=Enum.Font.SourceSansBold,TextScaled=true,
            TextColor3=col,TextStrokeTransparency=0,Text="#"..i.." "..word})
        marks[key]={hl=hl,bb=bb,target=target}
    end

    task.spawn(function()
        local lastSig=""
        local markNext=0
        while STATE.alive() do
            pcall(function()
                local s=data
                local c=s and s.Customer
                local items=c and c.Items
                local n=items and #items or 0
                if panel.Visible then
                    totalLbl.Text=string.format("สะสม: แท้ %d • เก๊ %d • ไม่แน่ใจ %d",ctl.Real or 0,ctl.Fake or 0,ctl.Unknown or 0)
                end
                if n==0 then
                    if lastSig~="" then
                        lastSig=""
                        for _,ch in ipairs(list:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
                        list.Size=UDim2.new(1,0,0,0)
                        clearMarks()
                        setTile(tileReal,"แท้",0,COL_REAL);setTile(tileFake,"เก๊",0,COL_FAKE);setTile(tileUnk,"ไม่แน่ใจ",0,COL_UNK)
                    end
                    statusLbl.Text="● รอลูกค้า";statusLbl.TextColor3=C.muted
                    return
                end
                statusLbl.Text="● ลูกค้ามีพระ "..n.." ชิ้น";statusLbl.TextColor3=C.cyan
                local parts={tostring(c.Id)}
                for _,v in ipairs(items) do parts[#parts+1]=table.concat({tostring(v.Id),tostring(v.Model),tostring(v.Stage),tostring(v.Ask),tostring(v.PostAsk)},":") end
                local sig=table.concat(parts,"|")
                local rebuild=sig~=lastSig
                if rebuild then
                    lastSig=sig
                    for _,ch in ipairs(list:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
                    list.Size=UDim2.new(1,0,0,math.min(270,n*78))
                end
                local doMarks=cfg.EyeHighlight and (rebuild or os.clock()>=markNext)
                if doMarks then markNext=os.clock()+1 end
                if not cfg.EyeHighlight and next(marks)~=nil then clearMarks() end
                local real,fake,unk=0,0,0
                for i,v in ipairs(items) do
                    local word,col,_=verdictOf(v)
                    if word=="พระแท้" then real+=1 elseif word=="พระปลอม" then fake+=1 else unk+=1 end
                    if rebuild then makeRow(i,s,v) end
                    if doMarks then ensureMark(i,v,word,col) end
                end
                if rebuild then
                    setTile(tileReal,"แท้",real,COL_REAL);setTile(tileFake,"เก๊",fake,COL_FAKE);setTile(tileUnk,"ไม่แน่ใจ",unk,COL_UNK)
                end
            end)
            task.wait(.3)
        end
        pcall(function() gui:Destroy() end)
    end)
end,function(e) warn("[Kuwerty MISC]",e) end)
UI:AddSettingsTab()
UI.OnClose=function() if alive then ctl.Stop() end end
report(paused and "พักระบบ • F8 เล่นต่อ" or (running and "กำลังทำงาน" or "พร้อมใช้งาน"))
task.spawn(function()
    while STATE.alive() do
        if UI.Visible then
            local ok,err=pcall(function() UI:Update(data,ctl,paused,cfg) end)
            if not ok then warn("[Kuwerty UI]",err) end
        end
        task.wait(.5)
    end
end)
-- Reconcile after the UI applies its saved widget settings.
setGameplayFlags(running)
setDigFlags(cfg.AutoDig and not running)
setGearFlags(cfg.AutoGear)
if gearToggle then gearToggle:Set(cfg.AutoGear,true) end
if digToggle then digToggle:Set(cfg.AutoDig,true) end
if newPlayerToggle then newPlayerToggle:Set(cfg.AutoNewPlayer,true) end
if smartStaffToggle then smartStaffToggle:Set(cfg.SmartStaff,true) end
UI:Toggle(true)

do
    local ok,err=pcall(function()
        local E=getgenv()
        local C=E.MoyAutoGameplay
        local Root=game:GetService("CoreGui"):FindFirstChild("TwoKPrism")
        if not C or not Root then return end
        local prior=Root:FindFirstChild("MoyLiveStats")
        if prior then prior:Destroy() end
        local UIS=game:GetService("UserInputService")
        local cam=workspace.CurrentCamera
        local color={
            bg=Color3.fromRGB(22,14,39), surface=Color3.fromRGB(39,28,62),
            purple=Color3.fromRGB(177,91,255), cyan=Color3.fromRGB(66,220,255),
            white=Color3.fromRGB(247,239,255), muted=Color3.fromRGB(179,166,204),
            green=Color3.fromRGB(110,236,179), amber=Color3.fromRGB(255,198,109)
        }
        local links={}
        local alive=true
        local function new(class, parent, props)
            local obj=Instance.new(class)
            for k,v in pairs(props or {}) do obj[k]=v end
            obj.Parent=parent
            return obj
        end
        local function connect(signal, fn)
            local conn=signal:Connect(fn); links[#links+1]=conn; return conn
        end
        local function rounded(obj,n)
            new("UICorner",obj,{CornerRadius=UDim.new(0,n)})
        end
        local W,H=300,365
        local panel=new("Frame",Root,{
            Name="MoyLiveStats",Size=UDim2.fromOffset(W,H),
            Position=UDim2.fromOffset(8,36),BackgroundColor3=color.bg,
            BackgroundTransparency=.04,BorderSizePixel=0,Active=true,ZIndex=100
        })
        rounded(panel,12)
        local stroke=new("UIStroke",panel,{Color=color.purple,Thickness=1.2,Transparency=.2})
        new("UIGradient",stroke,{Color=ColorSequence.new(color.purple,color.cyan),Rotation=25})
        local scale=new("UIScale",panel,{Scale=1})
        local function syncVisibility()
            local hub=E.TwoK
            local visible=E.MoyAutoGameplay==C and hub~=nil and hub.Flags~=nil and hub.Flags.Farm==true
            if panel.Visible~=visible then panel.Visible=visible end
        end
        syncVisibility()
        connect(game:GetService("RunService").Heartbeat,syncVisibility)
        local function label(parent,name,txt,x,y,w,h,sz,col,bold)
            return new("TextLabel",parent,{
                Name=name,Text=txt,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
                BackgroundTransparency=1,Font=bold and Enum.Font.SourceSansSemibold or Enum.Font.SourceSans,
                TextSize=sz,TextColor3=col,TextXAlignment=Enum.TextXAlignment.Left,
                TextYAlignment=Enum.TextYAlignment.Center,ZIndex=103,TextTruncate=Enum.TextTruncate.AtEnd
            })
        end
        local header=new("Frame",panel,{Name="StatsHeader",Size=UDim2.fromOffset(W,38),BackgroundColor3=color.surface,BorderSizePixel=0,Active=true,ZIndex=101})
        rounded(header,10)
        label(header,"MonitorHeading","MH  |  AUTO PLAY LIVE",12,0,235,38,19,color.white,true)
        local toggle=new("TextButton",header,{Name="CollapseStats",Text="−",Position=UDim2.fromOffset(260,6),Size=UDim2.fromOffset(32,26),BackgroundColor3=color.bg,TextColor3=color.cyan,Font=Enum.Font.SourceSansBold,TextSize=23,ZIndex=105,AutoButtonColor=true})
        rounded(toggle,6)
        local body=new("Frame",panel,{Name="StatsBody",Position=UDim2.fromOffset(0,39),Size=UDim2.fromOffset(W,H-39),BackgroundTransparency=1,ZIndex=101})
        local live=label(body,"LiveState","● กำลังตรวจสอบ",12,3,276,23,17,color.green,true)
        local work=label(body,"CurrentWork","รอสถานะ",12,27,276,42,17,color.white,true)
        work.TextWrapped=true;work.TextTruncate=Enum.TextTruncate.None;work.TextYAlignment=Enum.TextYAlignment.Top
        local info=label(body,"HealthInfo","",12,69,276,19,14,color.muted,false)
        local function metric(name,caption,x,y)
            local box=new("Frame",body,{Name=name.."Tile",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(134,51),BackgroundColor3=color.surface,BackgroundTransparency=.12,BorderSizePixel=0,ZIndex=102})
            rounded(box,7)
            label(box,name.."Caption",caption,9,3,116,17,14,color.muted,false)
            return label(box,name.."Value","—",9,19,116,28,22,color.white,true)
        end
        local done=metric("Accepted","คำสั่งสำเร็จ",12,94)
        local eye=metric("Inspected","ตรวจเองผ่าน",154,94)
        local bought=metric("Bought","ซื้อพระ",12,151)
        local returned=metric("Returned","คืนพระ",154,151)
        local queues=label(body,"QueueInfo","ถาด 0  |  ตรวจ 0  |  ถือ 0",12,208,276,21,15,color.cyan,true)
        local workers=label(body,"StaffInfo","พนักงาน —",12,231,276,19,14,color.muted,false)
        local last=label(body,"LastActionInfo","ล่าสุด: —",12,252,276,19,15,color.white,false)
        local errors=label(body,"ErrorInfo","คำเตือน: 0",12,273,276,20,14,color.muted,false)
        local watch=label(body,"WatchdogInfo","Watchdog —",12,295,276,20,14,color.muted,false)
        local collapsed=false
        local function bounds(x,y)
            local v=cam and cam.ViewportSize or Vector2.new(800,600)
            local sc=scale.Scale
            return math.clamp(x,4,math.max(4,v.X-W*sc-4)),math.clamp(y,4,math.max(4,v.Y-(collapsed and 38 or H)*sc-44))
        end
        local function move(x,y)
            x,y=bounds(x,y);panel.Position=UDim2.fromOffset(x,y)
        end
        local function fit(initial)
            local v=cam and cam.ViewportSize or Vector2.new(800,600)
            scale.Scale=math.min(1,math.max(.55,(v.X-12)/W),math.max(.55,(v.Y-55)/H))
            if initial then move(v.X-W*scale.Scale-12,44)
            else move(panel.Position.X.Offset,panel.Position.Y.Offset) end
        end
        fit(true)
        if cam then connect(cam:GetPropertyChangedSignal("ViewportSize"),function() fit(false) end) end
        connect(toggle.Activated,function()
            collapsed=not collapsed;body.Visible=not collapsed
            panel.Size=UDim2.fromOffset(W,collapsed and 38 or H)
            toggle.Text=collapsed and "+" or "−"
            fit(false)
        end)
        local dragging, dragInput, startPos, origin=false,nil,nil,nil
        connect(header.InputBegan,function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
                dragging=true;dragInput=input;startPos=input.Position;origin=panel.Position
            end
        end)
        connect(UIS.InputChanged,function(input)
            if not dragging then return end
            if input==dragInput or (dragInput.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then
                local d=input.Position-startPos;move(origin.X.Offset+d.X,origin.Y.Offset+d.Y)
            end
        end)
        connect(UIS.InputEnded,function(input)
            if dragging and (input==dragInput or input.UserInputType==Enum.UserInputType.MouseButton1) then dragging=false;dragInput=nil end
        end)
        connect(panel.Destroying,function()
            alive=false
            for _,cn in ipairs(links) do cn:Disconnect() end
            table.clear(links)
        end)
        local names={self="ตรวจพระเอง",machine="ส่งเข้าเครื่องตรวจ",handBack="คืนพระ",buy="ซื้อพระ",buyPost="ซื้อหลังตรวจ",pass="ผ่านรายการ",haggle="ต่อราคา",dismiss="จบลูกค้า",loadScanner="ใส่เครื่องตรวจ",collectScanner="เก็บผลตรวจ",toShelf="คืนเข้าชั้น",listLive="ส่งโต๊ะไลฟ์",toSafe="เก็บเข้าตู้"}
        local function number(n) return math.max(0,tonumber(n) or 0) end
        local elapsed,lastTick,updates=0,os.clock(),0
        local function timefmt(t)
            t=math.floor(t);return string.format("%02d:%02d:%02d",math.floor(t/3600),math.floor(t/60)%60,t%60)
        end
        local function update()
            local t=os.clock()
            local enabled=C.Enabled==true
            if enabled then elapsed+=math.max(0,t-lastTick) end
            lastTick=t;updates+=1
            local wd=C.Watchdog or {}
            local stale=wd.Stale==true
            local state=C.Snapshot and C.Snapshot()
            local seat=C.SeatStatus and C.SeatStatus()
            local acts=C.ActionOK or {}
            local denied=0
            for _,v in pairs(C.ActionRejected or {}) do denied+=number(v) end
            live.Text=not enabled and "● พัก / ปิด Auto Play" or stale and "● ตรวจพบงานค้าง" or "● AUTO PLAY กำลังทำงาน"
            live.TextColor3=not enabled and color.muted or stale and color.amber or color.green
            work.Text=tostring(C.Status or "รอข้อมูล")
            info.Text=(seat and seat.Seated and "นั่งส่องพระ" or "ไม่ได้อยู่บนเก้าอี้").."  •  "..timefmt(elapsed)
            done.Text=tostring(number(C.Accepted)).." / "..tostring(number(C.Attempts))
            eye.Text=tostring(number(acts.self))
            bought.Text=tostring(number(acts.buy)+number(acts.buyPost))
            returned.Text=tostring(number(acts.handBack))
            if state then
                queues.Text=string.format("ถาด %d  |  ตรวจ %d  |  ถือ %d",#(state.Pending or {}),#(state.Scans or {}),#(state.Carry and state.Carry.Items or {}))
                local count=0
                if C.StaffDelegation then
                    local staff=C.StaffDelegation(state)
                    for _,v in pairs(staff or {}) do if v==true then count+=1 end end
                end
                workers.Text="พนักงานรับผิดชอบ "..count.."/5  •  เงิน "..string.format("%.0f",number(state.Cash))
            else queues.Text="รอข้อมูลร้าน";workers.Text="พนักงาน —" end
            local verb=tostring(C.LastAction or "")
            last.Text="ล่าสุด: "..(names[verb] or (verb~="" and verb or "—"))
            errors.Text="คำสั่งถูกปฏิเสธ: "..denied..(C.LastError and C.LastError~="" and " • "..tostring(C.LastError) or "")
            errors.TextColor3=denied>0 and color.amber or color.muted
            local beat=wd.LastBeat and math.max(0,t-wd.LastBeat)
            watch.Text="Watchdog: "..(stale and "ค้าง" or "ปกติ").."  •  "..(beat and string.format("Beat %.1fs",beat) or "—")
            watch.TextColor3=stale and color.amber or color.muted
            panel:SetAttribute("Updates",updates)
            panel:SetAttribute("EnabledNow",enabled)
            panel:SetAttribute("MonitorStatus",tostring(C.Status))
            panel:SetAttribute("AcceptedNow",number(C.Accepted))
        end
        task.spawn(function()
            while alive and panel.Parent and E.MoyAutoGameplay==C do
                local success=pcall(update)
                if not success then
                    live.Text="● รออ่านข้อมูลใหม่";live.TextColor3=color.amber
                end
                task.wait(.5)
            end
            if panel.Parent then panel:Destroy() end
        end)
    end)
    if not ok then warn("[Kuwerty Stats]",err) end
end
