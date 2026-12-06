TrigoT0 = os.clock()
local TrigoCore = function(lib)
    do end
local function geniter(f, s, c)
	if type(f) ~= "function" then
		local mt = getmetatable(f)
		if type(mt) == "table" and mt.__iter then
			f, s, c = mt.__iter(f)
		elseif type(f) == "table" then
			f, s, c = next, f, nil
		end
	end
	return function()
		local r = table.pack(f(s, c))
		if r[1] == nil then
			return false
		end
		c = r[1]
		return true, table.unpack(r, 1, r.n)
	end
end
ply = game.Players
plr = ply.LocalPlayer
Root = plr.Character.HumanoidRootPart
replicated = game:GetService("ReplicatedStorage")
Lv = game.Players.LocalPlayer.Data.Level.Value
TeleportService = game:GetService("TeleportService")
TW = game:GetService("TweenService")
Lighting = game:GetService("Lighting")
Enemies = workspace.Enemies
vim1 = game:GetService("VirtualInputManager")
vim2 = game:GetService("VirtualUser")
TeamSelf = plr.Team
RunSer = game:GetService("RunService")
Stats = game:GetService("Stats")
Energy = plr.Character.Energy.Value
pcall(function()
	plr:WaitForChild("Data"):WaitForChild("Level").Changed:Connect(function(v)
		Lv = v
	end)
end)
plr.CharacterAdded:Connect(function(char)
	pcall(function()
		Root = char:WaitForChild("HumanoidRootPart", 10) or Root
		local e = char:WaitForChild("Energy", 10)
		if e then Energy = e.Value end
		if plr.Data and plr.Data:FindFirstChild("Level") then
			Lv = plr.Data.Level.Value
		end
	end)
end)
BringConnections = {}
BossList = {}
MaterialList = {}
shouldTween = false
getgenv().OnFarm = false
getgenv().AutoMaterial = false
NextIs = false
senth = false
senth2 = false
SoulGuitar = false
KenTest = true
debug = false
Brazier1 = false
Brazier2 = false
Brazier3 = false
Sec = 0.1
FPS = {
	FarmLift = 12,
	AttackInterval = 0.05,
	BringInterval = 0.45,
	BringDistance = 250,
	NoCollideInterval = 0.35,
}
FPS.PingMs = 0
FPS.PingAt = 0
FPS.GetPing = function()
	local now = os.clock()
	if now - FPS.PingAt >= 0.5 then
		FPS.PingAt = now
		pcall(function()
			FPS.PingMs = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
	end
	return FPS.PingMs
end
FPS.GetAttackInterval = function()
	local ping = FPS.GetPing()
	local base = FPS.AttackInterval
	if ping <= 90 then
		return base
	end
	local mult = 1 + math.min((ping - 90) / 210, 1) * 2
	if ping > 600 then
		return 0.5
	end
	return base * mult
end
FPS.GetBringInterval = function()
	local ping = FPS.GetPing()
	if ping <= 90 then
		return FPS.BringInterval
	end
	return FPS.BringInterval * (1 + math.min((ping - 90) / 210, 1))
end

FPS._enemiesCache, FPS._enemiesCacheAt = nil, 0
FPS.GetEnemies = function()
	local now = os.clock()
	if FPS._enemiesCache and now - FPS._enemiesCacheAt < 0.15 then return FPS._enemiesCache end
	local ok, folder = pcall(function() return workspace:FindFirstChild("Enemies") end)
	local list = {}
	if ok and folder then
		local ok2, children = pcall(function() return folder:GetChildren() end)
		if ok2 and type(children) == "table" then list = children end
	end
	FPS._enemiesCache, FPS._enemiesCacheAt = list, now
	return list
end
FPS.Caps = {}
do
	local names = {
		"getrawmetatable", "setreadonly", "newcclosure", "getnamecallmethod",
		"getconnections", "getsenv", "getupvalues", "getgc", "getfenv",
		"cloneref", "setfpscap", "writefile", "readfile", "isfile",
		"fireproximityprompt", "queue_on_teleport", "hookfunction",
	}
	local env = _G
	pcall(function()
		if type(getgenv) == "function" then
			env = getgenv()
		end
	end)
	for _, n in ipairs(names) do
		local v = env[n]
		if type(v) ~= "function" then
			v = _G[n]
		end
		FPS.Caps[n] = type(v) == "function"
	end
end
function FPS.MissingCaps()
	local miss = {}
	for n, ok in pairs(FPS.Caps) do
		if not ok then
			miss[#miss + 1] = n
		end
	end
	table.sort(miss)
	return miss
end
-- Fruit interrupts everything while a fruit is on the map; factory > pirate otherwise.
Pri = { order = { "fruit", "factory", "pirate" }, rank = {}, last = nil }
for i, k in ipairs(Pri.order) do
	Pri.rank[k] = i
end
function Pri.enabled(key)
	if key == "factory" then
		return _G.AutoFactory == true
	elseif key == "pirate" then
		return _G.AutoRaidCastle == true
	elseif key == "fruit" then
		return _G.TwFruits == true or _G.InstanceF == true
	end
	return false
end
-- True only while Tween to Fruit is on AND a collectable fruit exists.
-- A fruit chased for more than 60s is skipped (stuck/unreachable) so farming can't freeze.
Pri._fruitCache = { at = 0, v = false }
function Pri.fruitActive()
	if _G.TwFruits ~= true and _G.InstanceF ~= true then
		return false
	end
	local now = os.clock()
	local c = Pri._fruitCache
	if now - c.at < 0.25 then
		return c.v
	end
	local handle = Pri.findFruit()
	local active = false
	if handle then
		if Pri._fruitSeen ~= handle then
			Pri._fruitSeen, Pri._fruitSince = handle, now
		end
		active = now - Pri._fruitSince < 60
	else
		Pri._fruitSeen = nil
	end
	c.at, c.v = now, active
	return active
end
function Pri.owner()
	local best, bestRank = nil, math.huge
	for _, k in ipairs(Pri.order) do
		local on = Pri.enabled(k)
		if k == "fruit" then
			on = on and Pri.fruitActive()
		end
		if on then
			local r = Pri.rank[k]
			if r < bestRank then
				best, bestRank = k, r
			end
		end
	end
	Pri.last = best
	return best
end
function Pri.can(key)
	return Pri.owner() == key
end
Pri.FactoryMobs = { "Core" }
Pri.PirateMobs = {
	"Galley Pirate", "Galley Captain", "Raider", "Mercenary", "Vampire", "Zombie",
	"Snow Trooper", "Winter Warrior", "Lab Subordinate", "Horned Warrior",
	"Magma Ninja", "Lava Pirate", "Ship Deckhand", "Ship Engineer", "Ship Steward",
	"Ship Officer", "Arctic Warrior", "Snow Lurker", "Sea Soldier", "Water Fighter",
}
Pri._mobCache = {}
function Pri.mobsAlive(names)
	local now = os.clock()
	local c = Pri._mobCache[names]
	if c and now - c.at < 0.3 then
		return c.v
	end
	local res = Pri._mobsAliveScan(names)
	Pri._mobCache[names] = { at = now, v = res }
	return res
end
function Pri._mobsAliveScan(names)
	local ok, found = pcall(function()
		for _, c in ipairs(replicated:GetChildren()) do
			if table.find(names, c.Name) then
				return true
			end
		end
		local folder = workspace:FindFirstChild("Enemies")
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if table.find(names, m.Name) then
					local h = m:FindFirstChildOfClass("Humanoid")
					if not h or h.Health > 0 then
						return true
					end
				end
			end
		end
		return false
	end)
	return ok and found == true
end
function Pri.factoryActive()
	return Pri.mobsAlive(Pri.FactoryMobs)
end
function Pri.pirateActive()
	return Pri.mobsAlive(Pri.PirateMobs)
end
function Pri.findFruit()
	local ok, found = pcall(function()
		for _, c in ipairs(workspace:GetChildren()) do
			if string.find(c.Name, "Fruit", 1, true) then
				local handle = c:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") then
					return handle
				end
			end
		end
	end)
	if ok then
		return found
	end
end
function Pri.busy()
	local o = Pri.owner()
	if o == "factory" then
		return Pri.factoryActive()
	elseif o == "pirate" then
		return Pri.pirateActive()
	elseif o == "fruit" then
		return Pri.findFruit() ~= nil
	end
	return false
end
function Pri.streamAt(pos)
	pcall(function()
		workspace:RequestStreamAroundAsync(pos, 1)
	end)
end
do
	local parts, lastChar, nextBuild = {}, nil, 0
	function FPS.CharParts()
		local char = plr.Character
		if not char then
			return parts
		end
		local now = os.clock()
		if char ~= lastChar or now >= nextBuild then
			lastChar, nextBuild = char, now + 0.75
			table.clear(parts)
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					parts[#parts + 1] = d
				end
			end
		end
		return parts
	end
	local lastNoCollide = -math.huge
	function FPS.NoCollide()
		local now = os.clock()
		if now - lastNoCollide < FPS.NoCollideInterval then
			return
		end
		lastNoCollide = now
		for _, p in ipairs(FPS.CharParts()) do
			if p.CanCollide then
				p.CanCollide = false
			end
		end
	end
	local inv, invAt = nil, 0
	function FPS.Inventory(maxAge)
		local now = os.clock()
		if inv and now - invAt < (maxAge or 3) then
			return inv
		end
		local r = replicated.Remotes.CommF_:InvokeServer("getInventory")
		if type(r) == "table" then
			inv, invAt = r, os.clock()
		end
		return r
	end
	function FPS.ClearCache()
		inv, invAt = nil, 0
		lastChar, nextBuild = nil, 0
		table.clear(parts)
	end
end
function FPS.EnsureNPC(name, timeout)
	timeout = timeout or 12
	local deadline = os.clock() + timeout
	local function findNpc()
		local folder = workspace:FindFirstChild("NPCs")
		local npc = folder and folder:FindFirstChild(name)
		if not npc then
			local rn = replicated:FindFirstChild("NPCs")
			npc = rn and rn:FindFirstChild(name)
		end
		return npc
	end
	repeat
		local npc = findNpc()
		local hrp = npc and (npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart)
		if hrp then
			local char = plr.Character
			local myHrp = char and char:FindFirstChild("HumanoidRootPart")
			if myHrp and (myHrp.Position - hrp.Position).Magnitude > 60 then
				_tp(hrp.CFrame * CFrame.new(0, 20, 0))
			end
			return npc
		end
		local cf = GetQuestPointFromNPC and GetQuestPointFromNPC(name)
		if cf then
			pcall(function()
				plr:RequestStreamAroundAsync(cf.Position, 1)
			end)
			local myHrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if myHrp and (myHrp.Position - cf.Position).Magnitude > 60 then
				_tp(cf * CFrame.new(0, 20, 0))
			end
		end
		task.wait(0.5)
	until os.clock() > deadline
	return findNpc()
end
ClickState = 0
Num_self = 25
do
	local Loading
	repeat
		Loading = plr.PlayerGui:WaitForChild("Main"):WaitForChild("Loading") and game:IsLoaded()
		wait()
	until Loading
end
World1 = game.PlaceId == 2753915549 or game.PlaceId == 85211729168715
World2 = game.PlaceId == 4442272183 or game.PlaceId == 79091703265657
World3 = game.PlaceId == 7449423635 or game.PlaceId == 100117331123089
do
	Marines = function()
		replicated.Remotes.CommF_:InvokeServer("SetTeam", "Marines")
	end
end
do
	Pirates = function()
		replicated.Remotes.CommF_:InvokeServer("SetTeam", "Pirates")
	end
end
if World1 then
	BossList = {
		"The Gorilla King",
		"Bobby",
		"The Saw",
		"Yeti",
		"Mob Leader",
		"Vice Admiral",
		"Saber Expert",
		"Warden",
		"Chief Warden",
		"Swan",
		"Magma Admiral",
		"Fishman Lord",
		"Wysper",
		"Thunder God",
		"Cyborg",
		"Ice Admiral",
		"Greybeard"
	}
elseif World2 then
	BossList = {
		"Diamond",
		"Jeremy",
		"Orbitus",
		"Don Swan",
		"Smoke Admiral",
		"Awakened Ice Admiral",
		"Tide Keeper",
		"Darkbeard",
		"Cursed Captain",
		"Order"
	}
elseif World3 then
	BossList = {
		"Stone",
		"Hydra Leader",
		"Kilo Admiral",
		"Captain Elephant",
		"Beautiful Pirate",
		"Cake Queen",
		"Dough King",
		"Longma",
		"Soul Reaper",
		"rip_indra True Form",
		"Tyrant of the Skies"
	}
end
if World1 then
	MaterialList = {
		"Leather + Scrap Metal",
		"Angel Wings",
		"Magma Ore",
		"Fish Tail"
	}
elseif World2 then
	MaterialList = {
		"Leather + Scrap Metal",
		"Radioactive Material",
		"Ectoplasm",
		"Mystic Droplet",
		"Magma Ore",
		"Vampire Fang"
	}
elseif World3 then
	MaterialList = {
		"Scrap Metal",
		"Demonic Wisp",
		"Conjured Cocoa",
		"Dragon Scale",
		"Gunpowder",
		"Fish Tail",
		"Mini Tusk"
	}
end
local t1 = {
	"Snow Lurker",
	"Arctic Warrior",
	"Hidden Key",
	"Awakened Ice Admiral"
}
local t2 = {
	"Part",
	"SpawnLocation",
	"Terrain",
	"WedgePart",
	"MeshPart"
}
local t3 = {
	"Swan Pirate",
	"Jeremy"
}
local t4 = {
	"Fajita",
	"Jeremy",
	"Diamond"
}
local t5 = { "Cookie Crafter" }
local t6 = { "Reborn Skeleton" }
local t7 = {
	["Pirate Millionaire"] = CFrame.new(-712.8272705078125, 98.577049255371094, 5711.9541015625),
	["Pistol Billionaire"] = CFrame.new(-723.43316650390625, 147.42906188964844, 5931.9931640625),
	["Dragon Crew Warrior"] = CFrame.new(7021.50439453125, 55.762702941894531, -730.12908935546875),
	["Dragon Crew Archer"] = CFrame.new(6625, 378, 244),
	["Female Islander"] = CFrame.new(4692.7939453125, 797.9766845703125, 858.8480224609375),
	["Venomous Assailant"] = CFrame.new(4902, 670, 39),
	["Marine Commodore"] = CFrame.new(2401, 123, -7589),
	["Marine Rear Admiral"] = CFrame.new(3588, 229, -7085),
	["Fishman Raider"] = CFrame.new(-10941, 332, -8760),
	["Fishman Captain"] = CFrame.new(-11035, 332, -9087),
	["Forest Pirate"] = CFrame.new(-13446, 413, -7760),
	["Mythological Pirate"] = CFrame.new(-13510, 584, -6987),
	["Jungle Pirate"] = CFrame.new(-11778, 426, -10592),
	["Musketeer Pirate"] = CFrame.new(-13282, 496, -9565),
	["Reborn Skeleton"] = CFrame.new(-8764, 142, 5963),
	["Living Zombie"] = CFrame.new(-10227, 421, 6161),
	["Demonic Soul"] = CFrame.new(-9579, 6, 6194),
	["Posessed Mummy"] = CFrame.new(-9579, 6, 6194),
	["Peanut Scout"] = CFrame.new(-1993, 187, -10103),
	["Peanut President"] = CFrame.new(-2215, 159, -10474),
	["Ice Cream Chef"] = CFrame.new(-877, 118, -11032),
	["Ice Cream Commander"] = CFrame.new(-877, 118, -11032),
	["Cookie Crafter"] = CFrame.new(-2021, 38, -12028),
	["Cake Guard"] = CFrame.new(-2024, 38, -12026),
	["Baking Staff"] = CFrame.new(-1932, 38, -12848),
	["Head Baker"] = CFrame.new(-1932, 38, -12848),
	["Cocoa Warrior"] = CFrame.new(95, 73, -12309),
	["Chocolate Bar Battler"] = CFrame.new(647, 42, -12401),
	["Sweet Thief"] = CFrame.new(116, 36, -12478),
	["Candy Rebel"] = CFrame.new(47, 61, -12889),
	Ghost = CFrame.new(5251, 5, 1111)
}
local t8 = {
	RFJobsRemoteFunction = replicated.Modules.Net["RF/JobsRemoteFunction"],
	RFCraft = replicated:WaitForChild("Modules"):WaitForChild("Net"):WaitForChild("RF/Craft")
}
EquipWeapon = function(p1)
	if not p1 then
		return
	end
	if plr.Backpack:FindFirstChild(p1) then
		plr.Character.Humanoid:EquipTool(plr.Backpack:FindFirstChild(p1))
	end
end
weaponSc = function(p2)
	for _, child in pairs(plr.Backpack:GetChildren()) do
		if child:IsA("Tool") and child.ToolTip == p2 then
			EquipWeapon(child.Name)
		end
	end
end
local t9 = {}
FPS.t9 = t9
t9.__index = t9
do
	t9.Alive = function(p3)
		if not p3 then
			return
		end
		local Humanoid = p3:FindFirstChild("Humanoid")
		return Humanoid and Humanoid.Health > 0
	end
end
t9.Pos = function(p4, p5)
	return (Root.Position - mode.Position).Magnitude <= p5
end
t9.Dist = function(p6, p7)
	return (Root.Position - p6:FindFirstChild("HumanoidRootPart").Position).Magnitude <= p7
end
t9.DistH = function(p8, p9)
	return (Root.Position - p8:FindFirstChild("HumanoidRootPart").Position).Magnitude > p9
end
do
	t9.Kill = function(p10, p11)
		if p10 and p11 then
			if not p10:GetAttribute("Locked") then
				p10:SetAttribute("Locked", p10.HumanoidRootPart.CFrame)
			end
			PosMon = p10:GetAttribute("Locked").Position
			BringEnemy(p10)
			EquipWeapon(_G.SelectWeapon)
			local Tool = game.Players.LocalPlayer.Character:FindFirstChildOfClass("Tool")
			if (Tool and Tool:FindFirstChild("ToolTip") and Tool.ToolTip or "") == "Blox Fruit" then
				_tp(p10.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0) * CFrame.Angles(0, math.rad(90), 0))
			else
				_tp(p10.HumanoidRootPart.CFrame * CFrame.new(0, 10 + FPS.FarmLift, 0) * CFrame.Angles(0, math.rad(180), 0))
			end
			if RandomCFrame then
				wait(0.5)
				_tp(p10.HumanoidRootPart.CFrame * CFrame.new(0, 30, 25))
				wait(0.5)
				_tp(p10.HumanoidRootPart.CFrame * CFrame.new(25, 30, 0))
				wait(0.5)
				_tp(p10.HumanoidRootPart.CFrame * CFrame.new(-25, 30, 0))
				wait(0.5)
				_tp(p10.HumanoidRootPart.CFrame * CFrame.new(0, 30, 25))
				wait(0.5)
				_tp(p10.HumanoidRootPart.CFrame * CFrame.new(-25, 30, 0))
			end
		end
	end
end
t9.Kill2 = function(p12, p13)
	if p12 and p13 then
		if not p12:GetAttribute("Locked") then
			p12:SetAttribute("Locked", p12.HumanoidRootPart.CFrame)
		end
		PosMon = p12:GetAttribute("Locked").Position
		BringEnemy(p12)
		EquipWeapon(_G.SelectWeapon)
		local Tool = game.Players.LocalPlayer.Character:FindFirstChildOfClass("Tool")
		local ToolTip = Tool and Tool:FindFirstChild("ToolTip") and Tool.ToolTip
		if (ToolTip or "") == "Blox Fruit" then
			_tp(p12.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0) * CFrame.Angles(0, math.rad(90), 0))
		else
			_tp(p12.HumanoidRootPart.CFrame * CFrame.new(0, 10 + FPS.FarmLift, 8) * CFrame.Angles(0, math.rad(180), 0))
		end
		if RandomCFrame then
			wait(0.1)
			_tp(p12.HumanoidRootPart.CFrame * CFrame.new(0, 30, 25))
			wait(0.1)
			_tp(p12.HumanoidRootPart.CFrame * CFrame.new(25, 30, 0))
			wait(0.1)
			_tp(p12.HumanoidRootPart.CFrame * CFrame.new(-25, 30, 0))
			wait(0.1)
			_tp(p12.HumanoidRootPart.CFrame * CFrame.new(0, 30, 25))
			wait(0.1)
			_tp(p12.HumanoidRootPart.CFrame * CFrame.new(-25, 30, 0))
		end
	end
end
do
	t9.KillSea = function(p14, p15)
		if p14 and p15 then
			if not p14:GetAttribute("Locked") then
				p14:SetAttribute("Locked", p14.HumanoidRootPart.CFrame)
			end
			PosMon = p14:GetAttribute("Locked").Position
			BringEnemy(p14)
			EquipWeapon(_G.SelectWeapon)
			local Tool = game.Players.LocalPlayer.Character:FindFirstChildOfClass("Tool")
			if (Tool and Tool:FindFirstChild("ToolTip") and Tool.ToolTip or "") == "Blox Fruit" then
				_tp(p14.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0) * CFrame.Angles(0, math.rad(90), 0))
			else
				notween(p14.HumanoidRootPart.CFrame * CFrame.new(0, 50, 8))
				wait(0.85)
				notween(p14.HumanoidRootPart.CFrame * CFrame.new(0, 400, 0))
				wait(1)
			end
		end
	end
end
do
	t9.Sword = function(p16, p17)
		if p16 then
			if p17 then
				if not p16:GetAttribute("Locked") then
					p16:SetAttribute("Locked", p16.HumanoidRootPart.CFrame)
				end
				PosMon = p16:GetAttribute("Locked").Position
				BringEnemy(p16)
				weaponSc("Sword")
				_tp(p16.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
				if RandomCFrame then
					wait(0.1)
					_tp(p16.HumanoidRootPart.CFrame * CFrame.new(0, 30, 25))
					wait(0.1)
					_tp(p16.HumanoidRootPart.CFrame * CFrame.new(25, 30, 0))
					wait(0.1)
					_tp(p16.HumanoidRootPart.CFrame * CFrame.new(-25, 30, 0))
					wait(0.1)
					_tp(p16.HumanoidRootPart.CFrame * CFrame.new(0, 30, 25))
					wait(0.1)
					_tp(p16.HumanoidRootPart.CFrame * CFrame.new(-25, 30, 0))
				end
			end
		end
	end
end
t9.Mas = function(p18, p19)
	if p18 and p19 then
		if not p18:GetAttribute("Locked") then
			p18:SetAttribute("Locked", p18.HumanoidRootPart.CFrame)
		end
		PosMon = p18:GetAttribute("Locked").Position
		BringEnemy(p18)
		if p18.Humanoid.Health <= HealthM then
			_tp(p18.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0))
			local SelectedMasterySkills = _G.SelectedMasterySkills
			if type(SelectedMasterySkills) ~= "table" then
				SelectedMasterySkills = {
					"Z",
					"X",
					"C",
					"V",
					"F"
				}
			end
			for k, SelectedMasterySkill in pairs(SelectedMasterySkills) do
				if type(k) == "number" then
					Useskills("Blox Fruit", SelectedMasterySkill)
				elseif type(k) == "string" and SelectedMasterySkill == true then
					Useskills("Blox Fruit", k)
				end
			end
		else
			weaponSc("Melee")
			_tp(p18.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
		end
	end
end
do
	t9.Masgun = function(p20, p21)
		if p20 and p21 then
			if not p20:GetAttribute("Locked") then
				p20:SetAttribute("Locked", p20.HumanoidRootPart.CFrame)
			end
			PosMon = p20:GetAttribute("Locked").Position
			BringEnemy(p20)
			if p20.Humanoid.Health <= HealthM then
				_tp(p20.HumanoidRootPart.CFrame * CFrame.new(0, 35, 8))
				local SelectedMasterySkills = _G.SelectedMasterySkills
				if type(SelectedMasterySkills) ~= "table" then
					SelectedMasterySkills = {
						"Z",
						"X",
						"C",
						"V",
						"F"
					}
				end
				for k, SelectedMasterySkill in pairs(SelectedMasterySkills) do
					if type(k) == "number" then
						Useskills("Gun", SelectedMasterySkill)
					elseif type(k) == "string" and SelectedMasterySkill == true then
						Useskills("Gun", k)
					end
				end
			else
				weaponSc("Melee")
				_tp(p20.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
			end
		end
	end
end
statsSetings = function(p22, p23)
	if p22 == "Melee" then
		if plr.Data.Points.Value ~= 0 then
			replicated.Remotes.CommF_:InvokeServer("AddPoint", "Melee", p23)
		end
	elseif p22 == "Defense" then
		if plr.Data.Points.Value ~= 0 then
			replicated.Remotes.CommF_:InvokeServer("AddPoint", "Defense", p23)
		end
	elseif p22 == "Sword" then
		if plr.Data.Points.Value ~= 0 then
			replicated.Remotes.CommF_:InvokeServer("AddPoint", "Sword", p23)
		end
	elseif p22 == "Gun" then
		if plr.Data.Points.Value ~= 0 then
			replicated.Remotes.CommF_:InvokeServer("AddPoint", "Gun", p23)
		end
	elseif p22 == "Devil" and plr.Data.Points.Value ~= 0 then
		replicated.Remotes.CommF_:InvokeServer("AddPoint", "Demon Fruit", p23)
	end
end
pcall(function() if getgenv().TrigoBringHB then getgenv().TrigoBringHB:Disconnect() end end)
getgenv().TrigoBringHB = RunSer.Heartbeat:Connect(function()
	local h = FPS.BringHold
	if not h then return end
	if not _B or os.clock() - h.at > 1.5 then
		FPS.BringHold = nil
		return
	end
	for i = #h.mobs, 1, -1 do
		local m = h.mobs[i]
		local hrp, hum = m.hrp, m.hum
		if hrp and hrp.Parent and hum and hum.Health > 0 then
			if not isnetworkowner or isnetworkowner(hrp) then
				hrp.CFrame = CFrame.new(h.pos) * (hrp.CFrame - hrp.CFrame.Position)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end
		else
			table.remove(h.mobs, i)
		end
	end
end)
BringEnemy = function(p24)
	if not _B then
		return
	end
	do
		local now = os.clock()
		if now - (FPS.LastBring or 0) < FPS.GetBringInterval() then
			return
		end
		FPS.LastBring = now
	end
	if not p24 then
		local HumanoidRootPart = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if not HumanoidRootPart then
			return
		end
		local huge = math.huge
		for _, child in ipairs(FPS.GetEnemies()) do
			local Humanoid = child:FindFirstChildOfClass("Humanoid")
			local HumanoidRootPart2 = child:FindFirstChild("HumanoidRootPart")
			if Humanoid and HumanoidRootPart2 and Humanoid.Health > 0 then
				local Magnitude = (HumanoidRootPart2.Position - HumanoidRootPart.Position).Magnitude
				if Magnitude < huge then
					huge = Magnitude
					p24 = child
				end
			end
		end
		if not p24 then
			return
		end
	end
	local u34 = false
	local function v35(p25)
		local Humanoid = p25:FindFirstChildOfClass("Humanoid")
		local HumanoidRootPart = p25:FindFirstChild("HumanoidRootPart")
		return Humanoid and HumanoidRootPart and Humanoid.Health > 0, HumanoidRootPart, Humanoid
	end
	local function v38(p26)
		if isnetworkowner then
			return isnetworkowner(p26)
		end
		return p26.ReceiveAge == 0 and not p26.Anchored and p26.Velocity.Magnitude > 0
	end
	pcall(function()
		if sethiddenproperty then
			sethiddenproperty(plr, "SimulationRadius", 1000)
		end
		local Position = p24.HumanoidRootPart.Position
		local holdList = { { hrp = p24.HumanoidRootPart, hum = p24:FindFirstChildOfClass("Humanoid") } }
		for _, child in ipairs(FPS.GetEnemies()) do
			if child ~= p24 and child.Parent then
				local v42, v43, v44 = v35(child)
				if v42 and child.Name == p24.Name then
					local Magnitude = (v43.Position - Position).Magnitude
					if Magnitude <= (FPS.BringDistance or 250) then
						if not v43:FindFirstChild("BodyVelocity") then
							local BodyVelocity = Instance.new("BodyVelocity")
							BodyVelocity.Name = "BodyVelocity"
							BodyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
							BodyVelocity.Velocity = Vector3.zero
							BodyVelocity.Parent = v43
						end
						if Magnitude > 3 and v38(v43) then
							v43.CFrame = CFrame.new(Position)
						end
						holdList[#holdList + 1] = { hrp = v43, hum = v44 }
						if v43.CanCollide then v43.CanCollide = false end
						if v44.WalkSpeed ~= 0 then v44.WalkSpeed = 0 end
						if v44.JumpPower ~= 0 then v44.JumpPower = 0 end
					end
				end
			end
		end
		FPS.BringHold = { pos = Position, at = os.clock(), mobs = holdList }
		if p24 and p24:FindFirstChild("HumanoidRootPart") then
			if p24.HumanoidRootPart.CanCollide then p24.HumanoidRootPart.CanCollide = false end
			if p24.Humanoid.WalkSpeed ~= 0 then p24.Humanoid.WalkSpeed = 0 end
			if p24.Humanoid.JumpPower ~= 0 then p24.Humanoid.JumpPower = 0 end
		end
	end)
end
do
	local function v47(p27, p28)
		local LocalPlayer = game.Players.LocalPlayer
		local Name
		local v50, v51, v52 = pairs(LocalPlayer.Character:GetChildren())
		local v53 = geniter(v50, v51, v52)
		while true do
			local v54 = table.pack(v53())
			if not v54[1] then
				break
			end
			local v55 = v54[3]
			if v55:IsA("Tool") and v55.ToolTip == p27 then
				Name = v55.Name
				break
			end
		end
		if not Name then
			local v56, v57, v58 = pairs(LocalPlayer.Backpack:GetChildren())
			for _, v1 in v56, v57, v58 do
				if v1:IsA("Tool") then
					if v1.ToolTip == p27 then
						Name = v1.Name
						break
					end
				end
			end
		end
		if Name then
			if LocalPlayer.PlayerGui:FindFirstChild("Main") then
				if LocalPlayer.PlayerGui.Main:FindFirstChild("Skills") then
					local v61 = LocalPlayer.PlayerGui.Main.Skills:FindFirstChild(Name)
					if v61 then
						local v62 = v61:FindFirstChild(p28)
						if not v62 then
							return false
						end
						local Title = v62:FindFirstChild("Title")
						if Title and Title:IsA("TextLabel") and Title.TextColor3.R < 0.5 then
							return false
						end
						local Cooldown = v62:FindFirstChild("Cooldown")
						if Cooldown and (Cooldown.Size.X.Scale > 0 or Cooldown.AbsoluteSize.X > 0) then
							return false
						end
						return true
					end
				end
			end
		end
		return true
	end
	Useskills = function(p29, p30)
		if p29 == "Melee" then
			weaponSc("Melee")
			if not v47(p29, p30) then
				return
			end
			if p30 == "Z" then
				vim1:SendKeyEvent(true, "Z", false, game)
				vim1:SendKeyEvent(false, "Z", false, game)
			elseif p30 == "X" then
				vim1:SendKeyEvent(true, "X", false, game)
				vim1:SendKeyEvent(false, "X", false, game)
			elseif p30 == "C" then
				vim1:SendKeyEvent(true, "C", false, game)
				vim1:SendKeyEvent(false, "C", false, game)
			elseif p30 == "V" then
				vim1:SendKeyEvent(true, "V", false, game)
				vim1:SendKeyEvent(false, "V", false, game)
			elseif p30 == "F" then
				vim1:SendKeyEvent(true, "F", false, game)
				vim1:SendKeyEvent(false, "F", false, game)
			elseif p30 == "Y" then
				vim1:SendKeyEvent(true, "Y", false, game)
				vim1:SendKeyEvent(false, "Y", false, game)
			end
		elseif p29 == "Sword" then
			weaponSc("Sword")
			if not v47(p29, p30) then
				return
			end
			if p30 == "Z" then
				vim1:SendKeyEvent(true, "Z", false, game)
				vim1:SendKeyEvent(false, "Z", false, game)
			elseif p30 == "X" then
				vim1:SendKeyEvent(true, "X", false, game)
				vim1:SendKeyEvent(false, "X", false, game)
			elseif p30 == "C" then
				vim1:SendKeyEvent(true, "C", false, game)
				vim1:SendKeyEvent(false, "C", false, game)
			elseif p30 == "V" then
				vim1:SendKeyEvent(true, "V", false, game)
				vim1:SendKeyEvent(false, "V", false, game)
			elseif p30 == "F" then
				vim1:SendKeyEvent(true, "F", false, game)
				vim1:SendKeyEvent(false, "F", false, game)
			elseif p30 == "Y" then
				vim1:SendKeyEvent(true, "Y", false, game)
				vim1:SendKeyEvent(false, "Y", false, game)
			end
		elseif p29 == "Blox Fruit" then
			weaponSc("Blox Fruit")
			if not v47(p29, p30) then
				return
			end
			if p30 == "Z" then
				vim1:SendKeyEvent(true, "Z", false, game)
				vim1:SendKeyEvent(false, "Z", false, game)
			elseif p30 == "X" then
				vim1:SendKeyEvent(true, "X", false, game)
				vim1:SendKeyEvent(false, "X", false, game)
			elseif p30 == "C" then
				vim1:SendKeyEvent(true, "C", false, game)
				vim1:SendKeyEvent(false, "C", false, game)
			elseif p30 == "V" then
				vim1:SendKeyEvent(true, "V", false, game)
				vim1:SendKeyEvent(false, "V", false, game)
			elseif p30 == "F" then
				vim1:SendKeyEvent(true, "F", false, game)
				vim1:SendKeyEvent(false, "F", false, game)
			elseif p30 == "Y" then
				vim1:SendKeyEvent(true, "Y", false, game)
				vim1:SendKeyEvent(false, "Y", false, game)
			end
		elseif p29 == "Gun" then
			weaponSc("Gun")
			if not v47(p29, p30) then
				return
			end
			if p30 == "Z" then
				vim1:SendKeyEvent(true, "Z", false, game)
				vim1:SendKeyEvent(false, "Z", false, game)
			elseif p30 == "X" then
				vim1:SendKeyEvent(true, "X", false, game)
				vim1:SendKeyEvent(false, "X", false, game)
			elseif p30 == "C" then
				vim1:SendKeyEvent(true, "C", false, game)
				vim1:SendKeyEvent(false, "C", false, game)
			elseif p30 == "V" then
				vim1:SendKeyEvent(true, "V", false, game)
				vim1:SendKeyEvent(false, "V", false, game)
			elseif p30 == "F" then
				vim1:SendKeyEvent(true, "F", false, game)
				vim1:SendKeyEvent(false, "F", false, game)
			elseif p30 == "Y" then
				vim1:SendKeyEvent(true, "Y", false, game)
				vim1:SendKeyEvent(false, "Y", false, game)
			end
		end
		if p29 == "nil" and p30 == "Y" then
			vim1:SendKeyEvent(true, "Y", false, game)
			vim1:SendKeyEvent(false, "Y", false, game)
		end
	end
end
do
	local hookOk = pcall(function()
	if type(getnamecallmethod) ~= "function" then
		error("getnamecallmethod unavailable")
	end
	local v65 = getrawmetatable(game)
	local __namecall = v65.__namecall
	TrigoHook = { mt = v65, orig = __namecall }
	setreadonly(v65, false)
	v65.__namecall = newcclosure(function(...)
		if getnamecallmethod() ~= "FireServer" then
			return __namecall(...)
		end
		local n10 = select("#", ...)
		local t10 = { ... }
		if tostring(t10[1]) == "RemoteEvent" and tostring(t10[2]) ~= "true" and tostring(t10[2]) ~= "false" then
			if _G.FarmMastery_G and not SoulGuitar or _G.FarmMastery_Dev or _G.Prehis_Skills or _G.SeaBeast1 or _G.FishBoat or _G.PGB or _G.Leviathan1 or _G.Complete_Trials then
				t10[2] = MousePos
				return __namecall(table.unpack(t10, 1, math.max(n10, 2)))
			end
		end
		return __namecall(...)
	end)
	end)
	if not hookOk then
		do end
	end
end
GetConnectionEnemies = function(p31)
	if typeof(p31) == "string" then
		local c = replicated:FindFirstChild(p31)
		if c and c:IsA("Model") and c:FindFirstChild("Humanoid") and c.Humanoid.Health > 0 then
			return c
		end
	else
		for _, child in pairs(replicated:GetChildren()) do
			if child:IsA("Model") then
				if (typeof(p31) == "table" and table.find(p31, child.Name) or child.Name == p31) and child:FindFirstChild("Humanoid") and child.Humanoid.Health > 0 then
					return child
				end
			end
		end
	end
	local children, v72 = game.Workspace.Enemies:GetChildren()
	for _, v1 in next, children, v72 do
		if v1:IsA("Model") then
			if (typeof(p31) == "table" and table.find(p31, v1.Name) or v1.Name == p31) and v1:FindFirstChild("Humanoid") and v1.Humanoid.Health > 0 then
				return v1
			end
		end
	end
end
CheckF = function()
	if not (GetBP("Dragon-Dragon") or GetBP("Gas-Gas")) then
		if not (GetBP("Yeti-Yeti") or GetBP("Kitsune-Kitsune") or not not GetBP("T-Rex-T-Rex")) then
			return
		end
	end
	return true
end
CheckBoat = function()
	local v80, v81, v82 = pairs(workspace.Boats:GetChildren())
	local v83 = geniter(v80, v81, v82)
	local v84 = table.pack(v83())
	if v84[1] then
		local v85 = v84[3]
		while tostring(v85.Owner.Value) ~= tostring(plr.Name) do
			local v86 = table.pack(v83())
			if not v86[1] then
				return false
			end
			v85 = v86[3]
		end
		return v85
	end
	return false
end
CheckEnemiesBoat = function()
	for _, child in pairs(workspace.Enemies:GetChildren()) do
		if child.Name == "FishBoat" then
			if child:FindFirstChild("Health").Value > 0 then
				return true
			end
		end
	end
	return false
end
CheckPirateGrandBrigade = function()
	for _, child in pairs(workspace.Enemies:GetChildren()) do
		if (child.Name == "PirateGrandBrigade" or child.Name == "PirateBrigade") and child:FindFirstChild("Health").Value > 0 then
			return true
		end
	end
	return false
end
CheckShark = function()
	for _, child in pairs(workspace.Enemies:GetChildren()) do
		if child.Name == "Shark" and t9.Alive(child) then
			return true
		end
	end
	return false
end
do
	CheckTerrorShark = function()
		for _, child in pairs(workspace.Enemies:GetChildren()) do
			if child.Name == "Terrorshark" and t9.Alive(child) then
				return true
			end
		end
		return false
	end
end
do
	CheckPiranha = function()
		for _, child in pairs(workspace.Enemies:GetChildren()) do
			if child.Name == "Piranha" then
				if t9.Alive(child) then
					return true
				end
			end
		end
		return false
	end
end
CheckFishCrew = function()
	for _, child in pairs(workspace.Enemies:GetChildren()) do
		if child.Name ~= "Fish Crew Member" then
			if child.Name ~= "Haunted Crew Member" then
				continue
			end
		end
		if t9.Alive(child) then
			return true
		end
	end
	return false
end
do
	CheckHauntedCrew = function()
		for _, child in pairs(workspace.Enemies:GetChildren()) do
			if child.Name == "Haunted Crew Member" and t9.Alive(child) then
				return true
			end
		end
		return false
	end
end
do
	CheckSeaBeast = function()
		if workspace.SeaBeasts:FindFirstChild("SeaBeast1") then
			return true
		end
		return false
	end
end
do
	CheckLeviathan = function()
		if workspace.SeaBeasts:FindFirstChild("Leviathan") then
			return true
		end
		return false
	end
end
do
	UpdStFruit = function()
		local children, v102 = plr.Backpack:GetChildren()
		for _, v1 in next, children, v102 do
			StoreFruit = v1:FindFirstChild("EatRemote", true)
			if StoreFruit then
				replicated.Remotes.CommF_:InvokeServer("StoreFruit", StoreFruit.Parent:GetAttribute("OriginalName"), plr.Backpack:FindFirstChild(v1.Name))
			end
		end
	end
end
Getmoon = function()
	if World1 then
		return Lighting.FantasySky.MoonTextureId
	end
	if World2 then
		return Lighting.FantasySky.MoonTextureId
	end
	if World3 then
		return Lighting.Sky.MoonTextureId
	end
end
DropFruits = function()
	local children, v109 = plr.Backpack:GetChildren()
	for _, v1 in next, children, v109 do
		if string.find(v1.Name, "Fruit") then
			EquipWeapon(v1.Name)
			wait(0.1)
			if plr.PlayerGui.Main.Dialogue.Visible == true then
				plr.PlayerGui.Main.Dialogue.Visible = false
			end
			EquipWeapon(v1.Name)
			plr.Character:FindFirstChild(v1.Name).EatRemote:InvokeServer("Drop")
		end
	end
	for _, child in pairs(plr.Character:GetChildren()) do
		if string.find(child.Name, "Fruit") then
			EquipWeapon(child.Name)
			wait(0.1)
			if plr.PlayerGui.Main.Dialogue.Visible == true then
				plr.PlayerGui.Main.Dialogue.Visible = false
			end
			EquipWeapon(child.Name)
			plr.Character:FindFirstChild(child.Name).EatRemote:InvokeServer("Drop")
		end
	end
end
do
	GetBP = function(p33)
		return plr.Backpack:FindFirstChild(p33) or plr.Character:FindFirstChild(p33)
	end
end
do
	GetIn = function(p34)
		for _, v1 in pairs(FPS.Inventory()) do
			if type(v1) == "table" then
				if v1.Name == p34 then
					return true
				end
				if plr.Character:FindFirstChild(p34) then
					return true
				end
				if plr.Backpack:FindFirstChild(p34) then
					return true
				end
			end
		end
		return false
	end
end
GetM = function(p35)
	for _, v1 in pairs(FPS.Inventory()) do
		if type(v1) == "table" and v1.Type == "Material" and v1.Name == p35 then
			return v1.Count
		end
	end
	return 0
end
GetWP = function(p36)
	local response = FPS.Inventory()
	if type(response) ~= "table" then
		return false
	end
	for _, v1 in pairs(response) do
		if type(v1) == "table" and v1.Type == "Sword" then
			if v1.Name == p36 then
				return true
			end
			if plr.Character then
				if plr.Character:FindFirstChild(p36) then
					return true
				end
			end
			if not plr.Backpack then
				continue
			end
			if plr.Backpack:FindFirstChild(p36) then
				return true
			end
		end
	end
	return false
end
getInfinity_Ability = function(p37, p38)
	if not Root then
		return
	end
	if p37 == "Soru" and p38 then
		if type(getgc) ~= "function" then
			return
		end
		local next_ = next
		local v122, v123 = getgc()
		for _, v1 in next_, v122, v123 do
			if plr.Character.Soru then
				if typeof(v1) == "function" and getfenv(v1).script == plr.Character.Soru then
					local next_2 = next
					local v127, v128 = getupvalues(v1)
					for _, v2 in next_2, v127, v128 do
						if typeof(v2) == "table" then
							repeat
								wait(Sec)
								v2.LastUse = 0
							until plr.Character.Humanoid.Health <= 0
						end
					end
				end
			end
		end
	elseif p37 == "Energy" then
		if EnergyConn then
			EnergyConn:Disconnect()
			EnergyConn = nil
		end
		if p38 then
			local e = plr.Character and plr.Character:FindFirstChild("Energy")
			if e then
				Energy = math.max(Energy or 0, e.Value)
				EnergyConn = e.Changed:Connect(function()
					if e.Value < Energy then
						e.Value = Energy
					else
						Energy = e.Value
					end
				end)
			end
		end
	elseif p37 == "Observation" and p38 then
		plr.VisionRadius.Value = math.huge
	end
end
Hop = function()
	pcall(function()
		for i = math.random(1, math.random(40, 75)), 100 do
			for k, v1 in next, replicated.__ServerBrowser:InvokeServer(i), nil do
				if tonumber(v1.Count) < 12 then
					TeleportService:TeleportToPlaceInstance(game.PlaceId, k)
				end
			end
		end
	end)
end
local Part = Instance.new("Part", workspace)
Part.Size = Vector3.new(1, 1, 1)
Part.Name = "Rip_Indra"
Part.Anchored = true
Part.CanCollide = false
Part.CanTouch = false
Part.Transparency = 1
do
	local PartName = workspace:FindFirstChild(Part.Name)
	if PartName and PartName ~= Part then
		PartName:Destroy()
	end
end
do
	pcall(function() if getgenv().TrigoHB then getgenv().TrigoHB:Disconnect() end end)
	pcall(function() if getgenv().TrigoStep then getgenv().TrigoStep:Disconnect() end end)
	local LocalPlayer = game.Players.LocalPlayer
	local started = false
	local priBusy, priAt = false, 0
	FPS.WhyActive = function()
		local why = {}
		for i = 1, #TweenFlags do
			if _G[TweenFlags[i]] then why[#why + 1] = TweenFlags[i] end
		end
		if getgenv().AutoMaterial then why[#why + 1] = "AutoMaterial" end
		if NextIs then why[#why + 1] = "NextIs" end
		if senth then why[#why + 1] = "senth" end
		if senth2 then why[#why + 1] = "senth2" end
		local o = Pri.owner()
		if o then why[#why + 1] = "Pri:" .. o end
		return why
	end
	local function farmWanted()
		if TweenFlagsActive() or getgenv().AutoMaterial or NextIs or senth or senth2 then
			return true
		end
		if Pri.owner() ~= nil then
			local now = os.clock()
			if now - priAt > 0.1 then
				priAt = now
				priBusy = Pri.busy() and true or false
			end
			return priBusy
		end
		priBusy = false
		return false
	end
	getgenv().TrigoStep = nil
	getgenv().TrigoHB = RunSer.Heartbeat:Connect(function()
		local wanted = farmWanted()
		if wanted then
			shouldTween = true
			FPS.Active = true
		else
			if FPS.Active then
				FPS.Active = false
				pcall(TweenStop)
			end
			shouldTween = false
		end
		local partOk = Part ~= nil and Part.Parent == workspace
		local onFarm = partOk and shouldTween and true or false
		getgenv().OnFarm = onFarm
		local ch = LocalPlayer.Character
		local hrp = ch and ch.PrimaryPart
		if not hrp or not partOk then return end
		if not started then
			Part.CFrame = hrp.CFrame
			started = true
		end
		if onFarm then
			_G.WasOnFarm = true
			if (hrp.Position - Part.Position).Magnitude <= 200 then
				hrp.CFrame = CFrame.new(Part.Position)
			else
				Part.CFrame = hrp.CFrame
			end
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			FPS.Hover = true
			FPS.NoCollide()
		else
			FPS.Hover = false
			if _G.WasOnFarm then
				_G.WasOnFarm = false
				for _, child in ipairs(ch:GetChildren()) do
					if child:IsA("BasePart") then child.CanCollide = true end
				end
			end
		end
	end)
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
game:GetService("TweenService")
game:GetService("RunService")
do
	local LocalPlayer = game:GetService("Players").LocalPlayer
	sea1 = game.PlaceId == 2753915549 or game.PlaceId == 85211729168715
	sea2 = game.PlaceId == 4442272183 or game.PlaceId == 79091703265657
	sea3 = game.PlaceId == 7449423635 or game.PlaceId == 100117331123089
	local t11 = {
		["Tween Speed"] = 200,
		["Bypass Teleport"] = false,
		["Up Y"] = false,
		["Up Y When Low Health"] = false,
		["Same Y"] = false
	}
	local cFrame = CFrame.new(10641.0918, -1953.92981, 9825.07031, -0.652825892, -9.2805891e-08, -0.757508039, -2.73638356e-08, 1, -9.89323823e-08, 0.757508039, -4.38572947e-08, -0.652825892)
	local cFrame2 = CFrame.new(-16271.126, 25.5847301, 1371.98755, 0.999396622, -5.78875188e-08, -0.0347310975, 5.52972779e-08, 1, -8.7544322e-08, 0.034731105, 8.28877091e-08, 0.999396741)
	Convert_CFrame = function(p39)
		if not p39 then
			return
		end
		if typeof(p39) == "Vector3" then
			return CFrame.new(p39)
		end
		if typeof(p39) == "CFrame" then
			return p39
		end
		if typeof(p39) == "Model" then
			return p39:GetPivot()
		end
		if p39.CFrame then
			return p39.CFrame
		end
		return nil
	end
	GetDistance = function(p40, p41, p42)
		if p40 == nil then
			return 9e9
		end
		local Character = LocalPlayer.Character
		if not Character then
			return 9e9
		end
		local Humanoid = Character:FindFirstChild("Humanoid")
		if not Humanoid or Humanoid.Health <= 0 then
			return 9e9
		end
		if p41 == nil then
			p41 = Character:FindFirstChild("HumanoidRootPart")
			if not p41 then
				return 9e9
			end
		end
		local v151 = Convert_CFrame(p40)
		local v152 = Convert_CFrame(p41)
		if p42 then
			return (Vector3.new(v151.X, 0, v151.Z) - Vector3.new(v152.X, 0, v152.Z)).Magnitude
		end
		return (v151.Position - v152.Position).Magnitude
	end
	InArea = function(p43)
		local _WorldOrigin = workspace:FindFirstChild("_WorldOrigin")
		if not _WorldOrigin then
			return {
				Name = ""
			}
		end
		local v154 = Convert_CFrame(p43)
		local children, v156 = _WorldOrigin.Locations:GetChildren()
		for _, v1 in next, children, v156 do
			if v1:FindFirstChild("Mesh") and (v154.Position - v1.Position).Magnitude <= v1.Mesh.Scale.X then
				return v1
			end
		end
		return {
			Name = ""
		}
	end
	GetSpawnPoint = function(p44)
		local Pirates_ = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("PlayerSpawns") and workspace._WorldOrigin.PlayerSpawns:FindFirstChild("Pirates")
		if not Pirates_ then
			return
		end
		local children, v161 = Pirates_:GetChildren()
		for _, v1 in next, children, v161 do
			if v1:FindFirstChild("Part") and (v1.Part.Position - p44.Position).Magnitude <= 2500 then
				return v1
			end
		end
	end
	CheckLegendaryItems = function()
		local function v164(p45)
			local children, v166 = LocalPlayer.Backpack:GetChildren()
			for _, v1 in next, children, v166 do
				if v1:IsA("Tool") then
					if v1.Name == p45 then
						return v1
					end
					if string.find(v1.Name, p45) then
						return v1
					end
				end
			end
			local children2, v170 = LocalPlayer.Character:GetChildren()
			for _, v1 in next, children2, v170 do
				if v1:IsA("Tool") and (v1.Name == p45 or string.find(v1.Name, p45)) then
					return v1
				end
			end
		end
		if v164("God's Chalice") or v164("Fist of Darkness") or v164("Sweet Chalice") or v164("Hallow Essence") or v164("Flower1") then
			return true
		end
		return false
	end
	WaitForHumanoid = function()
		local Character = LocalPlayer.Character
		if not Character then
			return nil
		end
		local Humanoid = Character:FindFirstChild("Humanoid")
		if Humanoid then
			return Humanoid
		end
		local v175 = tick() + 5
		local Humanoid2
		while true do
			if not (tick() < v175) then
				return nil
			end
			Humanoid2 = Character:FindFirstChild("Humanoid")
			if Humanoid2 then
				break
			end
			task.wait(0.1)
		end
		return Humanoid2
	end
	checkinventory = function(p46)
		if p46 then
			for _, v1 in pairs(FPS.Inventory(10)) do
				if v1.Name == p46 then
					return true
				end
			end
		end
		return false
	end
	getdis = function(p47, p48)
		local CFrame_ = p48 or LocalPlayer.Character.HumanoidRootPart.CFrame
		return (CFrame.new(p47.X, CFrame_.Y, p47.Z).Position - CFrame.new(CFrame_.X, CFrame_.Y, CFrame_.Z).Position).Magnitude
	end
	CanBypassTeleport = function(p49)
		local Name = InArea(p49).Name
		if Name == "" then
			return false
		end
		if t11["Bypass Teleport"] and not Name:find("Dimension") then
			if not (Name:find("Submerged") or Name == "Sealed Cavern") then
				if not Name:lower():find("under") and not CheckLegendaryItems() then
					if LocalPlayer.Data and LocalPlayer.Data.LastSpawnPoint and LocalPlayer.Data.LastSpawnPoint.Value == "SubmergedIsland" then
						return false
					end
					if GetDistance(p49.Position) <= 3500 then
						return false
					end
					return true
				end
			end
		end
		return false
	end
	GetBypassCFrame = function(p50)
		local huge = math.huge
		local v182
		local children = workspace._WorldOrigin.PlayerSpawns.Pirates:GetChildren()
		local HumanoidRootPart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not HumanoidRootPart then
			return nil
		end
		for _, v1 in next, children, nil do
			if v1:FindFirstChild("Part") and (p50.Position - HumanoidRootPart.Position).Magnitude >= 3000 and GetSpawnPoint(v1.Part) ~= GetSpawnPoint(HumanoidRootPart) and (v1.Part.Position - HumanoidRootPart.Position).Magnitude <= 10000 and (v1.Part.Position - p50.Position).Magnitude <= huge then
				huge = (v1.Part.Position - p50.Position).Magnitude
				v182 = v1
			end
		end
		return v182
	end
	BypassTP = function(p51)
		local Character = LocalPlayer.Character
		if not Character then
			return
		end
		local v188 = WaitForHumanoid()
		if not v188 or v188.Health <= 0 then
			return
		end
		if CanBypassTeleport(p51) and GetBypassCFrame(p51) then
			local v189 = GetBypassCFrame(p51)
			if v189 and v189:FindFirstChild("Part") then
				Character.LastSpawnPoint.Disabled = true
				ReplicatedStorage.Remotes.CommF_:InvokeServer("SetLastSpawnPoint", v189.Name)
				ReplicatedStorage.Remotes.CommF_:InvokeServer("SetSpawnPoint")
				Character:PivotTo(v189.Part.CFrame)
				v188:ChangeState(15)
				while true do
					task.wait()
					if not LocalPlayer.Character then
						continue
					end
					if WaitForHumanoid() and WaitForHumanoid().Health > 0 then
						break
					end
				end
			end
		end
	end
	totopofgreattree = function()
		if getdis(CFrame.new(28310.0234, 14895.1123, 109.456741)) > 1500 then
			ReplicatedStorage.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(28310.0234, 14895.1123, 109.456741))
			wait(0.3)
		end
		local cFrame3 = CFrame.new(28607.5352, 14896.5449, 106.011726)
		_tp(cFrame3)
		repeat
			wait()
		until getdis(cFrame3) <= 5
		wait(0.5)
		for i = 1, 4 do
			ReplicatedStorage.Remotes.CommF_:InvokeServer("RaceV4Progress", "TeleportBack")
		end
	end
	requestentrance = function(p52)
		local Position = p52
		if typeof(p52) == "CFrame" then
			Position = p52.Position
		end
		local t12
		if sea1 then
			t12 = {
				Sky3 = Vector3.new(-7894, 5547, -380),
				Sky3Exit = Vector3.new(-4607, 874, -1667),
				UnderWater = Vector3.new(61163, 11, 1819),
				["Underwater City"] = Vector3.new(61165.19140625, 0.18704631924629211, 1897.379150390625),
				["Pirate Village"] = Vector3.new(-1242.4625244140625, 4.7870597839355469, 3901.282958984375),
				UnderwaterExit = Vector3.new(4050, -1, -1814)
			}
		elseif sea2 then
			t12 = {
				["Swan Mansion"] = Vector3.new(-390, 332, 673),
				["Swan Room"] = Vector3.new(2285, 15, 905),
				["Cursed Ship"] = Vector3.new(923, 126, 32852),
				["Zombie Island"] = Vector3.new(-6509, 83, -133)
			}
		else
			t12 = {
				["Hydra Island"] = Vector3.new(5657.88623046875, 1013.0790405273438, -335.4996337890625),
				Mansion = Vector3.new(-12462, 375, -7552),
				Castle = Vector3.new(-5036, 315, -3179),
				["Temple of Time"] = Vector3.new(28286, 14897, 103),
				["Greate Tree"] = Vector3.new(3024.1709, 2280.69434, -7325.12793)
			}
			if not checkinventory("Valkyrie Helm") then
				return
			end
		end
		local v194
		local huge = math.huge
		for _, v1 in pairs(t12) do
			local Magnitude = typeof(v1) == "Vector3" and (v1 - Position).Magnitude or (v1.Position - Position).Magnitude
			if Magnitude < huge then
				huge = Magnitude
				v194 = v1
			end
		end
		if v194 and huge and huge < getdis(p52) then
			pcall(function()
				if _G.TweenCache then
					_G.TweenCache:Cancel()
				end
			end)
			local ok = not (typeof(v194) == "Vector3" and v194.X == 3024.1709 and v194.Y == 2280.69434 and v194.Z == -7325.12793)
			if not ok then
				ok = not (ReplicatedStorage.Remotes.CommF_:InvokeServer("RaceV4Progress", "Check") >= 2)
			end
			if ok then
				if huge < getdis(p52) then
					ReplicatedStorage.Remotes.CommF_:InvokeServer("requestEntrance", typeof(v194) == "Vector3" and v194 or v194.Position)
					wait(1)
				end
			else
				totopofgreattree()
				wait(1)
			end
		end
	end
	_tp = function(p53)
		local cFrame3
		if typeof(p53) == "Vector3" then
			cFrame3 = CFrame.new(p53)
		elseif typeof(p53) == "CFrame" then
			cFrame3 = p53
		else
			cFrame3 = p53 and p53.CFrame
		end
		if not cFrame3 then
			return
		end
		if os.clock() - (FPS.StopAt or -math.huge) < 3 and not (TweenFlagsActive() or Pri.busy() or getgenv().AutoMaterial or NextIs or senth or senth2) then
			return
		end
		shouldTween = true
		if not plr.Character or not plr.Character:FindFirstChild("HumanoidRootPart") then
			return
		end
		local HumanoidRootPart = plr.Character.HumanoidRootPart
		do
			local last = FPS.LastTween
			if last and last.PlaybackState == Enum.PlaybackState.Playing then
				local d = (FPS.LastTarget - cFrame3.Position).Magnitude
				if d < 1.5 or (d < 6 and os.clock() - FPS.LastTweenAt < 0.1) then
					FPS.LastTweenAt = os.clock()
					return last
				end
			end
		end
		getgenv().OnFarm = false
		local farDist = (cFrame3.Position - HumanoidRootPart.Position).Magnitude
		if farDist > 1500 then
			pcall(function()
				if CanBypassTeleport(cFrame3) then
					BypassTP(cFrame3)
					task.wait(0.5)
				end
			end)
			pcall(function()
				requestentrance(p53)
			end)
		end
		if sea3 and farDist > 1500 then
			if getdis(cFrame3.Position, cFrame.Position) < 2000 then
				local HumanoidRootPart2 = plr.Character.HumanoidRootPart
				if math.abs(cFrame.Position.Y - HumanoidRootPart2.CFrame.Y) > 1000 then
					repeat
						task.wait()
						old_tp(cFrame2)
						if getdis(cFrame2) < 10 then
							local Net = ReplicatedStorage.Modules.Net
							Net["RF/SubmarineWorkerSpeak"]:InvokeServer("AskKilledTikiBoss")
							task.wait(0.5)
							Net["RF/SubmarineWorkerSpeak"]:InvokeServer("TravelToSubmergedIsland")
						end
					until getdis(cFrame3.Position) < 2000
					task.wait(0.6)
					pcall(function()
						if HumanoidRootPart2:FindFirstChild("BodyClip") then
							HumanoidRootPart2.BodyClip:Destroy()
						end
					end)
				end
			end
		end
		local Magnitude = (cFrame3.Position - HumanoidRootPart.Position).Magnitude
		local tweenInfo = TweenInfo.new(Magnitude / (Magnitude <= 15 and (getgenv().TweenSpeedNear or 180) or getgenv().TweenSpeedFar or 150), Enum.EasingStyle.Linear)
		local tween = game:GetService("TweenService"):Create(Part, tweenInfo, {
			CFrame = CFrame.new(cFrame3.Position)
		})
		if FPS.LastTween and FPS.LastTween.PlaybackState == Enum.PlaybackState.Playing then
			FPS.LastTween:Cancel()
		end
		if (Part.Position - HumanoidRootPart.Position).Magnitude > 10 then
			Part.CFrame = HumanoidRootPart.CFrame
		end
		if plr.Character.Humanoid.Sit == true then
			Part.CFrame = CFrame.new(Part.Position.X, cFrame3.Y, Part.Position.Z)
		end
		FPS.LastTween, FPS.LastTarget, FPS.LastTweenAt = tween, cFrame3.Position, os.clock()
		tween:Play()
		task.spawn(function()
			local off = 0
			while tween.PlaybackState == Enum.PlaybackState.Playing do
				if shouldTween then
					off = 0
				else
					off += 1
				end
				if off >= 5 then
					tween:Cancel()
					break
				end
				if FPS.LastTween == tween then FPS.LastTweenAt = os.clock() end
				task.wait(0.1)
			end
			getgenv().OnFarm = true
		end)
		return tween
	end
end
-- Instant TP (Gravity): on long trips, fire Gravity F and move to the destination in the same
-- moment, hold the position while the skill is active, then let the normal tween finish.
-- Any failure falls back to the original _tp (tween / bypass).
do
	local RunService = game:GetService("RunService")
	local VIM = game:GetService("VirtualInputManager")
	local lp = game:GetService("Players").LocalPlayer
	local FRUIT = "Gravity-Gravity"
	local KEY = "F"
	local MIN_DIST = 1500       -- only jump on trips longer than this
	local MAX_Y_DIFF = 800      -- skip big height changes (sky islands, temples use their own flow)
	local HOLD_TIME = 1.2       -- seconds to hold the landing position
	local SPAM_TIME = 2         -- seconds to spam-tap F after landing to get off the meteor
	local SPAM_PRESS = 0.05     -- how long each tap holds F
	local SPAM_GAP = 0.08       -- pause between taps
	local LAND_OK = 250         -- success if within this distance of the target after the hold
	local FAIL_COOLDOWN = 10    -- after a failed jump, tween normally for this long
	local MIN_INTERVAL = 4      -- minimum seconds between jump attempts
	local MIN_ENERGY = 50
	local busy, lastFail, lastTry = false, -math.huge, -math.huge
	local origTp = _tp

	-- while a jump is running, don't let the farm loop swap the fruit out for melee
	local origEquip = EquipWeapon
	EquipWeapon = function(name)
		if busy and name ~= FRUIT then
			return
		end
		return origEquip(name)
	end

	local function getTool()
		local ch = lp.Character
		if not ch then return nil end
		return ch:FindFirstChild(FRUIT) or lp.Backpack:FindFirstChild(FRUIT)
	end

	local function enoughEnergy()
		local ok, v = pcall(function() return lp.Character.Energy.Value end)
		return ok and v >= MIN_ENERGY
	end

	-- same readiness test the script uses for other skills; unknown state counts as ready
	local function skillReady()
		local ok, res = pcall(function()
			local main = lp.PlayerGui:FindFirstChild("Main")
			local skills = main and main:FindFirstChild("Skills")
			local fr = skills and skills:FindFirstChild(FRUIT)
			local sk = fr and fr:FindFirstChild(KEY)
			if not sk then return true end
			local title = sk:FindFirstChild("Title")
			if title and title:IsA("TextLabel") and title.TextColor3.R < 0.5 then return false end
			local cd = sk:FindFirstChild("Cooldown")
			if cd and (cd.Size.X.Scale > 0 or cd.AbsoluteSize.X > 0) then return false end
			return true
		end)
		return ok and res
	end

	local function jump(targetPos)
		local ch = lp.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not (hum and hrp) or hum.Health <= 0 then return false end
		local tool = getTool()
		if not tool then return false end
		if tool.Parent ~= ch then
			hum:EquipTool(tool)
			local t0 = os.clock()
			while tool.Parent ~= ch and os.clock() - t0 < 1 do task.wait() end
			if tool.Parent ~= ch then return false end
			task.wait(0.15)
		end
		if not skillReady() then return false end
		local landing = CFrame.new(targetPos)
		pcall(function()
			if FPS.LastTween and FPS.LastTween.PlaybackState == Enum.PlaybackState.Playing then
				FPS.LastTween:Cancel()
			end
		end)
		-- press and HOLD F (the skill is hold-to-ride), and move in the same moment
		VIM:SendKeyEvent(true, KEY, false, game)
		hrp.CFrame = landing
		pcall(function() Part.CFrame = landing end)
		-- keep F held and the position pinned while the skill is active
		local t0 = os.clock()
		local alive = true
		while os.clock() - t0 < HOLD_TIME do
			RunService.Heartbeat:Wait()
			local h = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			if not h then alive = false break end
			h.CFrame = landing
			h.AssemblyLinearVelocity = Vector3.zero
			pcall(function() Part.CFrame = landing end)
		end
		-- arrived: release F, then spam-tap F for SPAM_TIME seconds to get off the meteor.
		-- If the cooldown display is readable, stop as soon as a tap registers (F ready -> on cooldown)
		-- so we don't toggle back on; otherwise spam until the time is up.
		VIM:SendKeyEvent(false, KEY, false, game)
		local t1 = os.clock()
		while alive and os.clock() - t1 < SPAM_TIME do
			if not (lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")) then alive = false break end
			if tool.Parent ~= lp.Character then
				pcall(function() lp.Character.Humanoid:EquipTool(tool) end)
				task.wait(0.05)
			end
			local wasReady = skillReady()
			VIM:SendKeyEvent(true, KEY, false, game)
			task.wait(SPAM_PRESS)
			VIM:SendKeyEvent(false, KEY, false, game)
			task.wait(SPAM_GAP)
			if wasReady and not skillReady() then break end -- the tap registered, stop here
		end
		VIM:SendKeyEvent(false, KEY, false, game)
		if not alive then return false end
		local h = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		return h ~= nil and (h.Position - targetPos).Magnitude <= LAND_OK
	end

	_tp = function(p53)
		if busy then
			return nil
		end
		if not _G.InstantTPGravity then
			return origTp(p53)
		end
		local cf
		if typeof(p53) == "Vector3" then
			cf = CFrame.new(p53)
		elseif typeof(p53) == "CFrame" then
			cf = p53
		else
			cf = p53 and p53.CFrame
		end
		local ch = lp.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not (cf and hrp and hum) or hum.Health <= 0 or hum.Sit then
			return origTp(p53)
		end
		local now = os.clock()
		if now - lastFail < FAIL_COOLDOWN or now - lastTry < MIN_INTERVAL then
			return origTp(p53)
		end
		local targetPos = cf.Position
		local dist = (targetPos - hrp.Position).Magnitude
		-- the height guard only protects farming; an explicit Travel trip may go to sky islands
		local travelling = _G.TrigoTravel == true
		if dist <= MIN_DIST or (not travelling and math.abs(targetPos.Y - hrp.Position.Y) > MAX_Y_DIFF) then
			return origTp(p53)
		end
		-- same gate the original _tp uses before it moves anything
		if now - (FPS.StopAt or -math.huge) < 3 and not (TweenFlagsActive() or Pri.busy() or getgenv().AutoMaterial or NextIs or senth or senth2) then
			return origTp(p53)
		end
		if not getTool() or not enoughEnergy() then
			return origTp(p53)
		end
		busy = true
		lastTry = now
		local ok, landed = pcall(jump, targetPos)
		busy = false
		if not (ok and landed) then
			lastFail = os.clock()
		end
		return origTp(p53)
	end
end
old_tp = function(p54)
	if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
		plr.Character.HumanoidRootPart.CFrame = p54
	end
end
TeleportToTarget = function(p55)
	local v207 = _tp(p55)
	if v207 then
		v207.Completed:Wait()
	end
	task.wait(0.1)
end
notween = function(p56)
	plr.Character.HumanoidRootPart.CFrame = p56
end
do
	BTP = function(p57)
		local LocalPlayer = game.Players.LocalPlayer
		local HumanoidRootPart = LocalPlayer.Character.HumanoidRootPart
		local Humanoid = LocalPlayer.Character.Humanoid
		local Main = LocalPlayer.PlayerGui.Main
		local Position = HumanoidRootPart.Position
		local tries = 0
		repeat
			tries += 1
			if tries > 12 then
				break
			end
			Humanoid.Health = 0
			HumanoidRootPart.CFrame = p57
			Main.Quest.Visible = false
			if (HumanoidRootPart.Position - Position).Magnitude > 1 then
				Position = HumanoidRootPart.Position
				HumanoidRootPart.CFrame = p57
			end
			task.wait(0.5)
		until (p57.Position - HumanoidRootPart.Position).Magnitude <= 2000
	end
end
TweenFlags = {
	"Auto_StartRaid",
	"SailBoat_Hydra",
	"WardenBoss",
	"HighestMirage",
	"HCM",
	"PGB",
	"Leviathan1",
	"Complete_Trials",
	"Prefully",
	"Prehis_Find",
	"Prehis_Skills",
	"Prehis_DB",
	"Prehis_DE",
	"CollectPresent",
	"AutoLawKak",
	"TpLab",
	"AutoPhoenixF",
	"AutoFarmChest",
	"AutoBerry",
	"AutoBerryH",
	"AutoHytHallow",
	"LongsWord",
	"AutoHolyTorch",
	"AutoSaber",
	"FarmMastery_Dev",
	"CitizenQuest",
	"AutoEctoplasm",
	"Auto_Rainbow_Haki",
	"obsFarm",
	"Doughv2",
	"AuraBoss",
	"Raiding",
	"Bartilo_Quest",
	"Level",
	"FarmEliteHunt",
	"AutoZou",
	"AutoFarm_Bone",
	"CraftVM",
	"FrozenTP",
	"TPDoor",
	"AcientOne",
	"AutoFarmNear",
	"DarkBladev3",
	"AutoFarmRaid",
	"Auto_Cake_Prince",
	"Addealer",
	"FindMirage",
	"FarmChestM",
	"Shark",
	"TerrorShark",
	"Piranha",
	"MobCrew",
	"SeaBeast1",
	"FishBoat",
	"Auto_Tushita",
	"AutoMatSoul",
	"AutoKenVTWO",
	"AutoFMon",
	"Auto_Soul_Guitar",
	"TPGEAR",
	"AutoSaw",
	"AutoTridentW2",
	"AutoEvoRace",
	"AutoGetQuestBounty",
	"TravelDres",
	"Defeating",
	"DummyMan",
	"Auto_Yama",
	"AutoEcBoss",
	"Auto_Mink",
	"Auto_Human",
	"Auto_Skypiea",
	"Auto_Fish",
	"CDK_TS",
	"CDK_YM",
	"CDK",
	"AutoFarmGodChalice",
	"AutoFistDarkness",
	"AutoMiror",
	"Teleport",
	"Praying",
	"TryLucky",
	"AutoUnHaki",
	"AutoRipIngay",
	"SailBoats",
	"FarmGodChalice",
	"Lvthan",
	"beasthunter",
	"DangerLV",
	"tweenKitsune",
	"Collect_Ember",
	"AutofindKitIs",
	"snaguine",
	"tweenKitShrine",
	"Tp_LgS",
	"Tp_MasterA",
	"tweenShrine",
	"FarmMastery_G",
	"FarmMastery_S",
	"FarmBoss",
	"AutoFarmAllBoss",
	"AutoFishSlap",
	"FarmTyrant",
	"FarmPhaBinh",
	"AutoSpawnCP",
	"FarmEliteHop",
	"AutoHop_Dough",
	"AutoDoughKing",
	"AutoAttackDoughKing",
	"StartEvent",
	"AutoMysticIsland",
	"AutoStartPrehistoric",
	"AutoAttackRipIndra",
	"AutoFarmIsland",
	"AutoFarmCandy",
	"AutoTP_Gift",
	"AutoTPGift",
	"AutoTPAndCollect",
	"MasterAutoLevel",
	"MasterAutoCandy",
	"TrigoEvent",
	"TrigoTravel",
}
TweenFlagsActive = function()
	for i = 1, #TweenFlags do
		if _G[TweenFlags[i]] then
			return true
		end
	end
	return false
end
do
	pcall(function() if plr.Character then if plr.Character:FindFirstChild("highlight") then plr.Character:FindFirstChild("highlight"):Destroy() end local hrp = plr.Character:FindFirstChild("HumanoidRootPart") if hrp and hrp:FindFirstChild("BodyClip") then hrp:FindFirstChild("BodyClip"):Destroy() end end shouldTween = false end)
	FPS.Active = false
	FPS.Release = function()
		FPS.ReleaseToken = (FPS.ReleaseToken or 0) + 1
		local token, t0 = FPS.ReleaseToken, os.clock()
		pcall(function()
			local ch = plr.Character
			if not ch then return end
			for _, c in ipairs(ch:GetChildren()) do
				if c:IsA("BasePart") then c.CanCollide = true end
			end
			local hrp = ch:FindFirstChild("HumanoidRootPart")
			if hrp then
				for _, c in ipairs(hrp:GetChildren()) do
					if c:IsA("BodyMover") then c:Destroy() end
				end
			end
		end)
		local conn
		conn = RunSer.Heartbeat:Connect(function()
			if token ~= FPS.ReleaseToken or os.clock() - t0 > 1.5 or FPS.Active then
				conn:Disconnect()
				return
			end
			pcall(function()
				local ch = plr.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
				if not (hum and hrp) or hum.Health <= 0 then return end
				if hrp.Anchored then hrp.Anchored = false end
				if hum.PlatformStand then hum.PlatformStand = false end
				if hum.FloorMaterial == Enum.Material.Air then
					local v = hrp.AssemblyLinearVelocity
					if math.abs(v.Y) < 0.5 then
						hrp.AssemblyLinearVelocity = Vector3.new(v.X, -25, v.Z)
						hum:ChangeState(Enum.HumanoidStateType.Freefall)
					end
				end
			end)
		end)
	end
	TweenStop = function()
		FPS.StopAt = os.clock()
		shouldTween = false
		getgenv().OnFarm = false
		FPS.Hover = false
		pcall(function()
			if FPS.LastTween and FPS.LastTween.PlaybackState == Enum.PlaybackState.Playing then
				FPS.LastTween:Cancel()
			end
			FPS.LastTween = nil
			FPS.LastTweenAt = -math.huge
			local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp and Part and Part.Parent == workspace then
				Part.CFrame = hrp.CFrame
			end
		end)
		pcall(function()
			local ch = plr.Character
			if not ch then return end
			local hrp = ch:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:FindFirstChild("BodyClip") then hrp.BodyClip:Destroy() end
			if ch:FindFirstChild("highlight") then ch.highlight:Destroy() end
			if _G.WasOnFarm then
				_G.WasOnFarm = false
				for _, c in ipairs(ch:GetChildren()) do
					if c:IsA("BasePart") then c.CanCollide = true end
				end
			end
		end)
		FPS.Release()
	end
	TweenEvaluate = function(force)
		local active
		if force then
			active = TweenFlagsActive() or getgenv().AutoMaterial
		else
			active = TweenFlagsActive() or Pri.busy() or getgenv().AutoMaterial or NextIs or senth or senth2
		end
		if active then
			FPS.Active = true
			shouldTween = true
			local ch = plr.Character
			if ch then
				local hrp = ch:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:FindFirstChild("BodyClip") then hrp.BodyClip:Destroy() end
				if ch:FindFirstChild("highlight") then ch.highlight:Destroy() end
			end
			if (FPS.LastTween and FPS.LastTween.PlaybackState == Enum.PlaybackState.Playing) or os.clock() - (FPS.LastTweenAt or 0) < 6 then FPS.NoCollide() end
		else
			if FPS.Active then
				FPS.Active = false
				TweenStop()
			end
			shouldTween = false
		end
	end
	spawn(function()
		while task.wait(0.1) do
			pcall(TweenEvaluate)
		end
	end)
end
QuestB = function()
	if World1 then
		if _G.FindBoss == "The Gorilla King" then
			bMon = "The Gorilla King"
			Qname = "JungleQuest"
			Qdata = 3
			PosQBoss = CFrame.new(-1601.6553955078, 36.85213470459, 153.38809204102)
			PosB = CFrame.new(-1088.75977, 8.13463783, -488.559906, -0.707134247, 0, 0.707079291, 0, 1, 0, -0.707079291, 0, -0.707134247)
		elseif _G.FindBoss == "Bobby" then
			bMon = "Bobby"
			Qname = "BuggyQuest1"
			Qdata = 3
			PosQBoss = CFrame.new(-1140.1761474609, 4.752049446106, 3827.4057617188)
			PosB = CFrame.new(-1087.3760986328, 46.949409484863, 4040.1462402344)
		elseif _G.FindBoss == "The Saw" then
			bMon = "The Saw"
			PosB = CFrame.new(-784.89715576172, 72.427383422852, 1603.5822753906)
		elseif _G.FindBoss == "Yeti" then
			bMon = "Yeti"
			Qname = "SnowQuest"
			Qdata = 3
			PosQBoss = CFrame.new(1386.8073730469, 87.272789001465, -1298.3576660156)
			PosB = CFrame.new(1218.7956542969, 138.01184082031, -1488.0262451172)
		elseif _G.FindBoss == "Mob Leader" then
			bMon = "Mob Leader"
			PosB = CFrame.new(-2844.7307128906, 7.4180502891541, 5356.6723632813)
		elseif _G.FindBoss == "Vice Admiral" then
			bMon = "Vice Admiral"
			Qname = "MarineQuest2"
			Qdata = 2
			PosQBoss = CFrame.new(-5036.2465820313, 28.677835464478, 4324.56640625)
			PosB = CFrame.new(-5006.5454101563, 88.032081604004, 4353.162109375)
		elseif _G.FindBoss == "Saber Expert" then
			bMon = "Saber Expert"
			PosB = CFrame.new(-1458.89502, 29.8870335, -50.633564)
		elseif _G.FindBoss == "Warden" then
			bMon = "Warden"
			Qname = "ImpelQuest"
			Qdata = 1
			PosB = CFrame.new(5278.04932, 2.15167475, 944.101929, 0.220546961, -4.49946401e-06, 0.975376427, -1.95412576e-05, 1, 9.03162072e-06, -0.975376427, -2.10519756e-05, 0.220546961)
			PosQBoss = CFrame.new(5191.86133, 2.84020686, 686.438721, -0.731384635, 0, 0.681965172, 0, 1, 0, -0.681965172, 0, -0.731384635)
		elseif _G.FindBoss == "Chief Warden" then
			bMon = "Chief Warden"
			Qname = "ImpelQuest"
			Qdata = 2
			PosB = CFrame.new(5206.92578, 0.997753382, 814.976746, 0.342041343, -0.00062915677, 0.939684749, 0.00191645394, 0.999998152, -2.80422337e-05, -0.939682961, 0.00181045406, 0.342041939)
			PosQBoss = CFrame.new(5191.86133, 2.84020686, 686.438721, -0.731384635, 0, 0.681965172, 0, 1, 0, -0.681965172, 0, -0.731384635)
		elseif _G.FindBoss == "Swan" then
			bMon = "Swan"
			Qname = "ImpelQuest"
			Qdata = 3
			PosB = CFrame.new(5325.09619, 7.03906584, 719.570679, -0.309060812, 0, 0.951042235, 0, 1, 0, -0.951042235, 0, -0.309060812)
			PosQBoss = CFrame.new(5191.86133, 2.84020686, 686.438721, -0.731384635, 0, 0.681965172, 0, 1, 0, -0.681965172, 0, -0.731384635)
		elseif _G.FindBoss == "Magma Admiral" then
			bMon = "Magma Admiral"
			Qname = "MagmaQuest"
			Qdata = 3
			PosQBoss = CFrame.new(-5314.6220703125, 12.262420654297, 8517.279296875)
			PosB = CFrame.new(-5765.8969726563, 82.92064666748, 8718.3046875)
		elseif _G.FindBoss == "Fishman Lord" then
			bMon = "Fishman Lord"
			Qname = "FishmanQuest"
			Qdata = 3
			PosQBoss = CFrame.new(61122.65234375, 18.497442245483, 1569.3997802734)
			PosB = CFrame.new(61260.15234375, 30.950881958008, 1193.4329833984)
		elseif _G.FindBoss == "Wysper" then
			bMon = "Wysper"
			Qname = "SkyExp1Quest"
			Qdata = 3
			PosQBoss = CFrame.new(-7861.947265625, 5545.517578125, -379.85974121094)
			PosB = CFrame.new(-7866.1333007813, 5576.4311523438, -546.74816894531)
		elseif _G.FindBoss == "Thunder God" then
			bMon = "Thunder God"
			Qname = "SkyExp2Quest"
			Qdata = 3
			PosQBoss = CFrame.new(-7903.3828125, 5635.9897460938, -1410.923828125)
			PosB = CFrame.new(-7994.984375, 5761.025390625, -2088.6479492188)
		elseif _G.FindBoss == "Cyborg" then
			bMon = "Cyborg"
			Qname = "FountainQuest"
			Qdata = 3
			PosQBoss = CFrame.new(5258.2788085938, 38.526931762695, 4050.044921875)
			PosB = CFrame.new(6094.0249023438, 73.770050048828, 3825.7348632813)
		elseif _G.FindBoss == "Ice Admiral" then
			bMon = "Ice Admiral"
			Qdata = nil
			PosQBoss = CFrame.new(1266.08948, 26.1757946, -1399.57678, -0.573599219, 0, -0.81913656, 0, 1, 0, 0.81913656, 0, -0.573599219)
			PosB = CFrame.new(1266.08948, 26.1757946, -1399.57678, -0.573599219, 0, -0.81913656, 0, 1, 0, 0.81913656, 0, -0.573599219)
		elseif _G.FindBoss == "Greybeard" then
			bMon = "Greybeard"
			Qdata = nil
			PosQBoss = CFrame.new(-5081.3452148438, 85.221641540527, 4257.3588867188)
			PosB = CFrame.new(-5081.3452148438, 85.221641540527, 4257.3588867188)
		end
	end
	if World2 then
		if _G.FindBoss == "Diamond" then
			bMon = "Diamond"
			Qname = "Area1Quest"
			Qdata = 3
			PosQBoss = CFrame.new(-427.5666809082, 73.313781738281, 1835.4208984375)
			PosB = CFrame.new(-1576.7166748047, 198.59265136719, 13.724286079407)
		elseif _G.FindBoss == "Jeremy" then
			bMon = "Jeremy"
			Qname = "Area2Quest"
			Qdata = 3
			PosQBoss = CFrame.new(636.79943847656, 73.413787841797, 918.00415039063)
			PosB = CFrame.new(2006.9261474609, 448.95666503906, 853.98284912109)
		elseif _G.FindBoss == "Orbitus" then
			bMon = "Orbitus"
			Qname = "MarineQuest3"
			Qdata = 3
			PosQBoss = CFrame.new(-2441.986328125, 73.359344482422, -3217.5324707031)
			PosB = CFrame.new(-2172.7399902344, 103.32216644287, -4015.025390625)
		elseif _G.FindBoss == "Don Swan" then
			bMon = "Don Swan"
			PosB = CFrame.new(2286.2004394531, 15.177839279175, 863.8388671875)
		elseif _G.FindBoss == "Smoke Admiral" then
			bMon = "Smoke Admiral"
			Qname = "IceSideQuest"
			Qdata = 3
			PosQBoss = CFrame.new(-5429.0473632813, 15.977565765381, -5297.9614257813)
			PosB = CFrame.new(-5275.1987304688, 20.757257461548, -5260.6669921875)
		elseif _G.FindBoss == "Awakened Ice Admiral" then
			bMon = "Awakened Ice Admiral"
			Qname = "FrostQuest"
			Qdata = 3
			PosQBoss = CFrame.new(5668.9780273438, 28.519989013672, -6483.3520507813)
			PosB = CFrame.new(6403.5439453125, 340.29766845703, -6894.5595703125)
		elseif _G.FindBoss == "Tide Keeper" then
			bMon = "Tide Keeper"
			Qname = "ForgottenQuest"
			Qdata = 3
			PosQBoss = CFrame.new(-3053.9814453125, 237.18954467773, -10145.0390625)
			PosB = CFrame.new(-3795.6423339844, 105.88877105713, -11421.307617188)
		elseif _G.FindBoss == "Darkbeard" then
			bMon = "Darkbeard"
			Qdata = nil
			PosQBoss = CFrame.new(3677.08203125, 62.751937866211, -3144.8332519531)
			PosB = CFrame.new(3677.08203125, 62.751937866211, -3144.8332519531)
		elseif _G.FindBoss == "Cursed Captain" then
			bMon = "Cursed Captain"
			Qdata = nil
			PosQBoss = CFrame.new(916.928589, 181.092773, 33422)
			PosB = CFrame.new(916.928589, 181.092773, 33422)
		elseif _G.FindBoss == "Order" then
			bMon = "Order"
			Qdata = nil
			PosQBoss = CFrame.new(-6217.2021484375, 28.047645568848, -5053.1357421875)
			PosB = CFrame.new(-6217.2021484375, 28.047645568848, -5053.1357421875)
		end
	end
	if World3 then
		if _G.FindBoss == "Stone" then
			bMon = "Stone"
			Qname = "PiratePortQuest"
			Qdata = 3
			PosQBoss = CFrame.new(-289.76705932617, 43.819011688232, 5579.9384765625)
			PosB = CFrame.new(-1027.6512451172, 92.404174804688, 6578.8530273438)
		elseif _G.FindBoss == "Hydra Leader" then
			bMon = "Hydra Leader"
			Qname = "VenomCrewQuest"
			Qdata = 3
			PosQBoss = CFrame.new(5211.021484375, 1004.35778859375, 758.18475341796875)
			PosB = CFrame.new(5821.89794921875, 1019.0950927734375, -73.719230651855469)
		elseif _G.FindBoss == "Kilo Admiral" then
			bMon = "Kilo Admiral"
			Qname = "MarineTreeIsland"
			Qdata = 3
			PosQBoss = CFrame.new(2179.3010253906, 28.731239318848, -6739.9741210938)
			PosB = CFrame.new(2764.2233886719, 432.46154785156, -7144.4580078125)
		elseif _G.FindBoss == "Captain Elephant" then
			bMon = "Captain Elephant"
			Qname = "DeepForestIsland"
			Qdata = 3
			PosQBoss = CFrame.new(-13232.682617188, 332.40396118164, -7626.01171875)
			PosB = CFrame.new(-13376.7578125, 433.28689575195, -8071.392578125)
		elseif _G.FindBoss == "Beautiful Pirate" then
			bMon = "Beautiful Pirate"
			Qname = "DeepForestIsland2"
			Qdata = 3
			PosQBoss = CFrame.new(-12682.096679688, 390.88653564453, -9902.1240234375)
			PosB = CFrame.new(5283.609375, 22.56223487854, -110.78285217285)
		elseif _G.FindBoss == "Cake Queen" then
			bMon = "Cake Queen"
			Qname = "IceCreamIslandQuest"
			Qdata = 3
			PosQBoss = CFrame.new(-819.376709, 64.9259796, -10967.2832, -0.766061664, 0, 0.642767608, 0, 1, 0, -0.642767608, 0, -0.766061664)
			PosB = CFrame.new(-678.648804, 381.353943, -11114.2012, -0.908641815, 0.00149294338, 0.41757378, 0.00837114919, 0.999857843, 0.0146408929, -0.417492568, 0.0167988986, -0.90852499)
		elseif _G.FindBoss == "Longma" then
			bMon = "Longma"
			Qdata = nil
			PosQBoss = CFrame.new(-10238.875976563, 389.7912902832, -9549.7939453125)
			PosB = CFrame.new(-10238.875976563, 389.7912902832, -9549.7939453125)
		elseif _G.FindBoss == "Soul Reaper" then
			bMon = "Soul Reaper"
			Qdata = nil
			PosQBoss = CFrame.new(-9524.7890625, 315.80429077148, 6655.7192382813)
			PosB = CFrame.new(-9524.7890625, 315.80429077148, 6655.7192382813)
		end
	end
end
QuestBeta = function()
	QuestB()
	return {
		[0] = _G.FindBoss,
		bMon,
		Qdata,
		Qname,
		PosB,
		PosQBoss
	}
end
do
	local Quests = require(game:GetService("ReplicatedStorage"):WaitForChild("Quests"))
	local GuideModule = require(game:GetService("ReplicatedStorage"):WaitForChild("GuideModule"))
	local t13 = {
		"MarineQuest",
		"BartiloQuest",
		"CitizenQuest",
		"Trainees"
	}
	CheckSea = function(p58)
		if (game.PlaceId == 2753915549 or game.PlaceId == 85211729168715) and p58 == 1 then
			return true
		end
		if (game.PlaceId == 4442272183 or game.PlaceId == 79091703265657) and p58 == 2 then
			return true
		end
		if (game.PlaceId == 7449423635 or game.PlaceId == 100117331123089) and p58 == 3 then
			return true
		end
		return false
	end
	GetQuestPointFromNPC = function(p59)
		for _, child in pairs(workspace.NPCs:GetChildren()) do
			if child.Name == p59 and child:FindFirstChild("HumanoidRootPart") then
				return child.HumanoidRootPart.CFrame
			end
		end
		for _, child in pairs(replicated.NPCs:GetChildren()) do
			if child.Name == p59 and child:FindFirstChild("HumanoidRootPart") then
				return child.HumanoidRootPart.CFrame
			end
		end
		return nil
	end
	GetQuests = function()
		local Value = plr.Data.Level.Value
		local n1 = 0
		local t14 = {}
		if Value >= 700 and CheckSea(1) then
			t14.Mob = "Galley Captain"
			t14.NameQuest = "FountainQuest"
			t14.ID = 2
			t14.LevelReq = 700
		elseif Value >= 1500 and CheckSea(2) then
			t14.Mob = "Water Fighter"
			t14.NameQuest = "ForgottenQuest"
			t14.ID = 2
			t14.LevelReq = 1450
		else
			for k, Quest in pairs(Quests) do
				for k2, v1 in pairs(Quest) do
					local LevelReq = v1.LevelReq
					for k3 in pairs(v1.Task) do
						if LevelReq <= Value and n1 <= LevelReq and v1.Task[k3] > 1 then
							if not table.find(t13, k) then
								n1 = LevelReq
								t14.Mob = k3
								t14.NameQuest = k
								t14.ID = k2
								t14.LevelReq = LevelReq
							end
						end
					end
				end
			end
		end
		return t14
	end
	GetQuestPoint = function()
		if GuideModule and GuideModule.Data then
			if GuideModule.Data.LastClosestNPC then
				return GetQuestPointFromNPC(GuideModule.Data.LastClosestNPC)
			end
		end
		return nil
	end
end
MaterialMon = function()
	local LocalPlayer = game.Players.LocalPlayer
	local HumanoidRootPart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not HumanoidRootPart then
		return
	end
	shouldRequestEntrance = function(p60, p61)
		if p61 <= (HumanoidRootPart.Position - p60).Magnitude then
			replicated.Remotes.CommF_:InvokeServer("requestEntrance", p60)
		end
	end
	if World1 then
		if SelectMaterial == "Angel Wings" then
			MMon = {
				"Shanda",
				"Royal Squad",
				"Royal Soldier",
				"Wysper",
				"Thunder God"
			}
			MPos = CFrame.new(-4698, 845, -1912)
			SP = "Default"
			shouldRequestEntrance(Vector3.new(-4607.82275, 872.54248, -1667.55688), 10000)
		elseif SelectMaterial == "Leather + Scrap Metal" then
			MMon = {
				"Brute",
				"Pirate"
			}
			MPos = CFrame.new(-1145, 15, 4350)
			SP = "Default"
		elseif SelectMaterial == "Magma Ore" then
			MMon = {
				"Military Soldier",
				"Military Spy",
				"Magma Admiral"
			}
			MPos = CFrame.new(-5815, 84, 8820)
			SP = "Default"
		elseif SelectMaterial == "Fish Tail" then
			MMon = {
				"Fishman Warrior",
				"Fishman Commando",
				"Fishman Lord"
			}
			MPos = CFrame.new(61123, 19, 1569)
			SP = "Default"
			shouldRequestEntrance(Vector3.new(61163.8515625, 5.3423423767089844, 1819.7841796875), 17000)
		end
	elseif World2 then
		if SelectMaterial == "Leather + Scrap Metal" then
			MMon = { "Marine Captain" }
			MPos = CFrame.new(-2010.5059814453125, 73.00115966796875, -3326.620849609375)
			SP = "Default"
		elseif SelectMaterial == "Magma Ore" then
			MMon = {
				"Magma Ninja",
				"Lava Pirate"
			}
			MPos = CFrame.new(-5428, 78, -5959)
			SP = "Default"
		elseif SelectMaterial == "Ectoplasm" then
			MMon = {
				"Ship Deckhand",
				"Ship Engineer",
				"Ship Steward",
				"Ship Officer"
			}
			MPos = CFrame.new(911.35827636719, 125.95812988281, 33159.5390625)
			SP = "Default"
			shouldRequestEntrance(Vector3.new(61163.8515625, 5.3423423767089844, 1819.7841796875), 18000)
		elseif SelectMaterial == "Mystic Droplet" then
			MMon = { "Water Fighter" }
			MPos = CFrame.new(-3385, 239, -10542)
			SP = "Default"
		elseif SelectMaterial == "Radioactive Material" then
			MMon = { "Factory Staff" }
			MPos = CFrame.new(295, 73, -56)
			SP = "Default"
		elseif SelectMaterial == "Vampire Fang" then
			MMon = { "Vampire" }
			MPos = CFrame.new(-6033, 7, -1317)
			SP = "Default"
		end
	elseif World3 then
		if SelectMaterial == "Scrap Metal" then
			MMon = {
				"Jungle Pirate",
				"Forest Pirate"
			}
			MPos = CFrame.new(-11975.78515625, 331.77340698242188, -10620.0302734375)
			SP = "Default"
		elseif SelectMaterial == "Fish Tail" then
			MMon = {
				"Fishman Raider",
				"Fishman Captain"
			}
			MPos = CFrame.new(-10993, 332, -8940)
			SP = "Default"
		elseif SelectMaterial == "Conjured Cocoa" then
			MMon = {
				"Chocolate Bar Battler",
				"Cocoa Warrior"
			}
			MPos = CFrame.new(620.63446044921875, 78.936447143554688, -12581.369140625)
			SP = "Default"
		elseif SelectMaterial == "Dragon Scale" then
			MMon = {
				"Dragon Crew Archer",
				"Dragon Crew Warrior"
			}
			MPos = CFrame.new(6594, 383, 139)
			SP = "Default"
		elseif SelectMaterial == "Gunpowder" then
			MMon = { "Pistol Billionaire" }
			MPos = CFrame.new(-84.855690002441406, 85.620613098144531, 6132.0087890625)
			SP = "Default"
		elseif SelectMaterial == "Mini Tusk" then
			MMon = { "Mythological Pirate" }
			MPos = CFrame.new(-13545, 470, -6917)
			SP = "Default"
		elseif SelectMaterial == "Demonic Wisp" then
			MMon = { "Demonic Soul" }
			MPos = CFrame.new(-9495.6806640625, 453.58624267578125, 5977.3486328125)
			SP = "Default"
		end
	end
end
do
	QuestNeta = function()
		local v235 = GetQuests()
		return {
			v235.Mob,
			v235.ID,
			v235.NameQuest,
			v235.LevelReq,
			v235.Mob,
			(GetQuestPoint())
		}
	end
end
local v237 = lib:CreateWindow({
	Title = "Trigo Hub",
	Subtitle = "Blox Fruit Script",
	Image = "rbxassetid://5009915795"
})
local t15 = {
	Info = v237:AddTab("Info And Status"),
	Main = v237:AddTab("Farming"),
	Settings = v237:AddTab("Setting"),
	Fish = v237:AddTab("Fishing"),
	Quests = v237:AddTab("Quest And Item"),
	SeaEvent = v237:AddTab("Sea Event"),
	Race = v237:AddTab("Mirage And Race"),
	Prehistoric = v237:AddTab("Volcano Event"),
	Esp = v237:AddTab("Stats And Esp"),
	Raids = v237:AddTab("Fruit And Raid"),
	Combat = v237:AddTab("Local Player"),
	Travel = v237:AddTab("Teleport"),
	Shop = v237:AddTab("Shopping"),
	Misc = v237:AddTab("Miscellaneous")
}
lib.ToggleUI()
do
	local v239 = t15.Info:AddLeftGroupbox("Server Time Zone"):AddLabel("")
	UpdateOS = function()
		local v240 = os.date("*t")
		local v241 = v240.hour % 24
		local v242 = v241 < 12 and "AM"
		local v243 = string.format("%02i:%02i:%02i %s", (v241 - 1) % 12 + 1, v240.min, v240.sec, v242 or "PM")
		local v244 = string.format("%02d/%02d/%04d", v240.day, v240.month, v240.year)
		local LocalizationService = game:GetService("LocalizationService")
		local LocalPlayer = game:GetService("Players").LocalPlayer
		local countryRegionCode
		if getgenv().countryRegionCode then
			countryRegionCode = getgenv().countryRegionCode
		else
			local ok
			ok, countryRegionCode = pcall(function()
				return LocalizationService:GetCountryRegionForPlayerAsync(LocalPlayer)
			end)
			if ok then
				getgenv().countryRegionCode = countryRegionCode
			else
				getgenv().countryRegionCode = "Unknown"
			end
		end
		v239:SetText(v244 .. " - " .. v243 .. " [ " .. countryRegionCode .. " ]")
	end
end
spawn(function()
	while true do
		UpdateOS()
		wait(5)
	end
end)
do
	local v249 = t15.Info:AddLeftGroupbox("In-Game Time"):AddLabel("")
	UpdateGameTime = function()
		local v250 = math.floor(workspace.DistributedGameTime + 0.5)
		v249:SetText(math.floor(v250 / 3600) % 24 .. " Hour (h) " .. math.floor(v250 / 60) % 60 .. " Minute (m) " .. math.floor(v250 / 1) % 60 .. " Second (s)")
	end
end
spawn(function()
	while true do
		UpdateGameTime()
		wait(5)
	end
end)
do
	local v251 = t15.Info:AddLeftGroupbox("Mirage Island Status"):AddLabel("Status: ")
	local s1 = ""
	spawn(function()
		pcall(function()
			while true do
				wait(5)
				local status = game.Workspace._WorldOrigin.Locations:FindFirstChild("Mirage Island") ~= nil and "✅" or "❌"
				if status ~= s1 then
					v251:SetText("Status: " .. status)
					s1 = status
				end
			end
		end)
	end)
end
do
	local v254 = t15.Info:AddLeftGroupbox("Kitsune Island Status"):AddLabel("Status: ")
	local s2 = ""
	spawn(function()
		while task.wait(5) do
			local status = game:GetService("Workspace").Map:FindFirstChild("KitsuneIsland") and "✅" or "❌"
			if status ~= s2 then
				v254:SetText("Status: " .. status)
				s2 = status
			end
		end
	end)
end
do
	local v257 = t15.Info:AddLeftGroupbox("Auto Prehistoric Island"):AddLabel("Status: ")
	local s3 = ""
	task.spawn(function()
		while task.wait(5) do
			local status = game.Workspace._WorldOrigin.Locations:FindFirstChild("Prehistoric Island") and "✅" or "❌"
			if status ~= s3 then
				v257:SetText("Status: " .. status)
				s3 = status
			end
		end
	end)
end
do
	local v260 = t15.Info:AddLeftGroupbox("Frozen Dimension Status"):AddLabel("Status: ")
	local s4 = ""
	spawn(function()
		while wait(5) do
			local status = game.Workspace._WorldOrigin.Locations:FindFirstChild("Frozen Dimension") and "✅" or "❌"
			if status ~= s4 then
				v260:SetText("Status: " .. status)
				s4 = status
			end
		end
	end)
end
do
	local v263 = t15.Info:AddLeftGroupbox("Cake Prince Boss Status"):AddLabel("")
	spawn(function()
		while wait(30) do
			local response = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("CakePrinceSpawner")
			local s5 = "Cake Prince: ✅"
			if string.len(response) >= 86 then
				s5 = "Killed: " .. string.sub(response, 39, 41)
			end
			v263:SetText(s5)
		end
	end)
end
do
	local v266 = t15.Info:AddLeftGroupbox("Rip Indra Boss Status"):AddLabel("Status: ")
	local s6 = ""
	spawn(function()
		while wait(5) do
			local RipIndraTrueForm = game:GetService("ReplicatedStorage"):FindFirstChild("rip_indra True Form")
			RipIndraTrueForm = (RipIndraTrueForm or GetConnectionEnemies("rip_indra")) and "✅"
			RipIndraTrueForm = RipIndraTrueForm or "❌"
			if RipIndraTrueForm ~= s6 then
				v266:SetText("Status: " .. RipIndraTrueForm)
				s6 = RipIndraTrueForm
			end
		end
	end)
end
do
	local v269 = t15.Info:AddLeftGroupbox("Dough King Boss Status"):AddLabel("Status: ")
	local s7 = ""
	spawn(function()
		while wait(5) do
			local status = (game:GetService("ReplicatedStorage"):FindFirstChild("Dough King") or game:GetService("Workspace").Enemies:FindFirstChild("Dough King")) and "✅" or "❌"
			if status ~= s7 then
				v269:SetText("Status: " .. status)
				s7 = status
			end
		end
	end)
end
do
	local v272 = t15.Info:AddLeftGroupbox("Full Moon Status"):AddLabel("")
	task.spawn(function()
		while task.wait(5) do
			local MoonTextureId = game:GetService("Lighting").Sky.MoonTextureId
			local s8 = "Moon: 0/5"
			if MoonTextureId == "http://www.roblox.com/asset/?id=9709149431" then
				s8 = "Moon: 5/5 (Full Moon) ✅"
			elseif MoonTextureId == "http://www.roblox.com/asset/?id=9709149052" then
				s8 = "Moon: 4/5"
			elseif MoonTextureId == "http://www.roblox.com/asset/?id=9709143733" then
				s8 = "Moon: 3/5"
			elseif MoonTextureId == "http://www.roblox.com/asset/?id=9709150401" then
				s8 = "Moon: 2/5"
			elseif MoonTextureId == "http://www.roblox.com/asset/?id=9709149680" then
				s8 = "Moon: 1/5"
			end
			v272:SetText(s8)
		end
	end)
end
do
	local v275 = t15.Info:AddLeftGroupbox("Legendary Sword Dealer Status"):AddLabel("Status: ")
	spawn(function()
		while wait(30) do
			local s9 = "Not Found"
			if game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LegendarySwordDealer", "1") then
				s9 = "Shisui ✅"
			elseif game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LegendarySwordDealer", "2") then
				s9 = "Wando ✅"
			elseif game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LegendarySwordDealer", "3") then
				s9 = "Saddi ✅"
			end
			v275:SetText(s9)
		end
	end)
end
local v277 = t15.Info:AddLeftGroupbox("Bone Counter"):AddLabel("")
GRP_Main_Select_Weapon = t15.Main:AddLeftGroupbox("Choose Your Weapon")
WeaponDropdown = GRP_Main_Select_Weapon:AddDropdown("Select_Weapon", {
	Text = "Select Weapon",
	Values = {
		"Melee",
		"Sword",
		"Blox Fruit",
		"Gun"
	},
	Default = "Melee",
	Callback = function(p62)
		_G.ChooseWP = p62
	end
})
do
	spawn(function()
		while task.wait(0.5) do
			pcall(function()
				if _G.ChooseWP == "Melee" then
					for _, child in pairs(plr.Backpack:GetChildren()) do
						if child.ToolTip == "Melee" then
							_G.SelectWeapon = child.Name
						end
					end
				elseif _G.ChooseWP == "Sword" then
					for _, child in pairs(plr.Backpack:GetChildren()) do
						if child.ToolTip == "Sword" then
							_G.SelectWeapon = child.Name
						end
					end
				elseif _G.ChooseWP == "Gun" then
					for _, child in pairs(plr.Backpack:GetChildren()) do
						if child.ToolTip == "Gun" then
							_G.SelectWeapon = child.Name
						end
					end
				elseif _G.ChooseWP == "Blox Fruit" then
					for _, child in pairs(plr.Backpack:GetChildren()) do
						if child.ToolTip == "Blox Fruit" then
							_G.SelectWeapon = child.Name
						end
					end
				end
			end)
		end
	end)
end
GRP_Main_Farming = t15.Main:AddLeftGroupbox("Auto Farming")
FarmLevel = GRP_Main_Farming:AddToggle("Auto_Farm_Level", {
	Text = "Auto Farm Level",
	Default = false,
	Callback = function(p63)
		_G.Level = p63
		if not p63 then
			alreadyTeleported = false
			teleporting = false
			pcall(TweenEvaluate)
		end
	end
})
TrigoShipMobs = { ["Ship Deckhand"] = true, ["Ship Engineer"] = true, ["Ship Steward"] = true, ["Ship Officer"] = true }
TrigoCS = TrigoCS or { busy = false }
TrigoGoCursedShip = function(flag)
	flag = flag or "Level"
	local ENTRY = Vector3.new(-6496.9, 89.04, -116.51)
	local SHIP = Vector3.new(923.21, 126.98, 32852.83)
	local function root()
		local ch = plr.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end
	local function onShip()
		local r = root()
		return r ~= nil and (r.Position - SHIP).Magnitude < 4000
	end
	if onShip() then
		return true
	end
	if TrigoCS.busy or not sea2 then
		return false
	end
	TrigoCS.busy = true
	local ok, res = pcall(function()
		local pad = TrigoCS.pad
		if not (pad and pad.Parent) then
			pad = nil
			local bestD = 250
			pcall(function()
				local rootObj = workspace:FindFirstChild("Map") or workspace
				for _, o in ipairs(rootObj:GetDescendants()) do
					if o:IsA("BasePart") then
						local d = (o.Position - ENTRY).Magnitude
						if d < bestD and o:FindFirstChildOfClass("TouchTransmitter") then
							local n = o.Name:lower()
							if n:find("teleport") or n:find("portal") or n:find("entr") or n:find("ship") or n:find("gate") or n:find("door") then
								pad, bestD = o, d
							end
						end
					end
				end
			end)
			TrigoCS.pad = pad
		end
		local target = pad and pad.Position or ENTRY
		local t0 = os.clock()
		while _G[flag] and os.clock() - t0 < 300 do
			local r = root()
			if not r then
				return false
			end
			if onShip() then
				return true
			end
			if (r.Position - target).Magnitude <= 6 then
				break
			end
			_tp(CFrame.new(target))
			task.wait(0.2)
		end
		for _ = 1, 10 do
			if not _G[flag] then
				return false
			end
			local r = root()
			if r and pad and type(firetouchinterest) == "function" then
				pcall(function()
					firetouchinterest(r, pad, 0)
					task.wait(0.1)
					firetouchinterest(r, pad, 1)
				end)
			end
			pcall(function()
				replicated.Remotes.CommF_:InvokeServer("requestEntrance", ENTRY)
			end)
			local until_ = os.clock() + 2
			repeat
				task.wait(0.1)
				if onShip() then
					task.wait(0.5)
					return true
				end
			until os.clock() > until_
			r = root()
			if r then
				r.CFrame = CFrame.new(target + Vector3.new(0, 2, 0))
			end
		end
		return onShip()
	end)
	TrigoCS.busy = false
	return ok and res == true
end
do
	local u286 = false
	local u287 = false
	_G.CheckQuestVisible = function(p64)
		local LocalPlayer = p64 or game.Players.LocalPlayer
		local Quest = LocalPlayer.PlayerGui:FindFirstChild("Main") and LocalPlayer.PlayerGui.Main:FindFirstChild("Quest")
		local TrackedQuestFrame = LocalPlayer.PlayerGui:FindFirstChild("TrackedQuestFrame")
		if Quest and Quest.Visible then
			local s10 = ""
			pcall(function()
				s10 = Quest.Container.QuestTitle.Title.Text
			end)
			return true, s10
		end
		if TrackedQuestFrame then
			if TrackedQuestFrame.Enabled then
				local s11 = ""
				pcall(function()
					s11 = TrackedQuestFrame.Frame.header.textLabel.Text
				end)
				if s11 == "" then
					pcall(function()
						s11 = TrackedQuestFrame.Frame.header.textLabel.textLabel.Text
					end)
				end
				return true, s11
			end
		end
		return false, ""
	end
	local function v293()
		if not plr.Character then
			return false
		end
		local HumanoidRootPart = plr.Character:FindFirstChild("HumanoidRootPart")
		if not HumanoidRootPart then
			return false
		end
		if HumanoidRootPart.Position.Y < -1000 then
			return true
		end
		local vector3 = Vector3.new(10533.28, 0, 9940.48)
		return (Vector3.new(HumanoidRootPart.Position.X, 0, HumanoidRootPart.Position.Z) - vector3).Magnitude < 4500
	end
	local function v296(...)
		local Main = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Main")
		if not Main then
			return nil
		end
		local v298 = Main
		for _, v1 in ipairs({ ... }) do
			if v298 then
				v298 = v298:FindFirstChild(v1)
				continue
			end
			return nil
		end
		return v298
	end
	local function v301(...)
		if select("#", ...) == 1 and select(1, ...) == "Quest" then
			local TrackedQuestFrame = game.Players.LocalPlayer.PlayerGui:FindFirstChild("TrackedQuestFrame")
			if TrackedQuestFrame then
				local Frame = TrackedQuestFrame:FindFirstChild("Frame")
				if Frame then
					return TrackedQuestFrame.Enabled and Frame.Visible
				end
			end
		end
		local v304 = v296(...)
		return v304 ~= nil and v304.Visible == true
	end
	local function v305()
		local TrackedQuestFrame = game.Players.LocalPlayer.PlayerGui:FindFirstChild("TrackedQuestFrame")
		if TrackedQuestFrame then
			local Frame = TrackedQuestFrame:FindFirstChild("Frame")
			if Frame and Frame.Visible then
				local header = Frame:FindFirstChild("header")
				local textLabel = header and header:FindFirstChild("textLabel")
				if textLabel and textLabel:IsA("TextLabel") then
					return tostring(textLabel.Text)
				end
			end
		end
		local Quest = v296("Quest", "Container", "QuestTitle", "Title")
		if Quest then
			return tostring(Quest.Text)
		end
		return ""
	end
	local function v311(p65)
		if not p65 then
			return false
		end
		if not v301("Quest") then
			return false
		end
		local v312 = v305()
		if v312 == "" then
			return false
		end
		return string.find(string.lower(v312), string.lower(p65), 1, true) ~= nil
	end
	local function questDone()
		local texts = { v305() }
		pcall(function()
			local gui = game.Players.LocalPlayer.PlayerGui
			local main = gui:FindFirstChild("Main")
			local q = main and main:FindFirstChild("Quest")
			if q then
				for _, d in ipairs(q:GetDescendants()) do
					if d:IsA("TextLabel") then texts[#texts + 1] = d.Text end
				end
			end
			local tr = gui:FindFirstChild("TrackedQuestFrame")
			if tr then
				for _, d in ipairs(tr:GetDescendants()) do
					if d:IsA("TextLabel") then texts[#texts + 1] = d.Text end
				end
			end
		end)
		for _, tx in ipairs(texts) do
			local a, b = tostring(tx):match("(%d+)%s*/%s*(%d+)")
			if a and b and tonumber(b) > 0 and tonumber(a) >= tonumber(b) then
				return true
			end
		end
		return false
	end
	local function v313(p66, p67, p68)
		if v311(p68) then
			return true
		end
		local CommF_ = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes") and game:GetService("ReplicatedStorage").Remotes:FindFirstChild("CommF_")
		if not CommF_ then
			return false
		end
		local function v315()
			return CommF_:InvokeServer("StartQuest", p66, p67)
		end
		local ok = pcall(v315)
		if not ok then
			return false
		end
		local v318 = os.clock() + 1.2
		repeat
			if v311(p68) then
				return true
			end
			task.wait(0.1)
		until v318 <= os.clock()
		return v311(p68)
	end
	task.spawn(function()
		while task.wait(Sec) do
			if _G.Level then
				local exitTo
				repeat
					pcall(function()
						-- a fruit is on the map: hold the farm until Tween to Fruit has collected it
						while _G.Level and Pri.fruitActive() do
							task.wait(Sec)
						end
						if not _G.Level then
							return
						end
						local Character = plr.Character or plr.CharacterAdded:Wait()
						local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
						if not HumanoidRootPart then
							return
						end
						local Value = plr.Data.Level.Value
						local v323 = v293()
						v301("Quest")
						v305()
						if World3 and Value >= 2600 and not (v323 or u287 or u286) then
							u287 = true
							local cFrame = CFrame.new(-16269.7041, 25.2288494, 1373.65955)
							local n2 = 0
							while true do
								task.wait(Sec)
								_tp(cFrame)
								n2 += 1
								if _G.Level then
									if (HumanoidRootPart.Position - cFrame.Position).Magnitude <= 8 or n2 > 20 then
										break
									end
								else
									break
								end
							end
							if not _G.Level then
								u287 = false
								return
							end
							task.wait(1)
							pcall(function()
								game:GetService("ReplicatedStorage").Modules.Net:FindFirstChild("RF/SubmarineWorkerSpeak"):InvokeServer(unpack({ "TravelToSubmergedIsland" }))
							end)
							local now = tick()
							while true do
								task.wait(0.5)
								local v327 = v293()
								local v328 = (HumanoidRootPart.Position - cFrame.Position).Magnitude > 50
								if v327 then
									break
								elseif v328 or not _G.Level or tick() - now > 15 then
									break
								end
							end
							task.wait(2)
							u286 = true
							u287 = false
						elseif v323 or Value < 2600 or not World3 then
							u286 = true
							u287 = false
							local v329 = QuestNeta()
							if not v329 or not v329[1] then
								task.wait(1)
								return
							end
							if sea2 and TrigoShipMobs[v329[1]] and not TrigoGoCursedShip("Level") then
								task.wait(0.5)
								return
							end
							local Quest = v301("Quest")
							if Quest then
								Quest = v311(v329[5] or v329[1])
							end
							local doneQ = Quest and questDone()
							if doneQ then
								Quest = false
							end
							_G.TrigoQG = _G.TrigoQG or { since = nil, last = 0 }
							local QG = _G.TrigoQG
							if v301("Quest") and not Quest and not doneQ and _G.AcceptQuests ~= false then
								if not QG.since then
									QG.since = os.clock()
								end
								if os.clock() - QG.since < 1.5 then
									task.wait(0.5)
									return
								end
								if os.clock() - QG.last > 8 then
									QG.last = os.clock()
									QG.since = nil
									replicated.Remotes.CommF_:InvokeServer("AbandonQuest")
									task.wait(0.2)
									return
								end
								Quest = true
							else
								QG.since = nil
							end
							if not Quest and not doneQ and QG.key == v329[1] and os.clock() - (QG.acc or 0) < 20 then
								Quest = true
							end
							if not Quest and _G.AcceptQuests ~= false then
								local v331 = v329[6]
								local canAccept = true
								if v331 and _G.QuestMode ~= "Quest Bypass" then
									local arriveBy = os.clock() + 8
									repeat
										_tp(v331)
										task.wait(0.2)
									until not _G.Level or (HumanoidRootPart.Position - v331.Position).Magnitude <= 25 or os.clock() > arriveBy
									canAccept = _G.Level and (HumanoidRootPart.Position - v331.Position).Magnitude <= 25
								end
								if canAccept then
									if doneQ then
										pcall(function() replicated.Remotes.CommF_:InvokeServer("StartQuest", v329[3], v329[2]) end)
										task.wait(0.3)
									else
										v313(v329[3], v329[2], v329[5] or v329[1])
									end
									QG.key = v329[1]
									QG.acc = os.clock()
								end
								return
							end
							local v332 = v329[1]
							local v333 = false
							local v334, v335, v336 = pairs(workspace.Enemies:GetChildren())
							local v337 = geniter(v334, v335, v336)
							local exitTo
							local v339
							while true do
								local v340 = table.pack(v337())
								if not v340[1] then
									break
								end
								v339 = v340[3]
								if string.find(v339.Name, v332) and t9.Alive(v339) then
									exitTo = 1
									break
								end
							end
							if exitTo == 1 then
								v333 = true
								local qCheckAt = os.clock()
								while true do
									task.wait(Sec)
									if not _G.Level then break end
									if Pri.fruitActive() then break end
									if os.clock() - qCheckAt >= 1 then
										qCheckAt = os.clock()
										if _G.AcceptQuests ~= false and (not v301("Quest") or questDone()) then
											break
										end
									end
									_tp(v339.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0))
									t9.Kill(v339, _G.Level)
									if v301("Quest") then
										if not _G.Level or not v339.Parent or v339.Humanoid.Health <= 0 or questDone() then
											break
										end
									else
										break
									end
								end
							end
							if not v333 then
								local v341, v342, v343 = pairs(replicated:GetChildren())
								local v344 = geniter(v341, v342, v343)
								while true do
									local v345 = table.pack(v344())
									if not v345[1] then
										break
									end
									local v346 = v345[3]
									if string.find(v346.Name, v332) then
										if t9.Alive(v346) then
											v333 = true
											_tp(v346.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0))
											break
										end
									end
								end
							end
							if not v333 then
								local v347, v348, v349 = pairs(workspace._WorldOrigin.EnemySpawns:GetChildren())
								for _, v1 in v347, v348, v349 do
									if string.find(v1.Name, v332) then
										_tp(v1.CFrame * CFrame.new(0, 20, 0))
										break
									end
								end
							end
						end
					end)
					exitTo = nil
					while task.wait(Sec) do
						if _G.Level then
							exitTo = 1
							break
						end
						u287 = false
						u286 = false
					end
				until exitTo ~= 1
				return
			end
			u287 = false
			u286 = false
		end
	end)
end
ClosetMons = GRP_Main_Farming:AddToggle("Auto_Farm_Nearest", {
	Text = "Auto Farm Nearest",
	Default = false,
	Callback = function(p69)
		_G.AutoFarmNear = p69
	end
})
spawn(function()
	local skip = setmetatable({}, { __mode = "k" })
	local function myRoot()
		local ch = game.Players.LocalPlayer.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end
	local function killable(mob)
		if not mob or not mob.Parent then return false end
		local hum = mob:FindFirstChild("Humanoid")
		local hrp = mob:FindFirstChild("HumanoidRootPart")
		if not hum or not hrp or hum.Health <= 0 then return false end
		local untilT = skip[mob]
		if untilT and untilT > os.clock() then return false end
		return true
	end
	local function nearest()
		local root = myRoot()
		if not root then return nil end
		local best, bestD = nil, math.huge
		for _, mob in pairs(workspace.Enemies:GetChildren()) do
			if killable(mob) then
				local d = (root.Position - mob.HumanoidRootPart.Position).Magnitude
				if d < bestD then
					best, bestD = mob, d
				end
			end
		end
		return best
	end
	while wait() do
		pcall(function()
			if not _G.AutoFarmNear then
				return
			end
			local mob = nearest()
			if not mob then
				return
			end
			local started = os.clock()
			while _G.AutoFarmNear and killable(mob) do
				t9.Kill(mob, _G.AutoFarmNear)
				if os.clock() - started > 25 then
					skip[mob] = os.clock() + 30
					break
				end
				wait()
			end
		end)
	end
end)
FactoryRaids = GRP_Main_Farming:AddToggle("Auto_Factory_Raid", {
	Text = "Auto Factory Raid",
	Default = false,
	Callback = function(p70)
		_G.AutoFactory = p70
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.AutoFactory and Pri.can("factory") then
				local Core = GetConnectionEnemies("Core")
				if not Core and os.clock() - (Pri.FactoryStreamAt or 0) > 2 then
					Pri.FactoryStreamAt = os.clock()
					Pri.streamAt(Vector3.new(448.46756, 199.356781, -441.389252))
					Core = GetConnectionEnemies("Core")
				end
				if Core then
					while true do
						wait()
						if not (_G.AutoFactory and Pri.can("factory")) then
							break
						end
						EquipWeapon(_G.SelectWeapon)
						_tp(CFrame.new(448.46756, 199.356781, -441.389252))
						if Core.Humanoid.Health <= 0 then
							break
						end
					end
				end
			end
		end)
	end
end)
do
	CastleRaids = GRP_Main_Farming:AddToggle("Auto_Pirate_Raid", {
		Text = "Auto Pirate Raid",
		Default = false,
		Callback = function(p71)
			_G.AutoRaidCastle = p71
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			if _G.AutoRaidCastle and Pri.can("pirate") then
				pcall(function()
					local cFrame = CFrame.new(-5496.17432, 313.768921, -2841.53027, 0.924894512, 7.37058015e-09, 0.380223751, 3.5881019e-08, 1, -1.06665446e-07, -0.380223751, 1.12297109e-07, 0.924894512)
					local atCastle = (CFrame.new(-5539.3115234375, 313.800537109375, -2972.372314453125).Position - Root.Position).Magnitude <= 500
					if not atCastle and os.clock() - (Pri.PirateStreamAt or 0) > 2 then
						Pri.PirateStreamAt = os.clock()
						Pri.streamAt(Vector3.new(-5539.3115234375, 313.800537109375, -2972.372314453125))
					end
					if atCastle then
						for _, child in pairs(workspace.Enemies:GetChildren()) do
							if child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Humanoid") and child.Humanoid.Health > 0 and child.Name and (child.HumanoidRootPart.Position - Root.Position).Magnitude <= 2000 then
								while true do
									wait()
									if not (_G.AutoRaidCastle and Pri.can("pirate")) then
										break
									end
									t9.Kill(child, _G.AutoRaidCastle)
									if child.Parent and not (child.Humanoid.Health <= 0) then
										if not workspace.Enemies:FindFirstChild(child.Name) then
											break
										end
									else
										break
									end
								end
							end
						end
					else
						if Pri.pirateActive() then
							_tp(cFrame)
						end
					end
				end)
			end
		end
	end)
end
Ecto = GRP_Main_Farming:AddToggle("Auto_Farm_Ectoplasm", {
	Text = "Auto Farm Ectoplasm",
	Default = false,
	Callback = function(p72)
		_G.AutoEctoplasm = p72
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.AutoEctoplasm then
				local v362 = GetConnectionEnemies({
					"Ship Deckhand",
					"Ship Engineer",
					"Ship Steward",
					"Ship Officer",
					"Arctic Warrior"
				})
				if t9.Alive(v362) then
					while true do
						wait()
						t9.Kill(v362, _G.AutoEctoplasm)
						if _G.AutoEctoplasm then
							if not v362.Parent or v362.Humanoid.Health <= 0 then
								break
							end
						else
							break
						end
					end
				else
					local shipPos = CFrame.new(916.928589, 181.092773, 33422)
					local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
					if root and (root.Position - shipPos.Position).Magnitude > 1500 then
						replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(923.21252441406, 126.9760055542, 32852.83203125))
						wait(0.5)
					end
					_tp(shipPos)
				end
			end
		end)
	end
end)
GRP_Main_Chest = t15.Main:AddLeftGroupbox("Auto Farm Chests")
do
	ChestTW = GRP_Main_Chest:AddToggle("Auto_Farm_Chest", {
		Text = "Auto Farm Chest",
		Default = false,
		Callback = function(p73)
			_G.AutoFarmChest = p73
		end
	})
end
TrigoChest = { ignored = setmetatable({}, { __mode = "k" }), count = 0, hopAt = 20, target = nil, nearSince = nil, emptySince = nil }
function TrigoChest.pick()
	local char = plr.Character
	if not char then
		return nil
	end
	local pos = char:GetPivot().Position
	local tagged = game:GetService("CollectionService"):GetTagged("_ChestTagged")
	local best, bestD = nil, math.huge
	for i = 1, #tagged do
		local c = tagged[i]
		if not TrigoChest.ignored[c] and (not SelectedIsland or c:IsDescendantOf(SelectedIsland)) and not c:GetAttribute("IsDisabled") then
			local d = (c:GetPivot().Position - pos).Magnitude
			if d < bestD then
				best, bestD = c, d
			end
		end
	end
	return best
end
function TrigoChest.step(instant)
	local t = TrigoChest
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local last = t.target
	if last and (not last.Parent or last:GetAttribute("IsDisabled")) then
		t.count += 1
		t.target, t.nearSince = nil, nil
	end
	if _G.AutoChestHop and t.count >= (t.hopAt or 20) then
		t.count, t.emptySince = 0, nil
		pcall(function() lib:Notify({ Title = "Auto Chest", Description = "Chest limit reached, hopping server", Duration = 3 }) end)
		Hop()
		return
	end
	local c = t.pick()
	if not c then
		t.target, t.nearSince = nil, nil
		if _G.AutoChestHop and t.count > 0 then
			t.emptySince = t.emptySince or os.clock()
			if os.clock() - t.emptySince > 6 then
				t.count, t.emptySince = 0, nil
				Hop()
			end
		end
		return
	end
	t.emptySince = nil
	local pivot = c:GetPivot()
	if c ~= t.target then
		t.target, t.nearSince = c, nil
	end
	if (pivot.Position - hrp.Position).Magnitude <= 8 then
		t.nearSince = t.nearSince or os.clock()
		if os.clock() - t.nearSince > 4 then
			t.ignored[c] = true
			t.target, t.nearSince = nil, nil
			return
		end
	else
		t.nearSince = nil
	end
	if instant then
		old_tp(pivot)
	else
		_tp(pivot)
	end
end
spawn(function()
	while wait(Sec) do
		if _G.AutoFarmChest then
			pcall(TrigoChest.step, false)
		end
	end
end)
do
	GRP_Main_Chest:AddToggle("Auto_Chest_Hop", {
		Text = "Auto Chest Hop",
		Default = false,
		Callback = function(v)
			_G.AutoChestHop = v
		end
	})
	GRP_Main_Chest:AddSlider("Chests_Before_Hop", {
		Text = "Chests Before Hop",
		Min = 1,
		Max = 100,
		Default = 20,
		Callback = function(v)
			TrigoChest.hopAt = v
		end
	})
end
GRP_Main_Berry = t15.Main:AddLeftGroupbox("Auto Farm Berry")
do
	GRP_Main_Berry:AddToggle("Auto_Farm_Berry", {
		Text = "Auto Farm Berry",
		Default = false,
		Callback = function(v)
			_G.AutoBerry = v
		end
	})
	GRP_Main_Berry:AddToggle("Auto_Farm_Berry_Hop", {
		Text = "Auto Farm Berry + Hop",
		Default = false,
		Callback = function(v)
			_G.AutoBerryH = v
		end
	})
end
spawn(function()
	local CollectionService = game:GetService("CollectionService")
	local lastNote = 0
	while wait(Sec) do
		if _G.AutoBerry or _G.AutoBerryH then
			pcall(function()
				local char = plr.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if not hrp then
					return
				end
				local bestBush, bestPos, bestD = nil, nil, math.huge
				local bushes = CollectionService:GetTagged("BerryBush")
				for i = 1, #bushes do
					local bush = bushes[i]
					local hasBerry = false
					for _, val in pairs(bush:GetAttributes()) do
						if val then
							hasBerry = true
							break
						end
					end
					if hasBerry then
						local ok, pos = pcall(function()
							return bush.Parent:GetPivot().Position
						end)
						if not ok then
							ok, pos = pcall(function()
								return bush:GetPivot().Position
							end)
						end
						if ok and pos then
							local d = (pos - hrp.Position).Magnitude
							if d < bestD then
								bestBush, bestPos, bestD = bush, pos, d
							end
						end
					end
				end
				if bestBush then
					local berry = bestBush:GetChildren()[1]
					if berry then
						local ok, pivot = pcall(function()
							return berry:GetPivot()
						end)
						if ok and pivot then
							_tp(pivot)
							if (hrp.Position - pivot.Position).Magnitude <= 15 then
								local prompt = berry:FindFirstChildWhichIsA("ProximityPrompt", true)
								if prompt and fireproximityprompt then
									fireproximityprompt(prompt)
								end
							end
							return
						end
					end
					_tp(CFrame.new(bestPos))
				else
					if os.clock() - lastNote > 8 then
						lastNote = os.clock()
						pcall(function() lib:Notify({ Title = "Auto Farm Berry", Description = "Waiting for berries to spawn", Duration = 3 }) end)
					end
					if _G.AutoBerryH then
						Hop()
					end
					wait(5)
				end
			end)
		end
	end
end)
do
	StopI = GRP_Main_Chest:AddToggle("Stop_Items", {
		Text = "Stop Items",
		Default = true,
		Callback = function(p77)
			_G.StopWhenChalice = p77
		end
	})
end
do
	spawn(function()
		while wait(0.2) do
			if _G.StopWhenChalice and _G.AutoFarmChest then
				local exitTo
				repeat
					pcall(function()
						if GetBP("God's Chalice") or GetBP("Sweet Chalice") then
							_G.AutoFarmChest = false
						elseif GetBP("Fist of Darkness") then
							_G.AutoFarmChest = false
							return
						end
					end)
					exitTo = nil
					while wait(0.2) do
						if _G.StopWhenChalice and _G.AutoFarmChest then
							exitTo = 1
							break
						end
					end
				until exitTo ~= 1
				return
			end
		end
	end)
end
GRP_Main_Farm_All_Island = t15.Main:AddLeftGroupbox("Auto Farm All Islands")
do
	local t20 = {
		Pirates = {
			CFrame = CFrame.new(-2709.67944, 24.5206585, 2104.24585, -0.744724929, -3.97967455e-08, -0.667371571, 4.32403588e-08, 1, -1.07884304e-07, 0.667371571, -1.09201515e-07, -0.744724929),
			Mobs = { "Bandit" }
		},
		Marine = {
			CFrame = CFrame.new(-2709.67944, 24.5206585, 2104.24585, -0.744724929, -3.97967455e-08, -0.667371571, 4.32403588e-08, 1, -1.07884304e-07, 0.667371571, -1.09201515e-07, -0.744724929),
			Mobs = { "Trainee" }
		},
		Jungle = {
			CFrame = CFrame.new(-1600, 36, 150),
			Mobs = {
				"Monkey",
				"Gorilla"
			}
		},
		["Pirate Village"] = {
			CFrame = CFrame.new(-1100, 4, 3850),
			Mobs = {
				"Pirate",
				"Brute"
			}
		},
		Desert = {
			CFrame = CFrame.new(1090, 7, 4370),
			Mobs = {
				"Desert Bandit",
				"Desert Officer"
			}
		},
		["Frozen Village"] = {
			CFrame = CFrame.new(1200, 28, -1500),
			Mobs = {
				"Snow Bandit",
				"Snowman"
			}
		},
		["Marine Fortress"] = {
			CFrame = CFrame.new(-4500, 20, 4250),
			Mobs = { "Chief Petty Officer" }
		},
		["Skylands Lower"] = {
			CFrame = CFrame.new(-5000, 700, -2500),
			Mobs = {
				"Sky Bandit",
				"Dark Master"
			}
		},
		Prison = {
			CFrame = CFrame.new(4875, 6, 735),
			Mobs = {
				"Prisoner",
				"Dangerous Prisoner"
			}
		},
		Colosseum = {
			CFrame = CFrame.new(-1500, 60, -290),
			Mobs = {
				"Toga Warrior",
				"Gladiator"
			}
		},
		["Magma Village"] = {
			CFrame = CFrame.new(-5200, 8, 8400),
			Mobs = {
				"Military Soldier",
				"Military Spy"
			}
		},
		["Underwater City"] = {
			CFrame = CFrame.new(61160, 5, 1819),
			Mobs = {
				"Fishman Warrior",
				"Fishman Commando"
			}
		},
		["Skylands Upper"] = {
			CFrame = CFrame.new(-7880, 5545, -380),
			Mobs = {
				"Shanda",
				"Royal Squad",
				"Royal Soldier"
			}
		}
	}
	local t21 = {
		["Kingdom of Rose"] = {
			CFrame = CFrame.new(-321, 73, 297),
			Mobs = {
				"Raider",
				"Mercenary",
				"Swan Pirate",
				"Factory Staff"
			}
		},
		["Green Zone"] = {
			CFrame = CFrame.new(-2447, 73, -3211),
			Mobs = {
				"Marine Lieutenant",
				"Marine Captain"
			}
		},
		["Graveyard Island"] = {
			CFrame = CFrame.new(-9515, 142, 5536),
			Mobs = {
				"Zombie",
				"Vampire"
			}
		},
		["Snow Mountain"] = {
			CFrame = CFrame.new(561, 401, -5306),
			Mobs = {
				"Snow Trooper",
				"Winter Warrior"
			}
		},
		["Hot and Cold (Cold)"] = {
			CFrame = CFrame.new(-6026, 15, -5062),
			Mobs = {
				"Lab Subordinate",
				"Horned Warrior"
			}
		},
		["Hot and Cold (Hot)"] = {
			CFrame = CFrame.new(-5478, 15, -5240),
			Mobs = {
				"Magma Ninja",
				"Lava Pirate"
			}
		},
		["Cursed Ship"] = {
			CFrame = CFrame.new(902, 126, 33071),
			Mobs = {
				"Ship Deckhand",
				"Ship Engineer",
				"Ship Steward",
				"Ship Officer"
			}
		},
		["Ice Castle"] = {
			CFrame = CFrame.new(6137, 294, -6747),
			Mobs = {
				"Arctic Warrior",
				"Snow Lurker"
			}
		},
		["Forgotten Island"] = {
			CFrame = CFrame.new(-3043, 238, -10191),
			Mobs = {
				"Sea Soldier",
				"Water Fighter"
			}
		}
	}
	local t22 = {
		["Port Town"] = {
			CFrame = CFrame.new(-290, 44, 5450),
			Mobs = {
				"Pirate Millionaire",
				"Pistol Billionaire"
			}
		},
		["Hydra Island"] = {
			CFrame = CFrame.new(5228, 604, 345),
			Mobs = {
				"Dragon Crew Warrior",
				"Dragon Crew Archer",
				"Female Islander",
				"Giant Islander",
				"Training Dummy"
			}
		},
		["Great Tree"] = {
			CFrame = CFrame.new(2682, 1682, -7190),
			Mobs = {
				"Marine Commodore",
				"Marine Rear Admiral"
			}
		},
		["Floating Turtle"] = {
			CFrame = CFrame.new(-12000, 331, -8500),
			Mobs = {
				"Forest Pirate",
				"Mythological Pirate",
				"Jungle Pirate",
				"Musketeer Pirate",
				"Fishman Raider",
				"Fishman Captain"
			}
		},
		["Haunted Castle"] = {
			CFrame = CFrame.new(-9515, 142, 5536),
			Mobs = {
				"Reborn Skeleton",
				"Living Zombie",
				"Demonic Soul",
				"Posessed Mummy"
			}
		},
		["Sea of Treats"] = {
			CFrame = CFrame.new(-1145, 13, -14450),
			Mobs = {
				"Peanut Scout",
				"Peanut President",
				"Ice Cream Commander",
				"Cookie Crafter",
				"Cake Guard",
				"Baking Staff",
				"Head Baker",
				"Cocoa Warrior",
				"Chocolate Bar Battler",
				"Sweet Thief",
				"Candy Rebel"
			}
		},
		["Tiki Outpost"] = {
			CFrame = CFrame.new(-16200, 90, -17300),
			Mobs = {
				"Isle Outlaw",
				"Island Boy",
				"Sun-kissed Warrior",
				"Isle Champion"
			}
		},
		["Submerged Island"] = {
			CFrame = CFrame.new(-3200, -10, -10000),
			Mobs = {
				"Reef Bandit",
				"Coral Pirate",
				"Sea Chanter",
				"Ocean Prophet",
				"High Disciple",
				"Grand Devotee"
			}
		}
	}
	FPS.IslandOfMob = function(name)
		for _, set in ipairs({ t20, t21, t22 }) do
			for _, island in pairs(set) do
				if island.Mobs and table.find(island.Mobs, name) then
					return island.CFrame
				end
			end
		end
	end
	if World1 then
		GRP_Main_Farm_All_Island:AddDropdown("Select_Island", {
			Text = "Select Island",
			Values = {
				"Pirates",
				"Marine",
				"Jungle",
				"Pirate Village",
				"Desert",
				"Frozen Village",
				"Marine Fortress",
				"Skylands Lower",
				"Prison",
				"Colosseum",
				"Magma Village",
				"Underwater City",
				"Skylands Upper"
			},
			Default = 1,
			Callback = function(p84)
				_G.SelectIsland = p84
			end
		})
	end
	if World2 then
		GRP_Main_Farm_All_Island:AddDropdown("Select_Island", {
			Text = "Select Island",
			Values = {
				"Kingdom of Rose",
				"Green Zone",
				"Graveyard Island",
				"Snow Mountain",
				"Hot and Cold (Cold)",
				"Hot and Cold (Hot)",
				"Cursed Ship",
				"Ice Castle",
				"Forgotten Island"
			},
			Default = 1,
			Callback = function(p85)
				_G.SelectIsland = p85
			end
		})
	end
	if World3 then
		GRP_Main_Farm_All_Island:AddDropdown("Select_Island", {
			Text = "Select Island",
			Values = {
				"Port Town",
				"Hydra Island",
				"Great Tree",
				"Floating Turtle",
				"Haunted Castle",
				"Sea of Treats",
				"Tiki Outpost",
				"Submerged Island"
			},
			Default = 1,
			Callback = function(p86)
				_G.SelectIsland = p86
			end
		})
	end
	local v414
	if World1 then
		v414 = t20
	elseif World2 then
		v414 = t21
	elseif World3 then
		v414 = t22
	end
	GRP_Main_Farm_All_Island:AddToggle("Auto_Farm_All_Island", {
		Text = "Auto Farm All Island",
		Default = false,
		Callback = function(p87)
			_G.AutoFarmIsland = p87
		end
	})
	task.spawn(function()
		while task.wait(0.2) do
			if _G.AutoFarmIsland and _G.SelectIsland and v414 then
				local v415 = v414[_G.SelectIsland]
				if v415 then
					local CFrame_ = v415.CFrame
					local t23 = {}
					for _, mob in ipairs(v415.Mobs) do
						t23[mob] = true
					end
					local v420 = false
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						if t23[child.Name] then
							if child:FindFirstChild("Humanoid") then
								if child:FindFirstChild("HumanoidRootPart") and child.Humanoid.Health > 0 then
									v420 = true
									while true do
										task.wait()
										_tp(child.HumanoidRootPart.CFrame * CFrame.new(0, 10 + FPS.FarmLift, 0))
										t9.Kill(child, true)
										if not _G.AutoFarmIsland then
											break
										end
										if child.Parent then
											if not (child.Humanoid.Health <= 0) then
												continue
											end
										end
										break
									end
								end
							end
						end
					end
					if not v420 then
						_tp(CFrame_)
					end
				end
			end
		end
	end)
end
GRP_Main_Farm_Elite_Hunter = t15.Main:AddLeftGroupbox("Auto Bosses")
do
	local v423 = GRP_Main_Farm_Elite_Hunter:AddLabel("Elite Progress : 0")
	spawn(function()
		while task.wait(6) do
			pcall(function()
				v423:SetText("Elite Progress : " .. replicated.Remotes.CommF_:InvokeServer("EliteHunter", "Progress"))
			end)
		end
	end)
end
do
	local v424 = GRP_Main_Farm_Elite_Hunter:AddLabel("Status: Not Found")
	spawn(function()
		local s12 = ""
		while wait(4) do
			local v426 = (game:GetService("ReplicatedStorage"):FindFirstChild("Diablo") or game:GetService("ReplicatedStorage"):FindFirstChild("Deandre") or game:GetService("ReplicatedStorage"):FindFirstChild("Urban") or game:GetService("Workspace").Enemies:FindFirstChild("Diablo") or game:GetService("Workspace").Enemies:FindFirstChild("Deandre") or game:GetService("Workspace").Enemies:FindFirstChild("Urban")) and "✅" or "❌"
			local response = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("EliteHunter", "Progress")
			if v426 ~= s12 then
				v424:SetText("Status: " .. v426 .. " | Killed: " .. tostring(response or 0))
				s12 = v426
			end
		end
	end)
end
do
	EliteQ = GRP_Main_Farm_Elite_Hunter:AddToggle("Auto_Farm_Elite", {
		Text = "Auto Farm Elite",
		Default = false,
		Callback = function(p88)
			_G.FarmEliteHunt = p88
		end
	})
end
do
	spawn(function()
		while wait(1) do
			pcall(function()
				if _G.FarmEliteHunt then
					local Quest = plr.PlayerGui.Main.Quest
					local Text = Quest.Container.QuestTitle.Title.Text
					if Quest.Visible then
						local v430
						local v431, v432, v433 = pairs({
							"Diablo",
							"Urban",
							"Deandre"
						})
						local v434 = geniter(v431, v432, v433)
						while true do
							local v435 = table.pack(v434())
							if not v435[1] then
								break
							end
							local v436 = v435[3]
							if string.find(Text, v436) then
								v430 = v436
								break
							end
						end
						if v430 then
							local v437
							local v438, v439, v440 = pairs(replicated:GetChildren())
							local v441 = geniter(v438, v439, v440)
							while true do
								local v442 = table.pack(v441())
								if not v442[1] then
									break
								end
								local v443 = v442[3]
								if v443.Name == v430 and v443:FindFirstChild("HumanoidRootPart") then
									v437 = v443
									break
								end
							end
							local v444, v445, v446 = pairs(Enemies:GetChildren())
							for _, v1 in v444, v445, v446 do
								if v1.Name == v430 and t9.Alive(v1) then
									v437 = v1
									break
								end
							end
							if v437 and v437:FindFirstChild("HumanoidRootPart") then
								_tp(v437.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
								while true do
									wait()
									t9.Kill(v437, _G.FarmEliteHunt)
									if _G.FarmEliteHunt then
										if not v437.Parent or v437.Humanoid.Health <= 0 or not Quest.Visible then
											break
										end
									else
										break
									end
								end
							else
								wait(5)
							end
						else
							replicated.Remotes.CommF_:InvokeServer("AbandonQuest")
						end
					else
						local response = replicated.Remotes.CommF_:InvokeServer("EliteHunter")
						if response == nil or string.find(response, "Cooldown") then
							wait(10)
							return
						end
						task.wait(1)
					end
				end
			end)
		end
	end)
end
do
	EliteH = GRP_Main_Farm_Elite_Hunter:AddToggle("Auto_Farm_Elite_+_Hop", {
		Text = "Auto Farm Elite + Hop",
		Default = false,
		Callback = function(p89)
			_G.FarmEliteH = p89
		end
	})
end
do
	local function v450()
		local HttpService = game:GetService("HttpService")
		local TeleportService_ = game:GetService("TeleportService")
		local s13 = ""
		local v454 = false
		repeat
			local ok, result = pcall(function()
				return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100&cursor=" .. s13)
			end)
			if ok and result then
				local data = HttpService:JSONDecode(result)
				if data.data then
					for _, v1 in pairs(data.data) do
						if v1.playing < v1.maxPlayers and v1.id ~= game.JobId then
							v454 = true
							TeleportService_:TeleportToPlaceInstance(game.PlaceId, v1.id)
							break
						end
					end
					s13 = data.nextPageCursor or ""
				end
			end
		until not s13 or v454
	end
	spawn(function()
		if task.wait(1) then
			repeat
				pcall(function()
					if _G.FarmEliteH then
						local Quest = plr.PlayerGui.Main.Quest
						local Text = Quest.Container.QuestTitle.Title.Text
						if Quest.Visible then
							local v462
							local v463, v464, v465 = pairs({
								"Diablo",
								"Urban",
								"Deandre"
							})
							local v466 = geniter(v463, v464, v465)
							while true do
								local v467 = table.pack(v466())
								if not v467[1] then
									break
								end
								local v468 = v467[3]
								if string.find(Text, v468) then
									v462 = v468
									break
								end
							end
							if v462 then
								local v469
								local v470, v471, v472 = pairs(replicated:GetChildren())
								local v473 = geniter(v470, v471, v472)
								while true do
									local v474 = table.pack(v473())
									if not v474[1] then
										break
									end
									local v475 = v474[3]
									if v475.Name == v462 and v475:FindFirstChild("HumanoidRootPart") then
										v469 = v475
										break
									end
								end
								local v476, v477, v478 = pairs(workspace.Enemies:GetChildren())
								for _, v1 in v476, v477, v478 do
									if v1.Name == v462 and t9.Alive(v1) then
										v469 = v1
										break
									end
								end
								if v469 and v469:FindFirstChild("HumanoidRootPart") then
									_tp(v469.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
									while true do
										wait()
										t9.Kill(v469, _G.FarmEliteH)
										if _G.FarmEliteH then
											if not v469.Parent or v469.Humanoid.Health <= 0 or not Quest.Visible then
												break
											end
										else
											break
										end
									end
								else
									task.wait(5)
									v450()
								end
							else
								replicated.Remotes.CommF_:InvokeServer("AbandonQuest")
								task.wait(1)
								v450()
							end
						else
							local response = replicated.Remotes.CommF_:InvokeServer("EliteHunter")
							if response == nil or string.find(response, "Cooldown") then
								v450()
								return
							end
							task.wait(1)
						end
					end
				end)
			until not task.wait(1)
		end
	end)
end
GRP_Main_Farm_Rip_Indra = GRP_Main_Farm_Elite_Hunter
GRP_Main_Farm_Rip_Indra:AddToggle("Auto_Attack_Rip_Indra", {
	Text = "Auto Attack Rip Indra",
	Default = false,
	Callback = function(p90)
		_G.AutoRipIngay = p90
	end
})
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.AutoRipIngay then
					local ripIndra = GetConnectionEnemies("rip_indra")
					if GetWP("Dark Dagger") and (GetIn("Valkyrie") or not ripIndra) then
						replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(-5097.93164, 316.447021, -3142.66602, -0.405007899, -4.31682743e-08, 0.914313197, -1.90943332e-08, 1, 3.8755779e-08, -0.914313197, -1.76180437e-09, -0.405007899))
						wait(0.1)
						_tp(CFrame.new(-5344.822265625, 423.98541259766, -2725.0930175781))
					else
						while true do
							wait()
							t9.Kill(ripIndra, _G.AutoRipIngay)
							if _G.AutoRipIngay then
								if not ripIndra.Parent or ripIndra.Humanoid.Health <= 0 then
									break
								end
							else
								break
							end
						end
					end
				end
			end)
		end
	end)
end
GRP_Main_Farm_Rip_Indra:AddToggle("Auto_Unlocked_Haki", {
	Text = "Auto Unlocked Haki",
	Default = false,
	Callback = function(p91)
		_G.AutoUnHaki = p91
	end
})
do
	AuraSkin = function(p92)
		replicated:WaitForChild("Modules"):WaitForChild("Net"):WaitForChild("RF/FruitCustomizerRF"):InvokeServer(unpack({ {
			StorageName = p92,
			Type = "AuraSkin",
			Context = "Equip"
		} }))
	end
end
VaildColor = function(p93)
	if p93 and p93.BrickColor then
		return tostring(p93.BrickColor) == "Lime green"
	end
end
HakiCalculate = function(p94)
	local t24 = {
		["Really red"] = "Pure Red",
		Oyster = "Snow White",
		["Hot pink"] = "Winter Sky"
	}
	if p94 and p94.BrickColor then
		return t24[tostring(p94.BrickColor)]
	end
end
spawn(function()
	while wait(Sec) do
		if _G.AutoUnHaki then
			pcall(function()
				local Summoner = workspace.Map["Boat Castle"]:FindFirstChild("Summoner")
				if Summoner and Summoner:FindFirstChild("Circle") then
					local v485, v486, v487 = pairs(Summoner:FindFirstChild("Circle"):GetChildren())
					local v488 = geniter(v485, v486, v487)
					local exitTo
					local v490, Part2
					while true do
						local v492 = table.pack(v488())
						if not v492[1] then
							break
						end
						v490 = v492[3]
						if v490.Name == "Part" then
							Part2 = v490:FindFirstChild("Part")
							if VaildColor(Part2) == false then
								exitTo = 1
								break
							end
						end
					end
					if exitTo == 1 then
						local exitTo2
						repeat
							AuraSkin(HakiCalculate(v490))
							while true do
								wait()
								_tp(v490.CFrame)
								if VaildColor(Part2) == true then
									break
								elseif not _G.AutoUnHaki then
									break
								end
							end
							exitTo2 = nil
							while true do
								local v494 = table.pack(v488())
								if not v494[1] then
									break
								end
								v490 = v494[3]
								if v490.Name == "Part" then
									Part2 = v490:FindFirstChild("Part")
									if VaildColor(Part2) == false then
										exitTo2 = 1
										break
									end
								end
							end
						until exitTo2 ~= 1
					end
				end
			end)
		end
	end
end)
-- Shared helpers for Auto Farm Bone / Auto Farm Cake Prince:
--  * TrigoNearestEnemy: pick the NEAREST living mob from workspace.Enemies (not the first one found),
--    preferring the mob the current quest asks for when it is not much farther than the nearest one.
--  * TrigoQuestTrip: decide when it is worth walking back to the quest giver. It ignores a quest UI
--    flicker, waits while target mobs are still nearby, and enforces a cooldown between trips.
do
	local lp = game.Players.LocalPlayer
	local NEAR_RANGE = 150      -- mobs closer than this are finished before going back to the giver
	local FLICKER_GRACE = 1.5   -- quest must read "missing" this long before it counts
	local MAX_NO_QUEST = 25     -- go accept a quest anyway after this long without one
	local ACCEPT_COOLDOWN = 10  -- minimum seconds between trips to the giver
	local QUEST_PREFER_EXTRA = 300 -- quest mob is preferred if within nearest distance + this
	local gate = {}

	local function alive(m)
		local h = m:FindFirstChild("Humanoid")
		return m:IsA("Model") and h ~= nil and h.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
	end

	_G.TrigoNearestEnemy = function(names, questTitle)
		local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end
		local title = questTitle and string.lower(tostring(questTitle)) or ""
		local best, bestD, bestQ, bestQD
		for _, m in ipairs(workspace.Enemies:GetChildren()) do
			if table.find(names, m.Name) and alive(m) then
				local d = (m.HumanoidRootPart.Position - hrp.Position).Magnitude
				if not bestD or d < bestD then
					best, bestD = m, d
				end
				if title ~= "" and string.find(title, string.lower(m.Name), 1, true) and (not bestQD or d < bestQD) then
					bestQ, bestQD = m, d
				end
			end
		end
		if bestQ and bestD and bestQD <= bestD + QUEST_PREFER_EXTRA then
			return bestQ, bestQD
		end
		return best, bestD
	end

	_G.TrigoQuestTrip = function(key, names)
		local g = gate[key]
		if not g then
			g = {}
			gate[key] = g
		end
		local now = os.clock()
		if _G.CheckQuestVisible(lp) then
			g.lost = nil
			return false
		end
		g.lost = g.lost or now
		local missingFor = now - g.lost
		if missingFor < FLICKER_GRACE then
			return false
		end
		if now - (g.acc or -math.huge) < ACCEPT_COOLDOWN then
			return false
		end
		if missingFor < MAX_NO_QUEST then
			local _, d = _G.TrigoNearestEnemy(names)
			if d and d <= NEAR_RANGE then
				return false
			end
		end
		g.acc = now
		return true
	end
end
GRP_Main_Farming_Cake = GRP_Main_Farm_Elite_Hunter
do
	local v495 = GRP_Main_Farming_Cake:AddLabel("")
	spawn(function()
		while wait(5) do
			pcall(function()
				local v496 = string.match(replicated.Remotes.CommF_:InvokeServer("CakePrinceSpawner"), "%d+")
				if v496 then
					v495:SetText("Killed : " .. (500 - tonumber(v496) or 0))
				end
			end)
		end
	end)
end
Cake = GRP_Main_Farming_Cake:AddToggle("Auto_Farm_Cake_Prince", {
	Text = "Auto Farm Cake Prince",
	Default = false,
	Callback = function(p95)
		_G.Auto_Cake_Prince = p95
	end
})
do
-- Cake Prince spawns in the "Dimensional Shift". Instead of flying up towards him, walk into the big mirror
-- portal behind the house on Cake Land (BigMirror, open while the boss is up) and fight him once inside.
local CAKE_INSIDE_MIRROR_DIST = 1500 -- farther than this from the mirror = we are in the Dimensional Shift
local CAKE_INSIDE_BOSS_DIST = 500    -- or close to the boss
local CAKE_PORTAL_TIMEOUT = 15       -- seconds to try the portal before giving up
local CAKE_PORTAL_RETRY = 20         -- after a failed attempt use the old method for this many seconds
local cakeMirrorPos, cakePortalFail
local function CakeInDimension(hrp, boss)
	if not hrp then
		return false
	end
	local bhrp = boss and boss:FindFirstChild("HumanoidRootPart")
	if bhrp and (bhrp.Position - hrp.Position).Magnitude <= CAKE_INSIDE_BOSS_DIST then
		return true
	end
	return cakeMirrorPos ~= nil and (hrp.Position - cakeMirrorPos).Magnitude > CAKE_INSIDE_MIRROR_DIST
end
local function CakeEnterPortal(mirror)
	local plrC = game.Players.LocalPlayer
	local part = mirror:FindFirstChild("Other")
	if not (part and part:IsA("BasePart")) then
		part = nil
		for _, d in ipairs(mirror:GetDescendants()) do
			if d:IsA("BasePart") then
				part = d
				break
			end
		end
	end
	if not part then
		return false
	end
	local t0 = os.clock()
	while _G.Auto_Cake_Prince and os.clock() - t0 < CAKE_PORTAL_TIMEOUT do
		local hrp = plrC.Character and plrC.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return false
		end
		if CakeInDimension(hrp, GetConnectionEnemies("Cake Prince")) then
			task.wait(0.5)
			return true
		end
		if (hrp.Position - part.Position).Magnitude > 8 then
			pcall(_tp, CFrame.new(part.Position))
		elseif type(firetouchinterest) == "function" then
			pcall(function()
				for _, d in ipairs(mirror:GetDescendants()) do
					if d:IsA("BasePart") then
						firetouchinterest(hrp, d, 0)
						firetouchinterest(hrp, d, 1)
					end
				end
			end)
		end
		task.wait(0.2)
	end
	return false
end
	spawn(function()
		while task.wait() do
			if _G.Auto_Cake_Prince and not _G.AutoRaidCastle then
				local exitTo
				repeat
					pcall(function()
						local LocalPlayer = game.Players.LocalPlayer
						local HumanoidRootPart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						local CakeLoaf = workspace.Map:FindFirstChild("CakeLoaf")
						local BigMirror = CakeLoaf and CakeLoaf:FindFirstChild("BigMirror")
						if not HumanoidRootPart then
							return
						end
						if BigMirror then
							local mp = BigMirror:FindFirstChild("Other")
							if mp and mp:IsA("BasePart") then
								cakeMirrorPos = mp.Position
							end
						end
						local insideDim = CakeInDimension(HumanoidRootPart, workspace.Enemies:FindFirstChild("Cake Prince"))
						local CakeMobs = { "Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker" }
						local _, qTitle = _G.CheckQuestVisible(LocalPlayer)
						if not CakeLoaf and not insideDim then
							_tp(CFrame.new(-2077, 252, -12373))
							task.wait(2)
							return
						end
						if (BigMirror and BigMirror:FindFirstChild("Other") and BigMirror.Other.Transparency == 0) or workspace.Enemies:FindFirstChild("Cake Prince") then
							-- go through the Cake Land portal first (skip it if it failed recently: old method as fallback)
							if not insideDim and BigMirror and os.clock() - (cakePortalFail or -math.huge) > CAKE_PORTAL_RETRY then
								if not CakeEnterPortal(BigMirror) then
									cakePortalFail = os.clock()
									return
								end
							end
							local v505 = GetConnectionEnemies("Cake Prince")
							if v505 then
								while true do
									task.wait()
									t9.Kill2(v505, _G.Auto_Cake_Prince)
									if _G.Auto_Cake_Prince then
										if not v505.Parent or v505.Humanoid.Health <= 0 then
											break
										end
										-- died / got sent back out of the Dimensional Shift: redo the portal
										local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
										if not h or (cakeMirrorPos and not CakeInDimension(h, v505) and os.clock() - (cakePortalFail or -math.huge) > CAKE_PORTAL_RETRY) then
											break
										end
									else
										break
									end
								end
							elseif insideDim then
								-- already inside the Dimensional Shift, boss not loaded yet: wait for him
								task.wait(0.5)
							else
								_tp(CFrame.new(-2151.82, 149.32, -12404.91))
							end
						else
							local v506 = _G.TrigoNearestEnemy(CakeMobs, qTitle) or GetConnectionEnemies(CakeMobs)
							if v506 then
								while true do
									task.wait()
									t9.Kill(v506, _G.Auto_Cake_Prince)
									if _G.Auto_Cake_Prince then
										if not v506.Parent or v506.Humanoid.Health <= 0 or BigMirror and BigMirror.Other.Transparency == 0 then
											break
										end
									else
										break
									end
								end
							else
								_tp(CFrame.new(-2077, 252, -12373))
							end
						end
					end)
					exitTo = nil
					while task.wait() do
						if _G.Auto_Cake_Prince and not _G.AutoRaidCastle then
							exitTo = 1
							break
						end
					end
				until exitTo ~= 1
				return
			end
		end
	end)
end
_G.QuestMode = _G.QuestMode or "Quest Legit"
do
	CakeSM = GRP_Main_Farming_Cake:AddToggle("Auto_Summon_Cake_Prince", {
		Text = "Auto Summon Cake Prince",
		Default = false,
		Callback = function(p97)
			_G.AutoSpawnCP = p97
		end
	})
end
spawn(function()
	while task.wait(2) do
		if _G.AutoSpawnCP then
			pcall(function()
				local CommF_ = game.ReplicatedStorage.Remotes.CommF_
				local BigMirror = workspace.Map.CakeLoaf:FindFirstChild("BigMirror")
				if not BigMirror then
					return
				end
				if GetConnectionEnemies("Cake Prince") then
					return
				end
				if BigMirror.Other.Transparency == 0 then
					return
				end
				CommF_:InvokeServer("CakePrinceSpawner", true)
			end)
		end
	end
end)
GRP_Main_Farming_Cake:AddToggle("Auto_Dough_King_[Fully]", {
	Text = "Auto Dough King [Fully]",
	Default = false,
	Callback = function(p98)
		_G.AutoDoughKing = p98
	end
})
do
	spawn(function()
		while wait() do
			if _G.AutoDoughKing then
				local exitTo
				repeat
					pcall(function()
						if workspace.Map.CakeLoaf:FindFirstChild("RedDoor") then
							if workspace.Map.CakeLoaf:FindFirstChild("RedDoor") then
								if GetBP("Red Key") then
									while true do
										task.wait()
										_tp(CFrame.new(-2681.97998, 64.3921585, -12853.7363, 0.149007782, -1.87902192e-08, 0.98883605, 3.60619588e-08, 1, 1.35681812e-08, -0.98883605, 3.36376011e-08, 0.149007782))
										if getgenv().AutoDoughKing then
											if (plr.Character.HumanoidRootPart.CFrame - CFrame.new(-2681.97998, 64.3921585, -12853.7363, 0.149007782, -1.87902192e-08, 0.98883605, 3.60619588e-08, 1, 1.35681812e-08, -0.98883605, 3.36376011e-08, 0.149007782)).Magnitude <= 5 then
												break
											end
										else
											break
										end
									end
									EquipWeapon("Red Key")
								end
							elseif GetConnectionEnemies("Dough King") then
								local v510 = GetConnectionEnemies("Dough King")
								if v510 then
									while true do
										task.wait()
										t9.Kill(v510, _G.AutoDoughKing)
										if _G.AutoDoughKing then
											if not v510.Parent or v510.Humanoid.Health <= 0 then
												break
											end
										else
											break
										end
									end
								else
									_tp(CFrame.new(-1943.676513671875, 251.50956726074219, -12337.880859375))
								end
							end
						elseif GetBP("Red Key") then
							replicated.Remotes.CommF_:InvokeServer("CakeScientist", "Check")
							replicated.Remotes.CommF_:InvokeServer("RaidsNpc", "Check")
						end
						if GetBP("Sweet Chalice") then
							replicated.Remotes.CommF_:InvokeServer("CakePrinceSpawner", true)
							_G.AutoAttackDoughKing = true
						else
							_G.AutoAttackDoughKing = false
						end
						if GetBP("God's Chalice") and GetM("Conjured Cocoa") >= 10 then
							replicated.Remotes.CommF_:InvokeServer("SweetChaliceNpc")
						end
						local ok = not plr.Backpack:FindFirstChild("God's Chalice")
						if not ok then
							ok = not not plr.Character:FindFirstChild("God's Chalice")
						end
						if ok then
							_G.FarmEliteHunt = true
						else
							_G.FarmEliteHunt = false
						end
						if GetM("Conjured Cocoa") <= 10 then
							local v512 = GetConnectionEnemies({
								"Cocoa Warrior",
								"Chocolate Bar Battler"
							})
							if v512 then
								while true do
									task.wait()
									t9.Kill(v512, _G.AutoDoughKing)
									if _G.AutoDoughKing == false then
										break
									elseif not v512.Parent or v512.Humanoid.Health <= 0 then
										break
									end
								end
							else
								_tp(CFrame.new(402.71890258789062, 81.060501098632812, -12259.54296875))
							end
						end
					end)
					exitTo = nil
					while wait() do
						if _G.AutoDoughKing then
							exitTo = 1
							break
						end
					end
				until exitTo ~= 1
				return
			end
		end
	end)
end
GRP_Main_Farming_Cake:AddToggle("Auto_Farm_Dough_King", {
	Text = "Auto Farm Dough King",
	Default = false,
	Callback = function(p99)
		_G.AutoAttackDoughKing = p99
	end
})
spawn(function()
	while wait() do
		if _G.AutoAttackDoughKing then
			local exitTo
			repeat
				pcall(function()
					local v514 = GetConnectionEnemies("Dough King")
					if v514 then
						while true do
							task.wait()
							t9.Kill(v514, _G.AutoAttackDoughKing)
							if _G.AutoAttackDoughKing then
								if not v514.Parent or v514.Humanoid.Health <= 0 then
									break
								end
							else
								break
							end
						end
					else
						_tp(CFrame.new(-1943.6765, 251.5095, -12337.8809))
					end
				end)
				exitTo = nil
				while wait() do
					if _G.AutoAttackDoughKing then
						exitTo = 1
						break
					end
				end
			until exitTo ~= 1
			return
		end
	end
end)
do
	GRP_Main_Farming_Cake:AddToggle("Auto_Farm_Dough_King_+_Hop", {
		Text = "Auto Farm Dough King + Hop",
		Default = false,
		Callback = function(p100)
			_G.AutoHop_Dough = p100
		end
	})
end
do
	local function v515()
		pcall(function()
			local HttpService = game:GetService("HttpService")
			local t26 = {}
			local response = game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
			for _, v1 in pairs(HttpService:JSONDecode(response).data) do
				if v1.playing < v1.maxPlayers then
					table.insert(t26, v1.id)
				end
			end
			if #t26 > 0 then
				game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, t26[math.random(1, #t26)], game.Players.LocalPlayer)
			end
		end)
	end
	spawn(function()
		while task.wait() do
			if _G.AutoHop_Dough then
				local exitTo
				repeat
					pcall(function()
						local v522 = GetConnectionEnemies("Dough King")
						if v522 then
							while true do
								task.wait()
								t9.Kill(v522, _G.AutoHop_Dough)
								if _G.AutoHop_Dough then
									if not v522.Parent or v522.Humanoid.Health <= 0 then
										break
									end
								else
									break
								end
							end
						else
							_tp(CFrame.new(-1943.6765, 251.5095, -12337.8809))
							task.wait(2)
							if not GetConnectionEnemies("Dough King") and _G.AutoHop_Dough then
								v515()
							end
						end
					end)
					exitTo = nil
					while task.wait() do
						if _G.AutoHop_Dough then
							exitTo = 1
							break
						end
					end
				until exitTo ~= 1
				return
			end
		end
	end)
end
GRP_Main_Farming_Bone = t15.Main:AddLeftGroupbox("Auto Farm Bones")
do
	local v523 = GRP_Main_Farming_Bone:AddLabel("")
	spawn(function()
		while wait(5) do
			local response = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("Bones", "Check") or 0
			v523:SetText("You Have: " .. tostring(response) .. " Bones")
			v277:SetText("You Have: " .. tostring(response) .. " Bones")
		end
	end)
end
do
	GRP_Main_Farming_Bone:AddToggle("Auto_Farm_Bone", {
		Text = "Auto Farm Bone",
		Default = false,
		Callback = function(p101)
			_G.AutoFarm_Bone = p101
		end
	})
end
do
	spawn(function()
		local LocalPlayer = game.Players.LocalPlayer
		local t27 = {
			"Reborn Skeleton",
			"Living Zombie",
			"Demonic Soul",
			"Possessed Mummy"
		}
		while wait(0.5) do
			if _G.AutoFarm_Bone then
				local exitTo
				repeat
					pcall(function()
						local Character = LocalPlayer.Character
						local HumanoidRootPart = Character and Character:FindFirstChild("HumanoidRootPart")
						if not HumanoidRootPart then
							return
						end
						if LocalPlayer.PlayerGui:FindFirstChild("Main") then
							LocalPlayer.PlayerGui.Main:FindFirstChild("Quest")
						end
						local _, qTitle = _G.CheckQuestVisible(LocalPlayer)
						local v530 = _G.TrigoNearestEnemy(t27, qTitle) or GetConnectionEnemies(t27)
						if v530 then
							while true do
								wait()
								t9.Kill(v530, true)
								if _G.AutoFarm_Bone then
									if not v530.Parent or v530.Humanoid.Health <= 0 then
										break
									end
								else
									break
								end
							end
						else
							_tp(CFrame.new(-9495.6806640625, 453.58624267578125, 5977.3486328125))
						end
					end)
					exitTo = nil
					while wait(0.5) do
						if _G.AutoFarm_Bone then
							exitTo = 1
							break
						end
					end
				until exitTo ~= 1
				return
			end
		end
	end)
end
GRP_Main_Farm_Elite_Hunter:AddToggle("Auto_Soul_Reaper", {
	Text = "Auto Soul Reaper",
	Default = false,
	Callback = function(p103)
		_G.AutoHytHallow = p103
	end
})
spawn(function()
	while wait(Sec) do
		if _G.AutoHytHallow then
			pcall(function()
				local v533 = GetConnectionEnemies("Soul Reaper")
				if v533 then
					while true do
						task.wait()
						t9.Kill(v533, _G.AutoHytHallow)
						if v533.Humanoid.Health <= 0 then
							break
						elseif _G.AutoHytHallow == false then
							break
						end
					end
				elseif GetBP("Hallow Essence") then
					while true do
						wait(0.1)
						_tp(CFrame.new(-8932.322265625, 146.83154296875, 6062.55078125))
						if _G.AutoHytHallow == false then
							break
						elseif plr.Character.HumanoidRootPart.CFrame == CFrame.new(-8932.322265625, 146.83154296875, 6062.55078125) then
							break
						end
					end
					EquipWeapon("Hallow Essence")
				else
					while true do
						task.wait(0.1)
						replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
						if _G.AutoHytHallow == false then
							break
						elseif GetBP("Hallow Essence") then
							break
						end
					end
				end
			end)
		end
	end
end)
RanBone = GRP_Main_Farming_Bone:AddToggle("Auto_Random_Bones", {
	Text = "Auto Random Bones",
	Default = false,
	Callback = function(p104)
		_G.Auto_Random_Bone = p104
	end
})
spawn(function()
	if wait(Sec) then
		repeat
			pcall(function()
				if _G.Auto_Random_Bone then
					repeat
						task.wait()
						replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
					until not _G.Auto_Random_Bone
				end
			end)
		until not wait(Sec)
	end
end)
do
	Lucky = GRP_Main_Farming_Bone:AddToggle("Auto_Try_Luck_Gravestone", {
		Text = "Auto Try Luck Gravestone",
		Default = false,
		Callback = function(p105)
			_G.TryLucky = p105
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			if _G.TryLucky then
				local cFrame = CFrame.new(-8761.3154296875, 164.85829162598, 6161.1567382813)
				if plr.Character.HumanoidRootPart.CFrame ~= cFrame then
					_tp(CFrame.new(-8761.3154296875, 164.85829162598, 6161.1567382813))
				elseif plr.Character.HumanoidRootPart.CFrame == cFrame then
					replicated.Remotes.CommF_:InvokeServer("gravestoneEvent", 1)
				end
			end
		end
	end)
end
do
	Pray = GRP_Main_Farming_Bone:AddToggle("Auto_Pray_Gravestone", {
		Text = "Auto Pray Gravestone",
		Default = false,
		Callback = function(p106)
			_G.Praying = p106
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			if _G.Praying then
				local cFrame = CFrame.new(-8761.3154296875, 164.85829162598, 6161.1567382813)
				if plr.Character.HumanoidRootPart.CFrame ~= cFrame then
					local exitTo
					repeat
						_tp(CFrame.new(-8761.3154296875, 164.85829162598, 6161.1567382813))
						exitTo = nil
						while wait(Sec) do
							if _G.Praying then
								local cFrame2 = CFrame.new(-8761.3154296875, 164.85829162598, 6161.1567382813)
								if plr.Character.HumanoidRootPart.CFrame ~= cFrame2 then
									exitTo = 1
									break
								elseif plr.Character.HumanoidRootPart.CFrame == cFrame2 then
									replicated.Remotes.CommF_:InvokeServer("gravestoneEvent", 2)
								end
							end
						end
					until exitTo ~= 1
					return
				elseif plr.Character.HumanoidRootPart.CFrame == cFrame then
					replicated.Remotes.CommF_:InvokeServer("gravestoneEvent", 2)
				end
			end
		end
	end)
end
GRP_Main_Tyrant_of_the_Skies = GRP_Main_Farm_Elite_Hunter
do
	local v538 = GRP_Main_Tyrant_of_the_Skies:AddLabel("Tyrant of the Skies: ")
	spawn(function()
		pcall(function()
			while wait(1) do
				if GetConnectionEnemies("Tyrant of the Skies") then
					v538:SetText("Tyrant of the Skies: ✅")
				else
					v538:SetText("Tyrant of the Skies: ❌")
				end
			end
		end)
	end)
end
do
	local v539 = GRP_Main_Tyrant_of_the_Skies:AddLabel("Eyes: 0/4")
	Check_Eye = function()
		local MapFolder = workspace:FindFirstChild("Map")
		local Outpost = MapFolder and MapFolder:FindFirstChild("TikiOutpost")
		local IslandModel = Outpost and Outpost:FindFirstChild("IslandModel")
		local n4 = 0
		if not IslandModel then
			return 0, false
		end
		local Chunks = IslandModel:FindFirstChild("IslandChunks")
		local ChunkE = Chunks and Chunks:FindFirstChild("E")
		local Eyes = {
			IslandModel:FindFirstChild("Eye1"),
			IslandModel:FindFirstChild("Eye2"),
			ChunkE and ChunkE:FindFirstChild("Eye3"),
			ChunkE and ChunkE:FindFirstChild("Eye4")
		}
		for i = 1, 4 do
			local v1 = Eyes[i]
			if v1 and v1.Transparency ~= 1 then
				n4 += 1
			end
		end
		return n4, n4 == 4
	end
	task.spawn(function()
		local v544 = false
		while task.wait(1) do
			local v545, v546 = Check_Eye()
			v539:SetText("Eyes: " .. v545 .. "/4")
			if v546 and not v544 then
				v544 = true
			elseif not v546 then
				v544 = false
			end
		end
	end)
end
do
	FarmTyrant = GRP_Main_Tyrant_of_the_Skies:AddToggle("Auto_Farm_Boss_TOTS", {
		Text = "Auto Farm Boss TOTS",
		Default = false,
		Callback = function(p107)
			_G.FarmTyrant = p107
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			if _G.FarmTyrant then
				pcall(function()
					if not plr.Character then
						return
					end
					local HumanoidRootPart = plr.Character:FindFirstChild("HumanoidRootPart")
					if not HumanoidRootPart then
						return
					end
					local vector3 = Vector3.new(-16268.287, 152.616, 1390.773)
					if (HumanoidRootPart.Position - vector3).Magnitude > 5 then
						_tp(CFrame.new(vector3))
						while true do
							wait()
							if _G.FarmTyrant then
								if plr.Character then
									if not plr.Character:FindFirstChild("HumanoidRootPart") or not ((plr.Character.HumanoidRootPart.Position - vector3).Magnitude <= 5) then
										continue
									end
								else
									continue
								end
								break
							end
							break
						end
					end
					local TyrantOfTheSkies = workspace.Enemies:FindFirstChild("Tyrant of the Skies")
					if not (TyrantOfTheSkies and TyrantOfTheSkies:FindFirstChild("Humanoid") and TyrantOfTheSkies.Humanoid.Health > 0) then
						local farT = GetConnectionEnemies("Tyrant of the Skies")
						if farT and farT:FindFirstChild("HumanoidRootPart") and not farT:IsDescendantOf(workspace) then
							_tp(farT.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
							return
						end
					end
					if TyrantOfTheSkies and TyrantOfTheSkies:FindFirstChild("Humanoid") and TyrantOfTheSkies.Humanoid.Health > 0 then
						while _G.FarmTyrant do
							if t9 and t9.Kill then
								t9.Kill(TyrantOfTheSkies, _G.FarmTyrant)
							end
							wait()
							if not _G.FarmTyrant or not TyrantOfTheSkies.Parent or TyrantOfTheSkies.Humanoid.Health <= 0 then
								break
							end
						end
						return
					end
					for _, v1 in ipairs({
						"Serpent Hunter",
						"Skull Slayer",
						"Isle Champion",
						"Sun-kissed Warrior"
					}) do
						if not _G.FarmTyrant then
							break
						end
						for _, child in pairs(workspace.Enemies:GetChildren()) do
							if not _G.FarmTyrant then
								break
							end
							if child and child.Name == v1 and child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Humanoid") and child.Humanoid.Health > 0 then
								if (HumanoidRootPart.Position - child.HumanoidRootPart.Position).Magnitude > 5000 then
									_tp(child.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
									local now = tick()
									repeat
										wait()
										HumanoidRootPart = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
									until not _G.FarmTyrant or not HumanoidRootPart or (HumanoidRootPart.Position - child.HumanoidRootPart.Position).Magnitude <= 6 or tick() - now > 8
								end
								while _G.FarmTyrant do
									if t9 and t9.Kill then
										t9.Kill(child, _G.FarmTyrant)
									end
									wait()
									if not _G.FarmTyrant or not child.Parent or child.Humanoid.Health <= 0 then
										break
									end
								end
							end
						end
					end
				end)
			end
		end
	end)
end
FarmPhaBinh = GRP_Main_Tyrant_of_the_Skies:AddToggle("Auto_Summon_Boss", {
	Text = "Auto Summon Boss",
	Default = false,
	Callback = function(p108)
		_G.FarmPhaBinh = p108
	end
})
do
	local function v555(p109)
		local VirtualInputManager = game:GetService("VirtualInputManager")
		VirtualInputManager:SendKeyEvent(true, p109, true, game)
		wait(0.05)
		VirtualInputManager:SendKeyEvent(false, p109, true, game)
	end
	local function v557(p110)
		if not plr.Character or not plr.Character:FindFirstChild("Humanoid") or not (plr.Character.Humanoid.Health > 0) then
			return
		end
		for _, child in pairs(plr.Backpack:GetChildren()) do
			if child:IsA("Tool") and child.ToolTip == p110 then
				child.Parent = plr.Character
				wait(0.12)
				for _, v1 in ipairs({
					"Z",
					"X",
					"C",
					"V",
					"F"
				}) do
					if not _G.FarmPhaBinh then
						break
					end
					pcall(function()
						v555(v1)
					end)
					wait(0.12)
				end
				child.Parent = plr.Backpack
				return
			end
		end
	end
	local t29 = {
		CFrame.new(-16332.5263671875, 158.07200622558594, 1440.324951171875),
		CFrame.new(-16288.609375, 158.16700744628906, 1470.3680419921875),
		CFrame.new(-16245.412109375, 158.43699645996094, 1463.365966796875),
		CFrame.new(-16212.46875, 158.16700744628906, 1466.343994140625),
		CFrame.new(-16211.9462890625, 158.07200622558594, 1322.39794921875),
		CFrame.new(-16260.921875, 154.92100524902344, 1323.615966796875),
		CFrame.new(-16297.0595703125, 159.322998046875, 1317.2239990234375),
		CFrame.new(-16335.0966796875, 159.33399963378906, 1324.885986328125)
	}
	spawn(function()
		while wait(Sec) do
			if _G.FarmPhaBinh then
				pcall(function()
					if plr and plr.Character then
						if plr.Character:FindFirstChild("HumanoidRootPart") then
							if plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
								for _, v1 in ipairs(t29) do
									if not _G.FarmPhaBinh then
										break
									end
									_tp(v1)
									local v565 = false
									local now = tick()
									while true do
										if tick() - now < 12 and _G.FarmPhaBinh then
											local HumanoidRootPart = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
											if not HumanoidRootPart then
												break
											end
											if not ((HumanoidRootPart.Position - v1.Position).Magnitude <= 3) then
												wait(0.1)
												continue
											end
											v565 = true
											break
										end
										break
									end
									if _G.FarmPhaBinh and v565 then
										v557("Melee")
										v557("Sword")
										v557("Gun")
									end
								end
								return
							end
						end
					end
				end)
			end
		end
	end)
end
GRP_Main_Farm_Material = t15.Main:AddLeftGroupbox("Auto Farm Materials")
do
	Test = GRP_Main_Farm_Material:AddDropdown("Choose_Material", {
		Text = "Choose Material",
		Values = MaterialList,
		Default = 1,
		Callback = function(p111)
			getgenv().SelectMaterial = p111
		end
	})
end
Toggle = GRP_Main_Farm_Material:AddToggle("Auto_Farm_Materials", {
	Text = "Auto Farm Materials",
	Default = false,
	Callback = function(p112)
		getgenv().AutoMaterial = p112
	end
})
spawn(function()
	local function v568(p113, p114)
		if p113:FindFirstChild("Humanoid") and p113:FindFirstChild("HumanoidRootPart") and p113.Humanoid.Health > 0 then
			if p113.Name == p114 then
				while true do
					wait()
					t9.Kill(p113, getgenv().AutoMaterial)
					if getgenv().AutoMaterial then
						if not p113.Parent or p113.Humanoid.Health <= 0 then
							break
						end
					else
						break
					end
				end
			end
		end
	end
	local function v569()
		for _, child in pairs(game:GetService("Workspace")._WorldOrigin.EnemySpawns:GetChildren()) do
			for _, v1 in ipairs(MMon) do
				if string.find(child.Name, v1) and (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - child.Position).Magnitude >= 10 then
					_tp(child.CFrame * Pos)
				end
			end
		end
	end
	while wait() do
		if getgenv().AutoMaterial then
			pcall(function()
				if getgenv().SelectMaterial then
					MaterialMon(getgenv().SelectMaterial)
					_tp(MPos)
				end
				for _, v1 in ipairs(MMon) do
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						v568(child, v1)
					end
				end
				v569()
			end)
		end
	end
end)
GRP_Main_Farm_Boss = GRP_Main_Farm_Elite_Hunter
BossDropdown = GRP_Main_Farm_Boss:AddDropdown("Select_Boss", {
	Text = "Select Boss",
	Values = BossList,
	Default = 1,
	Callback = function(p115)
		_G.FindBoss = p115
	end
})
FarmBossToken = 0
FarmBossState = {}
FarmBossStep = function(my)
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then
		return
	end
	local info = QuestBeta()
	local bossName, qData, qName, bossPos, questPos = info[1], info[2], info[3], info[4], info[5]
	if not bossName then
		return
	end
	local st = FarmBossState
	if st.boss ~= bossName then
		st.boss, st.abandoned, st.questTaken, st.lastSeen = bossName, nil, false, 0
	end
	local rs = game:GetService("ReplicatedStorage")
	local near = workspace.Enemies:FindFirstChild(bossName)
	if near and not (t9.Alive(near) and near:FindFirstChild("HumanoidRootPart")) then
		near = nil
	end
	local far = rs:FindFirstChild(bossName)
	if far then
		local fh = far:FindFirstChildOfClass("Humanoid")
		if (fh and fh.Health <= 0) or not far:FindFirstChild("HumanoidRootPart") then
			far = nil
		end
	end
	if near or far then
		st.lastSeen = os.clock()
	elseif st.questTaken and os.clock() - (st.lastSeen or 0) > 8 then
		st.questTaken = false
	end
	if _G.AcceptQuestBoss and qData ~= nil and qName ~= nil and questPos and (near or far) and not st.questTaken then
		local gui = plr.PlayerGui.Main.Quest
		local title = ""
		pcall(function() title = gui.Container.QuestTitle.Title.Text end)
		local active = gui.Visible
		local matches = string.find(string.lower(title), string.lower(bossName), 1, true) ~= nil
		if active and matches then
			st.abandoned, st.questTaken = nil, true
		elseif active and title ~= "" and st.abandoned ~= bossName then
			st.abandoned = bossName
			pcall(function() rs.Remotes.CommF_:InvokeServer("AbandonQuest") end)
			task.wait(0.5)
			active = gui.Visible
		end
		if not active and not st.questTaken then
			local bypass = _G.QuestMode == "Quest Bypass"
			if not bypass then _tp(questPos) end
			if bypass or (hrp.Position - questPos.Position).Magnitude <= 8 then
				pcall(function() rs.Remotes.CommF_:InvokeServer("StartQuest", qName, qData) end)
				st.questTaken = true
				task.wait(0.6)
			end
			return
		end
	end
	if near then
		while _G.FarmBoss and FarmBossToken == my and near.Parent and t9.Alive(near) do
			t9.Kill(near, true)
			task.wait()
		end
		return
	end
	if far then
		_tp(far.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
		return
	end
	if bossPos then
		if bossName == "Cursed Captain" and (hrp.Position - bossPos.Position).Magnitude > 1500 then
			pcall(function() rs.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(923.21252441406, 126.9760055542, 32852.83203125)) end)
			task.wait(0.5)
		end
		_tp(bossPos)
	end
end
FarmBoss = GRP_Main_Farm_Boss:AddToggle("Auto_Farm_Boss", {
	Text = "Auto Farm Boss",
	Default = false,
	Callback = function(p116)
		_G.FarmBoss = p116
		if not p116 then
			return
		end
		FarmBossToken += 1
		local my = FarmBossToken
		FarmBossState = {}
		task.spawn(function()
			while _G.FarmBoss and FarmBossToken == my do
				pcall(FarmBossStep, my)
				task.wait(0.15)
			end
		end)
	end
})
GRP_Main_Farm_Boss:AddDropdown("Quest_Mode", {
	Text = "Quest Mode",
	Values = { "Quest Legit", "Quest Bypass" },
	Default = "Quest Legit",
	Callback = function(v)
		_G.QuestMode = v
	end
})
BossQ = GRP_Main_Farm_Boss:AddToggle("Accept_Quests", {
	Text = "Accept Quests",
	Default = true,
	Callback = function(p117)
		_G.AcceptQuests = p117
		_G.AcceptQuestBoss = p117
	end
})
FarmAllBoss = GRP_Main_Farm_Boss:AddToggle("Auto_Farm_All_Boss", {
	Text = "Auto Farm All Boss",
	Default = false,
	Callback = function(p118)
		_G.AutoFarmAllBoss = p118
	end
})
task.spawn(function()
	while task.wait(0.3) do
		if _G.AutoFarmAllBoss then
			pcall(function()
				local char = plr.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not hrp or not hum or hum.Health <= 0 then
					return
				end
				local target, best = nil, math.huge
				for _, child in pairs(workspace.Enemies:GetChildren()) do
					if table.find(BossList, child.Name) and t9.Alive(child) and child:FindFirstChild("HumanoidRootPart") then
						local d = (hrp.Position - child.HumanoidRootPart.Position).Magnitude
						if d < best then
							target, best = child, d
						end
					end
				end
				if target then
					while _G.AutoFarmAllBoss and target.Parent and t9.Alive(target) do
						t9.Kill(target, true)
						task.wait()
					end
					return
				end
				local rs = game:GetService("ReplicatedStorage")
				local far, farD = nil, math.huge
				for _, name in ipairs(BossList) do
					local m = rs:FindFirstChild(name)
					if m and m:FindFirstChild("HumanoidRootPart") then
						local mh = m:FindFirstChildOfClass("Humanoid")
						if not mh or mh.Health > 0 then
							local d = (hrp.Position - m.HumanoidRootPart.Position).Magnitude
							if d < farD then
								far, farD = m, d
							end
						end
					end
				end
				if far then
					_tp(far.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
				end
			end)
		end
	end
end)
_G.MasteryHealthPct = 70
_G.SelectedMasterySkills = {
	Z = true,
	X = true,
	C = true,
	V = true,
	F = true
}
do
	local v595 = t15.Main:AddLeftGroupbox("Auto Farm Mastery")
	local s14 = "Cake"
	v595:AddDropdown("Choose_Island", {
		Text = "Choose Island",
		Values = {
			"Cake",
			"Bone"
		},
		Default = 1,
		Callback = function(p119)
			s14 = p119
		end
	})
	v595:AddSlider({
		Text = "NPC Health % Switch to Weapon",
		Min = 10,
		Max = 95,
		Default = 70,
		Rounding = 1,
		Callback = function(p120)
			_G.MasteryHealthPct = p120
		end
	})
	v595:AddDropdown("Select_Skills", {
		Text = "Select Skills to Use",
		Values = {
			"Z",
			"X",
			"C",
			"V",
			"F",
			"Y"
		},
		Multi = true,
		Default = {
			Z = true,
			X = true,
			C = true,
			V = true,
			F = true
		},
		Callback = function(p121, p122)
			if type(p121) == "table" then
				_G.SelectedMasterySkills = p121
			elseif type(p121) == "string" then
				if type(_G.SelectedMasterySkills) ~= "table" then
					_G.SelectedMasterySkills = {}
				end
				_G.SelectedMasterySkills[p121] = p122 and true or nil
			end
		end
	})
	v595:AddToggle("Auto_Mastery_Fruits", {
		Text = "Auto Mastery Fruits",
		Default = false,
		Callback = function(p123)
			_G.FarmMastery_Dev = p123
		end
	})
	spawn(function()
		local lastNotifScan = 0
		RunSer.RenderStepped:Connect(function()
			local now = os.clock()
			if now - lastNotifScan < 0.1 then
				return
			end
			lastNotifScan = now
			pcall(function()
				if _G.FarmMastery_Dev or _G.FarmMastery_G or _G.FarmMastery_S then
					for _, child in pairs(plr.PlayerGui.Notifications:GetChildren()) do
						if child.Name == "NotificationTemplate" and string.find(child.Text, "Skill locked!") then
							child:Destroy()
						end
					end
				end
			end)
		end)
	end)
	spawn(function()
		while wait(Sec) do
			if _G.FarmMastery_Dev then
				pcall(function()
					if s14 == "Cake" then
						local v599 = GetConnectionEnemies(t5)
						if v599 then
							while true do
								wait()
								HealthM = v599.Humanoid.MaxHealth * (_G.MasteryHealthPct / 100)
								MousePos = v599.HumanoidRootPart.Position
								t9.Mas(v599, _G.FarmMastery_Dev)
								if _G.FarmMastery_Dev == false then
									break
								elseif v599.Humanoid.Health <= 0 or not v599.Parent then
									break
								end
							end
						else
							_tp(CFrame.new(-1943.676513671875, 251.50956726074219, -12337.880859375))
						end
					else
						if s14 ~= "Bone" then
							return
						end
						local v600 = GetConnectionEnemies(t6)
						if v600 then
							while true do
								wait()
								HealthM = v600.Humanoid.MaxHealth * (_G.MasteryHealthPct / 100)
								MousePos = v600.HumanoidRootPart.Position
								t9.Mas(v600, _G.FarmMastery_Dev)
								if _G.FarmMastery_Dev == false or v600.Humanoid.Health <= 0 then
									break
								elseif not v600.Parent then
									break
								end
							end
							return
						end
						_tp(CFrame.new(-9495.6806640625, 453.58624267578125, 5977.3486328125))
					end
				end)
			end
		end
	end)
	v595:AddToggle("Auto_Mastery_Gun", {
		Text = "Auto Mastery Gun",
		Default = false,
		Callback = function(p124)
			_G.FarmMastery_G = p124
		end
	})
	spawn(function()
		while wait(Sec) do
			if _G.FarmMastery_G then
				pcall(function()
					if s14 == "Cake" then
						local v601 = GetConnectionEnemies(t5)
						if v601 then
							HealthM = v601.Humanoid.MaxHealth * _G.MasteryHealthPct / 100
							repeat
								wait()
								MousePos = v601.HumanoidRootPart.Position
								t9.Masgun(v601, _G.FarmMastery_G)
								local REShootGunEvent = replicated:FindFirstChild("Modules"):FindFirstChild("Net"):FindFirstChild("RE/ShootGunEvent")
								if plr.Character:FindFirstChildOfClass("Tool").ToolTip ~= "Gun" then
									return
								end
								local Character, Character2
								if plr.Character:FindFirstChildOfClass("Tool") then
									if plr.Character:FindFirstChildOfClass("Tool").Name == "Skull Guitar" then
										SoulGuitar = true
										plr.Character:FindFirstChildOfClass("Tool").RemoteEvent:FireServer("TAP", MousePos)
										if _G.FarmMastery_G then
											vim1:SendMouseButtonEvent(0, 0, 0, true, game, 1)
											wait(0.05)
											vim1:SendMouseButtonEvent(0, 0, 0, false, game, 1)
											wait(0.05)
										end
									else
										Character = plr.Character
										if Character:FindFirstChildOfClass("Tool") then
											Character2 = plr.Character
											if Character2:FindFirstChildOfClass("Tool").Name ~= "Skull Guitar" then
												SoulGuitar = false
												REShootGunEvent:FireServer(MousePos, { v601.HumanoidRootPart })
												if _G.FarmMastery_G then
													vim1:SendMouseButtonEvent(0, 0, 0, true, game, 1)
													wait(0.05)
													vim1:SendMouseButtonEvent(0, 0, 0, false, game, 1)
													wait(0.05)
												end
											end
										end
									end
								else
									Character = plr.Character
									if Character:FindFirstChildOfClass("Tool") then
										Character2 = plr.Character
										if Character2:FindFirstChildOfClass("Tool").Name ~= "Skull Guitar" then
											SoulGuitar = false
											REShootGunEvent:FireServer(MousePos, { v601.HumanoidRootPart })
											if _G.FarmMastery_G then
												vim1:SendMouseButtonEvent(0, 0, 0, true, game, 1)
												wait(0.05)
												vim1:SendMouseButtonEvent(0, 0, 0, false, game, 1)
												wait(0.05)
											end
										end
									end
									if _G.FarmMastery_G == false or v601.Humanoid.Health <= 0 or not v601.Parent then
										break
									end
								end
							until _G.FarmMastery_G == false or v601.Humanoid.Health <= 0 or not v601.Parent
							SoulGuitar = false
						else
							_tp(CFrame.new(-1943.676513671875, 251.50956726074219, -12337.880859375))
						end
					elseif s14 == "Bone" then
						local v605 = GetConnectionEnemies(t6)
						if v605 then
							HealthM = v605.Humanoid.MaxHealth * _G.MasteryHealthPct / 100
							repeat
								wait()
								MousePos = v605.HumanoidRootPart.Position
								t9.Masgun(v605, _G.FarmMastery_G)
								local REShootGunEvent = replicated:FindFirstChild("Modules"):FindFirstChild("Net"):FindFirstChild("RE/ShootGunEvent")
								if plr.Character:FindFirstChildOfClass("Tool").ToolTip ~= "Gun" then
									return
								end
								local Character, Character2
								if plr.Character:FindFirstChildOfClass("Tool") then
									if plr.Character:FindFirstChildOfClass("Tool").Name == "Skull Guitar" then
										SoulGuitar = true
										plr.Character:FindFirstChildOfClass("Tool").RemoteEvent:FireServer("TAP", MousePos)
										if _G.FarmMastery_G then
											vim1:SendMouseButtonEvent(0, 0, 0, true, game, 1)
											wait(0.05)
											vim1:SendMouseButtonEvent(0, 0, 0, false, game, 1)
											wait(0.05)
										end
									else
										Character = plr.Character
										if Character:FindFirstChildOfClass("Tool") then
											Character2 = plr.Character
											if Character2:FindFirstChildOfClass("Tool").Name ~= "Skull Guitar" then
												SoulGuitar = false
												REShootGunEvent:FireServer(MousePos, { v605.HumanoidRootPart })
												if _G.FarmMastery_G then
													vim1:SendMouseButtonEvent(0, 0, 0, true, game, 1)
													wait(0.05)
													vim1:SendMouseButtonEvent(0, 0, 0, false, game, 1)
													wait(0.05)
												end
											end
										end
									end
								else
									Character = plr.Character
									if Character:FindFirstChildOfClass("Tool") then
										Character2 = plr.Character
										if Character2:FindFirstChildOfClass("Tool").Name ~= "Skull Guitar" then
											SoulGuitar = false
											REShootGunEvent:FireServer(MousePos, { v605.HumanoidRootPart })
											if _G.FarmMastery_G then
												vim1:SendMouseButtonEvent(0, 0, 0, true, game, 1)
												wait(0.05)
												vim1:SendMouseButtonEvent(0, 0, 0, false, game, 1)
												wait(0.05)
											end
										end
									end
									if _G.FarmMastery_G == false or v605.Humanoid.Health <= 0 or not v605.Parent then
										break
									end
								end
							until _G.FarmMastery_G == false or v605.Humanoid.Health <= 0 or not v605.Parent
							SoulGuitar = false
						else
							_tp(CFrame.new(-9495.6806640625, 453.58624267578125, 5977.3486328125))
						end
					end
				end)
			end
		end
	end)
	v595:AddToggle("Auto_Mastery_All_Sword", {
		Text = "Auto Mastery All Sword",
		Default = false,
		Callback = function(p125)
			_G.FarmMastery_S = p125
		end
	})
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if not _G.FarmMastery_S then
					return
				end
				if s14 == "Cake" then
					local next_ = next
					local response, v611 = replicated.Remotes.CommF_:InvokeServer("getInventory")
					local exitTo
					local v613
					for _, v1 in next_, response, v611 do
						if type(v1) == "table" and v1.Type == "Sword" then
							v613 = v1
							exitTo = 1
							break
						end
					end
					if exitTo == 1 then
						SwordName = v613.Name
						if tonumber(v613.Mastery) >= 1 or tonumber(v613.Mastery) <= 599 then
							local v616 = GetConnectionEnemies(t5)
							if not GetBP(SwordName) then
								replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName)
								return
							end
							if v616 then
								while true do
									wait()
									t9.Sword(v616, _G.FarmMastery_S)
									if _G.FarmMastery_S == false then
										break
									elseif not v616.Parent or v616.Humanoid.Health <= 0 then
										break
									end
								end
							else
								_tp(CFrame.new(-1943.676513671875, 251.50956726074219, -12337.880859375))
							end
							return
						elseif tonumber(v613.Mastery) >= 600 then
							if GetBP(SwordName) then
								return nil
							end
							replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName)
						end
					end
				else
					if s14 ~= "Bone" then
						return
					end
					local next_ = next
					local response, v619 = replicated.Remotes.CommF_:InvokeServer("getInventory")
					local exitTo2
					local v621
					for _, v1 in next_, response, v619 do
						if type(v1) == "table" and v1.Type == "Sword" then
							v621 = v1
							exitTo2 = 1
							break
						end
					end
					if exitTo2 == 1 then
						SwordName = v621.Name
						if tonumber(v621.Mastery) >= 1 or tonumber(v621.Mastery) <= 599 then
							local v624 = GetConnectionEnemies(t6)
							if not GetBP(SwordName) then
								replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName)
								return
							end
							if v624 then
								while true do
									wait()
									t9.Sword(v624, _G.FarmMastery_S)
									if _G.FarmMastery_S == false then
										break
									elseif not v624.Parent or v624.Humanoid.Health <= 0 then
										break
									end
								end
								return
							end
							_tp(CFrame.new(-9495.6806640625, 453.58624267578125, 5977.3486328125))
							return
						end
						if tonumber(v621.Mastery) >= 600 then
							if GetBP(SwordName) then
								return nil
							end
							replicated.Remotes.CommF_:InvokeServer("LoadItem", SwordName)
						end
					end
				end
			end)
		end
	end)
end
GRP_Settings_Settings_Configure = t15.Settings:AddLeftGroupbox("Farm Configuration")
do
	Initialize = GRP_Settings_Settings_Configure:AddToggle("Fast_Attack", {
		Text = "Fast Attack",
		Default = true,
		Callback = function(p133)
			_G.Seriality = p133
		end
	})
end
do
	GRP_Settings_Settings_Configure:AddToggle("Double_M1", {
		Text = "Double M1",
		Default = false,
		Callback = function(v)
			_G.DoubleM1 = v
		end
	})
end
do
	GRP_Settings_Settings_Configure:AddToggle("Instant_TP_Gravity", {
		Text = "Instant TP (Gravity)",
		Default = false,
		Callback = function(v)
			_G.InstantTPGravity = v
		end
	})
end
do
	Bringmob = GRP_Settings_Settings_Configure:AddToggle("Bring_Mobs", {
		Text = "Bring Mobs",
		Default = true,
		Callback = function(p134)
			_B = p134
		end
	})
end
do
	GRP_Settings_Settings_Configure:AddSlider({
		Text = "Bring Mobs Distance",
		Min = 100,
		Max = 300,
		Default = 250,
		Rounding = 0,
		Callback = function(value)
			FPS.BringDistance = value
		end
	})
end
BusuAura = GRP_Settings_Settings_Configure:AddToggle("Auto_Turn_on_Buso", {
	Text = "Auto Turn on Buso",
	Default = true,
	Callback = function(p138)
		Boud = p138
	end
})
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if Boud then
					local t36 = {
						"HasBuso",
						"Buso"
					}
					if not plr.Character:FindFirstChild(t36[1]) then
						replicated.Remotes.CommF_:InvokeServer(t36[2])
					end
				end
			end)
		end
	end)
end
do
	DisableHitVFX = GRP_Settings_Settings_Configure:AddToggle("Remove_Hit_VFX", {
		Text = "Remove Hit VFX",
		Default = false,
		Callback = function(p144)
			_G.DestroyHit = p144
		end
	})
end
do
	local t37 = {
		"SlashHit",
		"CurvedRing",
		"SwordSlash",
		"SlashTail"
	}
	task.spawn(function()
		while task.wait(Sec) do
			if _G.DestroyHit then
				pcall(function()
					for _, child in pairs(workspace._WorldOrigin:GetChildren()) do
						if table.find(t37, child.Name) then
							child:Destroy()
						end
					end
				end)
			end
		end
	end)
end
RmvVFX = GRP_Settings_Settings_Configure:AddToggle("Remove_Death_&_Respawned_VFX", {
	Text = "Remove Death & Respawned VFX",
	Default = false,
	Callback = function(p145)
		RDeath = p145
	end
})
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if RDeath then
					if replicated.Effect.Container:FindFirstChild("Death") then
						replicated.Effect.Container.Death:Destroy()
					end
					if replicated.Effect.Container:FindFirstChild("Respawn") then
						replicated.Effect.Container.Respawn:Destroy()
					end
				end
			end)
		end
	end)
end
GRP_Settings_Settings_Configure:AddToggle("Anti_AFK", {
	Text = "Anti AFK",
	Default = true,
	Callback = function(p147)
		if p147 then
			local VirtualUser = game:GetService("VirtualUser")
			repeat
				wait()
			until game:IsLoaded()
			game:GetService("Players").LocalPlayer.Idled:Connect(function()
				VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
				wait(1)
				VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
			end)
		end
	end
})
getgenv().TrigoAntiSit = true
do
	local SEA_FLAGS = {
		"SailBoats", "SailBoat_Hydra", "Shark", "TerrorShark", "Piranha", "MobCrew",
		"SeaBeast1", "FishBoat", "PGB", "HCM", "Leviathan1", "Lvthan", "FindMirage",
		"HighestMirage", "Prehis_Find", "AutofindKitIs", "Complete_Trials",
	}
	local function seaEventActive()
		for _, k in ipairs(SEA_FLAGS) do
			if _G[k] or getgenv()[k] then
				return true
			end
		end
		return false
	end
	local function inBoat(seat)
		local boats = workspace:FindFirstChild("Boats")
		return boats ~= nil and seat ~= nil and seat:IsDescendantOf(boats)
	end
	local function isTradeSeat(seat)
		local o = seat
		while o and o ~= workspace do
			if tostring(o.Name):lower():find("trad") then
				return true
			end
			o = o.Parent
		end
		return false
	end
	local function tradeUiOpen()
		local ok, res = pcall(function()
			local main = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Main")
			if not main then
				return false
			end
			for _, g in ipairs(main:GetChildren()) do
				if g:IsA("GuiObject") and g.Visible and tostring(g.Name):lower():find("trad") then
					return true
				end
			end
			return false
		end)
		return ok and res
	end
	task.spawn(function()
		local lastTrade = 0
		local wasSitting = false
		while task.wait(0.25) do
			if getgenv().TrigoAntiSit then
				pcall(function()
					local char = game.Players.LocalPlayer.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if not (hum and hum.Sit) then
						wasSitting = false
						return
					end
					if seaEventActive() or inBoat(hum.SeatPart) then
						return
					end
					if not wasSitting then
						wasSitting = true
						lastTrade = os.clock()
					end
					local trading = tradeUiOpen()
					if trading then
						lastTrade = os.clock()
					end
					if trading or isTradeSeat(hum.SeatPart) then
						if os.clock() - lastTrade < 5 then
							return
						end
					end
					hum.Sit = false
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
					pcall(function()
						local hrp = char:FindFirstChild("HumanoidRootPart")
						if FPS.LastTween and FPS.LastTween.PlaybackState == Enum.PlaybackState.Playing then
							FPS.LastTween:Cancel()
						end
						FPS.LastTween, FPS.LastTweenAt, FPS.StopAt = nil, -math.huge, -math.huge
						if hrp then
							hrp.Anchored = false
							hrp.AssemblyLinearVelocity = Vector3.zero
							if Part and Part.Parent == workspace then Part.CFrame = hrp.CFrame end
						end
						hum.PlatformStand = false
					end)
				end)
			end
		end
	end)
end
getgenv().HopServerAdmin = true
do
	GRP_Settings_Settings_Configure:AddToggle("Auto_Anti_-_Admin_Join_Server", {
		Text = "Auto Anti - Admin Join Server",
		Default = true,
		Callback = function(p148)
			getgenv().HopServerAdmin = p148
		end
	})
end
do
	local ADMINS = {}
	for _, n in ipairs({"red_game43",
						"rip_indra",
						"Axiore",
						"Polkster",
						"wenlocktoad",
						"Daigrock",
						"toilamvidamme",
						"oofficialnoobie",
						"Uzoth",
						"Azarth",
						"arlthmetic",
						"Death_King",
						"Lunoven",
						"TheGreateAced",
						"rip_fud",
						"drip_mama",
						"layandikit12",
						"Hingoi"}) do ADMINS[n] = true end
	local hopping = false
	spawn(function()
		while wait(1) do
			pcall(function()
				if getgenv().HopServerAdmin and not hopping then
					for _, player in pairs(game.Players:GetPlayers()) do
						if ADMINS[player.Name] then
							hopping = true
							Hop()
							task.delay(15, function() hopping = false end)
							break
						end
					end
				end
			end)
		end
	end)
end
GRP_Esp_Stats_Upgrade = t15.Esp:AddLeftGroupbox("Auto Upgrade Stats")
StatusSelect = GRP_Esp_Stats_Upgrade:AddSlider({
	Text = "Stats Value",
	Min = 0,
	Max = 1000,
	Default = 10,
	Rounding = 0,
	Callback = function(p150)
		pSats = p150
	end
})
StatsUpg = GRP_Esp_Stats_Upgrade:AddToggle("Auto_Melee", {
	Text = "Auto Melee",
	Default = false,
	Callback = function(p151)
		_G.Auto_Melee = p151
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_Melee then
				statsSetings("Melee", pSats)
			end
		end)
	end
end)
StatsUpg = GRP_Esp_Stats_Upgrade:AddToggle("Auto_Swords", {
	Text = "Auto Swords",
	Default = false,
	Callback = function(p152)
		_G.Auto_Sword = p152
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_Sword then
				statsSetings("Sword", pSats)
			end
		end)
	end
end)
do
	StatsUpg = GRP_Esp_Stats_Upgrade:AddToggle("Auto_Gun", {
		Text = "Auto Gun",
		Default = false,
		Callback = function(p153)
			_G.Auto_Gun = p153
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.Auto_Gun then
					statsSetings("Gun", pSats)
				end
			end)
		end
	end)
end
do
	StatsUpg = GRP_Esp_Stats_Upgrade:AddToggle("Auto_Blox_Fruit", {
		Text = "Auto Blox Fruit",
		Default = false,
		Callback = function(p154)
			_G.Auto_DevilFruit = p154
		end
	})
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_DevilFruit then
				statsSetings("Devil", pSats)
			end
		end)
	end
end)
do
	StatsUpg = GRP_Esp_Stats_Upgrade:AddToggle("Auto_Defense", {
		Text = "Auto Defense",
		Default = false,
		Callback = function(p155)
			_G.Auto_Defense = p155
		end
	})
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_Defense then
				statsSetings("Defense", pSats)
			end
		end)
	end
end)
GRP_Fish_Fishing = t15.Fish:AddLeftGroupbox("Auto Fishing")
GRP_Fish_Fishing:AddDropdown("Select_Fishing_Rod", {
	Text = "Select Fishing Rod",
	Values = {
		"Fishing Rod",
		"Gold Rod",
		"Shark Rod",
		"Shell Rod",
		"Treasure Rod"
	},
	Default = "Fishing Rod",
	Callback = function(p156)
		_G.SelectedRod = p156
	end
})
_G.FishingMode = _G.FishingMode or "Bypass Fishing"
GRP_Fish_Fishing:AddDropdown("Fishing_Mode", {
	Text = "Fishing Mode",
	Values = { "Bypass Fishing", "Legit Fishing" },
	Default = "Bypass Fishing",
	Callback = function(v)
		_G.FishingMode = v
	end
})
FishingToggle = GRP_Fish_Fishing:AddToggle("Auto_Fishing", {
	Text = "Auto Fishing",
	Default = false,
	Callback = function(p159)
		_G.AutoFishing = p159
	end
})
_G.SelectedBait = _G.SelectedBait or "Basic Bait"
_G.BaitMinStock = _G.BaitMinStock or 10
do
	local LP = game:GetService("Players").LocalPlayer
	local function selectedBait()
		local ok, name, qty = pcall(function()
			local lbl = LP.PlayerGui.Main.BottomHUDList.CurrentBait
			local n, q = tostring(lbl.Text):match("%[Selected Bait: (.-) x(%d+)%]")
			return n, tonumber(q)
		end)
		if ok then return name, qty end
	end
	local function buyBait(name)
		local rf = t8.RFCraft
		if not rf then return false end
		local okC, info = pcall(function() return rf:InvokeServer("Check", name) end)
		if not okC or not info then
			print("[Trigo] Auto Buy Bait: server refused '" .. tostring(name) .. "' (not unlocked yet?)")
			return false
		end
		local tries = {}
		if type(info) == "table" and info.Required ~= nil then tries[#tries + 1] = info.Required end
		tries[#tries + 1] = {}
		for _, arg in ipairs(tries) do
			local ok, res = pcall(function() return rf:InvokeServer("Craft", name, arg) end)
			if ok and res then return true end
		end
		print("[Trigo] Auto Buy Bait: could not craft '" .. tostring(name) .. "' (missing items or Beli?)")
		return false
	end
	BaitDropdown = GRP_Fish_Fishing:AddDropdown("Select_Bait", {
		Text = "Select Bait",
		Values = {
			"Basic Bait",
			"Kelp Bait",
			"Good Bait",
			"Abyssal Bait",
			"Frozen Bait",
			"Carnivore Bait",
			"Epic Bait"
		},
		Default = "Basic Bait",
		Callback = function(v)
			_G.SelectedBait = v
			_G.BaitBuyOnce = true
		end
	})
	GRP_Fish_Fishing:AddSlider({
		Text = "Rebuy When Bait Below",
		Min = 1,
		Max = 100,
		Default = 10,
		Rounding = 0,
		Callback = function(v)
			_G.BaitMinStock = tonumber(v) or 10
		end
	})
	BuyBaitToggle = GRP_Fish_Fishing:AddToggle("Auto_Buy_Bait", {
		Text = "Auto Buy Bait",
		Default = false,
		Callback = function(v)
			_G.AutoBuyBait = v
			_G.BaitBuyOnce = v
		end
	})
	task.spawn(function()
		while task.wait(2) do
			if _G.AutoBuyBait and _G.SelectedBait then
				pcall(function()
					local selName, qty = selectedBait()
					if selName == _G.SelectedBait then
						if (qty or 0) < (_G.BaitMinStock or 10) then buyBait(_G.SelectedBait) end
					elseif _G.BaitBuyOnce then
						_G.BaitBuyOnce = false
						buyBait(_G.SelectedBait)
					end
				end)
			end
		end
	end)
end
GRP_Fish_Fishing:AddToggle("Auto_Get_Chest", {
	Text = "Auto Get Chest (Minigame)",
	Default = false,
	Callback = function(v)
		_G.AutoGetChest = v
	end
})
_G.FishCatchDelay = tonumber(_G.FishCatchDelay) or 0.1
GRP_Fish_Fishing:AddSlider({
	Text = "Fish Catch Delay (Seconds)",
	Min = 0.1,
	Max = 5,
	Default = 0.1,
	Rounding = 1,
	Callback = function(value)
		_G.FishCatchDelay = math.max(0.1, math.min(5, tonumber(value) or 0.1))
	end
})
local Players = game:GetService("Players")
do
	local LocalPlayer = Players.LocalPlayer
	local Workspace = game:GetService("Workspace")
	local ReplicatedStorage2 = game:GetService("ReplicatedStorage")
	local FishReplicated = ReplicatedStorage2:WaitForChild("FishReplicated")
	local FishingRequest = FishReplicated:WaitForChild("FishingRequest")
	local Config = require(FishReplicated.FishingClient.Config)
	local GetWaterHeightAtLocation = require(ReplicatedStorage2.Util.GetWaterHeightAtLocation)
	local MaxLaunchDistance = Config.Rod.MaxLaunchDistance
	local LF = { holding = false, busy = false, touchId = 7 }
	function LF.covered(x, y)
		local hub = _G.TrigoHubGui
		local win = hub and hub.Parent and hub:FindFirstChild("Window")
		if win and win.Visible then
			local p, sz = win.AbsolutePosition, win.AbsoluteSize
			local m = 24
			if x > p.X - m and x < p.X + sz.X + m and y > p.Y - m and y < p.Y + sz.Y + m then
				return true
			end
		end
		return false
	end
	function LF.pt()
		local vs = Workspace.CurrentCamera.ViewportSize
		local spots = { {0.5, 0.4}, {0.5, 0.12}, {0.5, 0.9}, {0.06, 0.5}, {0.94, 0.5}, {0.06, 0.2}, {0.94, 0.2}, {0.06, 0.85}, {0.94, 0.85} }
		for _, sp in ipairs(spots) do
			local x, y = vs.X * sp[1], vs.Y * sp[2]
			if not LF.covered(x, y) then return x, y end
		end
		return vs.X * 0.5, vs.Y * 0.4
	end
	function LF.hold(tool, on, x, y)
		if on == LF.holding then return end
		LF.holding = on
		local vim = game:GetService("VirtualInputManager")
		if not x then x, y = LF.pt() end
		if on then
			pcall(function() tool:Activate() end)
			pcall(function() vim:SendTouchEvent(LF.touchId, 0, x, y) end)
		else
			pcall(function() vim:SendTouchEvent(LF.touchId, 2, x, y) end)
			pcall(function() tool:Deactivate() end)
		end
	end
	local function legitOn()
		return _G.AutoFishing and _G.FishingMode == "Legit Fishing"
	end
	function LF.cast(tool, worldPos)
		LF.busy = true
		local x, y = LF.pt()
		if worldPos then
			local sp, onScreen = Workspace.CurrentCamera:WorldToViewportPoint(worldPos)
			if onScreen and not LF.covered(sp.X, sp.Y) then x, y = sp.X, sp.Y end
		end
		LF.hold(tool, true, x, y)
		local t0 = tick()
		while tick() - t0 < 4 and legitOn() do
			task.wait()
			local meter = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Fishing_Cast Meter")
			local strength = 0
			if meter then
				pcall(function() strength = meter.CastMeter.Bar.Frame.Size.Y.Scale end)
				if strength >= 0.9 then break end
			elseif tick() - t0 > 1.2 then
				break
			end
		end
		LF.hold(tool, false, x, y)
		LF.busy = false
	end
	function LF.tap(tool, duration)
		LF.busy = true
		LF.hold(tool, true)
		task.wait(duration or 0.08)
		LF.hold(tool, false)
		LF.busy = false
	end
	function LF.play(tool)
		local pg = LocalPlayer:FindFirstChild("PlayerGui")
		local g = pg and pg:FindFirstChild("Fishing_Reeling")
		local mg = g and g:FindFirstChild("Minigame")
		local c = mg and mg:FindFirstChild("Container")
		local fish = c and c:FindFirstChild("Fish")
		local zone = c and c:FindFirstChild("ReelZone")
		if not (fish and zone and fish.Visible and zone.Visible) then return end
		local pb = mg:FindFirstChild("ProgressBar")
		pb = pb and pb:FindFirstChild("Bar")
		if pb then LF.lastProg = pb.Size.X.Scale end
		local target = fish
		local tr = c:FindFirstChild("Treasure")
		if _G.AutoGetChest and tr and tr.Visible then
			local bar = mg:FindFirstChild("ProgressBar")
			bar = bar and bar:FindFirstChild("Bar")
			local prog = bar and bar.Size.X.Scale or 1
			if prog > 0.35 then target = tr end
		end
		local fx = target.AbsolutePosition.X + target.AbsoluteSize.X / 2
		local zx = zone.AbsolutePosition.X + zone.AbsoluteSize.X / 2
		local vel = LF.lastZ and (zx - LF.lastZ) or 0
		LF.lastZ = zx
		LF.hold(tool, fx > zx + vel * 6)
	end
	game:GetService("RunService").RenderStepped:Connect(function()
		if LF.busy then return end
		local char = LocalPlayer.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if legitOn() and tool and tool:GetAttribute("State") == "Playing" then
			LF.tool = tool
			pcall(LF.play, tool)
		else
			LF.lastZ = nil
			if LF.holding and LF.tool then LF.hold(LF.tool, false) end
			if LF.lastProg then
				local caught = LF.lastProg >= 0.95
				LF.lastProg = nil
				if caught and legitOn() and tool then task.spawn(LF.tap, tool, 0.8) end
			end
		end
	end)
	task.spawn(function()
		local ok, DC = pcall(function()
			return require(ReplicatedStorage2:WaitForChild("DialogueController", 15))
		end)
		if not ok or type(DC) ~= "table" or type(DC.start) ~= "function" then return end
		local orig = DC.start
		pcall(function()
			DC.start = function(...)
				if _G.AutoFishing then
					local arg = ...
					local isCatch = false
					pcall(function()
						local d = type(arg) == "table" and type(arg.Get) == "function" and arg.Get(arg) or nil
						local t = d and d.Text and d.Text[1]
						if type(t) == "string" and (t:find("Species:", 1, true) or t:find("not a fish", 1, true)) then
							isCatch = true
						end
					end)
					if isCatch then return end
				end
				return orig(...)
			end
		end)
	end)
	task.spawn(function()
		while task.wait(0.5) do
			if _G.AutoFishing then
				local exitTo
				repeat
					pcall(function()
						local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
						local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
						if not HumanoidRootPart then
							return
						end
						local Tool = Character:FindFirstChildOfClass("Tool")
						local function isRod(t)
							return t and t:IsA("Tool") and (t:GetAttribute("ServerState") ~= nil
								or t:GetAttribute("State") ~= nil or t.Name:lower():find("rod", 1, true) ~= nil)
						end
						if _G.SelectedRod and (not Tool or Tool.Name ~= _G.SelectedRod) then
							local _GSelectedRod = LocalPlayer.Backpack:FindFirstChild(_G.SelectedRod)
							if _GSelectedRod then
								Character.Humanoid:EquipTool(_GSelectedRod)
								Tool = _GSelectedRod
							end
						end
						if not isRod(Tool) then
							-- no rod in hand (none selected, or the game unequipped it after a catch)
							local found
							for _, t in ipairs(LocalPlayer.Backpack:GetChildren()) do
								if isRod(t) then found = t break end
							end
							if found then
								pcall(function() Character.Humanoid:EquipTool(found) end)
								Tool = found
								task.wait(0.15)
							end
						end
						if Tool then
							local v751 = GetWaterHeightAtLocation(HumanoidRootPart.Position)
							local _, v753 = Workspace:FindPartOnRayWithIgnoreList(Ray.new(Character.Head.Position, HumanoidRootPart.CFrame.LookVector * MaxLaunchDistance), {
								Character,
								Workspace.Characters,
								Workspace.Enemies
							})
							local vector3 = v753 and Vector3.new(v753.X, math.max(v753.Y, v751), v753.Z)
							local attribute = Tool:GetAttribute("State")
							local attribute2 = Tool:GetAttribute("ServerState")
							if _G.FishingMode == "Legit Fishing" then
								if LF.busy then
								elseif vector3 and (attribute == "ReeledIn" or attribute2 == "ReeledIn") then
									LF.cast(Tool, vector3)
								elseif attribute2 == "Biting" then
									task.wait(math.max(0.1, math.min(5, tonumber(_G.FishCatchDelay) or 0.1)))
									if legitOn() and not LF.busy and (Tool:GetAttribute("ServerState") == "Biting" or Tool:GetAttribute("State") == "Biting") then
										LF.tap(Tool, 0.12)
									end
								end
							elseif vector3 and (attribute == "ReeledIn" or attribute2 == "ReeledIn") then
								FishingRequest:InvokeServer("StartCasting")
								task.wait()
								FishingRequest:InvokeServer("CastLineAtLocation", vector3, 100, true)
							elseif attribute2 == "Biting" then
								FishingRequest:InvokeServer("Catching", true)
								task.wait(math.max(0.1, math.min(5, tonumber(_G.FishCatchDelay) or 0.1)))
								if _G.AutoGetChest then
										FishingRequest:InvokeServer("Catch", 1, 1, 0.85)
									else
										FishingRequest:InvokeServer("Catch", 1)
									end
							end
						end
					end)
					exitTo = nil
					while task.wait(_G.FishingMode == "Legit Fishing" and 0.1 or 0.5) do
						if _G.AutoFishing then
							exitTo = 1
							break
						end
					end
				until exitTo ~= 1
				return
			end
		end
	end)
end
do
	FishingQ = GRP_Fish_Fishing:AddToggle("Auto_Quest_Fishing", {
		Text = "Auto Quest Fishing",
		Default = false,
		Callback = function(p160)
			_G.AutoFishingQuest = p160
		end
	})
end
do
	local LocalPlayer = game:GetService("Players").LocalPlayer
	local RFJobsRemoteFunction = game:GetService("ReplicatedStorage").Modules.Net:WaitForChild("RF/JobsRemoteFunction")
	local function v759()
		local Quest = LocalPlayer.PlayerGui:FindFirstChild("Quest") or LocalPlayer.PlayerGui:FindFirstChild("QuestGui")
		if Quest and Quest:FindFirstChild("Container") then
			if Quest.Container:FindFirstChild("QuestTitle") then
				return true
			end
		end
		return false
	end
	task.spawn(function()
		while task.wait(1) do
			if _G.AutoFishingQuest then
				local exitTo
				repeat
					pcall(function()
						if not v759() then
							RFJobsRemoteFunction:InvokeServer("FishingNPC", "Angler", "AskQuest")
						end
					end)
					exitTo = nil
					while task.wait(1) do
						if _G.AutoFishingQuest then
							exitTo = 1
							break
						end
					end
				until exitTo ~= 1
				return
			end
		end
	end)
end
QuestToggle = GRP_Fish_Fishing:AddToggle("Auto_Complete_Quest", {
	Text = "Auto Complete Quest",
	Default = false,
	Callback = function(p161)
		_G.AutoQuestComplete = p161
		if p161 then
			pcall(function()
				t8.RFJobsRemoteFunction:InvokeServer("FishingNPC", "FinishQuest")
			end)
		end
	end
})
do
	task.spawn(function()
		while task.wait(5) do
			if _G.AutoQuestComplete then
				pcall(function()
					t8.RFJobsRemoteFunction:InvokeServer("FishingNPC", "FinishQuest")
				end)
			end
		end
	end)
end
SellFishToggle = GRP_Fish_Fishing:AddToggle("Auto_Sell_Fish", {
	Text = "Auto Sell Fish",
	Default = false,
	Callback = function(p162)
		_G.AutoSellFish = p162
		if p162 then
			pcall(function()
				t8.RFJobsRemoteFunction:InvokeServer("FishingNPC", "SellFish")
			end)
		end
	end
})
do
	task.spawn(function()
		while task.wait(5) do
			if _G.AutoSellFish then
				pcall(function()
					t8.RFJobsRemoteFunction:InvokeServer("FishingNPC", "SellFish")
				end)
			end
		end
	end)
end
SpamSkillZ = GRP_Fish_Fishing:AddToggle("Auto_Spam_Skill_Z", {
	Text = "Auto Spam Skill Z",
	Default = false,
	Callback = function(p163)
		_G.AutoSkillZ = p163
	end
})
do
	local RFJobToolAbilities = game:GetService("ReplicatedStorage").Modules.Net:WaitForChild("RF/JobToolAbilities")
	task.spawn(function()
		while task.wait(0.5) do
			if _G.AutoSkillZ then
				pcall(function()
					RFJobToolAbilities:InvokeServer("Z", true)
				end)
			end
		end
	end)
end
GRP_Quests_Auto_Quest_Sea_2 = t15.Quests:AddLeftGroupbox("Auto Quests (Sea 2)")
do
	TravelDress = GRP_Quests_Auto_Quest_Sea_2:AddToggle("Auto_Quest_Sea_2", {
		Text = "Auto Quest Sea 2",
		Default = false,
		Callback = function(p164)
			_G.TravelDres = p164
		end
	})
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.TravelDres then
				if plr.Data.Level.Value >= 700 then
					if workspace.Map.Ice.Door.CanCollide == true and workspace.Map.Ice.Door.Transparency == 0 then
						replicated.Remotes.CommF_:InvokeServer("DressrosaQuestProgress", "Detective")
						EquipWeapon("Key")
						while true do
							wait()
							_tp(CFrame.new(1347.7124, 37.3751602, -1325.6488))
							if _G.TravelDres then
								if Root.Position == CFrame.new(1347.7124, 37.3751602, -1325.6488).Position then
									break
								end
							else
								break
							end
						end
					else
						if workspace.Map.Ice.Door.CanCollide ~= false then
							replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
							return
						end
						if workspace.Map.Ice.Door.Transparency == 1 then
							if Enemies:FindFirstChild("Ice Admiral") then
								for _, child in pairs(Enemies:GetChildren()) do
									if child.Name == "Ice Admiral" and t9.Alive(child) then
										while true do
											task.wait()
											t9.Kill(child, _G.TravelDres)
											if _G.TravelDres == false then
												break
											elseif child.Humanoid.Health <= 0 then
												break
											end
										end
										replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
									end
								end
							else
								local farIce = GetConnectionEnemies("Ice Admiral")
								if farIce and farIce:FindFirstChild("HumanoidRootPart") then
									_tp(farIce.HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
								else
									_tp(CFrame.new(1347.7124, 37.3751602, -1325.6488))
								end
							end
						else
							replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
						end
					end
				end
			end
		end)
	end
end)
Zou = GRP_Quests_Auto_Quest_Sea_2:AddToggle("Auto_Quest_Sea_3", {
	Text = "Auto Quest Sea 3",
	Default = false,
	Callback = function(p165)
		_G.AutoZou = p165
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.AutoZou and plr.Data.Level.Value >= 1500 then
				if replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 3 then
					if replicated.Remotes.CommF_:InvokeServer("GetUnlockables").FlamingoAccess ~= nil then
						replicated.Remotes.CommF_:InvokeServer("F_", "TravelZou")
						if replicated.Remotes.CommF_:InvokeServer("ZQuestProgress", "Check") == 0 then
							local ripIndra = GetConnectionEnemies("rip_indra")
							if ripIndra then
								while true do
									wait()
									t9.Kill(ripIndra, _G.AutoZou)
									if _G.AutoZou then
										if not ripIndra.Parent or ripIndra.Humanoid.Health <= 0 then
											break
										end
									else
										break
									end
								end
								Check = 2
								repeat
									wait()
									replicated.Remotes.CommF_:InvokeServer("F_", "TravelZou")
								until Check == 1
							else
								replicated.Remotes.CommF_:InvokeServer("F_", "ZQuestProgress", "Check")
								wait(0.1)
								replicated.Remotes.CommF_:InvokeServer("F_", "ZQuestProgress", "Begin")
							end
						elseif replicated.Remotes.CommF_:InvokeServer("ZQuestProgress", "Check") == 1 then
							replicated.Remotes.CommF_:InvokeServer("F_", "TravelZou")
						else
							local v766 = GetConnectionEnemies("Don Swan")
							if v766 then
								while true do
									wait()
									t9.Kill(v766, _G.AutoZou)
									if _G.AutoZou then
										if not v766.Parent or v766.Humanoid.Health <= 0 then
											break
										end
									else
										break
									end
								end
							else
								while true do
									wait()
									_tp(CFrame.new(2288.802, 15.1870775, 863.034607))
									if _G.AutoZou then
										if Root.Position == CFrame.new(2288.802, 15.1870775, 863.034607).Position then
											break
										end
									else
										break
									end
								end
								if Root.CFrame == CFrame.new(2288.802, 15.1870775, 863.034607) then
									notween(CFrame.new(2288.802, 15.1870775, 863.034607))
								end
							end
						end
					elseif replicated.Remotes.CommF_:InvokeServer("GetUnlockables").FlamingoAccess == nil then
						TabelDevilFruitStore = {}
						TabelDevilFruitOpen = {}
						for _, v1 in pairs(replicated.Remotes.CommF_:InvokeServer("getInventoryFruits")) do
							for k, v2 in pairs(v1) do
								if k == "Name" then
									table.insert(TabelDevilFruitStore, v2)
								end
							end
						end
						local next_ = next
						local response, v773 = game.ReplicatedStorage:WaitForChild("Remotes").CommF_:InvokeServer("GetFruits")
						for _, v1 in next_, response, v773 do
							if v1.Price >= 1000000 then
								table.insert(TabelDevilFruitOpen, v1.Name)
							end
						end
						for _, v1 in pairs(TabelDevilFruitOpen) do
							for _, v2 in pairs(TabelDevilFruitStore) do
								if v1 == v2 then
									if replicated.Remotes.CommF_:InvokeServer("GetUnlockables").FlamingoAccess == nil then
										if plr.Backpack:FindFirstChild(v2) then
											replicated.Remotes.CommF_:InvokeServer("F_", "TalkTrevor", "1")
											replicated.Remotes.CommF_:InvokeServer("F_", "TalkTrevor", "2")
											replicated.Remotes.CommF_:InvokeServer("F_", "TalkTrevor", "3")
										else
											replicated.Remotes.CommF_:InvokeServer("F_", "LoadFruit", v2)
										end
									end
								end
							end
						end
						replicated.Remotes.CommF_:InvokeServer("F_", "TalkTrevor", "1")
						replicated.Remotes.CommF_:InvokeServer("F_", "TalkTrevor", "2")
						replicated.Remotes.CommF_:InvokeServer("F_", "TalkTrevor", "3")
					end
				elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 0 then
					if string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Swan Pirates") and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "50") and plr.PlayerGui.Main.Quest.Visible == true then
						local v780 = GetConnectionEnemies("Swan Pirate")
						if v780 then
							pcall(function()
								while true do
									wait()
									t9.Kill(v780, _G.AutoZou)
									if v780.Parent then
										if v780.Humanoid.Health <= 0 or _G.AutoZou == false or plr.PlayerGui.Main.Quest.Visible == false then
											break
										end
									else
										break
									end
								end
							end)
						else
							_tp(CFrame.new(1057.92761, 137.614319, 1242.08069))
						end
					else
						_tp(CFrame.new(-456.28952, 73.0200958, 299.895966))
					end
				elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 1 then
					local Jeremy = GetConnectionEnemies("Jeremy")
					if Jeremy then
						while true do
							wait()
							t9.Kill(Jeremy, _G.AutoZou)
							if Jeremy.Parent then
								if Jeremy.Humanoid.Health <= 0 or _G.AutoZou == false then
									break
								end
							else
								break
							end
						end
					else
						_tp(CFrame.new(2099.88159, 448.931, 648.997375))
					end
				elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 2 then
					while true do
						wait()
						_tp(CFrame.new(-1836, 11, 1714))
						if _G.AutoZou then
							if Root.Position == CFrame.new(-1836, 11, 1714).Position then
								break
							end
						else
							break
						end
					end
					if Root.CFrame == CFrame.new(-1836, 11, 1714) then
						notween(CFrame.new(-1836, 11, 1714))
					end
					notween(CFrame.new(-1850.49329, 13.1789551, 1750.89685))
					wait(0.1)
					notween(CFrame.new(-1858.87305, 19.3777466, 1712.01807))
					wait(0.1)
					notween(CFrame.new(-1803.94324, 16.5789185, 1750.89685))
					wait(0.1)
					notween(CFrame.new(-1858.55835, 16.8604317, 1724.79541))
					wait(0.1)
					notween(CFrame.new(-1869.54224, 15.987854, 1681.00659))
					wait(0.1)
					notween(CFrame.new(-1800.0979, 16.4978027, 1684.52368))
					wait(0.1)
					notween(CFrame.new(-1819.26343, 14.795166, 1717.90625))
					wait(0.1)
					notween(CFrame.new(-1813.51843, 14.8604736, 1724.79541))
				end
			end
		end)
	end
end)
GRP_Main_Swords = t15.Main:AddLeftGroupbox("Auto Swords")
GRP_Quests_Tushita_Yama = GRP_Main_Swords
Q = GRP_Quests_Tushita_Yama:AddToggle("Auto_Tushita_Sword", {
	Text = "Auto Tushita Sword",
	Default = false,
	Callback = function(p166)
		_G.Auto_Tushita = p166
	end
})
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.Auto_Tushita then
					if workspace.Map.Turtle:FindFirstChild("TushitaGate") then
						if GetBP("Holy Torch") then
							EquipWeapon("Holy Torch")
							task.wait(1)
							while true do
								task.wait()
								_tp(CFrame.new(-10752, 417, -9366))
								if _G.Auto_Tushita then
									if (CFrame.new(-10752, 417, -9366).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
										break
									end
								else
									break
								end
							end
							wait(0.7)
							while true do
								task.wait()
								_tp(CFrame.new(-11672, 334, -9474))
								if _G.Auto_Tushita then
									if (CFrame.new(-11672, 334, -9474).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
										break
									end
								else
									break
								end
							end
							wait(0.7)
							while true do
								task.wait()
								_tp(CFrame.new(-12132, 521, -10655))
								if _G.Auto_Tushita then
									if (CFrame.new(-12132, 521, -10655).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
										break
									end
								else
									break
								end
							end
							wait(0.7)
							while true do
								task.wait()
								_tp(CFrame.new(-13336, 486, -6985))
								if _G.Auto_Tushita then
									if (CFrame.new(-13336, 486, -6985).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
										break
									end
								else
									break
								end
							end
							wait(0.7)
							while true do
								task.wait()
								_tp(CFrame.new(-13489, 332, -7925))
								if _G.Auto_Tushita then
									if (CFrame.new(-13489, 332, -7925).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
										break
									end
								else
									break
								end
							end
						else
							_tp(CFrame.new(5148.03613, 162.352493, 910.548218))
							wait(0.7)
						end
					else
						local Longma = GetConnectionEnemies("Longma")
						if Longma then
							while true do
								task.wait()
								t9.Kill(Longma, _G.Auto_Tushita)
								if Longma.Humanoid.Health <= 0 then
									break
								elseif not _G.Auto_Tushita or not Longma.Parent then
									break
								end
							end
						elseif replicated:FindFirstChild("Longma") then
							_tp(replicated:FindFirstChild("Longma").HumanoidRootPart.CFrame * CFrame.new(0, 40, 0))
						end
					end
				end
			end)
		end
	end)
end
do
	Q = GRP_Quests_Tushita_Yama:AddToggle("Auto_Yama_Sword", {
		Text = "Auto Yama Sword",
		Default = false,
		Callback = function(p167)
			_G.Auto_Yama = p167
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.Auto_Yama then
					if replicated.Remotes.CommF_:InvokeServer("EliteHunter", "Progress") < 30 then
						_G.FarmEliteHunt = true
					elseif replicated.Remotes.CommF_:InvokeServer("EliteHunter", "Progress") > 30 then
						_G.FarmEliteHunt = false
						if (workspace.Map.Waterfall.SealedKatana.Handle.Position - plr.Character.HumanoidRootPart.Position).Magnitude >= 20 then
							_tp(workspace.Map.Waterfall.SealedKatana.Handle.CFrame)
							local Ghost = GetConnectionEnemies("Ghost")
							if Ghost then
								while true do
									wait()
									t9.Kill(Ghost, _G.Auto_Yama)
									if Ghost.Humanoid.Health <= 0 then
										break
									elseif not Ghost.Parent or not _G.Auto_Yama then
										break
									end
								end
								fireclickdetector(workspace.Map.Waterfall.SealedKatana.Handle.ClickDetector)
							end
						end
					end
				end
			end)
		end
	end)
end
GRP_Quests_Skull_Guitars_Misc = t15.Quests:AddLeftGroupbox("Auto Get Skull Guitar + Misc Items")
do
	local v784 = GRP_Quests_Skull_Guitars_Misc:AddLabel("")
	spawn(function()
		while wait(0.2) do
			pcall(function()
				if Quest1 == true then
					v784:SetText("Quest Number : Quest1")
				elseif Quest2 == true then
					v784:SetText("Quest Number : Quest2")
				elseif Quest3 == true then
					v784:SetText("Quest Number : Quest3")
				elseif Quest4 == true then
					v784:SetText("Quest Number : Quest4")
				elseif GetWP("Skull Guitar") then
					v784:SetText("Quest Number : Collect!!")
				else
					v784:SetText("Quest Number : No Quest!!")
				end
			end)
		end
	end)
end
do
	GRP_Quests_Skull_Guitars_Misc:AddToggle("Auto_Skull_Guitar", {
		Text = "Auto Skull Guitar",
		Default = false,
		Callback = function(p168)
			_G.Auto_Soul_Guitar = p168
		end
	})
end
do
	task.spawn(function()
		while wait() do
			if _G.Auto_Soul_Guitar then
				pcall(function()
					local v785 = GetConnectionEnemies("Living Zombie")
					if v785 then
						v785.HumanoidRootPart.CFrame = CFrame.new(-10138.3974609375, 138.6524658203125, 5902.89208984375)
						v785.Head.CanCollide = false
						v785.Humanoid.Sit = false
						v785.HumanoidRootPart.CanCollide = false
						v785.Humanoid.JumpPower = 0
						v785.Humanoid.WalkSpeed = 0
						if v785.Humanoid:FindFirstChild("Animator") then
							v785.Humanoid:FindFirstChild("Animator"):Destroy()
						end
					end
				end)
			end
		end
	end)
end
do
	getT = function(p169)
		local Rotation
		if p169 == 1 then
			Rotation = workspace.Map["Haunted Castle"].Tablet.Segment1.Line.Rotation
		elseif p169 == 3 then
			Rotation = workspace.Map["Haunted Castle"].Tablet.Segment3.Line.Rotation
		elseif p169 == 4 then
			Rotation = workspace.Map["Haunted Castle"].Tablet.Segment4.Line.Rotation
		elseif p169 == 7 then
			Rotation = workspace.Map["Haunted Castle"].Tablet.Segment7.Line.Rotation
		elseif p169 == 10 then
			Rotation = workspace.Map["Haunted Castle"].Tablet.Segment10.Line.Rotation
		end
		if Rotation then
			return Rotation.Z
		end
	end
end
do
	getRT = function(p170)
		local Rotation
		for _, child in pairs(workspace.Map["Haunted Castle"].Trophies.Quest:GetChildren()) do
			if p170 == 1 and child.Name == "Trophy1" and child:FindFirstChild("Handle") then
				Rotation = child.Handle.Rotation
			elseif p170 == 2 and child.Name == "Trophy2" and child:FindFirstChild("Handle") then
				Rotation = child.Handle.Rotation
			elseif p170 == 3 and child.Name == "Trophy3" and child:FindFirstChild("Handle") then
				Rotation = child.Handle.Rotation
			elseif p170 == 4 and child.Name == "Trophy4" and child:FindFirstChild("Handle") then
				Rotation = child.Handle.Rotation
			elseif p170 == 5 and child.Name == "Trophy5" and child:FindFirstChild("Handle") then
				Rotation = child.Handle.Rotation
			end
			if Rotation then
				return Rotation.Z
			end
		end
	end
end
do
	GetFirePlacard = function(p171, p172)
		if tostring(workspace.Map["Haunted Castle"]["Placard" .. p171][p172].Indicator.BrickColor) ~= "Pearl" then
			fireclickdetector(workspace.Map["Haunted Castle"]["Placard" .. p171][p172].ClickDetector)
		end
	end
end
do
	spawn(function()
		repeat
			task.wait()
		until _G.Auto_Soul_Guitar
		while wait(Sec) do
			pcall(function()
				if _G.Auto_Soul_Guitar and World3 then
					replicated.Remotes.CommF_:InvokeServer("gravestoneEvent", 2)
					replicated.Remotes.CommF_:InvokeServer("gravestoneEvent", 2, true)
					if replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Check") == nil then
						_tp(CFrame.new(-8655.0166015625, 141.31669616699219, 6160.0224609375))
						replicated.Remotes.CommF_:InvokeServer("gravestoneEvent", 2)
						replicated.Remotes.CommF_:InvokeServer("gravestoneEvent", 2, true)
					elseif replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Check").Swamp == false then
						Quest1 = true
						Quest2 = false
						Quest3 = false
						Quest4 = false
						local v790 = GetConnectionEnemies("Living Zombie")
						if v790 then
							while true do
								task.wait()
								t9.Kill(v790, _G.Auto_Soul_Guitar)
								if _G.Auto_Soul_Guitar then
									if v790.Humanoid.Health <= 0 or not v790.Parent or workspace.Map["Haunted Castle"].SwampWater.Color ~= Color3.fromRGB(117, 0, 0) then
										break
									end
								else
									break
								end
							end
						else
							_tp(CFrame.new(-10170.7275390625, 138.6524658203125, 5934.26513671875))
						end
					elseif replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Check").Gravestones == false then
						Quest1 = false
						Quest2 = true
						Quest3 = false
						Quest4 = false
						GetFirePlacard("7", "Left")
						GetFirePlacard("6", "Left")
						GetFirePlacard("5", "Left")
						GetFirePlacard("4", "Right")
						GetFirePlacard("3", "Left")
						GetFirePlacard("2", "Right")
						GetFirePlacard("1", "Right")
					elseif replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Check").Ghost == false then
						replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Ghost")
						replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Ghost", true)
					elseif replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Check").Trophies == false then
						Quest1 = false
						Quest2 = false
						Quest3 = true
						Quest4 = false
						_tp(CFrame.new(-9532.8232421875, 6.4716677665710449, 6078.068359375))
						local v791, v792
						repeat
							wait()
							v792 = getRT(1)
							v791 = getT(1)
							if v792 and v791 then
								fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment1:FindFirstChild("ClickDetector"))
							end
						until v792 == v791
						local v793, v794
						repeat
							wait()
							v794 = getRT(2)
							v793 = getT(3)
							if v794 and v793 then
								fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment3:FindFirstChild("ClickDetector"))
							end
						until v794 == v793
						local v795, v796
						repeat
							wait()
							v796 = getRT(3)
							v795 = getT(4)
							if v796 and v795 then
								fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment4:FindFirstChild("ClickDetector"))
							end
						until v796 == v795
						local v797, v798
						repeat
							wait()
							v798 = getRT(4)
							v797 = getT(7)
							if v798 and v797 then
								fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment7:FindFirstChild("ClickDetector"))
							end
						until v798 == v797
						local v799, v800
						repeat
							wait()
							v800 = getRT(5)
							v799 = getT(10)
							if v800 and v799 then
								fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment10:FindFirstChild("ClickDetector"))
							end
						until v800 == v799
						while true do
							wait()
							fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment2:FindFirstChild("ClickDetector"))
							fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment5:FindFirstChild("ClickDetector"))
							fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment6:FindFirstChild("ClickDetector"))
							fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment8:FindFirstChild("ClickDetector"))
							fireclickdetector(workspace.Map["Haunted Castle"].Tablet.Segment9:FindFirstChild("ClickDetector"))
							if workspace.Map["Haunted Castle"].Tablet.Segment2.Line.Rotation.Z == 0 then
								break
							elseif workspace.Map["Haunted Castle"].Tablet.Segment5.Line.Rotation.Z == 0 or workspace.Map["Haunted Castle"].Tablet.Segment6.Line.Rotation.Z == 0 or workspace.Map["Haunted Castle"].Tablet.Segment8.Line.Rotation.Z == 0 or workspace.Map["Haunted Castle"].Tablet.Segment9.Line.Rotation.Z == 0 then
								break
							end
						end
					elseif replicated.Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Check").Pipes == false then
						Quest1 = false
						Quest2 = false
						Quest3 = false
						Quest4 = true
						_tp(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part3.CFrame)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part3.ClickDetector)
						_tp(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part4.CFrame)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part4.ClickDetector)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part4.ClickDetector)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part4.ClickDetector)
						_tp(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part6.CFrame)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part6.ClickDetector)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part6.ClickDetector)
						_tp(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part8.CFrame)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part8.ClickDetector)
						_tp(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part10.CFrame)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part10.ClickDetector)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part10.ClickDetector)
						fireclickdetector(workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model.Part10.ClickDetector)
					end
				end
			end)
		end
	end)
end
do
	GRP_Quests_Skull_Guitars_Misc:AddToggle("Auto_Farm_Material_Skull_Guitar", {
		Text = "Auto Farm Material Skull Guitar",
		Default = false,
		Callback = function(p173)
			_G.AutoMatSoul = p173
		end
	})
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.AutoMatSoul and GetWP("Skull Guitar") == false then
				if GetM("Bones") >= 500 and GetM("Ectoplasm") >= 250 and GetM("Dark Fragment") >= 1 then
					replicated.Remotes.CommF_:InvokeServer("soulGuitarBuy", true)
				elseif not (GetM("Ectoplasm") <= 250) then
					if GetM("Dark Fragment") < 1 then
						if _G.AutoMatSoul and World2 then
							local Darkbeard = GetConnectionEnemies("Darkbeard")
							if Darkbeard then
								while true do
									task.wait()
									t9.Kill(Darkbeard, _G.AutoMatSoul)
									if _G.AutoMatSoul then
										break
									elseif Darkbeard.Humanoid.Health <= 0 then
										break
									end
								end
							else
								_tp(CFrame.new(3798.4575195313, 13.826690673828, -3399.806640625))
							end
						else
							replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
						end
						if not GetConnectionEnemies("Darkbeard") then
							Hop()
						end
					elseif GetM("Bones") <= 500 then
						if _G.AutoMatSoul and World3 then
							local v802 = GetConnectionEnemies({
								"Reborn Skeleton",
								"Living Zombie",
								"Demonic Soul",
								"Posessed Mummy"
							})
							if v802 then
								while true do
									task.wait()
									t9.Kill(v802, _G.AutoMatSoul)
									if _G.AutoMatSoul then
										if v802.Humanoid.Health <= 0 or not v802.Parent or v802.Humanoid.Health <= 0 then
											break
										end
									else
										break
									end
								end
							else
								_tp(CFrame.new(-9504.8564453125, 172.14292907714844, 6057.259765625))
							end
						else
							replicated.Remotes.CommF_:InvokeServer("TravelZou")
						end
					end
				elseif _G.AutoMatSoul and World2 then
					local v803 = GetConnectionEnemies({
						"Ship Deckhand",
						"Ship Engineer",
						"Ship Steward",
						"Ship Officer",
						"Arctic Warrior"
					})
					if v803 then
						while true do
							task.wait()
							t9.Kill(v803, _G.AutoMatSoul)
							if _G.AutoMatSoul then
								if not v803.Parent or v803.Humanoid.Health <= 0 then
									break
								end
							else
								break
							end
						end
					else
						replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(923.21252441406, 126.9760055542, 32852.83203125))
					end
				else
					replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
				end
			end
		end)
	end
end)
GRP_Quests_Cursed_Dual_Katana = t15.Quests:AddLeftGroupbox("Auto Get Cursed Dual Katana")
do
	local v804 = GRP_Quests_Cursed_Dual_Katana:AddLabel("Quest Numbers :")
	spawn(function()
		while wait(0.2) do
			if QuestYama_1 == true then
				v804:SetText("Quest Numbers : yama quest 1")
			elseif QuestYama_2 == true then
				v804:SetText("Quest Numbers : yama quest 2")
			elseif QuestYama_3 == true then
				v804:SetText("Quest Numbers : yama quest 3")
			elseif QuestTushita_1 == true then
				v804:SetText("Quest Numbers : tushita quest 1")
			elseif QuestTushita_2 == true then
				v804:SetText("Quest Numbers : tushita quest 2")
			elseif GetWP("Cursed Dual Katana") then
				v804:SetText("Quest Numbers : CDK done!!")
			end
		end
	end)
end
do
	Q = GRP_Quests_Cursed_Dual_Katana:AddToggle("Auto_Get_CDK_[_Last_Quest_]", {
		Text = "Auto Get CDK [ Last Quest ]",
		Default = false,
		Callback = function(p174)
			_G.CDK = p174
		end
	})
end
do
	spawn(function()
		if wait(Sec) then
			repeat
				pcall(function()
					if _G.CDK then
						replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress", "Good")
						replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress", "Evil")
						replicated.Remotes.CommF_:InvokeServer("CDKQuest", "StartTrial", "Boss")
						local v805 = GetConnectionEnemies("Cursed Skeleton Boss")
						if v805 then
							repeat
								wait()
								if plr.Character:FindFirstChild("Yama") then
									EquipWeapon("Yama")
								else
									if plr.Backpack:FindFirstChild("Yama") then
										EquipWeapon("Yama")
										_tp(v805.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0))
										if not _G.CDK or not v805.Parent or v805.Humanoid.Health <= 0 then
											break
										end
									end
									if plr.Character:FindFirstChild("Tushita") then
										EquipWeapon("Tushita")
									elseif plr.Backpack:FindFirstChild("Tushita") then
										EquipWeapon("Tushita")
										_tp(v805.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0))
										if not _G.CDK or not v805.Parent or v805.Humanoid.Health <= 0 then
											break
										end
									end
								end
								_tp(v805.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0))
							until not _G.CDK or not v805.Parent or v805.Humanoid.Health <= 0
						else
							_tp(CFrame.new(-12318.193359375, 601.95184326171875, -6538.662109375))
							wait(0.5)
							_tp(workspace.Map.Turtle.Cursed.BossDoor.CFrame)
						end
					end
				end)
			until not wait(Sec)
		end
	end)
end
Q = GRP_Quests_Cursed_Dual_Katana:AddToggle("Auto_Yama_CDK", {
	Text = "Auto Yama CDK",
	Default = false,
	Callback = function(p175)
		_G.CDK_YM = p175
	end
})
do
	spawn(function()
		while wait() do
			pcall(function()
				if _G.CDK_YM then
					if tostring(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor")) ~= "opened" then
						replicated.Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor")
						replicated.Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor", true)
					elseif replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Finished == nil then
						replicated.Remotes.CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
						replicated.Remotes.CommF_:InvokeServer("CDKQuest", "StartTrial", "Evil")
					elseif replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Finished == false then
						if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) == -3 then
							QuestYama_1 = true
							QuestYama_2 = false
							QuestYama_3 = false
							repeat
								task.wait()
								if workspace.Enemies:FindFirstChild("Forest Pirate") then
									if GetConnectionEnemies("Forest Pirate") then
										_tp(workspace.Enemies:FindFirstChild("Forest Pirate").HumanoidRootPart.CFrame)
									end
								else
									_tp(CFrame.new(-13223.521484375, 428.19381713867188, -7766.06787109375))
								end
							until not (tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) ~= 1 and _G.CDK_YM)
						elseif tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) == -4 then
							QuestYama_1 = false
							QuestYama_2 = true
							QuestYama_3 = false
							for _, child in pairs(game:GetService("Players").LocalPlayer.QuestHaze:GetChildren()) do
								for k, v1 in pairs(t7) do
									if string.find(k, child.Name) and child.Value > 0 then
										if (v1.Position - Root.Position).Magnitude <= 1000 then
											if workspace.Enemies:FindFirstChild(k) then
												for _, child2 in pairs(workspace.Enemies:GetChildren()) do
													if child2:FindFirstChild("HumanoidRootPart") and child2:FindFirstChild("Humanoid") and child2:FindFirstChild("Humanoid").Health > 0 and child2:FindFirstChild("HazeESP") then
														while true do
															wait()
															t9.Kill(child2, _G.CDK_YM)
															if _G.CDK_YM then
																if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) == 2 or not child2:FindFirstChild("HazeESP") or child2.Humanoid.Health <= 0 then
																	break
																end
															else
																break
															end
														end
													end
												end
												continue
											end
										end
										_tp(v1)
									end
								end
							end
						elseif tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) == -5 then
							QuestYama_1 = false
							QuestYama_2 = false
							QuestYama_3 = true
							if workspace.Map:FindFirstChild("HellDimension") and (Root.Position - workspace.Map.HellDimension.Spawn.Position).Magnitude <= 1000 then
								for k in pairs(workspace.Map.HellDimension.Exit:GetChildren()) do
									if tonumber(k) == 2 then
										while true do
											task.wait()
											Root.CFrame = workspace.Map.HellDimension.Exit.CFrame
											if _G.CDK_YM then
												if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) == 3 then
													break
												end
											else
												break
											end
										end
									end
								end
								EquipWeapon(_G.SelectWeapon)
								if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) ~= 3 then
									while true do
										task.wait()
										repeat
											task.wait()
											_tp(workspace.Map.HellDimension.Torch1.Particles.CFrame)
											for _, descendant in pairs(workspace.Map.HellDimension:GetDescendants()) do
												if descendant:IsA("ProximityPrompt") then
													fireproximityprompt(descendant)
												end
											end
										until (workspace.Map.HellDimension.Torch1.Particles.Position - Root.Position).Magnitude < 5
										wait(2)
										_G.T1Yama = true
										if _G.CDK_YM and not _G.T1Yama then
											if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) ~= 3 then
												continue
											end
										end
										break
									end
									while true do
										task.wait()
										repeat
											task.wait()
											_tp(workspace.Map.HellDimension.Torch2.Particles.CFrame)
											for _, descendant in pairs(workspace.Map.HellDimension:GetDescendants()) do
												if descendant:IsA("ProximityPrompt") then
													fireproximityprompt(descendant)
												end
											end
										until (workspace.Map.HellDimension.Torch2.Particles.Position - Root.Position).Magnitude < 5
										wait(2)
										_G.T2Yama = true
										if not (_G.T2Yama or _G.CDK_YM == false) then
											if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) ~= 3 then
												continue
											end
										end
										break
									end
									while true do
										wait()
										repeat
											task.wait()
											_tp(workspace.Map.HellDimension.Torch3.Particles.CFrame)
											for _, descendant in pairs(workspace.Map.HellDimension:GetDescendants()) do
												if descendant:IsA("ProximityPrompt") then
													fireproximityprompt(descendant)
												end
											end
										until (workspace.Map.HellDimension.Torch3.Particles.Position - Root.Position).Magnitude < 5
										wait(2)
										_G.T3Yama = true
										if not (_G.T3Yama or _G.CDK_YM == false) then
											if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) ~= 3 then
												continue
											end
										end
										break
									end
								end
								for _, child in pairs(workspace.Enemies:GetChildren()) do
									if (child:FindFirstChild("HumanoidRootPart").Position - workspace.Map.HellDimension.Spawn.Position).Magnitude <= 300 then
										if child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Humanoid") and child:FindFirstChild("Humanoid").Health > 0 then
											while true do
												task.wait()
												t9.Kill(child, _G.CDK_YM)
												if _G.CDK_YM and not (child.Humanoid.Health <= 0) and child.Parent then
													if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) == 3 then
														break
													end
												else
													break
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end)
		end
	end)
end
do
	spawn(function()
		while wait() do
			pcall(function()
				if _G.CDK_YM then
					if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) == -5 then
						if not workspace.Map:FindFirstChild("HellDimension") or (Root.Position - workspace.Map.HellDimension.Spawn.Position).Magnitude > 1000 then
							local v821 = GetConnectionEnemies("Soul Reaper")
							if v821 then
								while true do
									task.wait()
									_tp(v821.HumanoidRootPart.CFrame)
									if not (v821.Humanoid.Health <= 0) and _G.CDK_YM and v821.Parent then
										if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Evil) ~= 3 then
											if not workspace.Map:FindFirstChild("HellDimension") or not ((Root.Position - workspace.Map.HellDimension.Spawn.Position).Magnitude <= 1000) then
												continue
											end
										end
										break
									end
									break
								end
							elseif plr.Backpack:FindFirstChild("Hallow Essence") then
								repeat
									_tp(CFrame.new(-8932.322265625, 146.83154296875, 6062.55078125))
									task.wait()
								until (CFrame.new(-8932.322265625, 146.83154296875, 6062.55078125).Position - Root.Position).Magnitude <= 8
								EquipWeapon("Hallow Essence")
							else
								if plr.Character:FindFirstChild("Hallow Essence") then
									repeat
										_tp(CFrame.new(-8932.322265625, 146.83154296875, 6062.55078125))
										task.wait()
									until (CFrame.new(-8932.322265625, 146.83154296875, 6062.55078125).Position - Root.Position).Magnitude <= 8
									EquipWeapon("Hallow Essence")
									return
								end
								local ok4 = not replicated:FindFirstChild("Soul Reaper")
								if not ok4 then
									ok4 = not (replicated:FindFirstChild("Soul Reaper").Humanoid.Health > 0)
								end
								if ok4 then
									if not (replicated.Remotes.CommF_:InvokeServer("Bones", "Check") < 50) then
										replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
										return
									end
									if workspace.Enemies:FindFirstChild("Soul Reaper") then
										replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
									else
										if replicated:FindFirstChild("Soul Reaper") then
											replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
											return
										end
										if workspace.Map:FindFirstChild("HellDimension") then
											replicated.Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
											return
										end
										local ok = workspace.Enemies:FindFirstChild("Reborn Skeleton")
										if not ok then
											ok = workspace.Enemies:FindFirstChild("Living Zombie")
										end
										local ok2 = ok
										if not ok2 then
											ok2 = workspace.Enemies:FindFirstChild("Domenic Soul")
										end
										local ok3 = ok2
										if not ok3 then
											ok3 = not not workspace.Enemies:FindFirstChild("Posessed Mummy")
										end
										if ok3 then
											for _, child in pairs(workspace.Enemies:GetChildren()) do
												if (child.Name == "Reborn Skeleton" or child.Name == "Living Zombie" or child.Name == "Demonic Soul" or child.Name == "Posessed Mummy") and child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Humanoid") and child:FindFirstChild("Humanoid").Health > 0 then
													while true do
														task.wait()
														t9.Kill(child, _G.CDK_YM)
														if _G.CDK_YM then
															if child.Humanoid.Health <= 0 or not child.Parent then
																break
															end
														else
															break
														end
													end
												end
											end
										else
											_tp(CFrame.new(-9515.2255859375, 164.0062255859375, 5785.38330078125))
										end
									end
								else
									_tp(replicated:FindFirstChild("Soul Reaper").HumanoidRootPart.CFrame)
								end
							end
						end
					end
				end
			end)
		end
	end)
end
Q = GRP_Quests_Cursed_Dual_Katana:AddToggle("Auto_Tushita_CDK", {
	Text = "Auto Tushita CDK",
	Default = false,
	Callback = function(p176)
		_G.CDK_TS = p176
	end
})
spawn(function()
	while wait() do
		pcall(function()
			if _G.CDK_TS then
				if tostring(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor")) ~= "opened" then
					wait(0.7)
					replicated.Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor")
					wait(0.3)
					replicated.Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor", true)
				elseif replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Finished == nil then
					replicated.Remotes.CommF_:InvokeServer("CDKQuest", "StartTrial", "Good")
				elseif replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Finished == false then
					if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == -3 then
						QuestTushita_1 = true
						QuestTushita_2 = false
						QuestTushita_3 = false
						while true do
							wait()
							_tp(CFrame.new(-4602.5107421875, 16.446542739868164, -2880.998046875))
							if not ((CFrame.new(-4602.5107421875, 16.446542739868164, -2880.998046875).Position - game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 3) and _G.CDK_TS then
								if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == 1 then
									break
								end
							else
								break
							end
						end
						if (CFrame.new(-4602.5107421875, 16.446542739868164, -2880.998046875).Position - game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 10 then
							wait(0.7)
							replicated.Remotes.CommF_:InvokeServer("CDKQuest", "BoatQuest", workspace.NPCs:FindFirstChild("Luxury Boat Dealer"), "Check")
							wait(0.5)
							replicated.Remotes.CommF_:InvokeServer("CDKQuest", "BoatQuest", workspace.NPCs:FindFirstChild("Luxury Boat Dealer"))
						end
						wait(1)
						while true do
							wait()
							_tp(CFrame.new(4001.185302734375, 10.089399337768555, -2654.86328125))
							if not ((CFrame.new(4001.185302734375, 10.089399337768555, -2654.86328125).Position - game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 3) and _G.CDK_TS then
								if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == 1 then
									break
								end
							else
								break
							end
						end
						if (CFrame.new(4001.185302734375, 10.089399337768555, -2654.86328125).Position - game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 10 then
							wait(0.7)
							replicated.Remotes.CommF_:InvokeServer("CDKQuest", "BoatQuest", workspace.NPCs:FindFirstChild("Luxury Boat Dealer"), "Check")
							wait(0.5)
							replicated.Remotes.CommF_:InvokeServer("CDKQuest", "BoatQuest", workspace.NPCs:FindFirstChild("Luxury Boat Dealer"))
						end
						wait(1)
						while true do
							wait()
							_tp(CFrame.new(-9530.763671875, 7.245208740234375, -8375.5087890625))
							if not ((CFrame.new(-9530.763671875, 7.245208740234375, -8375.5087890625).Position - game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 3) and _G.CDK_TS then
								if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == 1 then
									break
								end
							else
								break
							end
						end
						if (CFrame.new(-9530.763671875, 7.245208740234375, -8375.5087890625).Position - game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 10 then
							wait(0.7)
							replicated.Remotes.CommF_:InvokeServer("CDKQuest", "BoatQuest", workspace.NPCs:FindFirstChild("Luxury Boat Dealer"), "Check")
							wait(0.5)
							replicated.Remotes.CommF_:InvokeServer("CDKQuest", "BoatQuest", workspace.NPCs:FindFirstChild("Luxury Boat Dealer"))
						end
						wait(1)
					elseif tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == -4 then
						QuestTushita_1 = false
						QuestTushita_2 = true
						QuestTushita_3 = false
						while true do
							wait()
							_G.AutoRaidCastle = true
							if _G.CDK_TS then
								if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == 2 then
									break
								end
							else
								break
							end
						end
						_G.AutoRaidCastle = false
					elseif tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == -5 then
						QuestTushita_1 = false
						QuestTushita_2 = false
						QuestTushita_3 = true
						if workspace.Enemies:FindFirstChild("Cake Queen") then
							for _, child in pairs(workspace.Enemies:GetChildren()) do
								if child.Name == "Cake Queen" and child:FindFirstChild("Humanoid") and child:FindFirstChild("HumanoidRootPart") and child.Humanoid.Health > 0 then
									while true do
										wait()
										t9.Kill(child, _G.CDK_TS)
										if _G.CDK_TS and child.Parent and not (child.Humanoid.Health <= 0) then
											if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == 3 then
												break
											end
										else
											break
										end
									end
								end
							end
						else
							local ok = not replicated:FindFirstChild("Cake Queen")
							if not ok then
								ok = not (replicated:FindFirstChild("Cake Queen").Humanoid.Health > 0)
							end
							if ok then
								if (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - workspace.Map.HeavenlyDimension.Spawn.Position).Magnitude <= 1000 then
									for k in pairs(workspace.Map.HeavenlyDimension.Exit:GetChildren()) do
										Ex = k
									end
									if Ex == 2 then
										while true do
											wait()
											game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = workspace.Map.HeavenlyDimension.Exit.CFrame
											if _G.CDK_TS then
												if tonumber(replicated.Remotes.CommF_:InvokeServer("CDKQuest", "Progress").Good) == 3 then
													break
												end
											else
												break
											end
										end
									end
									repeat
										wait()
										repeat
											wait()
											_tp(CFrame.new(-22529.6171875, 5275.77392578125, 3873.5712890625))
											for _, descendant in pairs(workspace.Map.HeavenlyDimension:GetDescendants()) do
												if descendant:IsA("ProximityPrompt") then
													fireproximityprompt(descendant)
												end
											end
										until (CFrame.new(-22529.6171875, 5275.77392578125, 3873.5712890625).Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude < 5
										wait(2)
										_G.DoneT1 = true
									until not _G.CDK_TS or _G.DoneT1
									repeat
										wait()
										repeat
											wait()
											_tp(CFrame.new(-22637.291015625, 5281.365234375, 3749.28857421875))
											for _, descendant in pairs(workspace.Map.HeavenlyDimension:GetDescendants()) do
												if descendant:IsA("ProximityPrompt") then
													fireproximityprompt(descendant)
												end
											end
										until (CFrame.new(-22637.291015625, 5281.365234375, 3749.28857421875).Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude < 5
										wait(2)
										_G.DoneT2 = true
									until _G.DoneT2 or _G.CDK_TS == false
									repeat
										wait()
										repeat
											task.wait()
											_tp(CFrame.new(-22791.14453125, 5277.16552734375, 3764.570068359375))
											for _, descendant in pairs(workspace.Map.HeavenlyDimension:GetDescendants()) do
												if descendant:IsA("ProximityPrompt") then
													fireproximityprompt(descendant)
												end
											end
										until (CFrame.new(-22791.14453125, 5277.16552734375, 3764.570068359375).Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude < 5
										wait(2)
										_G.DoneT3 = true
									until _G.DoneT3 or _G.CDK_TS == false
									for _, child in pairs(workspace.Enemies:GetChildren()) do
										if (child:FindFirstChild("HumanoidRootPart").Position - CFrame.new(-22695.7012, 5270.93652, 3814.42847, 0.11794927, 3.32185834e-08, 0.99301964, -8.73070718e-08, 1, -2.30819008e-08, -0.99301964, -8.3975138e-08, 0.11794927).Position).Magnitude <= 300 and child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Humanoid") and child:FindFirstChild("Humanoid").Health > 0 then
											while true do
												wait()
												t9.Kill(child, _G.CDK_TS)
												if _G.CDK_TS then
													if child.Humanoid.Health <= 0 or not child.Parent then
														break
													end
												else
													break
												end
											end
										end
									end
								end
							else
								_tp(replicated:FindFirstChild("Cake Queen").HumanoidRootPart.CFrame * CFrame.new(0, 30, 0))
							end
						end
					end
				end
			end
		end)
	end
end)
GRP_Quests_True_Triple_Katana_Sword = GRP_Main_Swords
do
	GRP_Quests_True_Triple_Katana_Sword:AddButton({
		Text = "Buy Legendary Sword",
		Func = function()
			for i = 1, 3 do
				replicated.Remotes.CommF_:InvokeServer("LegendarySwordDealer", tostring(i))
				task.wait(0.3)
			end
		end
	})
end
do
	GRP_Quests_True_Triple_Katana_Sword:AddButton({
		Text = "Buy True Triple Katana Sword",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("MysteriousMan", "2")
		end
	})
end
do
	Q = GRP_Quests_True_Triple_Katana_Sword:AddToggle("Tween_to_Legendary_Sword_Dealer", {
		Text = "Tween to Legendary Sword Dealer",
		Default = false,
		Callback = function(p177)
			_G.Tp_LgS = p177
		end
	})
end
spawn(function()
	while wait(Sec) do
		if _G.Tp_LgS then
			pcall(function()
				for _, child in pairs(replicated.NPCs:GetChildren()) do
					if child.Name == "Legendary Sword Dealer " then
						_tp(child.HumanoidRootPart.CFrame)
					end
				end
			end)
		end
	end
end)
GRP_Main_Swords:AddToggle("Auto_Saw_Sword", {
	Text = "Auto Saw Sword",
	Default = false,
	Callback = function(p180)
		_G.AutoSaw = p180
	end
})
spawn(function()
	while wait(0.2) do
		pcall(function()
			if _G.AutoSaw then
				local v850 = GetConnectionEnemies("The Saw")
				if v850 then
					while true do
						task.wait()
						t9.Kill(v850, _G.AutoSaw)
						if _G.AutoSaw == false then
							break
						elseif v850.Humanoid.Health <= 0 then
							break
						end
					end
				else
					_tp(CFrame.new(-784.89715576172, 72.427383422852, 1603.5822753906))
				end
			end
		end)
	end
end)
do
	Q = GRP_Main_Swords:AddToggle("Auto_Saber_Sword", {
		Text = "Auto Saber Sword",
		Default = false,
		Callback = function(p181)
			_G.AutoSaber = p181
		end
	})
end
spawn(function()
	while wait(0.2) do
		pcall(function()
			if _G.AutoSaber and plr.Data.Level.Value >= 200 then
				if not plr.Backpack:FindFirstChild("Saber") then
					if not plr.Character:FindFirstChild("Saber") then
						if workspace.Map.Jungle.Final.Part.Transparency ~= 0 then
							local ok2 = workspace.Enemies:FindFirstChild("Saber Expert")
							if not ok2 then
								ok2 = not not replicated:FindFirstChild("Saber Expert")
							end
							if ok2 then
								for _, child in pairs(workspace.Enemies:GetChildren()) do
									if child.Name == "Saber Expert" and t9.Alive(child) then
										while true do
											task.wait()
											t9.Kill(child, _G.AutoSaber)
											if child.Humanoid.Health <= 0 then
												break
											elseif _G.AutoSaber == false then
												break
											end
										end
										if child.Humanoid.Health <= 0 then
											replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "PlaceRelic")
										end
									end
								end
							else
								_tp(CFrame.new(-1401.85046, 29.9773273, 8.81916237, 0.85820812, 8.76083845e-08, 0.513301849, -8.55007443e-08, 1, -2.77243419e-08, -0.513301849, -2.00944328e-08, 0.85820812))
							end
						elseif workspace.Map.Jungle.QuestPlates.Door.Transparency == 0 then
							if (CFrame.new(-1612.55884, 36.9774132, 148.719543, 0.37091279, 3.0717151e-09, -0.928667724, 3.97099491e-08, 1, 1.91679348e-08, 0.928667724, -4.39869794e-08, 0.37091279).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 100 then
								_tp(plr.Character.HumanoidRootPart.CFrame)
								wait(0.5)
								plr.Character.HumanoidRootPart.CFrame = workspace.Map.Jungle.QuestPlates.Plate1.Button.CFrame
								wait(0.5)
								plr.Character.HumanoidRootPart.CFrame = workspace.Map.Jungle.QuestPlates.Plate2.Button.CFrame
								wait(0.5)
								plr.Character.HumanoidRootPart.CFrame = workspace.Map.Jungle.QuestPlates.Plate3.Button.CFrame
								wait(0.5)
								plr.Character.HumanoidRootPart.CFrame = workspace.Map.Jungle.QuestPlates.Plate4.Button.CFrame
								wait(0.5)
								plr.Character.HumanoidRootPart.CFrame = workspace.Map.Jungle.QuestPlates.Plate5.Button.CFrame
								wait(0.5)
							else
								_tp(CFrame.new(-1612.55884, 36.9774132, 148.719543, 0.37091279, 3.0717151e-09, -0.928667724, 3.97099491e-08, 1, 1.91679348e-08, 0.928667724, -4.39869794e-08, 0.37091279))
							end
						elseif workspace.Map.Desert.Burn.Part.Transparency == 0 then
							if plr.Backpack:FindFirstChild("Torch") then
								EquipWeapon("Torch")
								firetouchinterest(plr.Character.Torch.Handle, workspace.Map.Desert.Burn.Fire, 0)
								firetouchinterest(plr.Character.Torch.Handle, workspace.Map.Desert.Burn.Fire, 1)
								_tp(CFrame.new(1114.61475, 5.04679728, 4350.22803, -0.648466587, -1.28799094e-09, 0.761243105, -5.70652914e-10, 1, 1.20584542e-09, -0.761243105, 3.47544882e-10, -0.648466587))
							else
								if plr.Character:FindFirstChild("Torch") then
									EquipWeapon("Torch")
									firetouchinterest(plr.Character.Torch.Handle, workspace.Map.Desert.Burn.Fire, 0)
									firetouchinterest(plr.Character.Torch.Handle, workspace.Map.Desert.Burn.Fire, 1)
									_tp(CFrame.new(1114.61475, 5.04679728, 4350.22803, -0.648466587, -1.28799094e-09, 0.761243105, -5.70652914e-10, 1, 1.20584542e-09, -0.761243105, 3.47544882e-10, -0.648466587))
									return
								end
								_tp(CFrame.new(-1610.00757, 11.5049858, 164.001587, 0.984807551, -0.167722285, -0.0449818149, 0.17364943, 0.951244235, 0.254912198, 3.42372805e-05, -0.258850515, 0.965917408))
							end
						elseif replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "SickMan") ~= 0 then
							replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "GetCup")
							wait(0.5)
							EquipWeapon("Cup")
							wait(0.5)
							replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "FillCup", plr.Character.Cup)
							wait(Sec)
							replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "SickMan")
						elseif replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon") == nil then
							replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon")
						elseif replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon") == 0 then
							local ok = workspace.Enemies:FindFirstChild("Mob Leader")
							if not ok then
								ok = not not replicated:FindFirstChild("Mob Leader")
							end
							if ok then
								_tp(CFrame.new(-2967.59521, -4.91089821, 5328.70703, 0.342208564, -0.0227849055, 0.939347804, 0.0251603816, 0.999569714, 0.0150796166, -0.939287126, 0.0184739735, 0.342634559))
								for _, child in pairs(workspace.Enemies:GetChildren()) do
									if child.Name == "Mob Leader" and t9.Alive(child) then
										while true do
											task.wait()
											t9.Kill(child, _G.AutoSaber)
											if child.Humanoid.Health <= 0 then
												break
											elseif _G.AutoSaber == false then
												break
											end
										end
									end
								end
							end
						elseif replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon") == 1 then
							replicated.Remotes.CommF_:InvokeServer("ProQuestProgress", "RichSon")
							EquipWeapon("Relic")
							_tp(CFrame.new(-1404.91504, 29.9773273, 3.80598116, 0.876514494, 5.66906877e-09, 0.481375456, 2.53851997e-08, 1, -5.79995607e-08, -0.481375456, 6.30572643e-08, 0.876514494))
						end
					end
				end
			end
		end)
	end
end)
Q = GRP_Main_Swords:AddToggle("Auto_Bisento_V2", {
	Text = "Auto Bisento V2",
	Default = false,
	Callback = function(p184)
		_G.Greybeard = p184
	end
})
do
	spawn(function()
		while wait(Sec) do
			if _G.Greybeard then
				pcall(function()
					if GetWP("Bisento") then
						if GetWP("Bisento") then
							replicated.Remotes.CommF_:InvokeServer("LoadItem", "Bisento")
							local Greybeard = GetConnectionEnemies("Greybeard")
							if Greybeard then
								while true do
									wait()
									t9.Kill(Greybeard, _G.Greybeard)
									if _G.Greybeard == false then
										break
									elseif not Greybeard.Parent or Greybeard.Humanoid.Health <= 0 then
										break
									end
								end
							else
								_tp(CFrame.new(-5023.38330078125, 28.652032852172852, 4332.3818359375))
							end
						end
					else
						replicated.Remotes.CommF_:InvokeServer("BuyItem", "Bisento")
					end
				end)
			end
		end
	end)
end
Q = GRP_Main_Swords:AddToggle("Auto_Warden_Sword", {
	Text = "Auto Warden Sword",
	Default = false,
	Callback = function(p185)
		_G.WardenBoss = p185
	end
})
do
	spawn(function()
		while wait(0.1) do
			if _G.WardenBoss then
				pcall(function()
					local v861 = GetConnectionEnemies("Chief Warden")
					if v861 then
						while true do
							wait()
							t9.Kill(v861, _G.WardenBoss)
							if _G.WardenBoss == false then
								break
							elseif not v861.Parent or v861.Humanoid.Health <= 0 then
								break
							end
						end
					else
						_tp(CFrame.new(5206.92578, 0.997753382, 814.976746, 0.342041343, -0.00062915677, 0.939684749, 0.00191645394, 0.999998152, -2.80422337e-05, -0.939682961, 0.00181045406, 0.342041939))
					end
				end)
			end
		end
	end)
end
do
	Q = GRP_Main_Swords:AddToggle("Auto_Dragon_Trident", {
		Text = "Auto Dragon Trident",
		Default = false,
		Callback = function(p190)
			_G.AutoTridentW2 = p190
		end
	})
end
spawn(function()
	while wait(0.1) do
		pcall(function()
			if _G.AutoTridentW2 then
				local v866 = GetConnectionEnemies("Tide Keeper")
				if v866 then
					while true do
						task.wait()
						t9.Kill(v866, _G.AutoTridentW2)
						if _G.AutoTridentW2 == false then
							break
						elseif not v866.Parent or v866.Humanoid.Health <= 0 then
							break
						end
					end
				else
					_tp(CFrame.new(-3795.6423339844, 105.88877105713, -11421.307617188))
				end
			end
		end)
	end
end)
Q = GRP_Main_Swords:AddToggle("Auto_Long_Sword", {
	Text = "Auto Long Sword",
	Default = false,
	Callback = function(p191)
		_G.LongsWord = p191
	end
})
spawn(function()
	while wait(0.1) do
		pcall(function()
			if _G.LongsWord then
				local Diamond = GetConnectionEnemies("Diamond")
				if Diamond then
					while true do
						task.wait()
						t9.Kill(Diamond, _G.LongsWord)
						if _G.LongsWord == false then
							break
						elseif not Diamond.Parent or Diamond.Humanoid.Health <= 0 then
							break
						end
					end
				else
					_tp(CFrame.new(-1576.7166748047, 198.59265136719, 13.724286079407))
				end
			end
		end)
	end
end)
do
	Q = GRP_Main_Swords:AddToggle("Auto_Dark_Blade_V3", {
		Text = "Auto Dark Blade V3",
		Default = false,
		Callback = function(p193)
			_G.DarkBladev3 = p193
		end
	})
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.DarkBladev3 and World2 then
				if not GetBP("Dark Blade") then
					replicated.Remotes.CommF_:InvokeServer("LoadItem", "Dark Blade")
				end
				if not (GetBP("Fist of Darkness") > 1) then
					_G.AutoFarmChest = true
				elseif not GetConnectionEnemies("Darkbeard") then
					_tp(CFrame.new(3677.08203125, 62.751937866211, -3144.8332519531))
				elseif GetConnectionEnemies("Darkbeard") then
					if GetBP("Fist of Darkness") >= 1 then
						while true do
							wait()
							_tp(CFrame.new(-5719.36376953125, 48.505905151367188, -782.9759521484375))
							if _G.DarkBladev3 then
								if Root.Position == CFrame.new(-5719.36376953125, 48.505905151367188, -782.9759521484375).Position then
									break
								end
							else
								break
							end
						end
						fireclickdetector(workspace.Map.GraveIsland.Mountain.Rocks.Button.ClickDetector)
					end
				end
			end
		end)
	end
end)
Q = GRP_Main_Swords:AddToggle("Auto_Midnight_Blade", {
	Text = "Auto Midnight Blade",
	Default = false,
	Callback = function(p194)
		_G.AutoEcBoss = p194
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.AutoEcBoss then
				if GetM("Ectoplasm") >= 99 then
					replicated.Remotes.CommF_:InvokeServer("Ectoplasm", "Buy", 3)
				elseif GetM("Ectoplasm") <= 99 then
					local v869 = GetConnectionEnemies("Cursed Captain")
					if v869 then
						while true do
							wait()
							t9.Kill(v869, _G.AutoEcBoss)
							if _G.AutoEcBoss then
								if not v869.Parent or v869.Humanoid.Health <= 0 then
									break
								end
							else
								break
							end
						end
					else
						replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(923.21252441406, 126.9760055542, 32852.83203125))
						wait(0.5)
						_tp(CFrame.new(916.928589, 181.092773, 33422))
					end
				end
			end
		end)
	end
end)
GRP_Quests_Buso_Aura_Colours = t15.Quests:AddLeftGroupbox("Auto Buy Haki Colours")
Q = GRP_Quests_Buso_Aura_Colours:AddToggle("Auto_Teleport_Barista_Cousin", {
	Text = "Auto Teleport Barista Cousin",
	Default = false,
	Callback = function(p203)
		_G.Tp_MasterA = p203
	end
})
do
	spawn(function()
		while wait() do
			if _G.Tp_MasterA then
				pcall(function()
					for _, child in pairs(replicated.NPCs:GetChildren()) do
						if child.Name == "Barista Cousin" then
							_tp(child.HumanoidRootPart.CFrame)
						end
					end
				end)
			end
		end
	end)
end
do
	GRP_Quests_Buso_Aura_Colours:AddButton({
		Text = "Buy Buso Colors",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("ColorsDealer", "2")
		end
	})
end
Q = GRP_Quests_Buso_Aura_Colours:AddToggle("Auto_Rainbow_Colors", {
	Text = "Auto Rainbow Colors",
	Default = false,
	Callback = function(p204)
		_G.Auto_Rainbow_Haki = p204
	end
})
spawn(function()
	pcall(function()
		while wait(Sec) do
			if _G.Auto_Rainbow_Haki then
				if plr.PlayerGui.Main.Quest.Visible == false then
					if _G.GetQFast then
						if plr.PlayerGui.Main.Quest.Visible == false then
							replicated.Remotes.CommF_:InvokeServer("HornedMan", "Bet")
						end
					else
						Rainbow1 = CFrame.new(-11892.0703125, 930.57672119141, -8760.1591796875)
						if plr.Character.HumanoidRootPart.CFrame ~= Rainbow1 then
							_tp(Rainbow1)
						elseif plr.Character.HumanoidRootPart.CFrame == Rainbow1 then
							wait(1)
							replicated.Remotes.CommF_:InvokeServer("HornedMan", "Bet")
						end
					end
				elseif plr.PlayerGui.Main.Quest.Visible == true and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Stone") then
					local Stone = GetConnectionEnemies("Stone")
					if Stone then
						while true do
							wait()
							t9.Kill(Stone, _G.Auto_Rainbow_Haki)
							if _G.Auto_Rainbow_Haki == false then
								break
							elseif Stone.Humanoid.Health <= 0 or not Stone.Parent or plr.PlayerGui.Main.Quest.Visible == false then
								break
							end
						end
					else
						_tp(CFrame.new(-1086.11621, 38.8425903, 6768.71436, 0.0231462717, -0.592676699, 0.805107772, 2.03251839e-05, 0.805323839, 0.592835128, -0.999732077, -0.0137055516, 0.0186523199))
					end
				elseif plr.PlayerGui.Main.Quest.Visible == true and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Hydra Leader") then
					local v894 = GetConnectionEnemies("Hydra Leader")
					if v894 then
						while true do
							task.wait()
							t9.Kill(v894, _G.Auto_Rainbow_Haki)
							if _G.Auto_Rainbow_Haki == false then
								break
							elseif v894.Humanoid.Health <= 0 or not v894.Parent or plr.PlayerGui.Main.Quest.Visible == false then
								break
							end
						end
					else
						replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(5643.45263671875, 1013.0858154296875, -340.51025390625))
						local vector3 = Vector3.new(5643.45263671875, 1013.0858154296875, -340.51025390625)
						local cFrame = CFrame.new(5821.89794921875, 1019.0950927734375, -73.719230651855469)
						if plr.Character.HumanoidRootPart.CFrame.Position == vector3 then
							_tp(cFrame)
						end
					end
				elseif plr.PlayerGui.Main.Quest.Visible == true and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Kilo Admiral") then
					local v897 = GetConnectionEnemies("Kilo Admiral")
					if v897 then
						while true do
							task.wait()
							t9.Kill(v897, _G.Auto_Rainbow_Haki)
							if _G.Auto_Rainbow_Haki == false then
								break
							elseif v897.Humanoid.Health <= 0 or not v897.Parent or plr.PlayerGui.Main.Quest.Visible == false then
								break
							end
						end
					else
						_tp(CFrame.new(2877.61743, 423.558685, -7207.31006, -0.989591599, -0, -0.143904909, -0, 1.00000012, -0, 0.143904924, 0, -0.989591479))
					end
				elseif plr.PlayerGui.Main.Quest.Visible == true and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Captain Elephant") then
					local v898 = GetConnectionEnemies("Captain Elephant")
					if v898 then
						while true do
							task.wait()
							t9.Kill(v898, _G.Auto_Rainbow_Haki)
							if _G.Auto_Rainbow_Haki == false then
								break
							elseif v898.Humanoid.Health <= 0 or not v898.Parent or plr.PlayerGui.Main.Quest.Visible == false then
								break
							end
						end
					else
						local vector3 = Vector3.new(-12471.169921875, 374.94024658203, -7551.677734375)
						local cFrame = CFrame.new(-13376.7578125, 433.28689575195, -8071.392578125)
						if plr.Character.HumanoidRootPart.CFrame.Position ~= vector3 then
							replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(-12471.169921875, 374.94024658203, -7551.677734375))
						elseif plr.Character.HumanoidRootPart.CFrame.Position == vector3 then
							_tp(cFrame)
						end
					end
				elseif plr.PlayerGui.Main.Quest.Visible == true and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Beautiful Pirate") then
					local v901 = GetConnectionEnemies("Captain Elephant")
					if v901 then
						while true do
							task.wait()
							t9.Kill(v901, _G.Auto_Rainbow_Haki)
							if _G.Auto_Rainbow_Haki == false then
								break
							elseif v901.Humanoid.Health <= 0 or not v901.Parent or plr.PlayerGui.Main.Quest.Visible == false then
								break
							end
						end
					else
						replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(5314.54638671875, 22.562219619750977, -127.06755065917969))
					end
				end
			end
		end
	end)
end)
do
	Q = GRP_Quests_Buso_Aura_Colours:AddToggle("Accept_Rainbow_Quest_Faster", {
		Text = "Accept Rainbow Quest Faster",
		Default = false,
		Callback = function(p205)
			_G.GetQFast = p205
		end
	})
end
GRP_Quests_Instinct_Observation = t15.Quests:AddLeftGroupbox("Auto Train Instinct / Observation")
do
	Q = GRP_Quests_Instinct_Observation:AddToggle("Auto_Farm_Observation", {
		Text = "Auto Farm Observation",
		Default = false,
		Callback = function(p206)
			_G.obsFarm = p206
		end
	})
end
spawn(function()
	while wait(0.2) do
		pcall(function()
			if _G.obsFarm then
				replicated.Remotes.CommE:FireServer("Ken", true)
				if plr:GetAttribute("KenDodgesLeft") == 0 then
					KenTest = false
				elseif plr:GetAttribute("KenDodgesLeft") > 0 then
					replicated.Remotes.CommE:FireServer("Ken", true)
					KenTest = true
				end
			end
		end)
	end
end)
do
	spawn(function()
		while wait(0.2) do
			pcall(function()
				if _G.obsFarm then
					if World1 then
						if workspace.Enemies:FindFirstChild("Galley Captain") then
							if KenTest then
								while true do
									wait()
									plr.Character.HumanoidRootPart.CFrame = workspace.Enemies:FindFirstChild("Galley Captain").HumanoidRootPart.CFrame * CFrame.new(3, 0, 0)
									if _G.obsFarm == false then
										break
									elseif KenTest == false then
										break
									end
								end
							else
								while true do
									wait()
									plr.Character.HumanoidRootPart.CFrame = workspace.Enemies:FindFirstChild("Galley Captain").HumanoidRootPart.CFrame * CFrame.new(0, 50, 0)
									if _G.obsFarm == false then
										break
									elseif KenTest then
										break
									end
								end
							end
						else
							_tp(CFrame.new(5533.29785, 88.1079102, 4852.3916))
						end
					elseif World2 then
						if workspace.Enemies:FindFirstChild("Lava Pirate") then
							if KenTest then
								while true do
									wait()
									plr.Character.HumanoidRootPart.CFrame = workspace.Enemies:FindFirstChild("Lava Pirate").HumanoidRootPart.CFrame * CFrame.new(3, 0, 0)
									if _G.obsFarm == false then
										break
									elseif KenTest == false then
										break
									end
								end
							else
								while true do
									wait()
									plr.Character.HumanoidRootPart.CFrame = workspace.Enemies:FindFirstChild("Lava Pirate").HumanoidRootPart.CFrame * CFrame.new(0, 50, 0)
									if _G.obsFarm == false then
										break
									elseif KenTest then
										break
									end
								end
							end
						else
							_tp(CFrame.new(-5478.39209, 15.9775667, -5246.9126))
						end
					elseif World3 then
						if workspace.Enemies:FindFirstChild("Venomous Assailant") then
							if KenTest then
								while true do
									wait()
									_tp(workspace.Enemies:FindFirstChild("Venomous Assailant").HumanoidRootPart.CFrame * CFrame.new(3, 0, 0))
									if _G.obsFarm == false then
										break
									elseif KenTest == false then
										break
									end
								end
							else
								while true do
									wait()
									_tp(workspace.Enemies:FindFirstChild("Venomous Assailant").HumanoidRootPart.CFrame * CFrame.new(0, 50, 0))
									if _G.obsFarm == false then
										break
									elseif KenTest then
										break
									end
								end
							end
						else
							_tp(CFrame.new(4530.3540039063, 656.75695800781, -131.60952758789))
						end
					end
				end
			end)
		end
	end)
end
Q = GRP_Quests_Instinct_Observation:AddToggle("Auto_Observation_V2", {
	Text = "Auto Observation V2",
	Default = false,
	Callback = function(p207)
		_G.AutoKenVTWO = p207
	end
})
do
	spawn(function()
		while wait(Sec) do
			if _G.AutoKenVTWO then
				pcall(function()
					local cFrame = CFrame.new(-12444.78515625, 332.40396118164, -7673.1806640625)
					local cFrame2 = CFrame.new(-10920.125, 624.20275878906, -10266.995117188)
					local cFrame3 = CFrame.new(-13277.568359375, 370.34185791016, -7821.1572265625)
					local cFrame4 = CFrame.new(-13493.12890625, 318.89553833008, -8373.7919921875)
					if plr.PlayerGui.Main.Quest.Visible == true and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Defeat 50 Forest Pirates") then
						local v906 = GetConnectionEnemies("Forest Pirate")
						if v906 then
							while true do
								wait()
								t9.Kill(v906, _G.AutoKenVTWO)
								if _G.AutoKenVTWO then
									if v906.Humanoid.Health <= 0 or plr.PlayerGui.Main.Quest.Visible == false then
										break
									end
								else
									break
								end
							end
						else
							_tp(cFrame3)
						end
					elseif plr.PlayerGui.Main.Quest.Visible == true then
						local v907 = GetConnectionEnemies("Captain Elephant")
						if v907 then
							while true do
								wait()
								t9.Kill(v907, _G.AutoKenVTWO)
								if _G.AutoKenVTWO then
									if v907.Humanoid.Health <= 0 or plr.PlayerGui.Main.Quest.Visible == false then
										break
									end
								else
									break
								end
							end
						else
							_tp(cFrame4)
						end
					elseif plr.PlayerGui.Main.Quest.Visible == false then
						replicated.Remotes.CommF_:InvokeServer("CitizenQuestProgress", "Citizen")
						wait(0.1)
						replicated.Remotes.CommF_:InvokeServer("StartQuest", "CitizenQuest", 1)
					end
					if replicated.Remotes.CommF_:InvokeServer("CitizenQuestProgress", "Citizen") == 2 then
						_tp(CFrame.new(-12513.51953125, 340.11373901367188, -9873.048828125))
					end
					local ok5 = not plr.Backpack:FindFirstChild("Fruit Bowl")
					if not ok5 then
						ok5 = not plr.Character:FindFirstChild("Fruit Bowl")
					end
					if ok5 then
						if not GetBP("Fruit Bowl") then
							if not GetBP("Apple") then
								replicated.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(-12471.169921875, 374.94024658203, -7551.677734375))
								for _, descendant in pairs(workspace:GetDescendants()) do
									if descendant.Name == "Apple" then
										descendant.Handle.CFrame = plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 1, 10)
										wait()
										firetouchinterest(plr.Character.HumanoidRootPart, descendant.Handle, 0)
										wait()
									end
								end
							elseif GetBP("Banana") then
								if not GetBP("Pineapple") then
									_tp(CFrame.new(-712.8272705078125, 98.577049255371094, 5711.9541015625))
									for _, descendant in pairs(workspace:GetDescendants()) do
										if descendant.Name == "Pineapple" then
											descendant.Handle.CFrame = plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 1, 10)
											wait()
											firetouchinterest(plr.Character.HumanoidRootPart, descendant.Handle, 0)
											wait()
										end
									end
								end
							else
								_tp(CFrame.new(2286.0078125, 73.133918762207031, -7159.80908203125))
								for _, descendant in pairs(workspace:GetDescendants()) do
									if descendant.Name == "Banana" then
										descendant.Handle.CFrame = plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 1, 10)
										wait()
										firetouchinterest(plr.Character.HumanoidRootPart, descendant.Handle, 0)
										wait()
									end
								end
							end
						end
						local ok2 = not plr.Backpack:FindFirstChild("Banana")
						if not ok2 then
							ok2 = not plr.Backpack:FindFirstChild("Apple")
						end
						local ok3 = ok2
						if not ok3 then
							ok3 = not plr.Backpack:FindFirstChild("Pineapple")
						end
						local ok
						if not ok3 then
							repeat
								wait()
								_tp(cFrame)
								ok = _G.AutoKenVTWO
								if not ok then
									ok = plr.Character.HumanoidRootPart.CFrame == cFrame
									if ok then
										break
									end
								end
							until ok
						end
						if plr:FindFirstChild("Banana") then
							if plr:FindFirstChild("Apple") then
								if plr:FindFirstChild("Pineapple") then
									repeat
										wait()
										_tp(cFrame)
										ok = _G.AutoKenVTWO or plr.Character.HumanoidRootPart.CFrame == cFrame
									until ok
									replicated.Remotes.CommF_:InvokeServer("CitizenQuestProgress", "Citizen")
								end
							end
						end
						local ok4 = plr.Backpack:FindFirstChild("Fruit Bowl")
						if not ok4 then
							ok4 = not not plr.Character:FindFirstChild("Fruit Bowl")
						end
						if ok4 then
							if plr.Character.HumanoidRootPart.CFrame ~= cFrame2 then
								_tp(cFrame2)
							elseif plr.Character.HumanoidRootPart.CFrame == cFrame2 then
								replicated.Remotes.CommF_:InvokeServer("KenTalk2", "Start")
								wait(0.1)
								replicated.Remotes.CommF_:InvokeServer("KenTalk2", "Buy")
							end
						end
					end
				end)
			end
		end
	end)
end
Bartilo = GRP_Quests_Instinct_Observation:AddToggle("Auto_Done_Bartilo_Quest", {
	Text = "Auto Done Bartilo Quest",
	Default = false,
	Callback = function(p208)
		_G.Bartilo_Quest = p208
	end
})
do
	spawn(function()
		while wait(0.1) do
			pcall(function()
				if _G.Bartilo_Quest and Lv >= 850 then
					local Quest = plr.PlayerGui.Main.Quest
					if replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 0 then
						_G.Level = false
						if Quest.Visible == true then
							if GetConnectionEnemies("Swan Pirate") then
								local v920 = GetConnectionEnemies(t3)
								if v920 then
									repeat
										task.wait()
										if string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Swan Pirate") then
											t9.Kill(v920, _G.Bartilo_Quest)
										else
											replicated.Remotes.CommF_:InvokeServer("AbandonQuest")
										end
									until _G.Bartilo_Quest == false or not v920.Parent or v920.Humanoid.Health <= 0 or Quest.Visible == false or not v920:FindFirstChild("HumanoidRootPart")
								end
							else
								_tp(CFrame.nee(970.369446, 142.653198, 1217.3667, 0.162079468, -4.85452638e-08, -0.986777723, 1.03357589e-08, 1, -4.74980872e-08, 0.986777723, -2.50063148e-09, 0.162079468))
							end
						else
							while true do
								wait()
								_tp(CFrame.new(-461.533203, 72.3478546, 300.311096, 0.050853312, -0, -0.998706102, 0, 1, -0, 0.998706102, 0, 0.050853312))
								if (CFrame.new(-461.533203, 72.3478546, 300.311096, 0.050853312, -0, -0.998706102, 0, 1, -0, 0.998706102, 0, 0.050853312).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 20 then
									break
								elseif _G.Bartilo_Quest == false then
									break
								end
							end
							if (CFrame.new(-461.533203, 72.3478546, 300.311096, 0.050853312, -0, -0.998706102, 0, 1, -0, 0.998706102, 0, 0.050853312).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 1 then
								replicated.Remotes.CommF_:InvokeServer("StartQuest", "BartiloQuest", 1)
							end
						end
					elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 1 then
						_G.Level = false
						local Jeremy = GetConnectionEnemies("Jeremy")
						if Jeremy then
							while true do
								task.wait()
								t9.Kill(Jeremy, _G.Bartilo_Quest)
								if _G.Bartilo_Quest == false then
									break
								elseif not Jeremy.Parent or Jeremy.Humanoid.Health <= 0 or Quest.Visible == false or not Jeremy:FindFirstChild("HumanoidRootPart") then
									break
								end
							end
						else
							_tp(CFrame.new(2158.97412, 449.056244, 705.411682, -0.754199564, -4.17389057e-09, -0.656645238, -4.47752875e-08, 1, 4.50709301e-08, 0.656645238, 6.3393955e-08, -0.754199564))
						end
					elseif replicated.Remotes.CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") == 2 then
						while true do
							wait()
							_tp(CFrame.new(-1830.83972, 10.5578213, 1680.60229, 0.979988456, -2.02152783e-08, -0.199054286, 2.20792113e-08, 1, 7.1442483e-09, 0.199054286, -1.13962431e-08, 0.979988456))
							if (CFrame.new(-1830.83972, 10.5578213, 1680.60229, 0.979988456, -2.02152783e-08, -0.199054286, 2.20792113e-08, 1, 7.1442483e-09, 0.199054286, -1.13962431e-08, 0.979988456).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 1 then
								break
							elseif _G.Bartilo_Quest == false then
								break
							end
						end
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate1.CFrame
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate2.CFrame
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate3.CFrame
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate4.CFrame
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate5.CFrame
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate6.CFrame
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate7.CFrame
						wait(0.5)
						plr.Character.HumanoidRootPart.CFrame = workspace.Map.Dressrosa.BartiloPlates.Plate8.CFrame
						wait(2.5)
					end
				end
			end)
		end
	end)
end
CitizenQ = GRP_Quests_Instinct_Observation:AddToggle("Auto_Done_Citizen_Quest", {
	Text = "Auto Done Citizen Quest",
	Default = false,
	Callback = function(p209)
		_G.CitizenQuest = p209
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.CitizenQuest then
				local ok2 = not (Lv >= 1800)
				if not ok2 then
					ok2 = replicated.Remotes.CommF_:InvokeServer("CitizenQuestProgress").KilledBandits ~= false
				end
				if ok2 then
					local ok = not (Lv >= 1800)
					if not ok then
						ok = replicated.Remotes.CommF_:InvokeServer("CitizenQuestProgress").KilledBoss ~= false
					end
					if not ok then
						local v924 = GetConnectionEnemies("Captain Elephant")
						if plr.PlayerGui.Main.Quest.Visible and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Captain Elephant") and plr.PlayerGui.Main.Quest.Visible == true then
							if v924 then
								while true do
									task.wait()
									t9.Kill(v924, _G.CitizenQuest)
									if _G.CitizenQuest == false then
										break
									elseif v924.Humanoid.Health <= 0 or not v924.Parent or plr.PlayerGui.Main.Quest.Visible == false then
										break
									end
								end
							else
								_tp(CFrame.new(-13374.889648438, 421.27752685547, -8225.208984375))
							end
						else
							_tp(CFrame.new(-12443.8671875, 332.40396118164, -7675.4892578125))
							if (CFrame.new(-12443.8671875, 332.40396118164, -7675.4892578125).Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 4 then
								wait(1.5)
								replicated.Remotes.CommF_:InvokeServer("CitizenQuestProgress", "Citizen")
							end
						end
					elseif Lv >= 1800 then
						if replicated.Remotes.CommF_:InvokeServer("CitizenQuestProgress", "Citizen") == 2 then
							_tp(CFrame.new(-12512.138671875, 340.39279174805, -9872.8203125))
						end
					end
				elseif string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "Forest Pirate") and string.find(plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text, "50") and plr.PlayerGui.Main.Quest.Visible == true then
					local v925 = GetConnectionEnemies("Forest Pirate")
					if v925 then
						while true do
							task.wait()
							t9.Kill(v925, _G.CitizenQuest)
							if _G.CitizenQuest == false then
								break
							elseif not v925.Parent or v925.Humanoid.Health <= 0 or plr.PlayerGui.Main.Quest.Visible == false then
								break
							end
						end
					else
						_tp(CFrame.new(-13206.452148438, 425.89199829102, -7964.5537109375))
					end
				else
					_tp(CFrame.new(-12443.8671875, 332.40396118164, -7675.4892578125))
					if (Vector3.new(-12443.8671875, 332.40396118164, -7675.4892578125) - plr.Character.HumanoidRootPart.Position).Magnitude <= 30 then
						wait(1.5)
						replicated.Remotes.CommF_:InvokeServer("StartQuest", "CitizenQuest", 1)
					end
				end
			end
		end)
	end
end)
Q = GRP_Quests_Instinct_Observation:AddToggle("Auto_Training_Dummy", {
	Text = "Auto Training Dummy",
	Default = false,
	Callback = function(p210)
		_G.DummyMan = p210
	end
})
do
	spawn(function()
		while wait(Sec) do
			if _G.DummyMan then
				pcall(function()
					if plr.PlayerGui.Main.Quest.Visible == false then
						replicated:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer(unpack({ "ArenaTrainer" }))
					else
						local v926 = GetConnectionEnemies("Training Dummy")
						if v926 then
							while true do
								wait()
								t9.Kill(v926, _G.DummyMan)
								if _G.DummyMan then
									if not v926.Parent or v926.Humanoid.Health <= 0 then
										break
									end
								else
									break
								end
							end
						else
							_tp(CFrame.new(3688.005126953125, 12.746943473815918, 170.20953369140625))
						end
					end
				end)
			end
		end
	end)
end
GRP_Race_Mystic_Island_Full_Moon = t15.Race:AddLeftGroupbox("Mystic Island + Full Moon Tracker")
do
	local v933 = GRP_Race_Mystic_Island_Full_Moon:AddLabel("")
	local v934 = GRP_Race_Mystic_Island_Full_Moon:AddLabel("")
	spawn(function()
		while wait(0.2) do
			if not workspace.Map:FindFirstChild("MysticIsland") then
				if not workspace._WorldOrigin.Locations:FindFirstChild("Mirage Island") then
					v934:SetText("Mirage Island : False")
					continue
				end
			end
			v934:SetText("Mirage Island : True")
		end
	end)
	spawn(function()
		while wait(0.2) do
			pcall(function()
				local v935 = Getmoon()
				if v935 == "http://www.roblox.com/asset/?id=9709135895" then
					v933:SetText("Moon : 0 / 8")
				elseif v935 == "http://www.roblox.com/asset/?id=9709139597" then
					v933:SetText("Moon : 1 / 8")
				elseif v935 == "http://www.roblox.com/asset/?id=9709143733" then
					v933:SetText("Moon : 2 / 8")
				elseif v935 == "http://www.roblox.com/asset/?id=9709149052" then
					v933:SetText("Moon : 3 / 8 [ Next Night ]")
				elseif v935 == "http://www.roblox.com/asset/?id=9709149431" then
					v933:SetText("Moon : 4 / 8 [ Full Moon ]")
				elseif v935 == "http://www.roblox.com/asset/?id=9709149680" then
					v933:SetText("Moon : 5 / 8 [ Last Night ]")
				elseif v935 == "http://www.roblox.com/asset/?id=9709150086" then
					v933:SetText("Moon : 6 / 8")
				elseif v935 == "http://www.roblox.com/asset/?id=9709150401" then
					v933:SetText("Moon : 7 / 8")
				end
			end)
		end
	end)
end
GRP_Race_Mystic_Island_Full_Moon:AddToggle("Auto_Find_Mirage_Island", {
	Text = "Auto Find Mirage Island",
	Default = false,
	Callback = function(p218)
		_G.FindMirage = p218
	end
})
spawn(function()
	while wait() do
		if _G.FindMirage then
			pcall(function()
				if workspace._WorldOrigin.Locations:FindFirstChild("Mirage Island", true) then
					_tp(workspace.Map:FindFirstChild("MysticIsland").Center.CFrame * CFrame.new(0, 300, 0))
				else
					local v936 = CheckBoat()
					if v936 then
						if plr.Character.Humanoid.Sit == false then
							_tp(v936.VehicleSeat.CFrame * CFrame.new(0, 1, 0))
						else
							while true do
								wait()
								local cFrame = CFrame.new(-10000000, 31, 37016.25)
								if CheckEnemiesBoat() or CheckTerrorShark() or CheckPirateGrandBrigade() then
									_tp(CFrame.new(-10000000, 150, 37016.25))
								else
									_tp(CFrame.new(-10000000, 31, 37016.25))
								end
								if _G.FindMirage and not ((cFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10) then
									if not (workspace._WorldOrigin.Locations:FindFirstChild("Mirage Island") or plr.Character.Humanoid.Sit == false) then
										continue
									end
								end
								break
							end
							plr.Character.Humanoid.Sit = false
						end
					else
						local cFrame = CFrame.new(-16927.451, 9.086, 433.864)
						TeleportToTarget(cFrame)
						if (cFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
							replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat)
						end
					end
				end
			end)
		end
	end
end)
GRP_Race_Mystic_Island_Full_Moon:AddToggle("Esp_Mirage_Island", {
	Text = "Esp Mirage Island",
	Default = false,
	Callback = function(p219)
		MirageIslandESP = p219
		if MirageIslandESP then
			task.spawn(function()
				while MirageIslandESP do
					UpdateIslandMirageESP()
					task.wait(1)
				end
			end)
		else
			UpdateIslandMirageESP()
		end
	end
})
do
	GRP_Race_Mystic_Island_Full_Moon:AddToggle("Auto_Tween_To_Mirage_Island", {
		Text = "Auto Tween To Mirage Island",
		Default = false,
		Callback = function(p220)
			_G.AutoMysticIsland = p220
		end
	})
end
spawn(function()
	while task.wait(0.1) do
		pcall(function()
			if _G.AutoMysticIsland then
				for _, child in pairs(game:GetService("Workspace")._WorldOrigin.Locations:GetChildren()) do
					if child.Name == "Mirage Island" then
						topos(child.CFrame * CFrame.new(0, 333, 0))
					end
				end
			end
		end)
	end
end)
GRP_Race_Mystic_Island_Full_Moon:AddToggle("Auto_Tween_To_Highest_Point", {
	Text = "Auto Tween To Highest Point",
	Default = false,
	Callback = function(p221)
		_G.HighestMirage = p221
	end
})
spawn(function()
	while wait(Sec) do
		if _G.HighestMirage then
			pcall(function()
				if workspace._WorldOrigin.Locations:FindFirstChild("Mirage Island", true) then
					_tp(workspace.Map:FindFirstChild("MysticIsland").Center.CFrame * CFrame.new(0, 400, 0))
				end
			end)
		end
	end
end)
GRP_Race_Mystic_Island_Full_Moon:AddToggle("Auto_Collect_Gear", {
	Text = "Auto Collect Gear",
	Default = false,
	Callback = function(p222)
		_G.TPGEAR = p222
	end
})
spawn(function()
	pcall(function()
		while wait(0.1) do
			if _G.TPGEAR then
				local pairs_ = pairs
				local MysticIsland = workspace.Map:FindFirstChild("MysticIsland")
				for _, child in pairs_(MysticIsland:GetChildren()) do
					if child.Name == "Part" and child.ClassName == "MeshPart" then
						_tp(child.CFrame)
					end
				end
			end
		end
	end)
end)
do
	GRP_Race_Mystic_Island_Full_Moon:AddToggle("Change_Transparency_can_see", {
		Text = "Change Transparency can see",
		Default = false,
		Callback = function(p223)
			_G.can = p223
		end
	})
end
spawn(function()
	pcall(function()
		while wait(Sec) do
			if _G.can then
				local pairs_ = pairs
				local MysticIsland = workspace.Map:FindFirstChild("MysticIsland")
				for _, child in pairs_(MysticIsland:GetChildren()) do
					if child.Name == "Part" then
						if child.ClassName == "MeshPart" then
							child.Transparency = 0
						else
							child.Transparency = 1
						end
					end
				end
			end
		end
	end)
end)
do
	GRP_Race_Mystic_Island_Full_Moon:AddToggle("Auto_Tween_Advanced_Fruit_Dealer", {
		Text = "Auto Tween Advanced Fruit Dealer",
		Default = false,
		Callback = function(p224)
			_G.Addealer = p224
		end
	})
end
do
	spawn(function()
		while wait() do
			if _G.Addealer then
				pcall(function()
					for _, child in pairs(replicated.NPCs:GetChildren()) do
						if child.Name == "Advanced Fruit Dealer" then
							_tp(child.HumanoidRootPart.CFrame)
						end
					end
				end)
			end
		end
	end)
end
do
	GRP_Race_Mystic_Island_Full_Moon:AddToggle("Auto_Collect_Mirage_Chest", {
		Text = "Auto Collect Mirage Chest",
		Default = false,
		Callback = function(p225)
			_G.FarmChestM = p225
		end
	})
end
do
	spawn(function()
		while wait(0.2) do
			if _G.FarmChestM then
				pcall(function()
					local chests = workspace.Map:FindFirstChild("MysticIsland") and workspace.Map.MysticIsland:FindFirstChild("Chests")
					if not chests or not (chests:FindFirstChild("DiamondChest") or chests:FindFirstChild("FragChest")) then
						return
					end
					local Character = plr.Character
					if not Character then
						return
					end
					local Position = Character:GetPivot().Position
					local tagged = game:GetService("CollectionService"):GetTagged("_ChestTagged")
					local best, huge = nil, math.huge
					for i = 1, #tagged do
						local c = tagged[i]
						local m = (c:GetPivot().Position - Position).Magnitude
						if not c:GetAttribute("IsDisabled") and m < huge then
							huge = m
							best = c
						end
					end
					if best then
						_tp(best:GetPivot())
					end
				end)
			end
		end
	end)
end
GRP_Race_Mystic_Island_Full_Moon:AddButton({
	Text = "Talk With Stone",
	Func = function()
		local CommF_ = replicated:WaitForChild("Remotes"):WaitForChild("CommF_")
		CommF_:InvokeServer("RaceV4Progress", "Begin")
		CommF_:InvokeServer("RaceV4Progress", "Check")
		CommF_:InvokeServer("RaceV4Progress", "Teleport")
	end
})
GRP_Race_Mystic_Island_Full_Moon:AddToggle("Auto_Look_At_Moon", {
	Text = "Auto Look At Moon",
	Default = false,
	Callback = function(p226)
		_G.Auto_Mink = p226
	end
})
MoveCamtoMoon = function()
	workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, Lighting:GetMoonDirection() + workspace.CurrentCamera.CFrame.Position)
	plr.Character.HumanoidRootPart.CFrame = CFrame.new(plr.Character.HumanoidRootPart.Position, Lighting:GetMoonDirection() + plr.Character.HumanoidRootPart.CFrame.Position)
end
do
	task.spawn(function()
		while task.wait() do
			if LookM then
				MoveCamtoMoon()
				wait(0.1)
				replicated.Remotes.CommE:FireServer("ActivateAbility")
			end
		end
	end)
end
do
	GRP_Race_Mystic_Island_Full_Moon:AddToggle("Look_Moon_+_Auto_V3", {
		Text = "Look Moon + Auto V3",
		Default = false,
		Callback = function(p227)
			LookMV3 = p227
		end
	})
end
MoveCamtoMoon = function()
	local moonDirection = Lighting:GetMoonDirection()
	workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, workspace.CurrentCamera.CFrame.Position + moonDirection)
	plr.Character.HumanoidRootPart.CFrame = CFrame.new(plr.Character.HumanoidRootPart.Position, plr.Character.HumanoidRootPart.Position + moonDirection)
end
task.spawn(function()
	while task.wait(0.1) do
		if LookMV3 then
			MoveCamtoMoon()
			replicated.Remotes.CommE:FireServer("ActivateAbility")
			UIS:SendKeyEvent(true, "T", true, game)
			wait(0.5)
			UIS:SendKeyEvent(false, "T", true, game)
		end
	end
end)
GRP_Race_Upgrade_Races_V2_And_V3 = t15.Race:AddLeftGroupbox("Auto Upgrade Race V2 + V3")
do
	RaceMink = GRP_Race_Upgrade_Races_V2_And_V3:AddToggle("Auto_Upgrade_Mink", {
		Text = "Auto Upgrade Mink",
		Default = false,
		Callback = function(p228)
			_G.Auto_Mink = p228
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.Auto_Mink then
					if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") ~= 2 then
						if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 0 then
							replicated.Remotes.CommF_:InvokeServer("Alchemist", "2")
						elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 1 then
							local ok2 = plr.Backpack:FindFirstChild("Flower 1")
							if not ok2 then
								ok2 = plr.Character:FindFirstChild("Flower 1")
							end
							if ok2 then
								local ok = plr.Backpack:FindFirstChild("Flower 2")
								if not ok then
									ok = plr.Character:FindFirstChild("Flower 2")
								end
								if not ok then
									_tp(workspace.Flower2.CFrame)
								elseif not plr.Backpack:FindFirstChild("Flower 3") then
									if not plr.Character:FindFirstChild("Flower 3") then
										local v971 = GetConnectionEnemies("Swan Pirate")
										if v971 then
											while true do
												wait()
												t9.Kill(v971, _G.Auto_Mink)
												if GetBP("Flower 3") then
													break
												elseif not v971.Parent or v971.Humanoid.Health <= 0 or _G.Auto_Mink == false then
													break
												end
											end
										else
											_tp(CFrame.new(980.0985107421875, 121.331298828125, 1287.2093505859375))
										end
									end
								end
							else
								_tp(workspace.Flower1.CFrame)
							end
						elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 2 then
							replicated.Remotes.CommF_:InvokeServer("Alchemist", "3")
						end
					elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 0 then
						replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "2")
					elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 1 then
						_G.AutoFarmChest = true
					else
						_G.AutoFarmChest = false
					end
				end
			end)
		end
	end)
end
RaceHuman = GRP_Race_Upgrade_Races_V2_And_V3:AddToggle("Auto_Upgrade_Human", {
	Text = "Auto Upgrade Human",
	Default = false,
	Callback = function(p229)
		_G.Auto_Human = p229
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_Human then
				if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") ~= -2 then
					if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 0 then
						replicated.Remotes.CommF_:InvokeServer("Alchemist", "2")
					elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 1 then
						local ok2 = plr.Backpack:FindFirstChild("Flower 1")
						if not ok2 then
							ok2 = plr.Character:FindFirstChild("Flower 1")
						end
						if ok2 then
							local ok = plr.Backpack:FindFirstChild("Flower 2")
							if not ok then
								ok = plr.Character:FindFirstChild("Flower 2")
							end
							if not ok then
								_tp(workspace.Flower2.CFrame)
							elseif not plr.Backpack:FindFirstChild("Flower 3") then
								if not plr.Character:FindFirstChild("Flower 3") then
									local v974 = GetConnectionEnemies("Swan Pirate")
									if v974 then
										while true do
											wait()
											t9.Kill(v974, _G.Auto_Human)
											if plr.Backpack:FindFirstChild("Flower 3") then
												break
											elseif not v974.Parent or v974.Humanoid.Health <= 0 or _G.Auto_Human == false then
												break
											end
										end
									else
										_tp(CFrame.new(980.0985107421875, 121.331298828125, 1287.2093505859375))
									end
								end
							end
						else
							_tp(workspace.Flower1.CFrame)
						end
					elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 2 then
						replicated.Remotes.CommF_:InvokeServer("Alchemist", "3")
					end
				elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 0 then
					replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "2")
				elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 1 then
					local v975 = GetConnectionEnemies(t4[1])
					local v976
					if v975 then
						while true do
							wait()
							t9.Kill(v975, _G.Auto_Human)
							if v975.Humanoid.Health <= 0 then
								break
							elseif not v975.Parent or not _G.Auto_Human then
								break
							end
						end
						v976 = GetConnectionEnemies(t4[2])
						if v976 then
							while true do
								wait()
								t9.Kill(v976, _G.Auto_Human)
								if v976.Humanoid.Health <= 0 then
									break
								elseif not v976.Parent or not _G.Auto_Human then
									break
								end
							end
						else
							_tp(CFrame.new(2006.9261474609, 448.95666503906, 853.98284912109))
						end
					else
						_tp(CFrame.new(-2172.7399902344, 103.32216644287, -4015.025390625))
						v976 = GetConnectionEnemies(t4[2])
						if v976 then
							while true do
								wait()
								t9.Kill(v976, _G.Auto_Human)
								if v976.Humanoid.Health <= 0 then
									break
								elseif not v976.Parent or not _G.Auto_Human then
									break
								end
							end
						else
							_tp(CFrame.new(2006.9261474609, 448.95666503906, 853.98284912109))
						end
					end
					local v977 = GetConnectionEnemies(t4[3])
					if v977 then
						while true do
							wait()
							t9.Kill(v977, _G.Auto_Human)
							if v977.Humanoid.Health <= 0 then
								break
							elseif not v977.Parent or not _G.Auto_Human then
								break
							end
						end
					else
						_tp(CFrame.new(-1576.7166748047, 198.59265136719, 13.724286079407))
					end
				end
			end
		end)
	end
end)
RaceSky = GRP_Race_Upgrade_Races_V2_And_V3:AddToggle("Auto_Upgrade_Angel", {
	Text = "Auto Upgrade Angel",
	Default = false,
	Callback = function(p230)
		_G.Auto_Skypiea = p230
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_Skypiea then
				if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") ~= -2 then
					if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 0 then
						replicated.Remotes.CommF_:InvokeServer("Alchemist", "2")
					elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 1 then
						local ok2 = plr.Backpack:FindFirstChild("Flower 1")
						if not ok2 then
							ok2 = plr.Character:FindFirstChild("Flower 1")
						end
						if ok2 then
							local ok = plr.Backpack:FindFirstChild("Flower 2")
							if not ok then
								ok = plr.Character:FindFirstChild("Flower 2")
							end
							if not ok then
								_tp(workspace.Flower2.CFrame)
							elseif not plr.Backpack:FindFirstChild("Flower 3") then
								if not plr.Character:FindFirstChild("Flower 3") then
									local v980 = GetConnectionEnemies("Swan Pirate")
									if v980 then
										while true do
											wait()
											t9.Kill(v980, _G.Auto_Skypiea)
											if plr.Backpack:FindFirstChild("Flower 3") then
												break
											elseif not v980.Parent or v980.Humanoid.Health <= 0 or _G.Auto_Skypiea == false then
												break
											end
										end
									else
										_tp(CFrame.new(980.0985107421875, 121.331298828125, 1287.2093505859375))
									end
								end
							end
						else
							_tp(workspace.Flower1.CFrame)
						end
					elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 2 then
						replicated.Remotes.CommF_:InvokeServer("Alchemist", "3")
					end
				elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 0 then
					replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "2")
				elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 1 then
					for _, child in pairs(game.Players:GetChildren()) do
						if child.Name ~= plr.Name and tostring(child.Data.Race.Value) == "Skypiea" then
							while true do
								task.wait()
								_tp(child.HumanoidRootPart.CFrame * CFrame.new(0, 8, 0) * CFrame.Angles(math.rad(-45), 0, 0))
								if child.Humanoid.Health <= 0 then
									break
								elseif _G.Auto_Skypiea == false then
									break
								end
							end
						end
					end
				end
			end
		end)
	end
end)
do
	RaceFish = GRP_Race_Upgrade_Races_V2_And_V3:AddToggle("Auto_Upgrade_FishMan", {
		Text = "Auto Upgrade FishMan",
		Default = false,
		Callback = function(p231)
			_G.Auto_Fish = p231
		end
	})
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_Fish then
				if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") ~= -2 then
					if replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 0 then
						replicated.Remotes.CommF_:InvokeServer("Alchemist", "2")
					elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 1 then
						local ok2 = plr.Backpack:FindFirstChild("Flower 1")
						if not ok2 then
							ok2 = plr.Character:FindFirstChild("Flower 1")
						end
						if ok2 then
							local ok = plr.Backpack:FindFirstChild("Flower 2")
							if not ok then
								ok = plr.Character:FindFirstChild("Flower 2")
							end
							if not ok then
								_tp(workspace.Flower2.CFrame)
							elseif not plr.Backpack:FindFirstChild("Flower 3") then
								if not plr.Character:FindFirstChild("Flower 3") then
									local v985 = GetConnectionEnemies("Swan Pirate")
									if v985 then
										while true do
											wait()
											t9.Kill(v985, _G.Auto_Fish)
											if plr.Backpack:FindFirstChild("Flower 3") then
												break
											elseif not v985.Parent or v985.Humanoid.Health <= 0 or _G.Auto_Fish == false then
												break
											end
										end
									else
										_tp(CFrame.new(980.0985107421875, 121.331298828125, 1287.2093505859375))
									end
								end
							end
						else
							_tp(workspace.Flower1.CFrame)
						end
					elseif replicated.Remotes.CommF_:InvokeServer("Alchemist", "1") == 2 then
						replicated.Remotes.CommF_:InvokeServer("Alchemist", "3")
					end
				elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 0 then
					replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "2")
				elseif replicated.Remotes.CommF_:InvokeServer("Wenlocktoad", "1") == 1 then
					do end
				end
			end
		end)
	end
end)
GRP_Race_Trials_Quest_V4 = t15.Race:AddLeftGroupbox("Auto Complete Race Trials (V4)")
do
	local v986 = GRP_Race_Trials_Quest_V4:AddLabel("")
	spawn(function()
		pcall(function()
			while wait(0.2) do
				v986:SetText("Tiers - V4 : " .. " " .. plr.Data.Race.C.Value)
			end
		end)
	end)
end
do
	PullLv = GRP_Race_Trials_Quest_V4:AddToggle("Auto_Pull_Lever", {
		Text = "Auto Pull Lever",
		Default = false,
		Callback = function(p232)
			_G.Lver = p232
		end
	})
end
spawn(function()
	while wait(Sec) do
		if _G.Lver then
			pcall(function()
				for _, descendant in pairs(workspace.Map["Temple of Time"]:GetDescendants()) do
					if descendant.Name == "ProximityPrompt" then
						fireproximityprompt(descendant, math.huge)
					end
				end
			end)
		end
	end
end)
do
	Train = GRP_Race_Trials_Quest_V4:AddToggle("Auto_Train_V4", {
		Text = "Auto Train V4",
		Default = false,
		Callback = function(p233)
			_G.AcientOne = p233
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if not _G.AcientOne then return end
				local char = plr.Character
				local energy = char and char:FindFirstChild("RaceEnergy")
				local transformed = char and char:FindFirstChild("RaceTransformed")
				if not energy or not transformed then return end
				if energy.Value ~= 1 then
					if transformed.Value == false then
						local enemy = GetConnectionEnemies({"Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy"})
						if not enemy then
							_tp(CFrame.new(-9495.6806640625, 453.58624267578125, 5977.3486328125))
							return
						end
						repeat
							wait()
							t9.Kill(enemy, _G.AcientOne)
						until not _G.AcientOne or not enemy.Parent or enemy.Humanoid.Health <= 0 or energy.Value == 1
					end
					return
				end
				vim1:SendKeyEvent(true, "Y", true, game)
				replicated.Remotes.CommF_:InvokeServer("UpgradeRace", "Buy")
				vim1:SendKeyEvent(false, "Y", true, game)
				_tp(CFrame.new(-8987.041015625, 215.862060546875, 5886.71044921875))
			end)
		end
	end)
end
do
	GRP_Race_Trials_Quest_V4:AddButton({
		Text = "Teleport to Temple of Time",
		Func = function()
			if plr.Character then
				if plr.Character:FindFirstChild("HumanoidRootPart") then
					local cFrame = CFrame.new(-7754.033203125, 2998.953857421875, -404.75357055664062)
					_tp(cFrame)
				end
			end
		end
	})
end
GRP_Race_Trials_Quest_V4:AddButton({
	Text = "Teleport to Ancient One",
	Func = function()
		if plr.Character then
			if plr.Character:FindFirstChild("HumanoidRootPart") then
				local cFrame = CFrame.new(-5071.541015625, 314.5412902832, -3151.1098632812)
				_tp(cFrame)
			end
		end
	end
})
do
	GRP_Race_Trials_Quest_V4:AddButton({
		Text = "Teleport to Ancient Clock",
		Func = function()
			if plr.Character then
				if plr.Character:FindFirstChild("HumanoidRootPart") then
					local cFrame = CFrame.new(-12471.169921875, 374.94024658203, -7551.677734375)
					_tp(cFrame)
				end
			end
		end
	})
end
do
	Doors = GRP_Race_Trials_Quest_V4:AddToggle("Auto_Teleport_to_Race_Doors", {
		Text = "Auto Teleport to Race Doors",
		Default = false,
		Callback = function(p234)
			_G.TPDoor = p234
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.TPDoor then
					if tostring(plr.Data.Race.Value) == "Mink" then
						_tp(CFrame.new(29020.66015625, 14889.4267578125, -379.26828002929688))
					elseif tostring(plr.Data.Race.Value) == "Fishman" then
						_tp(CFrame.new(28224.056640625, 14889.4267578125, -210.58720397949219))
					elseif tostring(plr.Data.Race.Value) == "Cyborg" then
						_tp(CFrame.new(28492.4140625, 14894.4267578125, -422.11001586914062))
					elseif tostring(plr.Data.Race.Value) == "Skypiea" then
						_tp(CFrame.new(28967.408203125, 14918.0751953125, 234.31198120117188))
					elseif tostring(plr.Data.Race.Value) == "Ghoul" then
						_tp(CFrame.new(28672.720703125, 14889.1279296875, 454.59616088867188))
					elseif tostring(plr.Data.Race.Value) == "Human" then
						_tp(CFrame.new(29237.294921875, 14889.4267578125, -206.94955444335938))
					end
				end
			end)
		end
	end)
end
Trials = GRP_Race_Trials_Quest_V4:AddToggle("Auto_Complete_Trial_Race", {
	Text = "Auto Complete Trial Race",
	Default = false,
	Callback = function(p235)
		_G.Complete_Trials = p235
	end
})
GetSeaBeastTrial = function()
	if not workspace.Map:FindFirstChild("FishmanTrial") then
		return nil
	end
	if workspace._WorldOrigin.Locations:FindFirstChild("Trial of Water") then
		FishmanTrial = workspace._WorldOrigin.Locations:FindFirstChild("Trial of Water")
	end
	if FishmanTrial then
		local next_ = next
		local children, v1010 = workspace.SeaBeasts:GetChildren()
		for _, v1 in next_, children, v1010 do
			if v1:FindFirstChild("HumanoidRootPart") and (v1.HumanoidRootPart.Position - FishmanTrial.Position).Magnitude <= 1500 and v1.Health.Value > 0 then
				return v1
			end
		end
	end
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Complete_Trials and tostring(plr.Data.Race.Value) == "Mink" then
				notween(workspace.Map.MinkTrial.Ceiling.CFrame * CFrame.new(0, -20, 0))
			end
		end)
	end
end)
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.Complete_Trials and tostring(plr.Data.Race.Value) == "Fishman" and GetSeaBeastTrial() then
					while true do
						task.wait()
						spawn(function()
							_tp(CFrame.new(GetSeaBeastTrial().HumanoidRootPart.Position.X, game:GetService("Workspace").Map["WaterBase-Plane"].Position.Y + 300, GetSeaBeastTrial().HumanoidRootPart.Position.Z))
						end)
						MousePos = GetSeaBeastTrial().HumanoidRootPart.Position
						Useskills("Melee", "Z")
						Useskills("Melee", "X")
						Useskills("Melee", "C")
						wait(0.1)
						Useskills("Sword", "Z")
						Useskills("Sword", "X")
						wait(0.1)
						Useskills("Blox Fruit", "Z")
						Useskills("Blox Fruit", "X")
						Useskills("Blox Fruit", "C")
						wait(0.1)
						Useskills("Gun", "Z")
						Useskills("Gun", "X")
						if _G.Complete_Trials == false then
							break
						elseif not GetSeaBeastTrial() then
							break
						end
					end
				end
			end)
		end
	end)
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Complete_Trials and tostring(plr.Data.Race.Value) == "Cyborg" then
				_tp(workspace.Map.CyborgTrial.Floor.CFrame * CFrame.new(0, 500, 0))
			end
		end)
	end
end)
do
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.Complete_Trials and tostring(plr.Data.Race.Value) == "Skypiea" then
					notween(workspace.Map.SkyTrial.Model.FinishPart.CFrame)
				end
			end)
		end
	end)
end
spawn(function()
	while wait(0.1) do
		pcall(function()
			if _G.Complete_Trials and (tostring(plr.Data.Race.Value) == "Human" or tostring(plr.Data.Race.Value) == "Ghoul") then
				local v1013 = GetConnectionEnemies({
					"Ancient Vampire",
					"Ancient Zombie"
				})
				if v1013 then
					while true do
						wait()
						t9.Kill(v1013, _G.Complete_Trials)
						if _G.Complete_Trials == false then
							break
						elseif not v1013.Parent or v1013.Humanoid.Health <= 0 then
							break
						end
					end
				end
			end
		end)
	end
end)
do
	AutoKill = GRP_Race_Trials_Quest_V4:AddToggle("Auto_Kill_Player_After_Trial", {
		Text = "Auto Kill Player After Trial",
		Default = false,
		Callback = function(p236)
			_G.Defeating = p236
		end
	})
end
do
	spawn(function()
		while task.wait(Sec) do
			pcall(function()
				if _G.Defeating then
					for _, child in pairs(workspace.Characters:GetChildren()) do
						if child.Name ~= plr.Name and child.Humanoid.Health > 0 and child:FindFirstChild("HumanoidRootPart") and child.Parent and (Root.Position - child.HumanoidRootPart.Position).Magnitude <= 250 then
							while true do
								task.wait()
								EquipWeapon(_G.SelectWeapon)
								_tp(child.HumanoidRootPart.CFrame * CFrame.new(0, 0, 15))
								sethiddenproperty(plr, "SimulationRadius", 1000)
								if _G.Defeating == false then
									break
								elseif child.Humanoid.Health <= 0 or not child.Parent or not child:FindFirstChild("HumanoidRootPart") or not child:FindFirstChild("Humanoid") then
									break
								end
							end
						end
					end
				end
			end)
		end
	end)
end
GRP_Prehistoric_Volcanic_Crafting = t15.Prehistoric:AddLeftGroupbox("Auto Craft Volcanic Items")
GRP_Prehistoric_Volcanic_Crafting:AddButton({
	Text = "Craft Dragonheart",
	Func = function()
		replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "Dragonheart")
	end
})
do
	GRP_Prehistoric_Volcanic_Crafting:AddButton({
		Text = "Craft Dragonstorm",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "Dragonstorm")
		end
	})
end
GRP_Prehistoric_Volcanic_Crafting:AddButton({
	Text = "Craft Dino Hood",
	Func = function()
		replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "DinoHood")
	end
})
do
	GRP_Prehistoric_Volcanic_Crafting:AddButton({
		Text = "Craft T-Rex Skull",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "TRexSkull")
		end
	})
end
GRP_Prehistoric_Prehistoric_Island = t15.Prehistoric:AddLeftGroupbox("Auto Prehistoric Island")
do
	local v1079 = GRP_Prehistoric_Prehistoric_Island:AddLabel("")
	spawn(function()
		while wait(0.2) do
			if not workspace.Map:FindFirstChild("PrehistoricIsland") then
				if not workspace._WorldOrigin.Locations:FindFirstChild("Prehistoric Island") then
					v1079:SetText("Prehistoric Island : False")
					continue
				end
			end
			v1079:SetText("Prehistoric Island : True")
		end
	end)
end
do
	GRP_Prehistoric_Prehistoric_Island:AddButton({
		Text = "Craft Volcanic Magnet",
		Func = function()
			replicated.Modules.Net["RF/Craft"]:InvokeServer("PossibleHardcode", "Volcanic Magnet")
		end
	})
end
do
	task.spawn(function()
		local rfCraft = game:GetService("ReplicatedStorage").Modules.Net["RF/Craft"]
		while task.wait(0.3) do
			if getgenv().AutoCraftVolcanic then
				pcall(function()
					rfCraft:InvokeServer("PossibleHardcode", "Volcanic Magnet")
				end)
				getgenv().AutoCraftVolcanic = false
			end
		end
	end)
end
GRP_Prehistoric_Prehistoric_Island:AddToggle("Auto_Find_Prehistoric_Island", {
	Text = "Auto Find Prehistoric Island",
	Default = false,
	Callback = function(p252)
		_G.Prehis_Find = p252
	end
})
do
	local u1081
	spawn(function()
		while wait(Sec) do
			pcall(function()
				if _G.Prehis_Find then
					local Character = plr.Character
					if not Character then
						return
					end
					local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
					local Humanoid = Character:FindFirstChild("Humanoid")
					if not HumanoidRootPart or not Humanoid or Humanoid.Health <= 0 then
						return
					end
					local PrehistoricIsland = workspace._WorldOrigin.Locations:FindFirstChild("Prehistoric Island", true)
					if PrehistoricIsland then
						local HeadTeleport = PrehistoricIsland:FindFirstChild("HeadTeleport", true) or PrehistoricIsland:FindFirstChild("Teleport_Head", true) or PrehistoricIsland:FindFirstChild("Head", true)
						if HeadTeleport then
							local CFrame_ = HeadTeleport.CFrame
							local v1088 = CFrame_.Position - CFrame_.LookVector * 40 + Vector3.new(0, 20, 0)
							if (v1088 - HumanoidRootPart.Position).Magnitude > 30 then
								_tp(CFrame.new(v1088))
							end
						else
							local Position = PrehistoricIsland.CFrame.Position
							_tp(CFrame.new(Position - (Position - HumanoidRootPart.Position).Unit * 250 + Vector3.new(0, 60, 0)))
						end
					else
						local v1090 = CheckBoat()
						if not v1090 then
							local cFrame = CFrame.new(-16927.451, 9.086, 433.864)
							TeleportToTarget(cFrame)
							if (cFrame.Position - HumanoidRootPart.Position).Magnitude <= 10 then
								replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat or "Guardian")
							end
							return
						end
						if Humanoid.Sit == false then
							_tp(v1090.VehicleSeat.CFrame * CFrame.new(0, 1, 0))
							return
						end
						local cFrame = CFrame.new(-10000000, 31, 37016.25)
						u1081 = cFrame
						if CheckEnemiesBoat() or CheckTerrorShark() or CheckPirateGrandBrigade() then
							_tp(CFrame.new(-10000000, 150, 37016.25))
						else
							_tp(cFrame)
						end
					end
				end
			end)
		end
	end)
end
do
	GRP_Prehistoric_Prehistoric_Island:AddToggle("Auto_Start_Prehistoric_Event", {
		Text = "Auto Start Prehistoric Event",
		Default = false,
		Callback = function(p253)
			_G.AutoStartPrehistoric = p253
		end
	})
end
do
	spawn(function()
		while wait() do
			if _G.AutoStartPrehistoric then
				pcall(function()
					if workspace._WorldOrigin.Locations:FindFirstChild("Prehistoric Island", true) then
						if workspace.Map:FindFirstChild("PrehistoricIsland", true) then
							local ActivationPrompt = workspace.Map.PrehistoricIsland.Core:FindFirstChild("ActivationPrompt", true)
							if ActivationPrompt and ActivationPrompt:FindFirstChild("ProximityPrompt") then
								if plr:DistanceFromCharacter(ActivationPrompt.CFrame.Position) <= 150 then
									fireproximityprompt(ActivationPrompt.ProximityPrompt, math.huge)
									vim1:SendKeyEvent(true, "E", true, game)
									wait(1.5)
									vim1:SendKeyEvent(false, "E", true, game)
								end
								_tp(ActivationPrompt.CFrame)
							end
						end
					end
				end)
			end
		end
	end)
end
do
	GRP_Prehistoric_Prehistoric_Island:AddToggle("Auto_Patch_Prehistoric_Event", {
		Text = "Auto Patch Prehistoric Event",
		Default = false,
		Callback = function(p254)
			_G.Prehis_Skills = p254
		end
	})
end
spawn(function()
	while wait(0.3) do
		if _G.Prehis_Skills then
			pcall(function()
				local PrehistoricIsland = workspace.Map:FindFirstChild("PrehistoricIsland")
				if not PrehistoricIsland then
					return
				end
				for _, descendant in pairs(PrehistoricIsland:GetDescendants()) do
					if descendant:IsA("BasePart") or descendant:IsA("MeshPart") then
						if descendant.Name:lower():find("lava") then
							descendant:Destroy()
						end
					end
				end
				local Core = PrehistoricIsland:FindFirstChild("Core")
				if Core then
					local InteriorLava = Core:FindFirstChild("InteriorLava")
					if InteriorLava then
						InteriorLava:Destroy()
					end
				end
				local TrialTeleport = PrehistoricIsland:FindFirstChild("TrialTeleport")
				for _, descendant in pairs(PrehistoricIsland:GetDescendants()) do
					if descendant.Name == "TouchInterest" and (not TrialTeleport or not descendant:IsDescendantOf(TrialTeleport)) then
						descendant.Parent:Destroy()
					end
				end
			end)
		end
	end
end)
spawn(function()
	while wait(Sec) do
		if _G.Prehis_Skills then
			pcall(function()
				local v1102 = GetConnectionEnemies("Lava Golem")
				if v1102 and v1102:FindFirstChild("Humanoid") then
					while true do
						wait(0.1)
						t9.Kill(v1102, true)
						v1102.Humanoid:ChangeState(15)
						if _G.Prehis_Skills then
							if not v1102.Parent or v1102.Humanoid.Health <= 0 then
								break
							end
						else
							break
						end
					end
				end
			end)
		end
	end
end)
do
	spawn(function()
		while wait(Sec) do
			if _G.Prehis_Skills then
				pcall(function()
					local PrehistoricIsland = workspace.Map:FindFirstChild("PrehistoricIsland")
					if not PrehistoricIsland then
						return
					end
					local Core = PrehistoricIsland:FindFirstChild("Core")
					if not Core then
						return
					end
					local VolcanoRocks = Core:FindFirstChild("VolcanoRocks")
					if not VolcanoRocks then
						return
					end
					for _, child in pairs(VolcanoRocks:GetChildren()) do
						local VFXLayer = child:FindFirstChild("VFXLayer")
						local At0 = VFXLayer and VFXLayer:FindFirstChild("At0")
						local Glow = At0 and At0:FindFirstChild("Glow")
						if Glow and Glow.Enabled then
							repeat
								wait(0.1)
								_tp(VFXLayer.CFrame)
								if plr:DistanceFromCharacter(VFXLayer.CFrame.Position) <= 150 then
									MousePos = VFXLayer.CFrame.Position
									Useskills("Melee", "Z")
									wait(0.4)
									Useskills("Melee", "X")
									wait(0.4)
									Useskills("Melee", "C")
									wait(0.4)
									Useskills("Blox Fruit", "Z")
									wait(0.4)
									Useskills("Blox Fruit", "X")
									wait(0.4)
									Useskills("Blox Fruit", "C")
								end
							until not _G.Prehis_Skills or not Glow.Enabled
						end
					end
				end)
			end
		end
	end)
end
Kaura = GRP_Prehistoric_Prehistoric_Island:AddToggle("Kill_Aura", {
	Text = "Kill Aura",
	Default = false,
	Callback = function(p255)
		_G.KillAuraFull = p255
	end
})
spawn(function()
	while task.wait(2) do
		if _G.KillAuraFull then
			local exitTo
			repeat
				pcall(function()
					local LocalPlayer = game.Players.LocalPlayer
					local Character = LocalPlayer.Character
					local HumanoidRootPart = Character and Character:FindFirstChild("HumanoidRootPart")
					if not HumanoidRootPart then
						return
					end
					sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						if child:FindFirstChild("Humanoid") and child:FindFirstChild("HumanoidRootPart") and (child.HumanoidRootPart.Position - HumanoidRootPart.Position).Magnitude <= 500 and child.Humanoid.Health > 0 then
							child.Humanoid.Health = 0
							child.HumanoidRootPart.CanCollide = false
							child:BreakJoints()
						end
					end
				end)
				exitTo = nil
				while task.wait(2) do
					if _G.KillAuraFull then
						exitTo = 1
						break
					end
				end
			until exitTo ~= 1
			return
		end
	end
end)
Vocan = GRP_Prehistoric_Prehistoric_Island:AddToggle("Auto_Collect_Dino_Bones", {
	Text = "Auto Collect Dino Bones",
	Default = false,
	Callback = function(p256)
		_G.Prehis_DB = p256
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Prehis_DB then
				if workspace:FindFirstChild("DinoBone") then
					for _, child in pairs(workspace:GetChildren()) do
						if child.Name == "DinoBone" then
							_tp(child.CFrame)
						end
					end
				end
			end
		end)
	end
end)
do
	Vocan = GRP_Prehistoric_Prehistoric_Island:AddToggle("Auto_Collect_Dragon_Eggs", {
		Text = "Auto Collect Dragon Eggs",
		Default = false,
		Callback = function(p257)
			_G.Prehis_DE = p257
		end
	})
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Prehis_DE then
				if workspace.Map.PrehistoricIsland.Core.SpawnedDragonEggs:FindFirstChild("DragonEgg") then
					_tp(workspace.Map.PrehistoricIsland.Core.SpawnedDragonEggs:FindFirstChild("DragonEgg").Molten.CFrame)
					fireproximityprompt(workspace.Map.PrehistoricIsland.Core.SpawnedDragonEggs.DragonEgg.Molten.ProximityPrompt, 30)
				end
			end
		end)
	end
end)
do
	Toggle = GRP_Prehistoric_Prehistoric_Island:AddToggle("Auto_Reset_When_Complete_Volcano", {
		Text = "Auto Reset When Complete Volcano",
		Default = false,
		Callback = function(p258)
			_G.ResetPH = p258
		end
	})
end
spawn(function()
	if wait(Sec) then
		repeat
			pcall(function()
				if _G.ResetPH then
					local TrialTeleport = workspace.Map.PrehistoricIsland:FindFirstChild("TrialTeleport")
					if TrialTeleport and TrialTeleport:FindFirstChild("TouchInterest") then
						plr.Character.Humanoid.Health = 0
					elseif workspace:FindFirstChild("DinoBone") then
						for _, child in pairs(workspace:GetChildren()) do
							if child.Name == "DinoBone" then
								_tp(child.CFrame)
							end
						end
					end
				end
			end)
		until not wait(Sec)
	end
end)
GRP_SeaEvent_Sea_Event_Setting_Sail = t15.SeaEvent:AddLeftGroupbox("Auto Sea Events + Auto Sail")
getgenv().SetSpeedBoat = 300
spawn(function()
	local lastBoat = 0
	game:GetService("RunService").RenderStepped:Connect(function()
		if getgenv().SpeedBoat then
			if os.clock() - lastBoat < 0.2 then
				return
			end
			lastBoat = os.clock()
			local LocalPlayer = game:GetService("Players").LocalPlayer
			if LocalPlayer.Character then
				if LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.Sit then
					for _, child in pairs(game:GetService("Workspace").Boats:GetChildren()) do
						local VehicleSeat = child:FindFirstChildWhichIsA("VehicleSeat")
						if VehicleSeat then
							VehicleSeat.MaxSpeed = getgenv().SetSpeedBoat
						end
					end
				end
			end
		end
	end)
end)
GRP_SeaEvent_Sea_Event_Setting_Sail:AddButton({
	Text = "Remove Lighting Effect",
	Func = function()
		pcall(function()
			game.Lighting.BaseAtmosphere:Destroy()
		end)
	end
})
do
	GRP_SeaEvent_Sea_Event_Setting_Sail:AddToggle("Ship_Speed_Modifier", {
		Text = "Ship Speed Modifier",
		Default = false,
		Callback = function(p259)
			getgenv().SpeedBoat = p259
		end
	})
end
GRP_SeaEvent_Sea_Event_Setting_Sail:AddSlider({
	Text = "Ship Speed",
	Min = 0,
	Max = 1000,
	Default = 300,
	Rounding = 0,
	Callback = function(p260)
		getgenv().SetSpeedBoat = p260
	end
})
do
	GRP_SeaEvent_Sea_Event_Setting_Sail:AddToggle("No_Clip_Ship", {
		Text = "No Clip Ship",
		Default = false,
		Callback = function(p262)
			getgenv().NoClipShip = p262
		end
	})
end
do
	spawn(function()
		while wait() do
			pcall(function()
				for _, child in pairs(game:GetService("Workspace").Boats:GetChildren()) do
					for _, descendant in pairs(child:GetDescendants()) do
						if descendant:IsA("BasePart") then
							if getgenv().NoClipShip or getgenv().FindPrehistoric then
								descendant.CanCollide = false
							else
								descendant.CanCollide = true
							end
						end
					end
				end
			end)
		end
	end)
end
GRP_SeaEvent_Crafting_Items = t15.SeaEvent:AddLeftGroupbox("Auto Craft Sea Event Items")
do
	GRP_SeaEvent_Crafting_Items:AddButton({
		Text = "Craft SharkTooth",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "SharkTooth")
		end
	})
end
GRP_SeaEvent_Crafting_Items:AddButton({
	Text = "Craft TerrorJaw",
	Func = function()
		replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "TerrorJaw")
	end
})
do
	GRP_SeaEvent_Crafting_Items:AddButton({
		Text = "Craft SharkAnchor",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "SharkAnchor")
		end
	})
end
GRP_SeaEvent_Crafting_Items:AddButton({
	Text = "Craft LeviathanCrown",
	Func = function()
		replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LeviathanCrown")
	end
})
GRP_SeaEvent_Crafting_Items:AddButton({
	Text = "Craft LeviathanShield",
	Func = function()
		replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LeviathanShield")
	end
})
do
	GRP_SeaEvent_Crafting_Items:AddButton({
		Text = "Craft LeviathanBoat",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LeviathanBoat")
		end
	})
end
GRP_SeaEvent_Crafting_Items:AddButton({
	Text = "Craft LegendaryScroll",
	Func = function()
		replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "LegendaryScroll")
	end
})
do
	GRP_SeaEvent_Crafting_Items:AddButton({
		Text = "Craft MythicalScroll",
		Func = function()
			replicated.Remotes.CommF_:InvokeServer("CraftItem", "Craft", "MythicalScroll")
		end
	})
end
GRP_SeaEvent_Choose_Sea_Event = t15.SeaEvent:AddLeftGroupbox("Choose Sea Event to Farm")
do
	Q = GRP_SeaEvent_Choose_Sea_Event:AddDropdown("Select_Boats", {
		Text = "Select Boats",
		Values = {
			"Guardian",
			"PirateGrandBrigade",
			"MarineGrandBrigade",
			"PirateBrigade",
			"MarineBrigade",
			"PirateSloop",
			"MarineSloop",
			"Beast Hunter"
		},
		Default = 1,
		Callback = function(p263)
			_G.SelectedBoat = p263
		end
	})
end
Q = GRP_SeaEvent_Choose_Sea_Event:AddDropdown("Select_Sea_Level", {
	Text = "Select Sea Level",
	Values = {
		"Lv 1",
		"Lv 2",
		"Lv 3",
		"Lv 4",
		"Lv 5",
		"Lv 6",
		"Lv Infinite"
	},
	Default = 1,
	Callback = function(p264)
		_G.DangerSc = p264
	end
})
Q = GRP_SeaEvent_Choose_Sea_Event:AddToggle("Auto_Sea", {
	Text = "Auto Sea",
	Default = false,
	Callback = function(p265)
		_G.SailBoats = p265
	end
})
do
	spawn(function()
		while wait() do
			if _G.SailBoats then
				pcall(function()
					local v1130 = CheckBoat()
					if v1130 then
						if (not CheckShark() or not _G.Shark) and (not CheckTerrorShark() or not _G.TerrorShark) and (not CheckFishCrew() or not _G.MobCrew) then
							if (not CheckPiranha() or not _G.Piranha) and (not CheckEnemiesBoat() or not _G.FishBoat) and (not CheckSeaBeast() or not _G.SeaBeast1) and (not _G.PGB or not CheckPirateGrandBrigade()) and (not _G.HCM or not CheckHauntedCrew()) and (not _G.Leviathan1 or not CheckLeviathan()) then
								if plr.Character.Humanoid.Sit == false then
									_tp(v1130.VehicleSeat.CFrame * CFrame.new(0, 1, 0))
								else
									if _G.DangerSc == "Lv 1" then
										CFrameSelectedZone = CFrame.new(-21998.375, 30.0006084, -682.309143)
									elseif _G.DangerSc == "Lv 2" then
										CFrameSelectedZone = CFrame.new(-26779.5215, 30.0005474, -822.858032)
									elseif _G.DangerSc == "Lv 3" then
										CFrameSelectedZone = CFrame.new(-31171.957, 30.0001011, -2256.93774)
									elseif _G.DangerSc == "Lv 4" then
										CFrameSelectedZone = CFrame.new(-34054.6875, 30.2187767, -2560.12012)
									elseif _G.DangerSc == "Lv 5" then
										CFrameSelectedZone = CFrame.new(-38887.5547, 30.0004578, -2162.99023)
									elseif _G.DangerSc == "Lv 6" then
										CFrameSelectedZone = CFrame.new(-44541.7617, 30.0003204, -1244.8584)
									elseif _G.DangerSc == "Lv Infinite" then
										CFrameSelectedZone = CFrame.new(-10000000, 31, 37016.25)
									end
									while true do
										wait()
										if (_G.FishBoat or not CheckEnemiesBoat()) and (_G.PGB or not CheckPirateGrandBrigade()) and (_G.TerrorShark or not CheckTerrorShark()) then
											_tp(CFrameSelectedZone)
										else
											_tp(CFrameSelectedZone * CFrame.new(0, 150, 0))
										end
										if _G.SailBoats ~= false and (not CheckShark() or not _G.Shark) and (not CheckTerrorShark() or not _G.TerrorShark) and (not CheckFishCrew() or not _G.MobCrew) and (not CheckPiranha() or not _G.Piranha) and (not CheckSeaBeast() or not _G.SeaBeast1) and (not CheckEnemiesBoat() or not _G.FishBoat) and (not _G.Leviathan1 or not CheckLeviathan()) and (not _G.HCM or not CheckHauntedCrew()) and (not _G.PGB or not CheckPirateGrandBrigade()) then
											if plr.Character:WaitForChild("Humanoid").Sit ~= false then
												continue
											end
										end
										break
									end
									plr.Character.Humanoid.Sit = false
								end
							end
						end
					elseif (not CheckShark() or not _G.Shark) and (not CheckTerrorShark() or not _G.TerrorShark) and (not CheckFishCrew() or not _G.MobCrew) and (not CheckPiranha() or not _G.Piranha) and (not CheckEnemiesBoat() or not _G.FishBoat) and (not CheckSeaBeast() or not _G.SeaBeast1) and (not _G.PGB or not CheckPirateGrandBrigade()) and (not _G.HCM or not CheckHauntedCrew()) and (not _G.Leviathan1 or not CheckLeviathan()) then
						local cFrame = CFrame.new(-16927.451, 9.086, 433.864)
						TeleportToTarget(cFrame)
						if (cFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
							replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat)
						end
					end
				end)
			end
		end
	end)
end
spawn(function()
	while wait(Sec) do
		pcall(function()
			for _, child in pairs(workspace.Boats:GetChildren()) do
				for _, descendant in pairs(child:GetDescendants()) do
					if descendant:IsA("BasePart") then
						if _G.SailBoats or _G.Prehis_Find or _G.FindMirage or _G.SailBoat_Hydra or _G.AutofindKitIs then
							descendant.CanCollide = false
						else
							descendant.CanCollide = true
						end
					end
				end
			end
		end)
	end
end)
GRP_SeaEvent_Entity_Sea_Event = t15.SeaEvent:AddLeftGroupbox("Auto Farm Sea Entities")
GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Shark", {
	Text = "Auto Shark",
	Default = false,
	Callback = function(p266)
		_G.Shark = p266
	end
})
GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Piranha", {
	Text = "Auto Piranha",
	Default = false,
	Callback = function(p267)
		_G.Piranha = p267
	end
})
GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Terror_Shark", {
	Text = "Auto Terror Shark",
	Default = false,
	Callback = function(p268)
		_G.TerrorShark = p268
	end
})
GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Fish_Crew_Member", {
	Text = "Auto Fish Crew Member",
	Default = false,
	Callback = function(p269)
		_G.MobCrew = p269
	end
})
do
	GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Haunted_Crew_Member", {
		Text = "Auto Haunted Crew Member",
		Default = false,
		Callback = function(p270)
			_G.HCM = p270
		end
	})
end
do
	GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Attack_PirateGrandBrigade", {
		Text = "Auto Attack PirateGrandBrigade",
		Default = false,
		Callback = function(p271)
			_G.PGB = p271
		end
	})
end
GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Attack_Fish_Boat", {
	Text = "Auto Attack Fish Boat",
	Default = false,
	Callback = function(p272)
		_G.FishBoat = p272
	end
})
do
	GRP_SeaEvent_Entity_Sea_Event:AddToggle("Auto_Attack_Sea_Beast", {
		Text = "Auto Attack Sea Beast",
		Default = false,
		Callback = function(p273)
			_G.SeaBeast1 = p273
		end
	})
end
spawn(function()
	while wait() do
		pcall(function()
			if _G.Shark then
				local t41 = { "Shark" }
				if CheckShark() then
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						if table.find(t41, child.Name) and t9.Alive(child) then
							while true do
								task.wait()
								t9.Kill(child, _G.Shark)
								if _G.Shark == false then
									break
								elseif not child.Parent or child.Humanoid.Health <= 0 then
									break
								end
							end
						end
					end
				end
			end
			if _G.TerrorShark then
				local t42 = { "Terrorshark" }
				if CheckTerrorShark() then
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						if table.find(t42, child.Name) and t9.Alive(child) then
							while true do
								task.wait()
								t9.KillSea(child, _G.TerrorShark)
								if _G.TerrorShark == false then
									break
								elseif not child.Parent or child.Humanoid.Health <= 0 then
									break
								end
							end
						end
					end
				end
			end
			if _G.Piranha then
				local t43 = { "Piranha" }
				if CheckPiranha() then
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						if table.find(t43, child.Name) and t9.Alive(child) then
							while true do
								task.wait()
								t9.Kill(child, _G.Piranha)
								if _G.Piranha == false then
									break
								elseif not child.Parent or child.Humanoid.Health <= 0 then
									break
								end
							end
						end
					end
				end
			end
			if _G.MobCrew then
				local t44 = { "Fish Crew Member" }
				if CheckFishCrew() then
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						if table.find(t44, child.Name) and t9.Alive(child) then
							while true do
								task.wait()
								t9.Kill(child, _G.MobCrew)
								if _G.MobCrew == false then
									break
								elseif not child.Parent or child.Humanoid.Health <= 0 then
									break
								end
							end
						end
					end
				end
			end
			if _G.HCM then
				local t45 = { "Haunted Crew Member" }
				if CheckHauntedCrew() then
					for _, child in pairs(workspace.Enemies:GetChildren()) do
						if table.find(t45, child.Name) and t9.Alive(child) then
							while true do
								task.wait()
								t9.Kill(child, _G.HCM)
								if _G.HCM == false then
									break
								elseif not child.Parent or child.Humanoid.Health <= 0 then
									break
								end
							end
						end
					end
				end
			end
			if _G.SeaBeast1 then
				if workspace.SeaBeasts:FindFirstChild("SeaBeast1") then
					for _, child in pairs(workspace.SeaBeasts:GetChildren()) do
						if child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Health") and child.Health.Value > 0 then
							repeat
								task.wait()
								spawn(function()
									_tp(CFrame.new(child.HumanoidRootPart.Position.X, game:GetService("Workspace").Map["WaterBase-Plane"].Position.Y + 200, child.HumanoidRootPart.Position.Z))
								end)
								if plr:DistanceFromCharacter(child.HumanoidRootPart.CFrame.Position) <= 500 then
									AitSeaSkill_Custom = child.HumanoidRootPart.CFrame
									MousePos = AitSeaSkill_Custom.Position
									if CheckF() then
										weaponSc("Blox Fruit")
										Useskills("Blox Fruit", "Z")
										Useskills("Blox Fruit", "X")
										Useskills("Blox Fruit", "C")
									else
										Useskills("Melee", "Z")
										Useskills("Melee", "X")
										Useskills("Melee", "C")
										wait(0.1)
										Useskills("Sword", "Z")
										Useskills("Sword", "X")
										wait(0.1)
										Useskills("Blox Fruit", "Z")
										Useskills("Blox Fruit", "X")
										Useskills("Blox Fruit", "C")
										wait(0.1)
										Useskills("Gun", "Z")
										Useskills("Gun", "X")
									end
								end
							until _G.SeaBeast1 == false or not child:FindFirstChild("HumanoidRootPart") or not child.Parent or child.Health.Value <= 0
						end
					end
				end
			end
			if _G.Leviathan1 then
				if workspace.SeaBeasts:FindFirstChild("Leviathan") then
					for _, child in pairs(workspace.SeaBeasts:GetChildren()) do
						if child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Leviathan Segment") and child:FindFirstChild("Health") and child.Health.Value > 0 then
							repeat
								task.wait()
								spawn(function()
									_tp(CFrame.new(child.HumanoidRootPart.Position.X, game:GetService("Workspace").Map["WaterBase-Plane"].Position.Y + 200, child.HumanoidRootPart.Position.Z))
								end)
								if plr:DistanceFromCharacter(child.HumanoidRootPart.CFrame.Position) <= 500 then
									MousePos = child:FindFirstChild("Leviathan Segment").Position
									if CheckF() then
										weaponSc("Blox Fruit")
										Useskills("Blox Fruit", "Z")
										Useskills("Blox Fruit", "X")
										Useskills("Blox Fruit", "C")
									else
										Useskills("Melee", "Z")
										Useskills("Melee", "X")
										Useskills("Melee", "C")
										wait(0.1)
										Useskills("Sword", "Z")
										Useskills("Sword", "X")
										wait(0.1)
										Useskills("Blox Fruit", "Z")
										Useskills("Blox Fruit", "X")
										Useskills("Blox Fruit", "C")
										wait(0.1)
										Useskills("Gun", "Z")
										Useskills("Gun", "X")
									end
								end
							until _G.Leviathan1 == false or not child:FindFirstChild("HumanoidRootPart") or not child.Parent or child.Health.Value <= 0
						end
					end
				end
			end
			if _G.FishBoat and CheckEnemiesBoat() then
				for _, child in pairs(workspace.Enemies:GetChildren()) do
					if child:FindFirstChild("Health") and child.Health.Value > 0 and child:FindFirstChild("VehicleSeat") then
						repeat
							task.wait()
							spawn(function()
								if child.Name == "FishBoat" then
									_tp(child.Engine.CFrame * CFrame.new(0, -50, -25))
								end
							end)
							if plr:DistanceFromCharacter(child.Engine.CFrame.Position) <= 150 then
								AitSeaSkill_Custom = child.Engine.CFrame
								MousePos = AitSeaSkill_Custom.Position
								if CheckF() then
									weaponSc("Blox Fruit")
									Useskills("Blox Fruit", "Z")
									Useskills("Blox Fruit", "X")
									Useskills("Blox Fruit", "C")
								else
									Useskills("Melee", "Z")
									Useskills("Melee", "X")
									Useskills("Melee", "C")
									wait(0.1)
									Useskills("Sword", "Z")
									Useskills("Sword", "X")
									wait(0.1)
									Useskills("Blox Fruit", "Z")
									Useskills("Blox Fruit", "X")
									Useskills("Blox Fruit", "C")
									wait(0.1)
									Useskills("Gun", "Z")
									Useskills("Gun", "X")
								end
							end
						until _G.FishBoat == false or not child:FindFirstChild("VehicleSeat") or child.Health.Value <= 0
					end
				end
			end
			if _G.PGB and CheckPirateGrandBrigade() then
				for _, child in pairs(workspace.Enemies:GetChildren()) do
					if child:FindFirstChild("Health") and child.Health.Value > 0 and child:FindFirstChild("VehicleSeat") then
						repeat
							task.wait()
							spawn(function()
								if child.Name == "PirateBrigade" then
									_tp(child.Engine.CFrame * CFrame.new(0, -30, -10))
								elseif child.Name == "PirateGrandBrigade" then
									_tp(child.Engine.CFrame * CFrame.new(0, -50, -50))
								end
							end)
							if plr:DistanceFromCharacter(child.Engine.CFrame.Position) <= 150 then
								AitSeaSkill_Custom = child.Engine.CFrame
								MousePos = AitSeaSkill_Custom.Position
								if CheckF() then
									weaponSc("Blox Fruit")
									Useskills("Blox Fruit", "Z")
									Useskills("Blox Fruit", "X")
									Useskills("Blox Fruit", "C")
								else
									Useskills("Melee", "Z")
									Useskills("Melee", "X")
									Useskills("Melee", "C")
									wait(0.1)
									Useskills("Sword", "Z")
									Useskills("Sword", "X")
									wait(0.1)
									Useskills("Blox Fruit", "Z")
									Useskills("Blox Fruit", "X")
									Useskills("Blox Fruit", "C")
									wait(0.1)
									Useskills("Gun", "Z")
									Useskills("Gun", "X")
								end
							end
						until _G.PGB == false or not child:FindFirstChild("VehicleSeat") or child.Health.Value <= 0
					end
				end
			end
		end)
	end
end)
GRP_SeaEvent_Kitsune_Island_Event = t15.SeaEvent:AddLeftGroupbox("Auto Kitsune Island Event")
do
	local v1159 = GRP_SeaEvent_Kitsune_Island_Event:AddLabel("")
	spawn(function()
		while wait(0.2) do
			if not workspace.Map:FindFirstChild("KitsuneIsland") then
				if not workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island") then
					v1159:SetText("Kitsune Island : False")
					continue
				end
			end
			v1159:SetText("Kitsune Island : True")
		end
	end)
end
GRP_SeaEvent_Kitsune_Island_Event:AddToggle("Auto_Find_Kitsune_Island", {
	Text = "Auto Find Kitsune Island",
	Default = false,
	Callback = function(p274)
		_G.AutofindKitIs = p274
	end
})
spawn(function()
	while wait() do
		if _G.AutofindKitIs then
			pcall(function()
				if workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island", true) then
					_tp(workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island").CFrame * CFrame.new(0, 500, 0))
				else
					local v1160 = CheckBoat()
					if v1160 then
						if plr.Character.Humanoid.Sit == false then
							_tp(v1160.VehicleSeat.CFrame * CFrame.new(0, 1, 0))
						else
							local cFrame = CFrame.new(-10000000, 31, 37016.25)
							while true do
								wait()
								if CheckEnemiesBoat() or CheckTerrorShark() or CheckPirateGrandBrigade() then
									_tp(CFrame.new(-10000000, 150, 37016.25))
								else
									_tp(CFrame.new(-10000000, 31, 37016.25))
								end
								if _G.AutofindKitIs and not ((cFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10) then
									if not (workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island") or plr.Character.Humanoid.Sit == false) then
										continue
									end
								end
								break
							end
							plr.Character.Humanoid.Sit = false
						end
					else
						local cFrame = CFrame.new(-16927.451, 9.086, 433.864)
						TeleportToTarget(cFrame)
						if (cFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
							replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat)
						end
					end
				end
			end)
		end
	end
end)
do
	GRP_SeaEvent_Kitsune_Island_Event:AddToggle("Auto_Teleport_to_Shrine_Actived", {
		Text = "Auto Teleport to Shrine Actived",
		Default = false,
		Callback = function(p275)
			_G.tweenShrine = p275
		end
	})
end
do
	spawn(function()
		while wait(0.1) do
			if _G.tweenShrine then
				pcall(function()
					local KitsuneIsland = workspace.Map:FindFirstChild("KitsuneIsland") or game.Workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island")
					local ShrineActive = KitsuneIsland:FindFirstChild("ShrineActive")
					if ShrineActive then
						local next_ = next
						local descendants, v1167 = ShrineActive:GetDescendants()
						for _, v1 in next_, descendants, v1167 do
							if v1:IsA("BasePart") then
								if v1.Name:find("NeonShrinePart") then
									replicated.Modules.Net:FindFirstChild("RE/TouchKitsuneStatue"):FireServer()
									while true do
										wait()
										_tp(v1.CFrame * CFrame.new(0, 2, 0))
										if _G.tweenShrine == false then
											break
										elseif not KitsuneIsland then
											break
										end
									end
								end
							end
						end
					else
						_tp(workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island").CFrame * CFrame.new(0, 500, 0))
					end
				end)
			end
		end
	end)
end
do
	GRP_SeaEvent_Kitsune_Island_Event:AddToggle("Auto_Collect_Azure_Ember", {
		Text = "Auto Collect Azure Ember",
		Default = false,
		Callback = function(p276)
			_G.Collect_Ember = p276
		end
	})
end
spawn(function()
	while wait(0.1) do
		if _G.Collect_Ember then
			pcall(function()
				if workspace:WaitForChild("AttachedAzureEmber") then
					notween(workspace:WaitForChild("EmberTemplate"):FindFirstChild("Part").CFrame)
				else
					if workspace:WaitForChild("EmberTemplate") then
						notween(workspace:WaitForChild("EmberTemplate"):FindFirstChild("Part").CFrame)
						return
					end
					_tp(workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island").CFrame * CFrame.new(0, 500, 0))
					replicated.Modules.Net["RF/KitsuneStatuePray"]:InvokeServer()
				end
			end)
		end
	end
end)
do
	GRP_SeaEvent_Kitsune_Island_Event:AddToggle("Auto_Trade_Azure_Ember", {
		Text = "Auto Trade Azure Ember",
		Default = false,
		Callback = function(p277)
			_G.Trade_Ember = p277
		end
	})
end
do
	spawn(function()
		while wait(0.1) do
			if _G.Trade_Ember then
				pcall(function()
					if workspace._WorldOrigin.Locations:FindFirstChild("Kitsune Island", true) then
						replicated.Modules.Net:FindFirstChild("RF/KitsuneStatuePray"):InvokeServer()
					end
				end)
			end
		end
	end)
end
GRP_SeaEvent_Kitsune_Island_Event:AddButton({
	Text = "Trade Items Azure",
	Func = function()
		if replicated.Modules and replicated.Modules.Net then
			local RFKitsuneStatuePray = replicated.Modules.Net:FindFirstChild("RF/KitsuneStatuePray")
			if RFKitsuneStatuePray then
				RFKitsuneStatuePray:InvokeServer()
			end
		end
	end
})
do
	GRP_SeaEvent_Kitsune_Island_Event:AddButton({
		Text = "Talk with kitsune statue",
		Func = function()
			if replicated.Modules and replicated.Modules.Net then
				local RETouchKitsuneStatue = replicated.Modules.Net:FindFirstChild("RE/TouchKitsuneStatue")
				if RETouchKitsuneStatue then
					RETouchKitsuneStatue:FireServer()
				end
			end
		end
	})
end
GRP_SeaEvent_Frozen_Dimension_Event = t15.SeaEvent:AddLeftGroupbox("Auto Frozen Dimension Event")
do
	local v1172 = GRP_SeaEvent_Frozen_Dimension_Event:AddLabel("")
	spawn(function()
		pcall(function()
			while wait(0.2) do
				if workspace._WorldOrigin.Locations:FindFirstChild("Frozen Dimension") then
					v1172:SetText("Frozen Dimension : True")
				else
					v1172:SetText("Frozen Dimension : False")
				end
			end
		end)
	end)
end
do
	local v1173 = GRP_SeaEvent_Frozen_Dimension_Event:AddLabel("")
	spawn(function()
		while wait(5) do
			pcall(function()
				local v1174 = string.match(replicated.Remotes.CommF_:InvokeServer("InfoLeviathan", "1"), "%d+")
				if v1174 then
					v1173:SetText("Spy Leviathan : " .. tostring(v1174))
					if tonumber(v1174) == 5 then
						v1173:SetText("Spy Leviathan : Already Done!!")
					end
				end
			end)
		end
	end)
end
GRP_SeaEvent_Frozen_Dimension_Event:AddButton({
	Text = "Buy Spy",
	Func = function()
		replicated.Remotes.CommF_:InvokeServer("InfoLeviathan", "2")
	end
})
GRP_SeaEvent_Frozen_Dimension_Event:AddToggle("Auto_Teleport_Frozen_Dimension", {
	Text = "Auto Teleport Frozen Dimension",
	Default = false,
	Callback = function(p278)
		_G.FrozenTP = p278
	end
})
spawn(function()
	while wait(0.1) do
		if _G.FrozenTP then
			pcall(function()
				if workspace.Map:FindFirstChild("LeviathanGate") then
					_tp(workspace.Map.LeviathanGate.CFrame)
					replicated:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("OpenLeviathanGate")
				end
			end)
		end
	end
end)
do
	GRP_SeaEvent_Frozen_Dimension_Event:AddToggle("Auto_Drive_To_Hydra_Island", {
		Text = "Auto Drive To Hydra Island",
		Default = false,
		Callback = function(p279)
			_G.SailBoat_Hydra = p279
		end
	})
end
spawn(function()
	while wait() do
		if _G.SailBoat_Hydra then
			pcall(function()
				local v1175 = CheckBoat()
				if v1175 then
					if plr.Character.Humanoid.Sit == false then
						_tp(v1175.VehicleSeat.CFrame * CFrame.new(0, 1, 0))
					else
						while true do
							wait()
							if CheckEnemiesBoat() or CheckPirateGrandBrigade() or CheckTerrorShark() then
								_tp(CFrame.new(5433, 150, 290))
							else
								_tp(CFrame.new(5433, 35, 290))
							end
							if _G.SailBoat_Hydra ~= false then
								if plr.Character:WaitForChild("Humanoid").Sit ~= false then
									continue
								end
							end
							break
						end
						plr.Character.Humanoid.Sit = false
					end
				else
					local cFrame = CFrame.new(-16927.451, 9.086, 433.864)
					TeleportToTarget(cFrame)
					if (cFrame.Position - plr.Character.HumanoidRootPart.Position).Magnitude <= 10 then
						replicated.Remotes.CommF_:InvokeServer("BuyBoat", _G.SelectedBoat)
					end
				end
			end)
		end
	end
end)
do
	GRP_SeaEvent_Frozen_Dimension_Event:AddToggle("Auto_Attack_Leviathan", {
		Text = "Auto Attack Leviathan",
		Default = false,
		Callback = function(p280)
			_G.Leviathan1 = p280
		end
	})
end
GRP_Esp_Esp = t15.Esp:AddLeftGroupbox("Player + Object ESP")
do
	isnil = function(p281)
		return p281 == nil
	end
end
local function v1177(p282)
	return math.floor(tonumber(p282) + 0.5)
end
Number = math.random(1, 1000000)
local LocalPlayer = game:GetService("Players").LocalPlayer
local ReplicatedStorage2 = game:GetService("ReplicatedStorage")
local Team = LocalPlayer.Team
EspPly = function()
	local children, v1182 = game.Players:GetChildren()
	for _, v1 in next, children, v1182 do
		pcall(function()
			if not isnil(v1.Character) then
				if PlayerEsp then
					local ok = isnil(v1.Character.Head)
					if not ok then
						ok = v1.Character.Head:FindFirstChild("NameEsp" .. Number)
					end
					if ok then
						if v1.Character.Head:FindFirstChild("NameEsp" .. Number) then
							v1.Character.Head["NameEsp" .. Number].TextLabel.Text = v1.Name .. " | " .. v1177((LocalPlayer.Character.Head.Position - v1.Character.Head.Position).Magnitude / 3) .. " M\nHealth : " .. v1177(v1.Character.Humanoid.Health * 100 / v1.Character.Humanoid.MaxHealth) .. "%"
						end
					else
						local BillboardGui = Instance.new("BillboardGui", v1.Character.Head)
						BillboardGui.Name = "NameEsp" .. Number
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = v1.Character.Head
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = Enum.Font.Code
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Text = v1.Name .. " \n" .. v1177((LocalPlayer.Character.Head.Position - v1.Character.Head.Position).Magnitude / 3) .. " M"
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						if v1.Team == Team then
							TextLabel.TextColor3 = Color3.new(0, 0, 254)
						else
							TextLabel.TextColor3 = Color3.new(255, 0, 0)
						end
					end
				elseif v1.Character.Head:FindFirstChild("NameEsp" .. Number) then
					v1.Character.Head:FindFirstChild("NameEsp" .. Number):Destroy()
				end
			end
		end)
	end
end
LocationEsp = function()
	local children, v1189 = workspace._WorldOrigin.Locations:GetChildren()
	for _, v1 in next, children, v1189 do
		pcall(function()
			if IslandESP then
				if v1.Name ~= "Sea" then
					if v1:FindFirstChild("NameEsp") then
						v1.NameEsp.TextLabel.Text = v1.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - v1.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", v1)
						BillboardGui.Name = "NameEsp"
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = v1
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = Enum.Font.Code
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(98, 252, 252)
						TextLabel.Text = v1.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - v1.Position).Magnitude / 3) .. " M"
					end
				end
			elseif v1:FindFirstChild("NameEsp") then
				v1:FindFirstChild("NameEsp"):Destroy()
			end
		end)
	end
end
DevEsp = function()
	local children, v1195 = workspace:GetChildren()
	for _, v1 in next, children, v1195 do
		pcall(function()
			if DevilFruitESP then
				if string.find(v1.Name, "Fruit") then
					if v1.Handle:FindFirstChild("NameEsp" .. Number) then
						v1.Handle["NameEsp" .. Number].TextLabel.Text = "[" .. v1.Name .. "]" .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - v1.Handle.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", v1.Handle)
						BillboardGui.Name = "NameEsp" .. Number
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = v1.Handle
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = Enum.Font.Code
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
						TextLabel.Text = v1.Name .. " \n" .. v1177((LocalPlayer.Character.Head.Position - v1.Handle.Position).Magnitude / 3) .. " M"
					end
				end
			elseif v1:FindFirstChild("Handle") then
				if v1.Handle:FindFirstChild("NameEsp" .. Number) then
					v1.Handle:FindFirstChild("NameEsp" .. Number):Destroy()
				end
			end
		end)
	end
end
flowerEsp = function()
	for _, child in pairs(workspace:GetChildren()) do
		pcall(function()
			if child.Name == "Flower2" or child.Name == "Flower1" then
				if FlowerESP then
					if child:FindFirstChild("NameEsp" .. Number) then
						child["NameEsp" .. Number].TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", child)
						BillboardGui.Name = "NameEsp" .. Number
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = child
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = Enum.Font.Code
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(88, 214, 252)
						if child.Name == "Flower1" then
							TextLabel.Text = "Blue Flower" .. " \n" .. v1177((LocalPlayer.Character.Head.Position - child.Position).Magnitude / 3) .. " M"
						elseif child.Name == "Flower2" then
							TextLabel.Text = "Red Flower" .. " \n" .. v1177((LocalPlayer.Character.Head.Position - child.Position).Magnitude / 3) .. " M"
						end
					end
				elseif child:FindFirstChild("NameEsp" .. Number) then
					child:FindFirstChild("NameEsp" .. Number):Destroy()
				end
			end
		end)
	end
end
EventIslandEsp = function()
	for _, child in pairs(workspace._WorldOrigin.Locations:GetChildren()) do
		pcall(function()
			if EspEventIsland then
				if child.Name == "Mirage Island" or child.Name == "Prehistoric Island" or child.Name == "Kitsune Island" then
					if child:FindFirstChild("NameEsp") then
						child.NameEsp.TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", child)
						BillboardGui.Name = "NameEsp"
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = child
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = "Code"
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(80, 245, 245)
						TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.Position).Magnitude / 3) .. " M"
					end
				end
			elseif child:FindFirstChild("NameEsp") then
				child:FindFirstChild("NameEsp"):Destroy()
			end
		end)
	end
end
gearEsp = function()
	local MysticIsland = workspace.Map:FindFirstChild("MysticIsland")
	for _, descendant in pairs(MysticIsland:GetDescendants()) do
		pcall(function()
			if ESPGear then
				if descendant.Name == "Part" and descendant.Material == Enum.Material.Neon then
					if descendant:FindFirstChild("NameEsp") then
						descendant.NameEsp.TextLabel.Text = "Gear" .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - descendant.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", descendant)
						BillboardGui.Name = "NameEsp"
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = descendant
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = "Code"
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(80, 245, 245)
						TextLabel.Text = "Gear" .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - descendant.Position).Magnitude / 3) .. " M"
					end
				end
			elseif descendant:FindFirstChild("NameEsp") then
				descendant:FindFirstChild("NameEsp"):Destroy()
			end
		end)
	end
end
AdvanFruitEsp = function()
	if advanEsp then
		for _, child in pairs(ReplicatedStorage2.NPCs:GetChildren()) do
			if child.Name == "Advanced Fruit Dealer" then
				if not workspace:FindFirstChild("Adv") then
					Adv = Instance.new("Part")
					Adv.Name = "Adv"
					Adv.Transparency = 1
					Adv.Size = Vector3.new(1, 1, 1)
					Adv.Anchored = true
					Adv.CanCollide = false
					Adv.Parent = workspace
					Adv.CFrame = child.HumanoidRootPart.CFrame
				elseif workspace:FindFirstChild("Adv") then
					if Adv:FindFirstChild("NameEsp") then
						Adv.NameEsp.TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.HumanoidRootPart.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", Adv)
						BillboardGui.Name = "NameEsp"
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = Adv
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = "Code"
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(80, 245, 245)
						TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.HumanoidRootPart.Position).Magnitude / 3) .. " M"
					end
				end
			end
		end
	elseif workspace:FindFirstChild("Adv") then
		workspace:FindFirstChild("Adv"):Destroy()
	end
end
HakiClorEsp = function()
	if ColorEsp then
		for _, child in pairs(ReplicatedStorage2.NPCs:GetChildren()) do
			if child.Name == "Barista Cousin" then
				if not workspace:FindFirstChild("Gay") then
					Gay = Instance.new("Part")
					Gay.Name = "Gay"
					Gay.Transparency = 1
					Gay.Size = Vector3.new(1, 1, 1)
					Gay.Anchored = true
					Gay.CanCollide = false
					Gay.Parent = workspace
					Gay.CFrame = child.HumanoidRootPart.CFrame
				elseif workspace:FindFirstChild("Gay") then
					if Gay:FindFirstChild("NameEsp") then
						Gay.NameEsp.TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.HumanoidRootPart.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", Gay)
						BillboardGui.Name = "NameEsp"
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = Gay
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = "Code"
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(80, 245, 245)
						TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.HumanoidRootPart.Position).Magnitude / 3) .. " M"
					end
				end
			end
		end
	elseif workspace:FindFirstChild("Gay") then
		workspace:FindFirstChild("Gay"):Destroy()
	end
end
LegenSword = function()
	if LegenS then
		for _, child in pairs(ReplicatedStorage2.NPCs:GetChildren()) do
			if child.Name == "Legendary Sword Dealer" then
				if not workspace:FindFirstChild("Lgd") then
					Lgd = Instance.new("Part")
					Lgd.Name = "Lgd"
					Lgd.Transparency = 1
					Lgd.Size = Vector3.new(1, 1, 1)
					Lgd.Anchored = true
					Lgd.CanCollide = false
					Lgd.Parent = workspace
					Lgd.CFrame = child.HumanoidRootPart.CFrame
				elseif workspace:FindFirstChild("Lgd") then
					if Lgd:FindFirstChild("NameEsp") then
						Lgd.NameEsp.TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.HumanoidRootPart.Position).Magnitude / 3) .. " M"
					else
						local BillboardGui = Instance.new("BillboardGui", Lgd)
						BillboardGui.Name = "NameEsp"
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.Size = UDim2.new(1, 200, 1, 30)
						BillboardGui.Adornee = Lgd
						BillboardGui.AlwaysOnTop = true
						local TextLabel = Instance.new("TextLabel", BillboardGui)
						TextLabel.Font = "Code"
						TextLabel.FontSize = "Size14"
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = "Top"
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(80, 245, 245)
						TextLabel.Text = child.Name .. "   \n" .. v1177((LocalPlayer.Character.Head.Position - child.HumanoidRootPart.Position).Magnitude / 3) .. " M"
					end
				end
			end
		end
	elseif workspace:FindFirstChild("Lgd") then
		workspace:FindFirstChild("Lgd"):Destroy()
	end
end
do
	ChestEsp = function()
		if ChestESP then
			local tagged = game:GetService("CollectionService"):GetTagged("_ChestTagged")
			for _, v1 in ipairs(tagged) do
				pcall(function()
					local Magnitude = (v1:GetPivot().Position - LocalPlayer.Character.Head.Position).Magnitude
					v1:GetFullName():gsub("[^%w_]", "_")
					local ChestEspAttachment = v1:FindFirstChild("ChestEspAttachment")
					if not ChestEspAttachment then
						local Attachment = Instance.new("Attachment")
						Attachment.Name = "ChestEspAttachment"
						Attachment.Parent = v1
						Attachment.Position = Vector3.new(0, 3, 0)
						local BillboardGui = Instance.new("BillboardGui")
						BillboardGui.Name = "NameEsp"
						BillboardGui.Size = UDim2.new(0, 200, 0, 30)
						BillboardGui.Adornee = Attachment
						BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
						BillboardGui.AlwaysOnTop = true
						BillboardGui.Parent = Attachment
						local TextLabel = Instance.new("TextLabel")
						TextLabel.Font = Enum.Font.Code
						TextLabel.TextSize = 14
						TextLabel.TextWrapped = true
						TextLabel.Size = UDim2.new(1, 0, 1, 0)
						TextLabel.TextYAlignment = Enum.TextYAlignment.Top
						TextLabel.BackgroundTransparency = 1
						TextLabel.TextStrokeTransparency = 0.5
						TextLabel.TextColor3 = Color3.fromRGB(80, 245, 245)
						TextLabel.Parent = BillboardGui
					end
					local NameEsp = ChestEspAttachment and ChestEspAttachment:FindFirstChild("NameEsp")
					if NameEsp then
						local v1234 = math.floor(Magnitude / 3)
						NameEsp.TextLabel.Text = string.format("[%s] %d M", v1.Name:gsub("Label", ""), v1234)
					end
				end)
			end
		else
			for _, v1 in ipairs(game:GetService("CollectionService"):GetTagged("_ChestTagged")) do
				local ChestEspAttachment = v1:FindFirstChild("ChestEspAttachment")
				if ChestEspAttachment then
					ChestEspAttachment:Destroy()
				end
			end
		end
	end
end
berriesEsp = function()
	if BerryEsp then
		local tagged = game:GetService("CollectionService"):GetTagged("BerryBush")
		for _, v1 in ipairs(tagged) do
			pcall(function()
				local Position = v1.Parent:GetPivot().Position
				for _, v2 in pairs(v1:GetAttributes()) do
					if v2 then
						local name = "BerryEspPart_" .. v2 .. "_" .. tostring(Position)
						local Part2 = workspace:FindFirstChild(name)
						if not Part2 then
							Part2 = Instance.new("Part")
							Part2.Name = name
							Part2.Transparency = 1
							Part2.Size = Vector3.new(1, 1, 1)
							Part2.Anchored = true
							Part2.CanCollide = false
							Part2.Parent = workspace
							Part2.CFrame = CFrame.new(Position)
						end
						if not Part2:FindFirstChild("NameEsp") then
							local BillboardGui = Instance.new("BillboardGui", Part2)
							BillboardGui.Name = "NameEsp"
							BillboardGui.ExtentsOffset = Vector3.new(0, 1, 0)
							BillboardGui.Size = UDim2.new(0, 200, 0, 30)
							BillboardGui.Adornee = Part2
							BillboardGui.AlwaysOnTop = true
							local TextLabel = Instance.new("TextLabel", BillboardGui)
							TextLabel.Font = Enum.Font.Code
							TextLabel.TextSize = 14
							TextLabel.TextWrapped = true
							TextLabel.Size = UDim2.new(1, 0, 1, 0)
							TextLabel.TextYAlignment = Enum.TextYAlignment.Top
							TextLabel.BackgroundTransparency = 1
							TextLabel.TextStrokeTransparency = 0.5
							TextLabel.TextColor3 = Color3.fromRGB(80, 245, 245)
						end
						local NameEsp = Part2:FindFirstChild("NameEsp")
						local v1249 = (LocalPlayer.Character.Head.Position - Position).Magnitude / 3
						if NameEsp then
							NameEsp.TextLabel.Text = "[" .. v2 .. "]" .. " " .. math.round(v1249) .. " M"
						end
					end
				end
			end)
		end
	else
		for _, child in ipairs(workspace:GetChildren()) do
			if child:IsA("Part") then
				if child.Name:match("BerryEspPart_.*") then
					child:Destroy()
				end
			end
		end
	end
end
do
	GRP_Esp_Esp:AddToggle("Esp_Berry", {
		Text = "Esp Berry",
		Default = false,
		Callback = function(p283)
			BerryEsp = p283
			if p283 then
				task.spawn(function()
					while BerryEsp do
						berriesEsp()
						task.wait(0.3)
					end
				end)
			else
				for _, child in ipairs(workspace:GetChildren()) do
					if child:IsA("Part") then
						if child.Name:match("BerryEspPart_.*") then
							child:Destroy()
						end
					end
				end
			end
		end
	})
end
GRP_Esp_Esp:AddToggle("Esp_Player", {
	Text = "Esp Player",
	Default = false,
	Callback = function(p284)
		PlayerEsp = p284
		if p284 then
			task.spawn(function()
				while PlayerEsp do
					EspPly()
					task.wait(0.3)
				end
			end)
		else
			local next_ = next
			local children, v1256 = game.Players:GetChildren()
			for _, v1 in next_, children, v1256 do
				pcall(function()
					if not (isnil(v1.Character) or isnil(v1.Character.Head)) then
						if v1.Character.Head:FindFirstChild("NameEsp" .. Number) then
							v1.Character.Head:FindFirstChild("NameEsp" .. Number):Destroy()
						end
					end
				end)
			end
		end
	end
})
GRP_Esp_Esp:AddToggle("Esp_Chest", {
	Text = "Esp Chest",
	Default = false,
	Callback = function(p285)
		ChestESP = p285
		if p285 then
			task.spawn(function()
				while ChestESP do
					ChestEsp()
					task.wait(0.3)
				end
			end)
		else
			for _, v1 in ipairs(game:GetService("CollectionService"):GetTagged("_ChestTagged")) do
				local ChestEspAttachment = v1:FindFirstChild("ChestEspAttachment")
				if ChestEspAttachment then
					ChestEspAttachment:Destroy()
				end
			end
		end
	end
})
GRP_Esp_Esp:AddToggle("Esp_Fruit", {
	Text = "Esp Fruit",
	Default = false,
	Callback = function(p286)
		DevilFruitESP = p286
		if p286 then
			task.spawn(function()
				while DevilFruitESP do
					DevEsp()
					task.wait(0.3)
				end
			end)
		else
			local next_ = next
			local children, v1264 = workspace:GetChildren()
			for _, v1 in next_, children, v1264 do
				pcall(function()
					if v1:FindFirstChild("Handle") then
						if v1.Handle:FindFirstChild("NameEsp" .. Number) then
							v1.Handle:FindFirstChild("NameEsp" .. Number):Destroy()
						end
					end
				end)
			end
		end
	end
})
GRP_Esp_Esp:AddToggle("Esp_Island", {
	Text = "Esp Island",
	Default = false,
	Callback = function(p287)
		IslandESP = p287
		if p287 then
			task.spawn(function()
				while IslandESP do
					LocationEsp()
					task.wait(0.3)
				end
			end)
		else
			local next_ = next
			local children, v1269 = workspace._WorldOrigin.Locations:GetChildren()
			for _, v1 in next_, children, v1269 do
				pcall(function()
					if v1:FindFirstChild("NameEsp") then
						v1:FindFirstChild("NameEsp"):Destroy()
					end
				end)
			end
		end
	end
})
do
	GRP_Esp_Esp:AddToggle("Esp_Flower", {
		Text = "Esp Flower",
		Default = false,
		Callback = function(p288)
			FlowerESP = p288
			if p288 then
				task.spawn(function()
					while FlowerESP do
						flowerEsp()
						task.wait(0.3)
					end
				end)
			else
				for _, child in pairs(workspace:GetChildren()) do
					pcall(function()
						if (child.Name == "Flower2" or child.Name == "Flower1") and child:FindFirstChild("NameEsp" .. Number) then
							child:FindFirstChild("NameEsp" .. Number):Destroy()
						end
					end)
				end
			end
		end
	})
end
do
	GRP_Esp_Esp:AddToggle("Esp_Legendary_Sword", {
		Text = "Esp Legendary Sword",
		Default = false,
		Callback = function(p289)
			LegenS = p289
			if p289 then
				task.spawn(function()
					while LegenS do
						LegenSword()
						task.wait(0.3)
					end
				end)
			elseif workspace:FindFirstChild("Lgd") then
				workspace:FindFirstChild("Lgd"):Destroy()
			end
		end
	})
end
do
	GRP_Esp_Esp:AddToggle("Esp_Haki_Color", {
		Text = "Esp Haki Color",
		Default = false,
		Callback = function(p290)
			ColorEsp = p290
			if p290 then
				task.spawn(function()
					while ColorEsp do
						HakiClorEsp()
						task.wait(0.3)
					end
				end)
			elseif workspace:FindFirstChild("Gay") then
				workspace:FindFirstChild("Gay"):Destroy()
			end
		end
	})
end
GRP_Esp_Esp:AddToggle("Esp_Gear", {
	Text = "Esp Gear",
	Default = false,
	Callback = function(p291)
		ESPGear = p291
		if p291 then
			task.spawn(function()
				while ESPGear do
					gearEsp()
					task.wait(0.3)
				end
			end)
		else
			local pairs_ = pairs
			local MysticIsland = workspace.Map:FindFirstChild("MysticIsland")
			for _, descendant in pairs_(MysticIsland:GetDescendants()) do
				pcall(function()
					if descendant:FindFirstChild("NameEsp") then
						descendant:FindFirstChild("NameEsp"):Destroy()
					end
				end)
			end
		end
	end
})
do
	GRP_Esp_Esp:AddToggle("Esp_SeaEvent_Island", {
		Text = "Esp SeaEvent Island",
		Default = false,
		Callback = function(p292)
			EspEventIsland = p292
			if p292 then
				task.spawn(function()
					while EspEventIsland do
						EventIslandEsp()
						task.wait(0.3)
					end
				end)
			else
				for _, child in pairs(workspace._WorldOrigin.Locations:GetChildren()) do
					pcall(function()
						if child:FindFirstChild("NameEsp") then
							child:FindFirstChild("NameEsp"):Destroy()
						end
					end)
				end
			end
		end
	})
end
do
	GRP_Esp_Esp:AddToggle("Esp_Advanced_Dealer", {
		Text = "Esp Advanced Dealer",
		Default = false,
		Callback = function(p293)
			advanEsp = p293
			if p293 then
				task.spawn(function()
					while advanEsp do
						AdvanFruitEsp()
						task.wait(0.3)
					end
				end)
			elseif workspace:FindFirstChild("Adv") then
				workspace:FindFirstChild("Adv"):Destroy()
			end
		end
	})
end
GRP_Raids_Fruits_Options = t15.Raids:AddLeftGroupbox("Auto Fruit Options")
do
	local function v1280(p294)
		local v1281 = tostring(p294)
		local v1282
		repeat
			v1281, v1282 = v1281:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		until v1282 == 0
		return v1281
	end
	local function v1283()
		local s18 = "Advance Fruit Stock\n"
		local ok, result = pcall(function()
			return game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("GetFruits", true)
		end)
		if ok and result then
			local v1287 = false
			for _, v1 in pairs(result) do
				if v1.OnSale then
					v1287 = true
					s18 ..= v1.Name .. " - $" .. v1280(v1.Price) .. "\n"
				end
			end
			if not v1287 then
				s18 ..= "- No fruit.\n"
			end
		else
			s18 ..= "- Error while retrieving data.\n"
		end
		local v1290 = s18 .. "\nNormal Fruit Stock\n"
		local ok2, result2 = pcall(function()
			return game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("GetFruits")
		end)
		if ok2 and result2 then
			local v1293 = false
			for _, v1 in pairs(result2) do
				if v1.OnSale then
					v1293 = true
					v1290 ..= v1.Name .. " - $" .. v1280(v1.Price) .. "\n"
				end
			end
			if not v1293 then
				v1290 ..= "- No fruit.\n"
			end
		else
			v1290 ..= "- Error while retrieving data.\n"
		end
		return v1290
	end
	local v1296 = GRP_Raids_Fruits_Options:AddLabel("Loading...")
	task.spawn(function()
		while task.wait(60) do
			pcall(function()
				v1296:SetText(v1283())
			end)
		end
	end)
	pcall(function()
		v1296:SetText(v1283())
	end)
end
do
	local BOX = "ZiolesGacha"
	local NPC_NAME = "Blox Fruit Gacha"
	local COOLDOWN = 2 * 60 * 60 + 60
	local RETRY = 45
	local SAVE = "TrigoHub_Gacha_" .. tostring(plr.UserId) .. ".txt"
	local nextRollAt, retryAt = 0, 0
	pcall(function()
		if type(isfile) == "function" and isfile(SAVE) then
			nextRollAt = tonumber(readfile(SAVE)) or 0
		end
	end)
	if nextRollAt > os.time() + COOLDOWN then
		nextRollAt = 0
	end
	local function save()
		pcall(function()
			if type(writefile) == "function" then
				writefile(SAVE, tostring(nextRollAt))
			end
		end)
	end
	local function say(msg)
		warn("[Trigo Gacha] " .. tostring(msg))
		pcall(function()
			lib:Notify({ Title = "Auto Gacha Fruit", Description = tostring(msg), Duration = 4 })
		end)
	end
	local function show(v)
		if type(v) == "table" then
			if v.ErrorMessage then
				return tostring(v.ErrorMessage)
			end
			local parts = {}
			for k, x in pairs(v) do
				parts[#parts + 1] = tostring(k) .. "=" .. tostring(x)
				if #parts >= 4 then
					break
				end
			end
			return "{" .. table.concat(parts, ", ") .. "}"
		end
		return tostring(v)
	end
	local function invoke(args)
		local net = replicated:FindFirstChild("Modules") and replicated.Modules:FindFirstChild("Net")
		local rf = net and net:FindFirstChild("RF/GachaNetworkRF")
		if not rf then
			return nil, "RF/GachaNetworkRF not found (game updated?)"
		end
		local res, done = nil, false
		task.spawn(function()
			res = table.pack(pcall(function()
				return rf:InvokeServer(args)
			end))
			done = true
		end)
		local t0 = os.clock()
		repeat
			task.wait(0.1)
		until done or os.clock() - t0 > 8
		if not done then
			return nil, "no reply from server"
		end
		if not res[1] then
			return nil, tostring(res[2])
		end
		return res[2], res[3]
	end
	local function check()
		return invoke({ SpokeNPC = NPC_NAME, Context = "Check", BoxName = BOX })
	end
	local function purchase()
		return invoke({ Context = "Purchase", BoxName = BOX })
	end
	local function countFruits()
		local n = 0
		for _, c in ipairs(plr.Backpack:GetChildren()) do
			if c:IsA("Tool") and c:FindFirstChild("EatRemote", true) then
				n = n + 1
			end
		end
		return n
	end
	local function findNpc()
		for _, folder in ipairs({ workspace:FindFirstChild("NPCs"), replicated:FindFirstChild("NPCs") }) do
			if folder then
				local n = folder:FindFirstChild(NPC_NAME)
				if n then
					return n
				end
			end
		end
	end
	local function goToNpc(timeout)
		local deadline = os.clock() + timeout
		while os.clock() < deadline and _G.Gacha_Auto do
			local npc = findNpc()
			local hrp = npc and (npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart)
			local myHrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp and myHrp then
				if (myHrp.Position - hrp.Position).Magnitude <= 12 then
					return true
				end
				pcall(_tp, hrp.CFrame * CFrame.new(0, 3, 4))
			end
			task.wait(0.1)
		end
		return false
	end
	local function attempt()
		local info, err = check()
		if type(info) ~= "table" then
			retryAt = os.time() + RETRY
			say("Check failed: " .. show(err or info))
			return
		end
		if not info.RequirementsMet then
			local cd = info.Cooldown
			if cd and cd.RequirementMet == false and tonumber(cd.TimeEnds) then
				nextRollAt = tonumber(cd.TimeEnds) + 5
				save()
				say("Gacha on cooldown, next roll in about " .. math.max(1, math.ceil((nextRollAt - os.time()) / 60)) .. " min")
				return
			end
			local why = "requirements not met"
			if info.Level and info.Level.RequirementMet == false then
				why = "level too low"
			elseif info.Price and info.Price.RequirementMet == false then
				why = "not enough " .. tostring(info.Price.DisplayName or "money")
			end
			retryAt = os.time() + 300
			say("Can't roll: " .. why)
			return
		end
		local before = countFruits()
		local ok, reply = purchase()
		if ok ~= true then
			say("Server refused from here, going to the gacha NPC...")
			if goToNpc(45) then
				task.wait(0.5)
				check()
				ok, reply = purchase()
			end
		end
		if ok == true then
			local after = check()
			local t = type(after) == "table" and after.Cooldown and tonumber(after.Cooldown.TimeEnds)
			if t and t > os.time() and t < os.time() + COOLDOWN + 600 then
				nextRollAt = t + 5
			else
				nextRollAt = os.time() + COOLDOWN
			end
			save()
			say("Rolled a fruit")
			local t0 = os.clock()
			repeat
				task.wait(0.5)
			until countFruits() > before or os.clock() - t0 > 10
			pcall(StoreNewFruits)
		else
			retryAt = os.time() + RETRY
			say("Roll refused: " .. show(reply or ok))
		end
	end
	local busy = false
	RandomFF = GRP_Raids_Fruits_Options:AddToggle("Auto_Gacha_Fruit", {
		Text = "Auto Gacha Fruit",
		Default = false,
		Callback = function(p295)
			_G.Gacha_Auto = p295
			if p295 then
				nextRollAt, retryAt = 0, 0
			end
		end
	})
	spawn(function()
		while wait(3) do
			if _G.Gacha_Auto and not busy and os.time() >= nextRollAt and os.time() >= retryAt then
				busy = true
				local ok, err = pcall(attempt)
				if not ok then
					retryAt = os.time() + RETRY
					say("Error: " .. tostring(err))
				end
				busy = false
			end
		end
	end)
end
do
	DropF = GRP_Raids_Fruits_Options:AddToggle("Auto_Drop_Fruit", {
		Text = "Auto Drop Fruit",
		Default = false,
		Callback = function(p296)
			_G.DropFruit = p296
		end
	})
end
do
	spawn(function()
		while wait(Sec) do
			if _G.DropFruit then
				pcall(function()
					DropFruits()
				end)
			end
		end
	end)
end
do
	local tried = setmetatable({}, { __mode = "k" })
	local storing = false
	local function storeOne(tool)
		if tried[tool] then
			return
		end
		local remote
		local t0 = os.clock()
		repeat
			remote = tool:FindFirstChild("EatRemote", true)
			if not remote then
				task.wait(0.2)
			end
		until remote or os.clock() - t0 > 2 or not tool.Parent
		if not remote or tool.Parent ~= plr.Backpack then
			return
		end
		tried[tool] = true
		while storing do
			task.wait(0.1)
		end
		storing = true
		pcall(function()
			replicated.Remotes.CommF_:InvokeServer("StoreFruit", remote.Parent:GetAttribute("OriginalName"), tool)
		end)
		storing = false
	end
	StoreNewFruits = function()
		for _, c in ipairs(plr.Backpack:GetChildren()) do
			if c:IsA("Tool") and c:FindFirstChild("EatRemote", true) then
				storeOne(c)
			end
		end
	end
	local conn
	local function hook(backpack)
		if conn then
			conn:Disconnect()
		end
		conn = backpack.ChildAdded:Connect(function(child)
			if _G.StoreF and child:IsA("Tool") then
				task.spawn(storeOne, child)
			end
		end)
	end
	hook(plr.Backpack)
	plr.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			hook(child)
		end
	end)
	StoredF = GRP_Raids_Fruits_Options:AddToggle("Auto_Store_Fruit", {
		Text = "Auto Store Fruit",
		Default = false,
		Callback = function(p297)
			_G.StoreF = p297
			if p297 then
				tried = setmetatable({}, { __mode = "k" })
				task.spawn(StoreNewFruits)
			end
		end
	})
end
TwF = GRP_Raids_Fruits_Options:AddToggle("Auto_Tween_to_Fruit", {
	Text = "Auto Tween to Fruit",
	Default = false,
	Callback = function(p298)
		_G.TwFruits = p298
	end
})
do
	spawn(function()
		while wait(Sec) do
			if _G.TwFruits and Pri.can("fruit") then
				pcall(function()
					local handle = Pri.findFruit()
					if handle then
						_tp(handle.CFrame)
					end
				end)
			end
		end
	end)
end
do
	GRP_Raids_Fruits_Options:AddDropdown("Select_Fruit_Shop", {
		Text = "Select Fruit Shop",
		Values = {
			"Rocket-Rocket",
			"Spin-Spin",
			"Blade-Blade",
			"Spring-Spring",
			"Bomb-Bomb",
			"Smoke-Smoke",
			"Spike-Spike",
			"Flame-Flame",
			"Ice-Ice",
			"Sand-Sand",
			"Dark-Dark",
			"Eagle-Eagle",
			"Diamond-Diamond",
			"Light-Light",
			"Rubber-Rubber",
			"Ghost-Ghost",
			"Magma-Magma",
			"Quake-Quake",
			"Buddha-Buddha",
			"Love-Love",
			"Creation-Creation",
			"Spider-Spider",
			"Sound-Sound",
			"Phoenix-Phoenix",
			"Portal-Portal",
			"Lightning-Lightning",
			"Pain-Pain",
			"Blizzard-Blizzard",
			"Gravity-Gravity",
			"T-Rex-T-Rex",
			"Mammoth-Mammoth",
			"Dough-Dough",
			"Shadow-Shadow",
			"Venom-Venom",
			"Gas-Gas",
			"Control-Control",
			"Spirit-Spirit",
			"Leopard-Leopard",
			"Yeti-Yeti",
			"Kitsune-Kitsune",
			"Dragon-Dragon"
		},
		Default = 1,
		Callback = function(p300)
			getgenv().SelectFruit = p300
		end
	})
end
GRP_Raids_Fruits_Options:AddToggle("Auto_Buy_Fruit_Shop", {
	Text = "Auto Buy Fruit Shop",
	Default = false,
	Callback = function(p301)
		getgenv().AutoBuyFruitSniper = p301
	end
})
do
	spawn(function()
		pcall(function()
			while wait() do
				if getgenv().AutoBuyFruitSniper then
					game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("GetFruits")
					game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("PurchaseRawFruit", getgenv().SelectFruit)
				end
			end
		end)
	end)
end
GRP_Raids_Dungeon_Event_Raiding = t15.Raids:AddLeftGroupbox("Auto Dungeon + Raids")
do
	Q = GRP_Raids_Dungeon_Event_Raiding:AddDropdown("Select_Chip", {
		Text = "Select Chip",
		Values = {
			"Flame",
			"Ice",
			"Quake",
			"Light",
			"Dark",
			"String",
			"Rumble",
			"Magma",
			"Human: Buddha",
			"Sand",
			"Bird: Phoenix",
			"Dough"
		},
		Default = 1,
		Callback = function(p302)
			_G.SelectChip = p302
		end
	})
end
Q = GRP_Raids_Dungeon_Event_Raiding:AddToggle("Auto_Select_Dungeon_Chip", {
	Text = "Auto Select Dungeon Chip",
	Default = false,
	Callback = function(p303)
		_G.AutoSelectDungeon = p303
	end
})
GRP_Raids_Dungeon_Event_Raiding:AddToggle("Get_Fruit_In_Inventory_Below_1M", {
	Text = "Get Fruit In Inventory Below 1M",
	Default = false,
	Callback = function(p304)
		getgenv().AutoGetFruit = p304
	end
})
do
	spawn(function()
		while wait() do
			pcall(function()
				if getgenv().AutoGetFruit then
					for _, v1 in ipairs({
						"Rocket-Rocket",
						"Spin-Spin",
						"Chop-Chop",
						"Spring-Spring",
						"Bomb-Bomb",
						"Smoke-Smoke",
						"Spike-Spike",
						"Flame-Flame",
						"Falcon-Falcon",
						"Ice-Ice",
						"Sand-Sand",
						"Dark-Dark",
						"Ghost-Ghost",
						"Diamond-Diamond",
						"Light-Light",
						"Rubber-Rubber",
						"Barrier-Barrier"
					}) do
						game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(unpack({
							"LoadFruit",
							v1
						}))
					end
				end
			end)
		end
	end)
end
GRP_Raids_Dungeon_Event_Raiding:AddButton({
	Text = "Buy Ticket",
	Func = function()
		pcall(function()
			game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("RaidsNpc", "Select", _G.SelectChip)
		end)
	end
})
do
	local startingRaid = false
	local function raidTimerVisible()
		local ok, vis = pcall(function()
			return LocalPlayer.PlayerGui.Main.TopHUDList.RaidTimer.Visible
		end)
		return ok and vis == true
	end
	GRP_Raids_Dungeon_Event_Raiding:AddButton({
		Text = "Start Raid",
		Func = function()
			if startingRaid then
				return
			end
			startingRaid = true
			task.spawn(function()
				-- "Auto_StartRaid" is a tween flag; keep it on while flying so the tween is not cancelled
				_G.Auto_StartRaid = true
				pcall(function()
					if raidTimerVisible() then
						return
					end
					if not GetBP("Special Microchip") then
						pcall(function()
							game:GetService("StarterGui"):SetCore("SendNotification", {
								Title = "Start Raid",
								Text = "You need a ticket first (Buy Ticket).",
								Duration = 3
							})
						end)
						return
					end
					local pos, getButton
					if World2 then
						pos = CFrame.new(-6438.73535, 250.645355, -4501.50684)
						getButton = function()
							return workspace.Map.CircleIsland.RaidSummon2.Button.Main
						end
					elseif World3 then
						pos = CFrame.new(-5046, 314, -2960)
						getButton = function()
							return workspace.Map["Boat Castle"].RaidSummon2.Button.Main
						end
					else
						return
					end
					for _ = 1, 3 do
						local t0 = os.clock()
						repeat
							_tp(pos)
							task.wait(0.2)
							local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						until (hrp and (hrp.Position - pos.Position).Magnitude < 25) or os.clock() - t0 > 30
						task.wait(World3 and 1.5 or 0.3)
						pcall(function()
							local Main = getButton()
							if Main and Main:FindFirstChild("ClickDetector") then
								fireclickdetector(Main.ClickDetector)
							end
						end)
						task.wait(2)
						if raidTimerVisible() then
							break
						end
					end
				end)
				_G.Auto_StartRaid = false
				startingRaid = false
			end)
		end
	})
end
Raiding = GRP_Raids_Dungeon_Event_Raiding:AddToggle("Auto_Raid", {
	Text = "Auto Raid",
	Default = false,
	Callback = function(p307)
		_G.Raiding = p307
	end
})
spawn(function()
	local Locations = workspace._WorldOrigin.Locations
	local t46 = {
		"Island 1",
		"Island 2",
		"Island 3",
		"Island 4",
		"Island 5"
	}
	local AURA_FROM = 4
	local EMPTY_WAIT = 4
	local v1308
	local auraOn = false
	local emptySince
	local function centerCF(island)
		return island.CFrame * CFrame.new(0, 45, 0)
	end
	local travel
	local function goTo(name, cf)
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local dist = hrp and (hrp.Position - cf.Position).Magnitude or 500
		travel = {
			name = name,
			cf = cf,
			t = os.clock(),
			timeout = dist / (getgenv().TweenSpeedFar or 150) + 6
		}
		_tp(cf)
	end
	while task.wait(0.3) do
		if _G.Raiding and LocalPlayer.PlayerGui.Main.TopHUDList.RaidTimer.Visible then
			local Character = LocalPlayer.Character
			if Character then
				local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
				local Humanoid = Character:FindFirstChildOfClass("Humanoid")
				if HumanoidRootPart and Humanoid and not (Humanoid.Health <= 0) and not (Humanoid.Sit or Humanoid.PlatformStand or not not HumanoidRootPart.Anchored) then
					if travel then
						local arrived = (HumanoidRootPart.Position - travel.cf.Position).Magnitude <= 25
						if not arrived and os.clock() - travel.t < travel.timeout then
							_tp(travel.cf)
							continue
						end
						v1308 = travel.name
						travel = nil
						emptySince = nil
					end
					local n9 = 999999
					for _, v1 in ipairs(t46) do
						local v1315 = Locations:FindFirstChild(v1)
						if v1315 then
							local Magnitude = (HumanoidRootPart.Position - v1315.Position).Magnitude
							if Magnitude < n9 then
								n9 = Magnitude
								v1308 = v1
							end
						end
					end
					if v1308 then
						local v1317 = Locations:FindFirstChild(v1308)
						local idx = table.find(t46, v1308)
						if v1317 and idx then
							if idx >= AURA_FROM then
								if auraOn == false then
									auraOn = true
									emptySince = nil
								end
								if (HumanoidRootPart.Position - v1317.Position).Magnitude > 60 or math.abs(HumanoidRootPart.Position.Y - (v1317.Position.Y + 45)) > 40 then
									_tp(centerCF(v1317))
								end
								local found = false
								pcall(function()
									if sethiddenproperty then
										sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
									end
									for _, child in ipairs(workspace.Enemies:GetChildren()) do
										local Humanoid2 = child:FindFirstChild("Humanoid")
										local HumanoidRootPart2 = child:FindFirstChild("HumanoidRootPart")
										if Humanoid2 and HumanoidRootPart2 and Humanoid2.Health > 0 and (HumanoidRootPart2.Position - v1317.Position).Magnitude < 450 then
											found = true
											Humanoid2.Health = 0
											HumanoidRootPart2.CanCollide = false
											child:BreakJoints()
										end
									end
								end)
								if found then
									emptySince = nil
								else
									emptySince = emptySince or os.clock()
									if os.clock() - emptySince >= EMPTY_WAIT then
										auraOn = false
										emptySince = nil
										local nextName = t46[idx + 1]
										local nextIsland = nextName and Locations:FindFirstChild(nextName)
										if nextIsland then
											goTo(nextName, centerCF(nextIsland))
											v1308 = nextName
											auraOn = true
										end
									end
								end
							else
								auraOn = false
								emptySince = nil
								local v1318 = false
								for _, child in ipairs(workspace.Enemies:GetChildren()) do
									local Humanoid2 = child:FindFirstChild("Humanoid")
									local HumanoidRootPart2 = child:FindFirstChild("HumanoidRootPart")
									if Humanoid2 and HumanoidRootPart2 and Humanoid2.Health > 0 and (HumanoidRootPart2.Position - v1317.Position).Magnitude < 450 then
										v1318 = true
										while true do
											task.wait()
											t9.Kill(child, _G.Raiding)
											if _G.Raiding then
												if not child.Parent or Humanoid2.Health <= 0 then
													break
												end
											else
												break
											end
										end
									end
								end
								if not v1318 then
									local nextName = t46[idx + 1]
									local nextIsland = nextName and Locations:FindFirstChild(nextName)
									if nextIsland then
										if idx + 1 >= AURA_FROM then
											goTo(nextName, centerCF(nextIsland))
										else
											goTo(nextName, nextIsland.CFrame * CFrame.new(0, 45, 120))
										end
										v1308 = nextName
									end
								end
							end
						end
					end
				end
			end
		else
			auraOn = false
			emptySince = nil
			travel = nil
		end
	end
end)
GRP_Raids_Dungeon_Event_Raiding:AddToggle("Auto_Awakening", {
	Text = "Auto Awakening",
	Default = false,
	Callback = function(p308)
		_G.Auto_Awakener = p308
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.Auto_Awakener then
				ReplicatedStorage2.Remotes.CommF_:InvokeServer("Awakener", "Check")
				ReplicatedStorage2.Remotes.CommF_:InvokeServer("Awakener", "Awaken")
			end
		end)
	end
end)
GRP_Raids_Dungeon_Event_Raiding:AddToggle("Auto_Teleport_To_Lab", {
	Text = "Auto Teleport To Lab",
	Default = false,
	Callback = function(p309)
		_G.TpLab = p309
		while _G.TpLab do
			wait()
			if _G.TpLab then
				if World2 and _G.TpLab then
					_tp(CFrame.new(-6438.73535, 250.645355, -4501.50684))
				elseif World3 and _G.TpLab then
					_tp(CFrame.lookAt(Vector3.new(-5046, 314, -2960), Vector3.new(-5055, 314, -2957)))
				end
			end
		end
	end
})
GRP_Raids_Items_Law_Order_Sword = t15.Raids:AddLeftGroupbox("Auto Get Law + Order Swords")
GRP_Raids_Items_Law_Order_Sword:AddButton({
	Text = "Buy Microchip Law",
	Func = function()
	end
})
do
	GRP_Raids_Items_Law_Order_Sword:AddButton({
		Text = "Start Law Raids",
		Func = function()
		end
	})
end
GRP_Raids_Items_Law_Order_Sword:AddToggle("Auto_Buy_Microchip_Law", {
	Text = "Auto Buy Microchip Law",
	Default = false,
	Callback = function(p310)
		_G.AutoLawKak = p310
	end
})
do
	spawn(function()
		while task.wait(1) do
			if getgenv().AutoBuyMicrochipLaw then
				pcall(function()
					game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BlackbeardReward", "Microchip", "2")
				end)
			end
		end
	end)
end
GRP_Raids_Items_Law_Order_Sword:AddToggle("Auto_Start_Law_Raids", {
	Text = "Auto Start Law Raids",
	Default = false,
	Callback = function(p311)
		getgenv().AutoStartLawRaids = p311
	end
})
do
	spawn(function()
		while task.wait(1) do
			if getgenv().AutoStartLawRaids then
				pcall(function()
					fireclickdetector(workspace.Map.CircleIsland.RaidSummon.Button.Main.ClickDetector)
				end)
			end
		end
	end)
end
GRP_Raids_Items_Law_Order_Sword:AddToggle("Auto_Kill_Law", {
	Text = "Auto Kill Law",
	Default = false,
	Callback = function(p312)
		_G.AutoLawKak = p312
	end
})
do
	spawn(function()
		while wait(Sec) do
			if _G.AutoLawKak then
				pcall(function()
					local Order = GetConnectionEnemies("Order")
					if Order then
						while true do
							task.wait()
							t9.Kill(Order, _G.AutoLawKak)
							if _G.AutoLawKak == false then
								break
							elseif not Order.Parent or Order.Humanoid.Health <= 0 then
								break
							end
						end
					else
						_tp(CFrame.new(-6217.2021484375, 28.047645568848, -5053.1357421875))
					end
				end)
			end
		end
	end)
end
local LocalPlayer2 = game.Players.LocalPlayer
GRP_Travel_Travel_Worlds = t15.Travel:AddLeftGroupbox("Travel Between Seas")
do
	GRP_Travel_Travel_Worlds:AddButton({
		Text = "Travel East Blue (World 1)",
		Func = function()
		end
	})
end
do
	GRP_Travel_Travel_Worlds:AddButton({
		Text = "Travel Dressrosa (World 2)",
		Func = function()
		end
	})
end
do
	GRP_Travel_Travel_Worlds:AddButton({
		Text = "Travel Zou (World 3)",
		Func = function()
		end
	})
end
GRP_Travel_Travel_Island = t15.Travel:AddLeftGroupbox("Travel to Islands")
Location = {}
for _, child in pairs(workspace._WorldOrigin.Locations:GetChildren()) do
	table.insert(Location, child.Name)
end
do
	Travelllll = GRP_Travel_Travel_Island:AddDropdown("Select_Travelling", {
		Text = "Select Travelling",
		Values = Location,
		Default = 1,
		Callback = function(p339)
			_G.Island = p339
		end
	})
end
do
	GoIsland = GRP_Travel_Travel_Island:AddToggle("Auto_Travel", {
		Text = "Auto Travel",
		Default = false,
		Callback = function(p340)
			_G.Teleport = p340
			if p340 then
				for _, child in pairs(workspace._WorldOrigin.Locations:GetChildren()) do
					if child.Name == _G.Island then
						while true do
							wait()
							_tp(child.CFrame * CFrame.new(0, 30, 0))
							if _G.Teleport then
								if Root.CFrame == child.CFrame then
									break
								end
							else
								break
							end
						end
					end
				end
			end
		end
	})
end
GRP_Travel_Travel_Portal = t15.Travel:AddLeftGroupbox("Travel via Portals")
if World1 then
	Location_Portal = {
		"Sky",
		"UnderWater"
	}
elseif World2 then
	Location_Portal = {
		"SwanRoom",
		"Cursed Ship"
	}
elseif World3 then
	Location_Portal = {
		"Castle On The Sea",
		"Mansion Cafe",
		"Hydra Teleport",
		"Canvendish Room",
		"Temple of Time"
	}
end
PortalTP = GRP_Travel_Travel_Portal:AddDropdown("Select_Portal", {
	Text = "Select Portal",
	Values = Location_Portal,
	Default = 1,
	Callback = function(p341)
		_G.Island_PT = p341
	end
})
do
	GRP_Travel_Travel_Portal:AddButton({
		Text = "requestEntrance",
		Func = function()
		end
	})
end
local function ShopDropdown(group, title, items, buyText)
	local names, map = {}, {}
	for _, it in ipairs(items) do
		names[#names + 1] = it[1]
		map[it[1]] = it[2]
	end
	local chosen = names[1]
	group:AddDropdown("Shop_" .. title, {
		Text = "Select " .. title,
		Values = names,
		Default = names[1],
		Callback = function(v)
			chosen = v
		end
	})
	group:AddButton({
		Text = buyText,
		Func = function()
			local fn = map[chosen]
			if fn then
				fn()
			end
		end
	})
end
local function CommF(...)
	return ReplicatedStorage2.Remotes.CommF_:InvokeServer(...)
end
local function BuyItem(name)
	return function() CommF("BuyItem", name) end
end
local function BuyCall(...)
	local args = table.pack(...)
	return function() CommF(table.unpack(args, 1, args.n)) end
end
GRP_Shop_Shop_Options = t15.Shop:AddLeftGroupbox("Auto Shop")
ShopDropdown(GRP_Shop_Shop_Options, "Ability", {
	{ "Buso", BuyCall("BuyHaki", "Buso") },
	{ "Geppo", BuyCall("BuyHaki", "Geppo") },
	{ "Soru", BuyCall("BuyHaki", "Soru") },
	{ "Ken", BuyCall("KenTalk", "Buy") },
}, "Buy Selected Ability")
GRP_Shop_Fighting_Style = t15.Shop:AddLeftGroupbox("Auto Buy Fighting Styles")
ShopDropdown(GRP_Shop_Fighting_Style, "Fighting Style", {
	{ "Black Leg", BuyCall("BuyBlackLeg") },
	{ "Electro", BuyCall("BuyElectro") },
	{ "Fishman Karate", BuyCall("BuyFishmanKarate") },
	{ "Dragon Claw", BuyCall("BlackbeardReward", "DragonClaw", "2") },
	{ "Superhuman", BuyCall("BuySuperhuman") },
	{ "Death Step", BuyCall("BuyDeathStep") },
	{ "Sharkman Karate", BuyCall("BuySharkmanKarate") },
	{ "Electric Claw", BuyCall("BuyElectricClaw") },
	{ "Dragon Talon", BuyCall("BuyDragonTalon") },
	{ "Godhuman", BuyCall("BuyGodhuman") },
	{ "Sanguine Art", BuyCall("BuySanguineArt") },
}, "Buy Selected Fighting Style")
GRP_Shop_Accessory = t15.Shop:AddLeftGroupbox("Auto Buy Accessories")
ShopDropdown(GRP_Shop_Accessory, "Accessory", {
	{ "Tomoe Ring", BuyItem("Tomoe Ring") },
	{ "Black Cape", BuyItem("Black Cape") },
	{ "Swordsman Hat", BuyItem("Swordsman Hat") },
	{ "Bizarre Rifle", BuyCall("Ectoplasm", "Buy", 1) },
	{ "Ghoul Mask", BuyCall("Ectoplasm", "Buy", 2) },
}, "Buy Selected Accessory")
GRP_Shop_Weapon_World1 = t15.Shop:AddLeftGroupbox("Auto Buy Weapons (Sea 1)")
ShopDropdown(GRP_Shop_Weapon_World1, "Shop Weapon", {
	{ "Cutlass", BuyItem("Cutlass") },
	{ "Katana", BuyItem("Katana") },
	{ "Iron Mace", BuyItem("Iron Mace") },
	{ "Duel Katana", BuyItem("Duel Katana") },
	{ "Triple Katana", BuyItem("Triple Katana") },
	{ "Pipe", BuyItem("Pipe") },
	{ "Dual-Headed Blade", BuyItem("Dual-Headed Blade") },
	{ "Bisento", BuyItem("Bisento") },
	{ "Soul Cane", BuyItem("Soul Cane") },
	{ "Slingshot", BuyItem("Slingshot") },
	{ "Musket", BuyItem("Musket") },
	{ "Dual Flintlock", BuyItem("Dual Flintlock") },
	{ "Flintlock", BuyItem("Flintlock") },
	{ "Refined Flintlock", BuyItem("Refined Flintlock") },
	{ "Cannon", BuyItem("Cannon") },
	{ "Kabucha", BuyCall("BlackbeardReward", "Slingshot", "2") },
}, "Buy Selected Weapon")
GRP_Shop_Fragments_shop = t15.Shop:AddLeftGroupbox("Auto Buy Fragment Shop")
ShopDropdown(GRP_Shop_Fragments_shop, "Fragment Item", {
	{ "Refund Stats", BuyCall("BlackbeardReward", "Refund", "2") },
	{ "Reroll Race", BuyCall("BlackbeardReward", "Reroll", "2") },
	{ "Ghoul Race", BuyCall("Ectoplasm", " Change", 4) },
	{ "Cyborg Race (2.5k)", BuyCall("CyborgTrainer", " Buy") },
	{ "Draco Race", function()
		task.spawn(function()
			_tp(CFrame.new(5814.42724609375, 1208.3267822265625, 884.57855224609375))
			local vector3 = Vector3.new(5814.42724609375, 1208.3267822265625, 884.57855224609375)
			while true do
				task.wait()
				if not LocalPlayer2.Character then
					continue
				end
				if LocalPlayer2.Character.HumanoidRootPart and (LocalPlayer2.Character.HumanoidRootPart.Position - vector3).Magnitude < 1 then
					break
				end
			end
			ReplicatedStorage2.Modules.Net:FindFirstChild("RF/InteractDragonQuest"):InvokeServer(unpack({ {
				NPC = "Dragon Wizard",
				Command = "DragonRace"
			} }))
		end)
	end },
}, "Buy Selected Fragment Item")
GRP_Misc_Server_Function = t15.Misc:AddLeftGroupbox("Server Functions")
GRP_Misc_Server_Function:AddButton({
	Text = "Redeem All Codes",
	Func = function()
		local t49 = {
			"LIGHTNINGABUSE",
			"1LOSTADMIN",
			"ADMINFIGHT",
			"GIFTING_HOURS",
			"NOMOREHACK",
			"BANEXPLOIT",
			"WildDares",
			"BossBuild",
			"GetPranked",
			"EARN_FRUITS",
			"SUB2GAMERROBOT_RESET1",
			"KITT_RESET",
			"Bignews",
			"CHANDLER",
			"Fudd10",
			"fudd10_v2",
			"Sub2UncleKizaru",
			"FIGHT4FRUIT",
			"kittgaming",
			"TRIPLEABUSE",
			"Sub2CaptainMaui",
			"Sub2Fer999",
			"Enyu_is_Pro",
			"Magicbus",
			"JCWK",
			"Starcodeheo",
			"Bluxxy",
			"SUB2GAMERROBOT_EXP1",
			"Sub2NoobMaster123",
			"Sub2Daigrock",
			"Axiore",
			"TantaiGaming",
			"StrawHatMaine",
			"Sub2OfficialNoobie",
			"TheGreatAce",
			"JULYUPDATE_RESET",
			"ADMINHACKED",
			"SEATROLLING",
			"24NOADMIN",
			"ADMIN_TROLL",
			"NEWTROLL",
			"SECRET_ADMIN",
			"staffbattle",
			"NOEXPLOIT",
			"NOOB2ADMIN",
			"CODESLIDE",
			"fruitconcepts",
			"krazydares"
		}
		local Redeem = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):FindFirstChild("Redeem")
		if not Redeem then
			return
		end
		for _, v1 in ipairs(t49) do
			task.wait(0)
			pcall(function()
				if Redeem.InvokeServer then
					Redeem:InvokeServer(v1)
				else
					Redeem:FireServer(v1)
				end
			end)
		end
	end
})
GRP_Misc_Server_Function:AddButton({
	Text = "Rejoin Server",
	Func = function()
		game:GetService("TeleportService"):Teleport(game.PlaceId, game.Players.LocalPlayer)
	end
})
GRP_Misc_Server_Function:AddButton({
	Text = "Hop Server",
	Func = function()
		task.spawn(function()
			local HttpService = game:GetService("HttpService")
			local TeleportService_ = game:GetService("TeleportService")
			local Players2 = game:GetService("Players")
			local ok, result = pcall(function()
				local response = game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
				return HttpService:JSONDecode(response).data
			end)
			if ok and result then
				local id
				for _, v1 in pairs(result) do
					if v1.playing < v1.maxPlayers then
						id = v1.id
					end
				end
				if id then
					pcall(function()
						TeleportService_:TeleportToPlaceInstance(game.PlaceId, id, Players2.LocalPlayer)
					end)
				end
			end
		end)
	end
})
local ReplicatedStorage3 = game:GetService("ReplicatedStorage")
do
	GRP_Misc_Server_Function:AddInput("Input_Job_Id", {
		Text = "Input Job Id",
		Default = "",
		Placeholder = "Job ID",
		Callback = function(p347)
			_G.Rechat = p347
		end
	})
end
GRP_Misc_Server_Function:AddButton({
	Text = "Teleport [Job ID]",
	Func = function()
		if _G.Rechat and _G.Rechat ~= "" then
			game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, _G.Rechat, LocalPlayer2)
		end
	end
})
do
	GRP_Misc_Server_Function:AddButton({
		Text = "Copy JobID",
		Func = function()
			setclipboard(tostring(game.JobId))
		end
	})
end
GRP_Misc_Player_Gui_Others = t15.Misc:AddLeftGroupbox("Player GUI + Other Toggles")
GRP_Misc_Player_Gui_Others:AddButton({
	Text = "Open Awakenings Expert",
	Func = function()
		LocalPlayer2.PlayerGui.Main.AwakeningToggler.Visible = true
	end
})
GRP_Misc_Player_Gui_Others:AddButton({
	Text = "Open Title Selection",
	Func = function()
		ReplicatedStorage3.Remotes.CommF_:InvokeServer("getTitles", true)
		LocalPlayer2.PlayerGui.Main.Titles.Visible = true
	end
})
DisbleChat = GRP_Misc_Player_Gui_Others:AddToggle("Disable_Chat_GUI", {
	Text = "Disable Chat GUI",
	Default = false,
	Callback = function(p348)
		_G.Rechat = p348
		if _G.Rechat == true then
			game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
		elseif _G.Rechat == false then
			game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
		end
	end
})
do
	DisbleLeaderB = GRP_Misc_Player_Gui_Others:AddToggle("Disable_Leader_Board_GUI", {
		Text = "Disable Leader Board GUI",
		Default = false,
		Callback = function(p349)
			ReLeader = p349
			if ReLeader == true then
				game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			elseif ReLeader == false then
				game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
			end
		end
	})
end
GRP_Misc_Player_Gui_Others:AddButton({
	Text = "Set Pirate Team",
	Func = function()
		ReplicatedStorage3.Remotes.CommF_:InvokeServer("SetTeam", "Pirates")
	end
})
do
	GRP_Misc_Player_Gui_Others:AddButton({
		Text = "Set Marine Team",
		Func = function()
			ReplicatedStorage3.Remotes.CommF_:InvokeServer("SetTeam", "Marines")
		end
	})
end
UnPortal = GRP_Misc_Player_Gui_Others:AddToggle("Unlock_All_Portals", {
	Text = "Unlock All Portals",
	Default = false,
	Callback = function(p350)
		_G.PortalUnLock = p350
	end
})
spawn(function()
	while wait(Sec) do
		pcall(function()
			if _G.PortalUnLock then
				if t9.Pos(CstlePos_Miti, 8) then
					ReplicatedStorage3.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(-12471.169921875, 374.94024658203, -7551.677734375))
				elseif t9.Pos(Man3Pos_Miti, 8) then
					ReplicatedStorage3.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(-5072.08984375, 314.5412902832, -3151.1098632812))
				elseif t9.Pos(HydraPos_Miti, 8) then
					ReplicatedStorage3.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(5748.7587890625, 610.44982910156, -267.81704711914))
				elseif t9.Pos(HydratoCastle, 8) then
					ReplicatedStorage3.Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(-5072.08984375, 314.5412902832, -3151.1098632812))
				end
			end
		end)
	end
end)
GRP_Misc_Graphics_Haki_Stats = t15.Misc:AddLeftGroupbox("Graphics + Haki Stage Settings")
GRP_Misc_Graphics_Haki_Stats:AddButton({
	Text = "Remove Sky Fog",
	Func = function()
		for _, child in pairs(game.Lighting:GetChildren()) do
			if child.Name == "Sky" or child.Name == "LightingLayers" or child.Name == "SeaTerrorCC" or child.Name == "FantasySky" then
				child:Destroy()
			end
		end
	end
})
GRP_Misc_Configure_God = t15.Misc:AddLeftGroupbox("God Mode / Visual Settings")
GRP_Misc_Configure_God:AddButton({
	Text = "Rain Fruits (Client)",
	Func = function()
		if ReplicatedStorage3:FindFirstChild("Assets") then
			if ReplicatedStorage3.Assets:FindFirstChild("Models") then
				local children = ReplicatedStorage3.Assets.Models:GetChildren()
				for _, child in pairs(children) do
					if child:IsA("Model") and child.Name ~= "IceSpikes4" then
						local clone = child:Clone()
						clone.Parent = workspace
						if clone:FindFirstChild("Float") then
							clone.Float:Destroy()
						end
						clone:SetPrimaryPartCFrame(CFrame.new(LocalPlayer2.Character.HumanoidRootPart.Position + Vector3.new(math.random(-50, 50), 100, math.random(-50, 50))))
					end
				end
			end
		end
	end
})
walkWater = GRP_Misc_Configure_God:AddToggle("Turn_on_Walk_on_Water", {
	Text = "Turn on Walk on Water",
	Default = true,
	Callback = function(p356)
		_G.WalkWater_Part = p356
		if _G.WalkWater_Part then
			game:GetService("Workspace").Map["WaterBase-Plane"].Size = Vector3.new(1000, 112, 1000)
		else
			game:GetService("Workspace").Map["WaterBase-Plane"].Size = Vector3.new(1000, 80, 1000)
		end
	end
})
do
	iceWalk = GRP_Misc_Configure_God:AddToggle("Turn_on_Ice_Walk", {
		Text = "Turn on Ice Walk",
		Default = false,
		Callback = function(p357)
			_G.WalkWater = p357
		end
	})
end
do
	spawn(function()
		while task.wait() do
			if _G.WalkWater then
				pcall(function()
					if LocalPlayer2.Character then
						if LocalPlayer2.Character:FindFirstChild("LeftFoot") then
							local clone = ReplicatedStorage3.Assets.Models.IceSpikes4:Clone()
							clone.Parent = workspace
							clone.Size = Vector3.new(3 + math.random(10, 12), 1.7, 3 + math.random(10, 12))
							clone.Color = Color3.fromRGB(128, 187, 219)
							clone.CFrame = CFrame.new(LocalPlayer2.Character.Head.Position.X, -3.8, LocalPlayer2.Character.Head.Position.Z) * CFrame.Angles((math.random() - 0.5) * 0.06, math.random() * 7, (math.random() - 0.5) * 0.07)
							local t50 = {
								Size = Vector3.new(0, 0.3, 0)
							}
							local tween = TW:Create(clone, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), t50)
							tween.Completed:Connect(function()
								clone:Destroy()
							end)
							tween:Play()
						end
					end
				end)
			end
		end
	end)
end
do
	local LocalPlayer3 = game.Players.LocalPlayer
	local function v1503(p358)
		if not p358 then
			return false
		end
		local Humanoid = p358:FindFirstChild("Humanoid")
		return Humanoid and Humanoid.Health > 0
	end
	local function v1505(p359, p360)
		local children = game:GetService("Workspace").Enemies:GetChildren()
		local players = game:GetService("Players"):GetPlayers()
		local t51 = {}
		local Position = p359:GetPivot().Position
		for _, child in ipairs(children) do
			local HumanoidRootPart = child:FindFirstChild("HumanoidRootPart")
			if HumanoidRootPart and v1503(child) and (HumanoidRootPart.Position - Position).Magnitude <= p360 then
				table.insert(t51, child)
			end
		end
		for _, player in ipairs(players) do
			if player ~= LocalPlayer3 and player.Character then
				local HumanoidRootPart = player.Character:FindFirstChild("HumanoidRootPart")
				if HumanoidRootPart and v1503(player.Character) and (HumanoidRootPart.Position - Position).Magnitude <= p360 then
					table.insert(t51, player.Character)
				end
			end
		end
		return t51
	end
	local ARM_PARTS = {
		"RightLowerArm",
		"RightUpperArm",
		"LeftLowerArm",
		"LeftUpperArm",
		"RightHand",
		"LeftHand"
	}
	AttackNoCoolDown = function()
		local LocalPlayer4 = game:GetService("Players").LocalPlayer
		local Character = LocalPlayer4.Character
		if not Character then
			return
		end
		if not Character:FindFirstChildOfClass("Tool") then
			return
		end
		local v1525 = v1505(Character, 60)
		if #v1525 == 0 then
			return
		end
		local fx = FPS.Combat
		if fx and not (fx.Attack.Parent and fx.Hit.Parent) then
			fx = nil
			FPS.Combat = nil
		end
		if not fx then
			local Modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
			local Net = Modules and Modules:FindFirstChild("Net")
			local reAttack = Net and Net:FindFirstChild("RE/RegisterAttack")
			local reHit = Net and Net:FindFirstChild("RE/RegisterHit")
			if not (reAttack and reHit) then
				return
			end
			fx = { Modules = Modules, Attack = reAttack, Hit = reHit, checkedAt = 0 }
			FPS.Combat = fx
		end
		local t52 = {}
		local v1531
		for _, v1 in ipairs(v1525) do
			if not v1:GetAttribute("IsBoat") then
				local PrimaryPart = v1:FindFirstChild(ARM_PARTS[math.random(#ARM_PARTS)]) or v1.PrimaryPart
				if PrimaryPart then
					table.insert(t52, {
						v1,
						PrimaryPart
					})
					v1531 = PrimaryPart
				end
			end
		end
		if not v1531 then
			return
		end
		fx.Attack:FireServer(0)
		if os.clock() - fx.checkedAt > 3 then
			fx.checkedAt = os.clock()
			fx.Send = nil
			local PlayerScripts = LocalPlayer4:FindFirstChild("PlayerScripts")
			if PlayerScripts and getsenv then
				for _, ls in ipairs(PlayerScripts:GetChildren()) do
					if ls:IsA("LocalScript") then
						local ok, result = pcall(getsenv, ls)
						if ok and result then
							local send = result._G and result._G.SendHitsToServer
							if type(send) == "function" then
								fx.Send = send
								break
							end
						end
					end
				end
			end
			if not fx.Send and getgenv then
				local g = getgenv()
				if type(g.SendHitsToServer) == "function" then
					fx.Send = g.SendHitsToServer
				end
			end
			fx.FlagOk, fx.Flag = pcall(function()
				return require(fx.Modules.Flags).COMBAT_REMOTE_THREAD or false
			end)
		end
		if fx.FlagOk and fx.Flag and fx.Send then
			fx.Send(v1531, t52)
		else
			fx.Hit:FireServer(v1531, t52)
		end
	end
end
CameraShakerR = require(game.ReplicatedStorage.Util.CameraShaker)
CameraShakerR:Stop()
do
	get_Monster = function()
		for _, child in pairs(workspace.Enemies:GetChildren()) do
			local UpperTorso = child:FindFirstChild("UpperTorso") or child:FindFirstChild("Head")
			if child:FindFirstChild("HumanoidRootPart", true) and UpperTorso and (child.Head.Position - LocalPlayer2.Character.HumanoidRootPart.Position).Magnitude <= 50 then
				return true, UpperTorso.Position
			end
		end
		for _, child in pairs(workspace.SeaBeasts:GetChildren()) do
			if child:FindFirstChild("HumanoidRootPart") and child:FindFirstChild("Health") and child.Health.Value > 0 then
				return true, child.HumanoidRootPart.Position
			end
		end
		for _, child in pairs(workspace.Enemies:GetChildren()) do
			if child:FindFirstChild("Health") and child.Health.Value > 0 and child:FindFirstChild("VehicleSeat") then
				return true, child.Engine.Position
			end
		end
	end
end
do
	Actived = function()
		if type(getconnections) ~= "function" or type(getupvalues) ~= "function" then
			return
		end
		local Tool = game.Players.LocalPlayer.Character:FindFirstChildOfClass("Tool")
		if not Tool or FPS.ActivedTool == Tool then
			return
		end
		FPS.ActivedTool = Tool
		local v1554, v1555 = getconnections(Tool.Activated)
		for _, v1 in next, v1554, v1555 do
			if typeof(v1.Function) == "function" then
				getupvalues(v1.Function)
			end
		end
	end
end
do
	task.spawn(function()
		local acc, busy = 0, false
		RunSer.Heartbeat:Connect(function(dt)
			if busy or not _G.Seriality then
				return
			end
			acc += dt
			if acc < FPS.GetAttackInterval() then
				return
			end
			acc = 0
			busy = true
			task.spawn(function()
				pcall(function()
					AttackNoCoolDown()
					if _G.DoubleM1 then
						local dChar = game.Players.LocalPlayer.Character
						local dBag = game.Players.LocalPlayer.Backpack
						for _, container in ipairs({dChar, dBag}) do
							for _, dTool in ipairs(container:GetChildren()) do
								if dTool:IsA("Tool") and dTool.ToolTip == "Blox Fruit" then
									local dRemote = dTool:FindFirstChild("LeftClickRemote")
									if dRemote and get_Monster() then
										dRemote:FireServer(Vector3.new(0.01, -500, 0.01), 1, true)
										dRemote:FireServer(false)
									end
								end
							end
						end
					end
					local Tool = game.Players.LocalPlayer.Character:FindFirstChildOfClass("Tool")
					local ToolTip = Tool.ToolTip
					local v1560 = get_Monster()
					if ToolTip == "Blox Fruit" and v1560 then
						local LeftClickRemote = Tool:FindFirstChild("LeftClickRemote")
						if LeftClickRemote then
							Actived()
							LeftClickRemote:FireServer(Vector3.new(0.01, -500, 0.01), 1, true)
							LeftClickRemote:FireServer(false)
						end
					end
				end)
				busy = false
			end)
		end)
	end)
end
local Players2 = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage4 = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer3 = Players2.LocalPlayer
if not LocalPlayer3.Character then
	LocalPlayer3.CharacterAdded:Wait()
end
local function v1570(p361, p362)
	local _, result = pcall(function()
		return p361:WaitForChild(p362)
	end)
	return result
end
local enemies = v1570(Workspace, "Enemies")
local characters = v1570(Workspace, "Characters")
local modules = v1570(ReplicatedStorage4, "Modules")
local net = v1570(modules, "Net")
local t54 = {
	Rate = 2e-09,
	Enabled = true,
	IsAlive = function(p363)
		local Humanoid = p363:FindFirstChild("Humanoid")
		if Humanoid and Humanoid.Health > 0 then
			return true
		end
		return false
	end,
	GetNearbyTargets = function(p364, p365)
		local Position = p364:GetPivot().Position
		local t56 = {}
		local children = (p365 == enemies and FPS.GetEnemies()) or p365:GetChildren()
		for i = 1, #children do
			local v1582 = children[i]
			local Humanoid = v1582:FindFirstChild("Humanoid")
			local HumanoidRootPart = v1582:FindFirstChild("HumanoidRootPart")
			if Humanoid and HumanoidRootPart and Humanoid.Health > 0 and (HumanoidRootPart.Position - Position).Magnitude <= 60 then
				table.insert(t56, v1582)
			end
		end
		return t56
	end
}
local function getTargetParts(p366)
	local t57 = {}
	for i = 1, #p366 do
		local v1588 = p366[i]
		local Head = v1588:FindFirstChild("Head") or v1588.PrimaryPart
		if Head then
			table.insert(t57, {
				v1588,
				Head
			})
		end
	end
	return t57
end
t54.GetTargetParts = getTargetParts
t54.GetAllTargets = function(p367)
	local v1590 = t54.GetNearbyTargets(p367, enemies)
	local v1591 = t54.GetNearbyTargets(p367, characters)
	local t58 = {}
	for i = 1, #v1590 do
		table.insert(t58, v1590[i])
	end
	for i = 1, #v1591 do
		table.insert(t58, v1591[i])
	end
	return t58
end
t54.ExecuteFastAttack = function()
	local Character = LocalPlayer3.Character
	if not Character then
		return
	end
	if not Character:FindFirstChildOfClass("Tool") then
		return
	end
	local v1596 = t54.GetAllTargets(Character)
	if #v1596 < 1 then
		return
	end
	local v1597 = t54.GetTargetParts(v1596)
	if #v1597 < 1 then
		return
	end
	local reRegisterHit = net["RE/RegisterHit"]
	net["RE/RegisterAttack"]:FireServer(t54.Rate)
	reRegisterHit:FireServer(v1597[1][2], v1597)
end
local u1599
local attribute
local function v1601()
	for _, v1 in ipairs({
		ReplicatedStorage4.Util,
		ReplicatedStorage4.Common,
		ReplicatedStorage4.Remotes,
		ReplicatedStorage4.Assets,
		ReplicatedStorage4.FX
	}) do
		local children = v1:GetChildren()
		for _, child in ipairs(children) do
			if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
				u1599 = child
				attribute = child:GetAttribute("Id")
			end
		end
		v1.ChildAdded:Connect(function(child)
			if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
				u1599 = child
				attribute = child:GetAttribute("Id")
			end
		end)
	end
end
v1601()
local t55 = {
	Execute = function()
		local Character = LocalPlayer3.Character
		if not Character then
			return
		end
		local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
		local Tool = Character:FindFirstChildOfClass("Tool")
		if not HumanoidRootPart or not Tool then
			return
		end
		local weaponType = Tool:GetAttribute("WeaponType")
		if weaponType ~= "Melee" and weaponType ~= "Sword" then
			return
		end
		local t59 = {}
		local function v1610(p368)
			local children = (p368 == enemies and FPS.GetEnemies()) or p368:GetChildren()
			for i = 1, #children do
				local v1613 = children[i]
				local Humanoid = v1613:FindFirstChild("Humanoid")
				local HumanoidRootPart2 = v1613:FindFirstChild("HumanoidRootPart")
				if Humanoid and HumanoidRootPart2 and Humanoid.Health > 0 and v1613 ~= Character and (HumanoidRootPart2.Position - HumanoidRootPart.Position).Magnitude <= 60 then
					local children2 = v1613:GetChildren()
					for _, v1 in ipairs(children2) do
						if v1:IsA("BasePart") then
							table.insert(t59, {
								v1613,
								v1
							})
						end
					end
				end
			end
		end
		v1610(enemies)
		v1610(characters)
		if #t59 > 0 then
			local response = modules.Net.seed:InvokeServer()
			local reRegisterHit = net["RE/RegisterHit"]
			net["RE/RegisterAttack"]:FireServer()
			local Head = t59[1][1]:FindFirstChild("Head")
			if not Head then
				return
			end
			reRegisterHit:FireServer(Head, t59, {})
			if u1599 then
				local v1623 = math.floor(Workspace:GetServerTimeNow() / 10 % 10) + 1
				local RegisterHit = string.gsub("RE/RegisterHit", ".", function(p369)
					return string.char(bit32.bxor(string.byte(p369), v1623))
				end)
				local v1625 = bit32.bxor(attribute + 909090, response * 2)
				cloneref(u1599):FireServer(RegisterHit, v1625, Head, t59)
			end
		end
	end
}
local function v1626()
	require(ReplicatedStorage4.Util.CameraShaker):Stop()
end
end
-- =====================================================================
--  Trigo Hub interface (UI only, all features removed)
--  Tonal layering instead of outlines, one restrained accent, mono
--  numerals. Colors live in Theme and follow the chosen
--  theme / accent live (see Theme.apply).
--  Add your own pages in NAV / PAGE_SUB, then fill them near the bottom
--  with Section / Toggle / Slider / Dropdown / TextInput / Button / Label.
-- =====================================================================
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local RunService       = game:GetService("RunService")
local TextService      = game:GetService("TextService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera    = workspace.CurrentCamera

local HUB_NAME   = "TrigoHub"
local TOGGLE_KEY = Enum.KeyCode.RightShift
local TOUCH_UI = UserInputService.TouchEnabled
local WIN_W, WIN_H = TOUCH_UI and 620 or 900, TOUCH_UI and 460 or 580
local SIDE_W, HEAD_H = TOUCH_UI and 164 or 212, TOUCH_UI and 58 or 68

local function guiParent()
    local ok, ui = pcall(function() return gethui() end)
    if ok and typeof(ui) == "Instance" then return ui end
    return playerGui
end
for _, root in ipairs({ playerGui, guiParent() }) do
    for _, nm in ipairs({ HUB_NAME, HUB_NAME .. "Loader" }) do
        local old = root:FindFirstChild(nm)
        if old then old:Destroy() end
    end
end
local oldBlur = Lighting:FindFirstChild("TrigoBlur")
if oldBlur then oldBlur:Destroy() end

-- ---------------------------------------------------------------------
--  Theme
-- ---------------------------------------------------------------------
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local WHITE = Color3.new(1, 1, 1)
local ES, ED = Enum.EasingStyle, Enum.EasingDirection

local Palettes = {
    Dark = {
        Bg = rgb(7, 10, 18), Surface = rgb(12, 18, 30), Surface2 = rgb(19, 29, 46),
        Stroke = rgb(30, 43, 64), Off = rgb(51, 67, 93),
        Text = rgb(235, 240, 250), Sub = rgb(157, 173, 197), Mute = rgb(103, 121, 149),
    },
    Darker = {
        Bg = rgb(4, 7, 13), Surface = rgb(9, 14, 23), Surface2 = rgb(15, 23, 36),
        Stroke = rgb(24, 35, 53), Off = rgb(42, 56, 78),
        Text = rgb(235, 240, 250), Sub = rgb(151, 168, 191), Mute = rgb(96, 114, 141),
    },
}
local THEME_LIST = { "Dark", "Darker" }
-- muted on purpose: none of these should glow against the neutral surfaces
local ACCENTS = {
    Ember = rgb(224, 122, 66),
    Sand  = rgb(206, 176, 112),
    Sage  = rgb(122, 168, 132),
    Steel = rgb(106, 150, 198),
    Iris  = rgb(142, 130, 214),
    Clay  = rgb(208, 110, 120),
}
local ACCENT_LIST = { "Ember", "Sand", "Sage", "Steel", "Iris", "Clay", "Custom" }

local Theme = {
    name = "Dark",
    accent = ACCENTS.Iris,
    Green = rgb(96, 182, 124),
    Red = rgb(214, 86, 86),
    Yellow = rgb(222, 168, 62),
    listeners = {},
}
Theme.inSec = function(page) return page.curSection ~= nil and page.curSection ~= "" end

-- Objects whose color follows a theme key. new() registers them when a
-- color property is given as "$Key" (for example BackgroundColor3 = "$Surface").
local themed = {}
local COLOR_PROPS = {
    BackgroundColor3 = true, TextColor3 = true, BorderColor3 = true, ImageColor3 = true,
    Color = true, PlaceholderColor3 = true, ScrollBarImageColor3 = true,
}
local function bind(obj, prop, key)
    themed[#themed + 1] = { obj, prop, key }
    obj[prop] = Theme[key]
end

function Theme.apply()
    local pal = Palettes[Theme.name] or Palettes.Dark
    for k, v in pairs(pal) do Theme[k] = v end
    Theme.Accent = Theme.accent
    Theme.AccentDim = pal.Surface2:Lerp(Theme.accent, 0.2)
    for i = #themed, 1, -1 do
        local e = themed[i]
        if e[1].Parent == nil then
            table.remove(themed, i)
        else
            e[1][e[2]] = Theme[e[3]]
        end
    end
    for _, fn in ipairs(Theme.listeners) do pcall(fn) end
end
do
    local pal = Palettes.Dark
    for k, v in pairs(pal) do Theme[k] = v end
    Theme.Accent = Theme.accent
    Theme.AccentDim = pal.Surface2:Lerp(Theme.accent, 0.2)
end

-- Fonts: Builder Sans is Roblox's own UI font; falls back to Gotham on old clients.
local FONT = {}
do
    local function pick(name, fallback)
        local ok, v = pcall(function() return Enum.Font[name] end)
        if ok and v then return v end
        return fallback
    end
    FONT.Regular = pick("BuilderSans", Enum.Font.Gotham)
    FONT.Medium  = pick("BuilderSansMedium", Enum.Font.GothamMedium)
    FONT.Bold    = pick("BuilderSansBold", Enum.Font.GothamBold)
    FONT.Mono    = pick("RobotoMono", Enum.Font.Code) -- numerals line up and read as data
end

-- ---------------------------------------------------------------------
--  Helpers
-- ---------------------------------------------------------------------
local conns = {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    conns[#conns + 1] = c
    return c
end
local function tw(obj, props, t, style, dir)
    t = t or 0.18
    if t <= 0 then
        for k, v in pairs(props) do obj[k] = v end
        return
    end
    local tween = TweenService:Create(obj, TweenInfo.new(t, style or ES.Quad, dir or ED.Out), props)
    tween:Play()
    return tween
end
local Perf = { onClose = {}, auto = true, interval = 30, last = os.clock() }
function Perf.cfgDirty() end -- replaced by the real autosave in the Settings tab

local function new(class, props, parent)
    local o = Instance.new(class)
    local binds
    for k, v in pairs(props or {}) do
        if COLOR_PROPS[k] and type(v) == "string" and v:sub(1, 1) == "$" then
            binds = binds or {}
            binds[#binds + 1] = { k, v:sub(2) }
        else
            o[k] = v
        end
    end
    if binds then
        for _, b in ipairs(binds) do bind(o, b[1], b[2]) end
    end
    o.Parent = parent
    return o
end
local function corner(o, px) return new("UICorner", { CornerRadius = UDim.new(0, px or 8) }, o) end
local function round(o)      return new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o) end
local function stroke(o, key, thick, transp)
    return new("UIStroke", {
        Color = "$" .. (key or "Stroke"),
        Thickness = thick or 1,
        Transparency = transp or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end
local function label(parent, p)
    local props = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        Font = FONT.Regular,
        TextSize = 13,
        TextColor3 = "$Text",
        TextXAlignment = Enum.TextXAlignment.Left,
    }
    for k, v in pairs(p or {}) do props[k] = v end
    return new("TextLabel", props, parent)
end
local function textW(str, size, font)
    local ok, v = pcall(function()
        return TextService:GetTextSize(tostring(str), size, font, Vector2.new(1000, 100)).X
    end)
    if ok and type(v) == "number" then return v end
    return #tostring(str) * size * 0.55
end

-- Shooting-star logo: tapered, fading comet trails and a curved star, all placed with
-- Scale (sub-pixel) coordinates so edges stay smooth at any size, and tinted by color key
local atan2 = math.atan2 or math.atan
local LOGO_CURVES = {
    { { 135, 153 }, { 385, 244 }, { 635, 519 }, 1.0 },
    { { 73, 408 }, { 320, 430 }, { 580, 587 }, 0.85 },
    { { 101, 676 }, { 300, 590 }, { 514, 641 }, 0.7 },
}
local LOGO_STAR = { { 675, 505 }, { 858, 575 }, { 846, 768 }, { 658, 820 }, { 552, 657 } }
local function makeLogo(parent, size, colorKey)
    local root = new("Frame", {
        Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, BorderSizePixel = 0,
    }, parent)
    local s = size / 820
    local baseTh = math.max(1.6, size * 0.07)
    local function pt(p) return (p[1] - 465) * s + size / 2, (p[2] - 486) * s + size / 2 end
    local function dot(par, x, y, d, transp)
        local f = new("Frame", {
            Size = UDim2.fromScale(d / size, d / size),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(x / size, y / size),
            BackgroundColor3 = "$" .. colorKey,
            BackgroundTransparency = transp or 0,
            BorderSizePixel = 0,
        }, par)
        round(f)
        return f
    end
    local function seg(par, ax, ay, bx, by, th, transp)
        local dx, dy = bx - ax, by - ay
        local len = math.sqrt(dx * dx + dy * dy)
        local f = new("Frame", {
            Size = UDim2.fromScale((len + th * 0.5) / size, th / size),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale((ax + bx) / 2 / size, (ay + by) / 2 / size),
            Rotation = math.deg(atan2(dy, dx)),
            BackgroundColor3 = "$" .. colorKey,
            BackgroundTransparency = transp or 0,
            BorderSizePixel = 0,
        }, par)
        round(f)
    end
    -- th0/th1 taper the stroke, a0/a1 fade it (transparency) from start to end
    local function curve(par, p0, c, p2, n, th0, th1, a0, a1)
        local px, py = pt(p0)
        for i = 1, n do
            local t = i / n
            local u = 1 - t
            local x = u * u * p0[1] + 2 * u * t * c[1] + t * t * p2[1]
            local y = u * u * p0[2] + 2 * u * t * c[2] + t * t * p2[2]
            local qx, qy = pt({ x, y })
            local m = (i - 0.5) / n
            seg(par, px, py, qx, qy, th0 + (th1 - th0) * m, a0 + (a1 - a0) * m)
            px, py = qx, qy
        end
    end

    local n = size >= 40 and 40 or 26
    local scx, scy = pt({ 727, 665 })
    -- comet trails: thin and faint at the tail, thick and solid at the head
    for _, c in ipairs(LOGO_CURVES) do
        curve(root, c[1], c[2], c[3], n, baseTh * 0.25 * c[4], baseTh * c[4], 0.75, 0)
    end
    -- the star, in its own group so it can sway around its own centre
    local star = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(scx / size, scy / size),
        Position = UDim2.fromScale(scx / size, scy / size),
    }, root)
    dot(star, scx, scy, size * 0.2, 0.55)
    local cx, cy = 727, 665
    for i = 1, #LOGO_STAR do
        local a, b = LOGO_STAR[i], LOGO_STAR[i % #LOGO_STAR + 1]
        local mx, my = (a[1] + b[1]) / 2, (a[2] + b[2]) / 2
        curve(star, a, { mx + (cx - mx) * 0.7, my + (cy - my) * 0.7 }, b, 16, baseTh * 0.9, baseTh * 0.9, 0, 0)
    end
    return root
end

-- ---------------------------------------------------------------------
--  State
-- ---------------------------------------------------------------------
local userScale, scaleBase = 1, 1
local anonymous = false
local function shownName()
    return anonymous and "Anonymous" or player.DisplayName
end
local visible, minimised, closing, ready = false, false, false, false
local blurOn = true
local WinScale
local function computeScale()
    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local fitMax = math.min((vp.X - 20) / WIN_W, (vp.Y - 20) / WIN_H)
    local base = math.min(1, fitMax)
    scaleBase = math.clamp(base * userScale, 0.45, math.max(fitMax, 0.45))
end
computeScale()

local blur = new("BlurEffect", { Name = "TrigoBlur", Size = 0 }, Lighting)
Perf.BLUR = UserInputService.TouchEnabled and 12 or 18
local SG = new("ScreenGui", {
    Name = HUB_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, guiParent())
_G.TrigoHubGui = SG

-- ---------------------------------------------------------------------
--  Loading screen
--  Every stage is real work: executor probe, window build, page
--  registration, profile fetch, saved-config load. The bar only moves when
--  a stage actually starts, so it can never "fake" progress.
-- ---------------------------------------------------------------------
local Loader = { total = 11, index = 0, alive = true }
function Loader.step() end
function Loader.finish() end
function Loader.destroy() Loader.alive = false end

function Loader.probe()
    local names = {
        "getrawmetatable", "setreadonly", "newcclosure", "getnamecallmethod",
        "getconnections", "getsenv", "getupvalues", "getgc", "getfenv",
        "cloneref", "setfpscap", "writefile", "readfile", "isfile",
        "fireproximityprompt", "queue_on_teleport", "hookfunction",
    }
    local env = _G
    if type(getgenv) == "function" then
        local okEnv, g = pcall(getgenv)
        if okEnv and type(g) == "table" then env = g end
    end
    local have = 0
    for _, key in ipairs(names) do
        if type(env[key]) == "function" or type(_G[key]) == "function" then have = have + 1 end
    end
    local ex
    local ok, n = pcall(function() return identifyexecutor() end)
    if ok and type(n) == "string" and n ~= "" then ex = n end
    return ex or "Unknown executor", have, #names
end

pcall(function()
    local LG = new("ScreenGui", {
        Name = HUB_NAME .. "Loader", ResetOnSpawn = false, IgnoreGuiInset = true,
        DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, guiParent())
    local dim = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
    }, LG)
    local card = new("CanvasGroup", {
        Size = UDim2.fromOffset(300, 168), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = "$Surface",
        BorderSizePixel = 0, GroupTransparency = 1,
    }, dim)
    corner(card, 10)
    stroke(card, "Stroke", 1)
    local cardScale = new("UIScale", { Scale = 0.92 }, card)

    local logo = makeLogo(card, 44, "Accent")
    logo.AnchorPoint = Vector2.new(0.5, 0)
    logo.Position = UDim2.new(0.5, 0, 0, 20)
    local logoScale = new("UIScale", { Scale = 1 }, logo)
    label(card, {
        Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 0, 20),
        Text = "Trigo Hub", Font = FONT.Bold, TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    local status = label(card, {
        Position = UDim2.fromOffset(16, 94), Size = UDim2.new(1, -32, 0, 16),
        Text = "Starting up", TextSize = 12, TextColor3 = "$Sub",
        TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local track = new("Frame", {
        Size = UDim2.new(1, -40, 0, 4), Position = UDim2.fromOffset(20, 124),
        BackgroundColor3 = "$Off", BorderSizePixel = 0, ClipsDescendants = true,
    }, card)
    corner(track, 2)
    local fill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = "$Accent",
        BorderSizePixel = 0, ClipsDescendants = true,
    }, track)
    corner(fill, 2)
    local sheen = new("Frame", {
        Size = UDim2.new(0, 40, 1, 0), Position = UDim2.new(0, -40, 0, 0),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.75, BorderSizePixel = 0,
    }, fill)
    local stepLbl = label(card, {
        Position = UDim2.fromOffset(20, 136), Size = UDim2.new(0.6, -20, 0, 14),
        Text = "00 / " .. string.format("%02d", Loader.total),
        Font = FONT.Mono, TextSize = 10, TextColor3 = "$Mute",
    })
    local pctLbl = label(card, {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 136),
        Size = UDim2.fromOffset(60, 14), Text = "0%", Font = FONT.Mono, TextSize = 10,
        TextColor3 = "$Sub", TextXAlignment = Enum.TextXAlignment.Right,
    })

    -- intro
    tw(dim, { BackgroundTransparency = 0.45 }, 0.35)
    tw(card, { GroupTransparency = 0 }, 0.3)
    tw(cardScale, { Scale = 1 }, 0.45, ES.Back)
    tw(blur, { Size = Perf.BLUR }, 0.5)

    -- idle loops: logo pulse, bar sheen, smooth percent counter
    task.spawn(function()
        while Loader.alive and logo.Parent do
            tw(logoScale, { Scale = 1.1 }, 0.7, ES.Sine, ED.InOut)
            task.wait(0.7)
            tw(logoScale, { Scale = 0.94 }, 0.7, ES.Sine, ED.InOut)
            task.wait(0.7)
        end
    end)
    task.spawn(function()
        while Loader.alive and sheen.Parent do
            sheen.Position = UDim2.new(0, -40, 0, 0)
            tw(sheen, { Position = UDim2.new(1, 0, 0, 0) }, 1, ES.Sine, ED.InOut)
            task.wait(1.25)
        end
    end)
    local targetPct, shownPct = 0, 0
    task.spawn(function()
        while Loader.alive and pctLbl.Parent do
            shownPct = shownPct + (targetPct - shownPct) * 0.18
            if math.abs(targetPct - shownPct) < 0.4 then shownPct = targetPct end
            pctLbl.Text = string.format("%d%%", math.floor(shownPct + 0.5))
            RunService.Heartbeat:Wait()
        end
    end)

    local function setText(text)
        if status.Text == text then return end
        tw(status, { TextTransparency = 1 }, 0.06)
        task.wait(0.06)
        status.Text = text
        status.Position = UDim2.fromOffset(16, 99)
        tw(status, { TextTransparency = 0, Position = UDim2.fromOffset(16, 94) }, 0.16, ES.Quint)
    end

    function Loader.destroy()
        Loader.alive = false
        pcall(function() LG:Destroy() end)
    end
    local function rawStep(text, hold)
        Loader.index = math.min(Loader.index + 1, Loader.total)
        local a = (Loader.index - 0.5) / Loader.total
        targetPct = a * 100
        tw(fill, { Size = UDim2.fromScale(a, 1) }, 0.35, ES.Quint)
        stepLbl.Text = string.format("%02d / %02d", Loader.index, Loader.total)
        setText(text)
        task.wait(hold or 0.07)
    end
    function Loader.step(text, hold) pcall(rawStep, text, hold) end
    function Loader.finish()
        pcall(function()
            Loader.index = Loader.total
            targetPct = 100
            stepLbl.Text = string.format("%02d / %02d", Loader.total, Loader.total)
            tw(fill, { Size = UDim2.fromScale(1, 1) }, 0.3, ES.Quint)
            setText("Ready")
            task.wait(0.4)
            tw(cardScale, { Scale = 1.05 }, 0.3, ES.Quint)
            tw(card, { GroupTransparency = 1 }, 0.28)
            tw(dim, { BackgroundTransparency = 1 }, 0.35)
            task.wait(0.36)
        end)
        Loader.destroy()
    end
    task.wait(0.35) -- let the intro play before work starts
end)

do
    local ex, have, total = Loader.probe()
    Loader.step(string.format("%s  (%d/%d functions)", ex, have, total), 0.15)
end

-- ---------------------------------------------------------------------
--  Window shell
-- ---------------------------------------------------------------------
Loader.step("Building window")
local Window = new("Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(WIN_W, WIN_H),
    BackgroundColor3 = "$Bg",
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Visible = false,
}, SG)
corner(Window, 12)
stroke(Window, "Stroke", 1, 0.18)
WinScale = new("UIScale", { Scale = scaleBase * 0.94 }, Window)

local Side = new("Frame", {
    Name = "Side",
    Size = UDim2.fromOffset(SIDE_W, WIN_H),
    BackgroundColor3 = "$Surface",
    BorderSizePixel = 0,
}, Window)
new("Frame", {
    Name = "Divider",
    Size = UDim2.fromOffset(1, WIN_H),
    Position = UDim2.fromOffset(SIDE_W, 0),
    BackgroundColor3 = "$Stroke",
    BorderSizePixel = 0,
}, Window)

-- brand
local Brand = new("Frame", {
    Name = "Brand",
    Size = UDim2.new(1, 0, 0, HEAD_H + 8),
    BackgroundTransparency = 1,
}, Side)
local mark = makeLogo(Brand, 28, "Accent")
mark.Position = UDim2.fromOffset(13, 12)
label(Brand, {
    Position = UDim2.fromOffset(55, 10), Size = UDim2.new(1, -64, 0, 21),
    Text = "Trigo Hub", Font = FONT.Bold, TextSize = 16,
})
label(Brand, {
    Position = UDim2.fromOffset(56, 32), Size = UDim2.new(1, -64, 0, 14),
    Text = "BLOX FRUITS  \194\183  v1.0", Font = FONT.Medium, TextSize = 9, TextColor3 = "$Mute",
})

-- Search lives in the main top bar, like a desktop app rather than a sidebar utility.
local NAV_Y = HEAD_H + 12
local FOOT_H = TOUCH_UI and 58 or 66
local Nav = new("ScrollingFrame", {
    Name = "Nav",
    Position = UDim2.fromOffset(0, NAV_Y),
    Size = UDim2.new(1, 0, 1, -(NAV_Y + FOOT_H)),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, Side)
new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, Nav)
new("UIPadding", {
    PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
    PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8),
}, Nav)

-- footer (player + live stats)
local Footer = new("Frame", {
    Name = "Footer",
    Size = UDim2.new(1, 0, 0, FOOT_H),
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.fromScale(0, 1),
    BackgroundTransparency = 1,
}, Side)
new("Frame", {
    Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 0),
    BackgroundColor3 = "$Stroke", BorderSizePixel = 0,
}, Footer)
local footCard = new("Frame", {
    Size = UDim2.new(1, -16, 0, 48), Position = UDim2.fromOffset(8, 9),
    BackgroundColor3 = "$Surface2", BorderSizePixel = 0,
}, Footer)
corner(footCard, 9)
stroke(footCard, "Stroke", 1, 0.72)
local footAvatar = new("ImageLabel", {
    Size = UDim2.fromOffset(34, 34),
    Position = UDim2.fromOffset(14, 7),
    BackgroundColor3 = "$Surface2",
    BorderSizePixel = 0,
}, footCard)
round(footAvatar)
local footMask = label(footAvatar, {
    Size = UDim2.fromScale(1, 1), Text = "?", Font = FONT.Bold, TextSize = 14,
    TextColor3 = "$Sub", TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 2,
})
local footName = label(footCard, {
    Position = UDim2.fromOffset(56, 8), Size = UDim2.new(1, -64, 0, 16),
    Text = shownName(), Font = FONT.Medium, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
})
local footStat = label(footCard, {
    Position = UDim2.fromOffset(56, 25), Size = UDim2.new(1, -64, 0, 14),
    Text = "-- FPS", Font = FONT.Mono, TextSize = 10, TextColor3 = "$Mute", TextTruncate = Enum.TextTruncate.AtEnd,
})
task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(player.UserId,
            Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
    end)
    if ok and footAvatar.Parent then footAvatar.Image = img end
end)

-- header
local Main = new("Frame", {
    Name = "Main",
    Position = UDim2.fromOffset(SIDE_W + 1, 0),
    Size = UDim2.new(1, -(SIDE_W + 1), 0, WIN_H),
    BackgroundTransparency = 1,
}, Window)
do -- soft accent glow that fades down from the top of the main area
    local glow = new("Frame", {
        Name = "Glow", Size = UDim2.new(1, 0, 0, 200),
        BackgroundColor3 = "$Accent", BorderSizePixel = 0,
    }, Main)
    new("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 1),
        }),
    }, glow)
end
local Header = new("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, HEAD_H),
    BackgroundTransparency = 1,
}, Main)
local PageTitle = label(Header, {
    Position = UDim2.fromOffset(22, 12), Size = UDim2.new(1, -310, 0, 23),
    Text = "Home", Font = FONT.Bold, TextSize = 17,
})
local PageSub = label(Header, {
    Position = UDim2.fromOffset(22, 36), Size = UDim2.new(1, -310, 0, 15),
    Text = "", TextSize = 11, TextColor3 = "$Mute", TextTruncate = Enum.TextTruncate.AtEnd,
})
local SearchFrame = new("Frame", {
    Name = "Search",
    Size = UDim2.fromOffset(TOUCH_UI and 132 or 194, 34),
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -88, 0.5, 0),
    BackgroundColor3 = "$Surface2",
    BorderSizePixel = 0,
}, Header)
corner(SearchFrame, 8)
local SearchStroke = stroke(SearchFrame, "Accent", 1, 1)
local SearchBox = new("TextBox", {
    Size = UDim2.new(1, -40, 1, 0),
    Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "Search",
    PlaceholderColor3 = "$Mute",
    TextColor3 = "$Text",
    Font = FONT.Regular,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
}, SearchFrame)
local SearchClear = new("TextButton", {
    Size = UDim2.fromOffset(22, 34),
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -3, 0, 0),
    BackgroundTransparency = 1,
    Text = "×",
    Font = FONT.Medium,
    TextSize = 16,
    TextColor3 = "$Sub",
    Visible = false,
}, SearchFrame)
connect(SearchBox.Focused, function() tw(SearchStroke, { Transparency = 0 }, 0.15) end)
connect(SearchBox.FocusLost, function() tw(SearchStroke, { Transparency = 1 }, 0.15) end)
new("Frame", {
    Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
    BackgroundColor3 = "$Stroke", BackgroundTransparency = 0.28, BorderSizePixel = 0,
}, Header)
do
    local ul = new("Frame", {
        Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = "$Accent", BorderSizePixel = 0, ZIndex = 2,
    }, Header)
    new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.45, 0.85),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, ul)
end

local function winBtn(rightOffset, kind)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(28, 28),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -rightOffset, 0.5, -1),
        BackgroundColor3 = "$Surface2",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        BorderSizePixel = 0,
    }, Header)
    corner(b, 5)
    local parts = {}
    local function bar(w, rot)
        local f = new("Frame", {
            Size = UDim2.fromOffset(w, 2),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Rotation = rot or 0,
            BackgroundColor3 = "$Sub",
            BorderSizePixel = 0,
        }, b)
        corner(f, 1)
        parts[#parts + 1] = f
    end
    if kind == "min" then
        bar(10)
        Perf.minBar = parts[1]
        Perf.minStroke = stroke(parts[1], "Sub", 1.5, 1)
    else bar(12, 45) bar(12, -45) end
    connect(b.MouseEnter, function()
        tw(b, { BackgroundTransparency = 0 }, 0.12)
        for _, f in ipairs(parts) do tw(f, { BackgroundColor3 = kind == "close" and Theme.Red or Theme.Text }, 0.12) end
    end)
    connect(b.MouseLeave, function()
        tw(b, { BackgroundTransparency = 1 }, 0.15)
        for _, f in ipairs(parts) do tw(f, { BackgroundColor3 = Theme.Sub }, 0.15) end
    end)
    return b
end
local BtnClose = winBtn(12, "close")
local BtnMin   = winBtn(46, "min")

local Content = new("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(0, HEAD_H),
    Size = UDim2.new(1, 0, 1, -HEAD_H),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
}, Main)

local function applyScale()
    computeScale()
    if visible then tw(WinScale, { Scale = scaleBase }, 0.2) end
end
if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"), applyScale) end

-- ---------------------------------------------------------------------
--  Toasts
-- ---------------------------------------------------------------------
Loader.step("Starting notifications")
local ToastHolder = new("Frame", {
    Name = "Toasts",
    Size = UDim2.new(0, 240, 1, -24),
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 12),
    BackgroundTransparency = 1,
    ZIndex = 100,
}, SG)
new("UIListLayout", {
    Padding = UDim.new(0, 6),
    VerticalAlignment = Enum.VerticalAlignment.Top,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, ToastHolder)
local toastN = 0
local function notify(title, body, duration)
    duration = duration or 3
    toastN = toastN + 1
    local kids = {}
    for _, ch in ipairs(ToastHolder:GetChildren()) do
        if ch:IsA("Frame") then kids[#kids + 1] = ch end
    end
    if #kids >= 5 then kids[1]:Destroy() end
    local holder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
        LayoutOrder = toastN, ZIndex = 100,
    }, ToastHolder)
    local toast = new("Frame", {
        Size = UDim2.new(1, 0, 0, 48),
        Position = UDim2.fromOffset(250, 0),
        BackgroundColor3 = "$Surface",
        BorderSizePixel = 0,
        ZIndex = 100,
    }, holder)
    corner(toast, 8)
    stroke(toast, "Stroke", 1)
    local bar = new("Frame", {
        Size = UDim2.new(0, 2, 1, -16), Position = UDim2.fromOffset(8, 8),
        BackgroundColor3 = "$Accent", BorderSizePixel = 0, ZIndex = 101,
    }, toast)
    corner(bar, 2)
    label(toast, {
        Position = UDim2.fromOffset(20, 7), Size = UDim2.new(1, -30, 0, 16),
        Text = tostring(title or ""), Font = FONT.Medium, TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 101,
    })
    label(toast, {
        Position = UDim2.fromOffset(20, 25), Size = UDim2.new(1, -30, 0, 16),
        Text = tostring(body or ""), TextSize = 12, TextColor3 = "$Sub",
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 101,
    })
    local prog = new("Frame", {
        Size = UDim2.new(1, -16, 0, 2), Position = UDim2.new(0, 8, 1, -4),
        BackgroundColor3 = "$Accent", BackgroundTransparency = 0.45,
        BorderSizePixel = 0, ZIndex = 101,
    }, toast)
    corner(prog, 1)
    tw(prog, { Size = UDim2.new(0, 0, 0, 2) }, duration, ES.Linear)
    tw(holder, { Size = UDim2.new(1, 0, 0, 48) }, 0.2)
    tw(toast, { Position = UDim2.fromOffset(0, 0) }, 0.28, ES.Quint)
    task.delay(duration, function()
        if not toast.Parent then return end
        tw(toast, { Position = UDim2.fromOffset(250, 0) }, 0.2, ES.Quad, ED.In)
        task.wait(0.2)
        if not holder.Parent then return end
        tw(holder, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)
        task.wait(0.2)
        holder:Destroy()
    end)
end

-- ---------------------------------------------------------------------
--  Rows and controls
--  Every control lives in a "holder" frame inside page.scroll. Layout.build
--  later groups holders into section cards (see Layout below).
-- ---------------------------------------------------------------------
Loader.step("Loading controls")
local Search = { active = false }
local VisibleToggles, VisibleSliders = {}, {}
local SliderLock = { input = nil, release = nil }

local function tagRow(holder, page, text)
    local prev = holder:GetAttribute("STxt")
    holder:SetAttribute("STxt", prev and (prev .. " " .. tostring(text)) or tostring(text))
    holder:SetAttribute("SSec", page.curSection or "")
    holder:SetAttribute("SN", (holder:GetAttribute("SN") or 0) + 1)
    if not prev and page.curOrd then holder:SetAttribute("SOrd", page.curOrd) end
    if not prev then
        page.rows = page.rows or {}
        page.rows[#page.rows + 1] = holder
    end
end

local function row(page, height, plain, isHead)
    page.buttonRow = nil
    local inCard = (not isHead) and Theme.inSec(page)
    local holder = new("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = #page.items + 1,
    }, page.scroll)
    if inCard then holder:SetAttribute("InCard", true) end
    local solid = (not plain) and (not inCard)
    local el = new("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = inCard and "$Surface2" or "$Surface",
        BackgroundTransparency = solid and 0 or 1,
        BorderSizePixel = 0,
    }, holder)
    local st
    if solid then
        corner(el, 10)
        stroke(el, "Stroke", 1, 0.68)
    elseif inCard then
        corner(el, 7)
    end
    page.items[#page.items + 1] = el
    return holder, el, st
end

-- light press feedback for rows that sit inside a card
local function feedback(el, hit)
    if el.BackgroundTransparency < 1 then return end
    connect(hit.MouseEnter, function() tw(el, { BackgroundTransparency = 0.55 }, 0.1) end)
    connect(hit.MouseLeave, function() tw(el, { BackgroundTransparency = 1 }, 0.15) end)
    connect(hit.MouseButton1Down, function() tw(el, { BackgroundTransparency = 0.1 }, 0.05) end)
    connect(hit.MouseButton1Up, function() tw(el, { BackgroundTransparency = 0.55 }, 0.1) end)
end

-- Accidental-click guard: a press only counts as a click if the pointer did not drag and the page did not scroll
-- while it was held (so scrolling with a finger / mouse over a toggle or button never triggers it).
local Press = { pos = nil, moved = false, moveLimit = 8, scrollLimit = 3 } -- pixels allowed for a tap
connect(UserInputService.InputChanged, function(i)
    if Press.pos and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
        if (Vector2.new(i.Position.X, i.Position.Y) - Press.pos).Magnitude > Press.moveLimit then
            Press.moved = true
        end
    end
end)
connect(UserInputService.InputEnded, function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        Press.pos = nil
    end
end)
function Press.click(hit, fn)
    local downCanvas, scroll
    connect(hit.InputBegan, function(i)
        local t = i.UserInputType
        if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
            Press.pos = Vector2.new(i.Position.X, i.Position.Y)
            Press.moved = false
            scroll = hit:FindFirstAncestorWhichIsA("ScrollingFrame")
            downCanvas = scroll and scroll.CanvasPosition or nil
        end
    end)
    connect(hit.MouseButton1Click, function()
        local drifted = Press.moved
        if not drifted and scroll and downCanvas and (scroll.CanvasPosition - downCanvas).Magnitude > Press.scrollLimit then
            drifted = true
        end
        Press.moved = false
        if drifted then return end
        fn()
    end)
end

local function Section(page, text)
    text = tostring(text)
    page.curSection = text
    local holder, el = row(page, TOUCH_UI and 36 or 40, true, true)
    holder:SetAttribute("SHead", text)
    page.secHeads = page.secHeads or {}
    page.secHeads[text] = holder
    page.collapsed = page.collapsed or {}
    page.secUI = page.secUI or {}
    local title = label(el, {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -70, 1, 0),
        Text = text, Font = FONT.Bold, TextSize = 13, TextColor3 = "$Text",
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local count = label(el, {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 0),
        Size = UDim2.fromOffset(30, 32), Text = "", Font = FONT.Mono, TextSize = 10, TextColor3 = "$Mute",
        TextXAlignment = Enum.TextXAlignment.Right,
    })
    local chev = label(el, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0.5, 0),
        Size = UDim2.fromOffset(16, 16), Text = "\226\128\186", Font = FONT.Bold, TextSize = 16,
        TextColor3 = "$Mute", TextXAlignment = Enum.TextXAlignment.Center, Rotation = 90,
    })
    local hit = new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3,
    }, el)
    connect(hit.MouseButton1Click, function()
        local f = page.secToggle and page.secToggle[text]
        if f then f() end
    end)
    page.secUI[text] = { chev = chev, count = count, title = title, el = el }
end

local function Label(page, text)
    text = tostring(text)
    local lines = 1
    pcall(function()
        local sz = TextService:GetTextSize(text, 12, FONT.Regular, Vector2.new(320, 1000))
        lines = math.max(1, math.floor(sz.Y / 14 + 0.5))
    end)
    local holder, el = row(page, 14 + lines * 14, true)
    holder:SetAttribute("NoDiv", true)
    label(el, {
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 1, 0),
        Text = text, TextSize = 12, TextColor3 = "$Mute", TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Center,
    })
end

local function Button(page, text, callback, text2, callback2)
    local holder, el = row(page, 40, true)
    tagRow(holder, page, text)
    if text2 then tagRow(holder, page, text2) end
    local function make(txt, cb, size, pos)
        local danger = (txt:find("^Stop") ~= nil) or (txt:find("Unstuck") ~= nil)
        local btn = new("TextButton", {
            Size = size,
            Position = pos,
            BackgroundColor3 = "$Surface2",
            AutoButtonColor = false,
            Text = txt,
            Font = FONT.Medium,
            TextSize = 12,
            TextColor3 = danger and "$Red" or "$Text",
            TextTruncate = Enum.TextTruncate.AtEnd,
            BorderSizePixel = 0,
        }, el)
        corner(btn, 7)
        local bst = stroke(btn, "Accent", 1, 1)
        connect(btn.MouseEnter, function() tw(bst, { Transparency = 0.5 }, 0.12) end)
        connect(btn.MouseLeave, function() tw(bst, { Transparency = 1 }, 0.15) end)
        local bs = new("UIScale", { Scale = 1 }, btn)
        connect(btn.MouseButton1Down, function() tw(bs, { Scale = 0.97 }, 0.06) end)
        connect(btn.MouseButton1Up, function() tw(bs, { Scale = 1 }, 0.2, ES.Back) end)
        connect(btn.MouseLeave, function() tw(bs, { Scale = 1 }, 0.12) end)
        connect(btn.MouseEnter, function() tw(btn, { BackgroundColor3 = Theme.Stroke }, 0.12) end)
        connect(btn.MouseLeave, function() tw(btn, { BackgroundColor3 = Theme.Surface2 }, 0.15) end)
        connect(btn.MouseButton1Down, function() tw(btn, { BackgroundColor3 = Theme.AccentDim }, 0.06) end)
        connect(btn.MouseButton1Up, function() tw(btn, { BackgroundColor3 = Theme.Stroke }, 0.12) end)
        Press.click(btn, function() pcall(cb) end)
    end
    if text2 then
        make(text, callback, UDim2.new(0.5, -9, 0, 30), UDim2.fromOffset(6, 5))
        make(text2, callback2, UDim2.new(0.5, -9, 0, 30), UDim2.new(0.5, 3, 0, 5))
    else
        make(text, callback, UDim2.new(1, -12, 0, 30), UDim2.fromOffset(6, 5))
    end
    return holder
end

local function TextInput(page, text, default, placeholder, callback)
    local holder, el = row(page, 44)
    tagRow(holder, page, text)
    label(el, {
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.5, -18, 1, 0),
        Text = text, Font = FONT.Regular, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local field = new("TextBox", {
        Size = UDim2.new(0.5, -12, 0, 28),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        BackgroundColor3 = "$Surface2",
        BorderSizePixel = 0,
        Text = tostring(default or ""),
        PlaceholderText = tostring(placeholder or "Enter value"),
        PlaceholderColor3 = "$Mute",
        TextColor3 = "$Text",
        Font = FONT.Regular,
        TextSize = 12,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, el)
    corner(field, 6)
    local fs = stroke(field, "Accent", 1, 1)
    connect(field.MouseEnter, function() if not field:IsFocused() then tw(fs, { Transparency = 0.6 }, 0.12) end end)
    connect(field.MouseLeave, function() if not field:IsFocused() then tw(fs, { Transparency = 1 }, 0.15) end end)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, field)
    connect(field.Focused, function() tw(fs, { Transparency = 0 }, 0.12) end)
    connect(field.FocusLost, function()
        tw(fs, { Transparency = 1 }, 0.12)
        local ok, err = pcall(callback, field.Text)
        if not ok then notify(text, "Error: " .. tostring(err):sub(1, 65), 3) end
    end)
    return field
end

local function Toggle(page, text, default, callback, desc)
    local holder, el = row(page, desc and 54 or 40)
    tagRow(holder, page, desc and (text .. " " .. desc) or text)
    label(el, {
        Position = UDim2.fromOffset(12, desc and 8 or 0), Size = UDim2.new(1, -66, 0, desc and 18 or 40),
        Text = text, Font = FONT.Regular, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    if desc then
        label(el, {
            Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -66, 0, 16),
            Text = desc, TextSize = 11, TextColor3 = "$Mute", TextTruncate = Enum.TextTruncate.AtEnd,
        })
    end
    local track = new("Frame", {
        Size = UDim2.fromOffset(40, 20),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        BackgroundColor3 = "$Off",
        BorderSizePixel = 0,
    }, el)
    round(track)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(14, 14),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 3, 0.5, 0),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
    }, track)
    round(knob)
    local hit = new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3,
    }, el)
    local state = default and true or false
    local function render(animate)
        local t = animate and 0.2 or 0
        tw(track, { BackgroundColor3 = state and Theme.Accent or Theme.Off }, t)
        tw(knob, { BackgroundColor3 = state and WHITE or Theme.Sub }, t)
        tw(knob, { Position = state and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, t, ES.Quint)
    end
    render(false)
    Theme.listeners[#Theme.listeners + 1] = function() render(false) end
    feedback(el, hit)
    Press.click(hit, function()
        state = not state
        render(true)
        pcall(callback, state)
        if TweenEvaluate then pcall(TweenEvaluate, not state) end
        Perf.cfgDirty()
    end)
    local api = {
        Set = function(v)
            state = v and true or false
            render(true)
            pcall(callback, state)
            if TweenEvaluate then pcall(TweenEvaluate, not state) end
            Perf.cfgDirty()
        end,
        Get = function() return state end,
    }
    VisibleToggles[text] = api
    return api
end

local function Slider(page, text, min, max, default, step, suffix, callback)
    local holder, el = row(page, 50)
    tagRow(holder, page, text)
    label(el, {
        Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -92, 0, 22),
        Text = text, Font = FONT.Regular, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local valBox = new("TextBox", {
        Size = UDim2.fromOffset(62, 22),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 6),
        BackgroundColor3 = "$Surface2",
        BorderSizePixel = 0,
        Text = "",
        ClearTextOnFocus = false,
        Font = FONT.Mono,
        TextSize = 11,
        TextColor3 = "$Text",
        TextXAlignment = Enum.TextXAlignment.Center,
    }, el)
    corner(valBox, 4)
    local valStroke = stroke(valBox, "Accent", 1, 1)
    local TM = 14
    local track = new("Frame", {
        Size = UDim2.new(1, -2 * TM, 0, 4),
        Position = UDim2.fromOffset(TM, 36),
        BackgroundColor3 = "$Off",
        BorderSizePixel = 0,
    }, el)
    corner(track, 2)
    local fill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = "$Accent", BorderSizePixel = 0,
    }, track)
    corner(fill, 2)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(14, 14),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = "$Text",
        BorderSizePixel = 0,
        ZIndex = 3,
    }, track)
    round(knob)
    stroke(knob, "Accent", 2)
    local hit = new("TextButton", {
        Size = UDim2.new(1, -2 * TM + 16, 0, 26),
        Position = UDim2.fromOffset(TM - 8, 25),
        BackgroundTransparency = 1, Text = "", ZIndex = 4,
    }, el)
    local value = default
    local function fmt(v)
        return (step < 1 and string.format("%.2f", v) or tostring(v)) .. (suffix or "")
    end
    local function apply(v, animate)
        value = v
        local a = (max - min) ~= 0 and (v - min) / (max - min) or 0
        a = math.clamp(a, 0, 1)
        local t = animate and 0.08 or 0
        tw(fill, { Size = UDim2.fromScale(a, 1) }, t)
        tw(knob, { Position = UDim2.new(a, 0, 0.5, 0) }, t)
        valBox.Text = fmt(v)
    end
    apply(default, false)
    connect(valBox.Focused, function()
        valBox.Text = tostring(value)
        tw(valStroke, { Transparency = 0 }, 0.12)
    end)
    connect(valBox.FocusLost, function()
        tw(valStroke, { Transparency = 1 }, 0.12)
        local raw = (valBox.Text:gsub(",", "."))
        local n = tonumber(raw:match("-?%d*%.?%d+"))
        if n then
            n = math.clamp(n, min, max)
            n = math.floor(n / step + 0.5) * step
            n = tonumber(string.format("%.3f", math.clamp(n, min, max)))
            if n ~= value then
                apply(n, true)
                pcall(callback, n)
                Perf.cfgDirty()
                return
            end
        end
        valBox.Text = fmt(value)
    end)
    local function setFromX(x)
        local w = math.max(track.AbsoluteSize.X, 1)
        local rel = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
        local v = min + (max - min) * rel
        v = math.floor(v / step + 0.5) * step
        v = tonumber(string.format("%.3f", math.clamp(v, min, max)))
        if v ~= value then
            apply(v, true)
            pcall(callback, v)
            Perf.cfgDirty()
        end
    end
    local dragging, myInput = false, nil
    local function releaseDrag()
        if not dragging then return end
        dragging, myInput = false, nil
        if SliderLock.release == releaseDrag then SliderLock.input, SliderLock.release = nil, nil end
        page.scroll.ScrollingEnabled = true
        tw(knob, { Size = UDim2.fromOffset(14, 14) }, 0.12)
    end
    connect(hit.MouseEnter, function() if not dragging then tw(knob, { Size = UDim2.fromOffset(17, 17) }, 0.12) end end)
    connect(hit.MouseLeave, function() if not dragging then tw(knob, { Size = UDim2.fromOffset(14, 14) }, 0.15) end end)
    connect(hit.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            if dragging then return end
            local cur = SliderLock.input
            if cur then
                local ps = cur.UserInputState
                if ps ~= Enum.UserInputState.End and ps ~= Enum.UserInputState.Cancel then return end
                if SliderLock.release then pcall(SliderLock.release) end
                SliderLock.input, SliderLock.release = nil, nil
            end
            dragging, myInput = true, i
            SliderLock.input, SliderLock.release = i, releaseDrag
            page.scroll.ScrollingEnabled = false
            tw(knob, { Size = UDim2.fromOffset(18, 18) }, 0.12, ES.Back)
            setFromX(i.Position.X)
        end
    end)
    connect(UserInputService.InputChanged, function(i)
        if not dragging then return end
        if i == myInput or (myInput.UserInputType == Enum.UserInputType.MouseButton1
                            and i.UserInputType == Enum.UserInputType.MouseMovement) then
            setFromX(i.Position.X)
        end
    end)
    connect(UserInputService.InputEnded, function(i)
        if not dragging then return end
        if i == myInput or (myInput.UserInputType == Enum.UserInputType.MouseButton1
                            and i.UserInputType == Enum.UserInputType.MouseButton1) then
            releaseDrag()
        end
    end)
    local api = {
        Set = function(v) apply(v, true) pcall(callback, v) Perf.cfgDirty() end,
        Get = function() return value end,
    }
    VisibleSliders[text] = api
    return api
end

local function Dropdown(page, text, options, default, callback, multi, emptyText)
    Perf.VisibleDropdowns = Perf.VisibleDropdowns or {}
    local cfgKey = text
    do
        local n = 1
        while Perf.VisibleDropdowns[cfgKey] do
            n = n + 1
            cfgKey = text .. " #" .. n
        end
    end
    local OH = 30
    local pending, pendingMulti
    local holder, el = row(page, 40)
    tagRow(holder, page, text)

    local selected = (not multi) and (default or options[1]) or nil
    local picked = {}
    if multi then
        if type(default) == "table" then
            for k, v in pairs(default) do
                if type(k) == "number" then picked[v] = true
                elseif v then picked[k] = true end
            end
        elseif default ~= nil then
            picked[default] = true
        end
    end
    local function isOn(opt)
        if multi then return picked[opt] == true end
        return opt == selected
    end
    local function summary()
        if not multi then
            if #options == 0 then return emptyText or "None" end
            return tostring(selected or "Select")
        end
        local names = {}
        for _, opt in ipairs(options) do
            if picked[opt] then names[#names + 1] = tostring(opt) end
        end
        return #names > 0 and table.concat(names, ", ") or "None"
    end
    local function calcPillW()
        local w = 84
        for _, o in ipairs(options) do
            w = math.max(w, textW(o, 12, FONT.Medium) + 34)
        end
        return math.clamp(w, 84, 170)
    end
    local pillW = calcPillW()

    local lbl = label(el, {
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -(pillW + 26), 1, 0),
        Text = text, Font = FONT.Regular, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local pill = new("TextButton", {
        Size = UDim2.fromOffset(pillW, 26),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        BackgroundColor3 = "$Surface2",
        AutoButtonColor = false,
        Text = "",
        BorderSizePixel = 0,
    }, el)
    corner(pill, 7)
    local pillStroke = stroke(pill, "Accent", 1, 1)
    local valLbl = label(pill, {
        Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -26, 1, 0),
        Text = summary(), Font = FONT.Medium, TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local arrow = label(pill, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -11, 0.5, 0),
        Size = UDim2.fromOffset(14, 14), Text = "\226\128\186", Font = FONT.Bold, TextSize = 14,
        TextColor3 = "$Sub", TextXAlignment = Enum.TextXAlignment.Center, Rotation = 90,
    })

    local open, popup, blocker, list, searchBox = false, nil, nil, nil, nil
    local query = ""
    local function shownList()
        if query == "" then return options end
        local q = query:lower()
        local out = {}
        for _, o in ipairs(options) do
            if tostring(o):lower():find(q, 1, true) then out[#out + 1] = o end
        end
        return out
    end
    local function closeDD()
        if not open then return end
        open = false
        tw(arrow, { Rotation = 90 }, 0.15)
        tw(pillStroke, { Transparency = 1 }, 0.15)
        if popup then popup:Destroy() popup = nil end
        if blocker then blocker:Destroy() blocker = nil end
        list, searchBox = nil, nil
    end
    local function buildOptions()
        if not list then return end
        for _, ch in ipairs(list:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        local shown = shownList()
        if #shown == 0 then
            label(list, {
                Size = UDim2.new(1, 0, 0, OH),
                Text = (#options == 0) and (emptyText or "None") or "No results",
                TextSize = 12, TextColor3 = "$Mute", TextXAlignment = Enum.TextXAlignment.Center,
            })
            return
        end
        for i, opt in ipairs(shown) do
            local on = isOn(opt)
            local b = new("TextButton", {
                Size = UDim2.new(1, 0, 0, OH),
                LayoutOrder = i,
                BackgroundColor3 = "$AccentDim",
                BackgroundTransparency = (on and not multi) and 0 or 1,
                AutoButtonColor = false,
                Text = "",
                BorderSizePixel = 0,
            }, list)
            corner(b, 6)
            local tx = 10
            local box, boxStroke
            if multi then
                box = new("Frame", {
                    Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 8, 0.5, -7),
                    BackgroundColor3 = on and "$Accent" or "$Surface", BorderSizePixel = 0,
                }, b)
                corner(box, 3)
                boxStroke = stroke(box, on and "Accent" or "Stroke", 1)
                tx = 30
            end
            local t = label(b, {
                Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -(tx + 8), 1, 0),
                Text = tostring(opt), Font = on and FONT.Bold or FONT.Medium, TextSize = 12,
                TextColor3 = (on and not multi) and "$Accent" or "$Text",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            if not on then
                connect(b.MouseEnter, function() if not isOn(opt) then tw(b, { BackgroundTransparency = 0.6 }, 0.08) end end)
                connect(b.MouseLeave, function() if not isOn(opt) or multi then tw(b, { BackgroundTransparency = 1 }, 0.1) end end)
            end
            b.MouseButton1Click:Connect(function()
                if multi then
                    picked[opt] = (not picked[opt]) or nil
                    local nowOn = picked[opt] == true
                    tw(box, { BackgroundColor3 = nowOn and Theme.Accent or Theme.Surface }, 0.1)
                    tw(boxStroke, { Color = nowOn and Theme.Accent or Theme.Stroke }, 0.1)
                    t.Font = nowOn and FONT.Bold or FONT.Medium
                    valLbl.Text = summary()
                    local out = {}
                    for k in pairs(picked) do out[k] = true end
                    pendingMulti = nil
                    pcall(callback, out)
                    Perf.cfgDirty()
                    return
                end
                selected = opt
                pending = nil
                valLbl.Text = summary()
                closeDD()
                pcall(callback, opt)
                Perf.cfgDirty()
            end)
        end
    end
    local function openDD()
        if open then return end
        open = true
        query = ""
        tw(arrow, { Rotation = -90 }, 0.15)
        tw(pillStroke, { Transparency = 0 }, 0.15)
        blocker = new("TextButton", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
            AutoButtonColor = false, ZIndex = 40,
        }, Window)
        blocker.MouseButton1Click:Connect(closeDD)
        local hasSearch = #options > 7
        local SH = hasSearch and 38 or 0
        local rows = math.min(math.max(#options, 1), 6)
        local h = math.min(SH + rows * (OH + 2) + 10, WIN_H - 16)
        local pw = math.clamp(math.max(pillW, 180), 120, WIN_W - 16)
        local s = math.max(WinScale.Scale, 0.01)
        local relX = (pill.AbsolutePosition.X - Window.AbsolutePosition.X) / s
        local relY = (pill.AbsolutePosition.Y - Window.AbsolutePosition.Y) / s
        local pwPx, phPx = pill.AbsoluteSize.X / s, pill.AbsoluteSize.Y / s
        local x = math.clamp(relX + pwPx - pw, 8, WIN_W - pw - 8)
        local y = relY + phPx + 4
        if y + h > WIN_H - 8 then y = relY - h - 4 end
        y = math.max(8, y)
        popup = new("Frame", {
            Size = UDim2.fromOffset(pw, h),
            Position = UDim2.fromOffset(x, y),
            BackgroundColor3 = "$Surface",
            BorderSizePixel = 0,
            ZIndex = 41,
        }, Window)
        corner(popup, 9)
        stroke(popup, "Stroke", 1)
        local popScale = new("UIScale", { Scale = 0.9 }, popup)
        tw(popScale, { Scale = 1 }, 0.16, ES.Quint)
        if hasSearch then
            local sf = new("Frame", {
                Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 6),
                BackgroundColor3 = "$Surface2", BorderSizePixel = 0,
            }, popup)
            corner(sf, 5)
            searchBox = new("TextBox", {
                Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0),
                BackgroundTransparency = 1, Text = "", PlaceholderText = "Search",
                PlaceholderColor3 = "$Mute", TextColor3 = "$Text", Font = FONT.Regular,
                TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
            }, sf)
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                query = searchBox.Text
                buildOptions()
                if list then list.CanvasPosition = Vector2.new(0, 0) end
            end)
        end
        list = new("ScrollingFrame", {
            Position = UDim2.fromOffset(0, SH),
            Size = UDim2.new(1, 0, 1, -SH),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = "$Off",
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, popup)
        new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5),
            PaddingTop = UDim.new(0, hasSearch and 2 or 5), PaddingBottom = UDim.new(0, 5),
        }, list)
        buildOptions()
        if not multi and selected then
            local idx = table.find(options, selected)
            if idx and idx > 4 then list.CanvasPosition = Vector2.new(0, (idx - 2) * (OH + 2)) end
        end
    end
    connect(pill.MouseButton1Click, function()
        if open then closeDD() else openDD() end
    end)
    connect(pill.MouseEnter, function() if not open then tw(pillStroke, { Transparency = 0.55 }, 0.12) end end)
    connect(pill.MouseLeave, function() if not open then tw(pillStroke, { Transparency = 1 }, 0.15) end end)
    pcall(function()
        connect(page.scroll:GetPropertyChangedSignal("CanvasPosition"), closeDD)
        connect(page.group:GetPropertyChangedSignal("Visible"), function()
            if not page.group.Visible then closeDD() end
        end)
        connect(Window:GetPropertyChangedSignal("Visible"), function()
            if not Window.Visible then closeDD() end
        end)
    end)
    holder.Destroying:Connect(closeDD)

    local api = {}
    function api.SetOptions(newOptions)
        closeDD()
        options = newOptions
        if multi then
            for k in pairs(picked) do
                if not table.find(options, k) then picked[k] = nil end
            end
            if pendingMulti then
                local added, all = false, true
                for k in pairs(pendingMulti) do
                    if table.find(options, k) then
                        if not picked[k] then picked[k] = true added = true end
                    else
                        all = false
                    end
                end
                if all then pendingMulti = nil end
                if added then
                    local out = {}
                    for k in pairs(picked) do out[k] = true end
                    task.defer(function() pcall(callback, out) end)
                end
            end
        elseif #options == 0 then
            selected = nil
        elseif pending ~= nil and table.find(options, pending) then
            selected = pending
            pending = nil
            task.defer(function() pcall(callback, selected) end)
        elseif not table.find(options, selected) then
            selected = options[1]
            task.defer(function() pcall(callback, selected) end)
        end
        pillW = calcPillW()
        pill.Size = UDim2.fromOffset(pillW, 26)
        lbl.Size = UDim2.new(1, -(pillW + 26), 1, 0)
        valLbl.Text = summary()
    end
    function api.Get() return multi and picked or selected end
    function api.Set(v)
        if multi then
            local want = {}
            if type(v) == "table" then
                for k, val in pairs(v) do
                    if type(k) == "number" then want[val] = true elseif val then want[k] = true end
                end
            end
            local any = false
            for _, o in ipairs(options) do
                if want[o] then picked[o] = true any = true end
            end
            for k in pairs(want) do
                if not table.find(options, k) then pendingMulti = want break end
            end
            valLbl.Text = summary()
            if any then
                local out = {}
                for k in pairs(picked) do out[k] = true end
                pcall(callback, out)
            end
        elseif v ~= nil then
            if table.find(options, v) then
                selected = v
                pending = nil
                valLbl.Text = summary()
                pcall(callback, v)
            else
                pending = v
            end
        end
    end
    Perf.VisibleDropdowns[cfgKey] = api
    return api
end

-- ---------------------------------------------------------------------
--  Pages and navigation
-- ---------------------------------------------------------------------
Loader.step("Registering pages")
local tabs, tabOrder, activeTab = {}, {}, nil
local PAGE_SUB = {
    Home          = "Your session at a glance",
    Info          = "Information and status",
    Main          = "Leveling, bosses, bones and materials",
    ["Farm Settings"] = "Weapon, fast attack and farm tuning",
    Auto          = "Raids, chests, berries and elite hunts",
    ["Sea Event"] = "Sailing, boats and sea entities",
    Fishing       = "Fishing automation",
    Dungeon       = "Raids and dungeon tools",
    Fruit         = "Fruit options and sniping",
    Trial         = "Races, trials and mirage",
    ESP           = "See players, fruits and more",
    Stats         = "Auto stat upgrades",
    Travel        = "Worlds and island teleports",
    Shop          = "Buy items, swords and fruits",
    Event         = "Upcoming events",
    Misc          = "Server tools and utilities",
    Performance   = "FPS boosters and cache cleaning",
    Settings      = "Config, safety and tools",
    Interface     = "Appearance and window options",
    Search        = "Find any feature across all tabs",
}
local NAV = {
    { items = { { "Home", "Home" }, { "Info", "Info" } } },
    { group = "FARMING", items = {
        { "Main", "Auto Farm" }, { "Farm Settings", "Farm Settings" }, { "Auto", "Automation" },
        { "Sea Event", "Sea Events" }, { "Fishing", "Fishing" }, { "Dungeon", "Raids" },
        { "Fruit", "Fruits" }, { "Trial", "Races & Trials" },
    } },
    { group = "TOOLS", items = {
        { "ESP", "ESP" }, { "Stats", "Stats" }, { "Travel", "Travel" },
        { "Shop", "Shop" }, { "Event", "Events" }, { "Misc", "Misc" },
    } },
    { group = "PREFERENCES", items = {
        { "Settings", "Settings" }, { "Performance", "Performance" }, { "Interface", "Interface" },
    } },
}

local function makePage(name)
    local group = new("CanvasGroup", {
        Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, Visible = false,
    }, Content)
    local scroll = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = "$Off",
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, group)
    new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18),
        PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 18),
    }, scroll)
    local page = { name = name, group = group, scroll = scroll, items = {}, rows = {} }
    function page.show()
        group.Visible = true
        group.GroupTransparency = 1
        scroll.Position = UDim2.fromOffset(0, 12)
        tw(group, { GroupTransparency = 0 }, 0.2)
        tw(scroll, { Position = UDim2.fromOffset(0, 0) }, 0.32, ES.Quint)
    end
    function page.hide() group.Visible = false end
    return page
end

local function styleTab(name, active)
    local t = tabs[name]
    if not t then return end
    tw(t.btn, { BackgroundTransparency = active and 0 or 1 }, 0.12)
    tw(t.txt, { TextColor3 = active and Theme.Text or Theme.Sub }, 0.12)
    if t.icon then
        local col = active and Theme.Accent or Theme.Mute
        if t.icon:IsA("TextLabel") then
            tw(t.icon, { TextColor3 = col }, 0.12)
        else
            for _, d in ipairs(t.icon:GetDescendants()) do
                if d:IsA("Frame") then tw(d, { BackgroundColor3 = col }, 0.12)
                elseif d:IsA("UIStroke") then tw(d, { Color = col }, 0.12) end
            end
            for _, d in ipairs(t.icon:GetChildren()) do
                if d:IsA("Frame") and d.BackgroundTransparency < 1 then tw(d, { BackgroundColor3 = col }, 0.12) end
            end
        end
    end
    t.txt.Font = active and FONT.Medium or FONT.Regular
    tw(t.btn, { BackgroundTransparency = active and 0 or 1 }, 0.12)
end
local function switchTab(name)
    local wasSearching = Search.active
    if wasSearching then Search.exit(true) end
    if activeTab == name and not wasSearching then return end
    local prev = activeTab
    activeTab = name
    if prev and tabs[prev] then
        styleTab(prev, false)
        tabs[prev].page.hide()
    end
    styleTab(name, true)
    PageTitle.Text = tabs[name].title
    PageSub.Text = PAGE_SUB[name] or ""
    tabs[name].page.show()
end

do
    local order = 0
    for _, g in ipairs(NAV) do
        if g.group then
            order = order + 1
            local gl = label(Nav, {
                Size = UDim2.new(1, 0, 0, 26), LayoutOrder = order,
                Text = g.group, Font = FONT.Medium, TextSize = 11, TextColor3 = "$Mute",
                TextYAlignment = Enum.TextYAlignment.Bottom,
            })
            new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4) }, gl)
        end
        for _, it in ipairs(g.items) do
            local key, title, icon = it[1], it[2], it[3] or "•"
            order = order + 1
            local b = new("TextButton", {
                Name = key,
                Size = UDim2.new(1, 0, 0, TOUCH_UI and 31 or 36),
                LayoutOrder = order,
                BackgroundColor3 = "$AccentDim",
                BackgroundTransparency = 1,
                AutoButtonColor = false,
                Text = "",
                BorderSizePixel = 0,
            }, Nav)
            corner(b, 8)
            local txt = label(b, {
                Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -24, 1, 0),
                Text = title, Font = FONT.Medium, TextSize = 13, TextColor3 = "$Sub",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            connect(b.MouseEnter, function()
                if activeTab ~= key then tw(b, { BackgroundTransparency = 0.6 }, 0.1) end
            end)
            connect(b.MouseLeave, function()
                if activeTab ~= key then tw(b, { BackgroundTransparency = 1 }, 0.12) end
            end)
            connect(b.MouseButton1Click, function() switchTab(key) end)
            tabs[key] = { btn = b, txt = txt, page = makePage(key), title = title }
            tabOrder[#tabOrder + 1] = key
        end
    end
    Theme.listeners[#Theme.listeners + 1] = function()
        for name in pairs(tabs) do styleTab(name, name == activeTab) end
    end
end

-- ---------------------------------------------------------------------
--  Search
--  Matching rows are moved onto the Search page and put back afterwards.
-- ---------------------------------------------------------------------
Loader.step("Indexing search")
do
    local MAX_RESULTS = 60
    local searchPage = makePage("Search")
    Search.page = searchPage
    local moved, tags = {}, {}
    local header = label(searchPage.scroll, {
        Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 0, TextSize = 12, TextColor3 = "$Sub",
    })
    local function restoreRows()
        for _, m in ipairs(moved) do
            local h = m.holder
            if h and h.Parent then
                h.LayoutOrder = m.order
                local tgt = (m.parent and m.parent.Parent) and m.parent or (m.pg and m.pg.scroll)
                if tgt then h.Parent = tgt end
                h.BackgroundTransparency = 1
                local fx = h:FindFirstChild("SearchFX")
                if fx then fx:Destroy() end
                local st = h:FindFirstChild("SearchStroke")
                if st then st:Destroy() end
                local dv = h:FindFirstChild("Divider")
                if dv then dv.Visible = m.div end
            end
        end
        table.clear(moved)
        for _, t in ipairs(tags) do t:Destroy() end
        table.clear(tags)
    end
    local function runSearch(q)
        restoreRows()
        local terms = {}
        for w in string.lower(q):gmatch("%S+") do terms[#terms + 1] = w end
        local hits, seq = {}, 0
        for _, name in ipairs(tabOrder) do
            local tab = tabs[name]
            local pg = tab.page
            for _, holder in ipairs(pg.rows) do
                if holder:IsDescendantOf(pg.scroll) then
                    seq = seq + 1
                    local lab = string.lower(holder:GetAttribute("STxt") or "")
                    local sec = string.lower(holder:GetAttribute("SSec") or "")
                    local hay = lab .. " " .. sec .. " " .. string.lower(tab.title)
                    local ok, inLabel = true, true
                    for _, w in ipairs(terms) do
                        if not hay:find(w, 1, true) then ok = false break end
                        if not lab:find(w, 1, true) then inLabel = false end
                    end
                    if ok then
                        hits[#hits + 1] = {
                            holder = holder, pg = pg, tab = tab.title,
                            sec = holder:GetAttribute("SSec") or "",
                            score = inLabel and 1 or 2, seq = seq,
                        }
                    end
                end
            end
        end
        table.sort(hits, function(a, b)
            if a.score ~= b.score then return a.score < b.score end
            return a.seq < b.seq
        end)
        local shown = math.min(#hits, MAX_RESULTS)
        for i = 1, shown do
            local h = hits[i]
            local crumb = h.sec ~= "" and (h.tab .. "  /  " .. h.sec) or h.tab
            tags[#tags + 1] = label(searchPage.scroll, {
                Size = UDim2.new(1, 0, 0, 16), LayoutOrder = i * 2,
                Text = crumb, Font = FONT.Medium, TextSize = 11, TextColor3 = "$Mute",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local dv = h.holder:FindFirstChild("Divider")
            moved[#moved + 1] = {
                holder = h.holder, parent = h.holder.Parent, order = h.holder.LayoutOrder,
                pg = h.pg, div = dv and dv.Visible or false,
            }
            if dv then dv.Visible = false end
            if h.holder:GetAttribute("InCard") then
                h.holder.BackgroundColor3 = Theme.Surface
                h.holder.BackgroundTransparency = 0
                local c = new("UICorner", { CornerRadius = UDim.new(0, 6) }, h.holder)
                c.Name = "SearchFX"
                local s = new("UIStroke", {
                    Color = Theme.Stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }, h.holder)
                s.Name = "SearchStroke"
            end
            h.holder.LayoutOrder = i * 2 + 1
            h.holder.Parent = searchPage.scroll
        end
        if #hits == 0 then
            header.Text = 'No features found for "' .. q .. '"'
        elseif #hits > shown then
            header.Text = "Showing " .. shown .. " of " .. #hits .. ' results for "' .. q .. '"'
        else
            header.Text = #hits .. (#hits == 1 and " result" or " results") .. ' for "' .. q .. '"'
        end
        searchPage.scroll.CanvasPosition = Vector2.new(0, 0)
    end
    function Search.exit(noShow)
        if not Search.active then return end
        Search.active = false
        if activeTab and tabs[activeTab] then
            PageTitle.Text = tabs[activeTab].title
            PageSub.Text = PAGE_SUB[activeTab] or ""
        end
        searchPage.hide()
        restoreRows()
        SearchBox.Text = ""
        if not noShow and activeTab then tabs[activeTab].page.show() end
    end
    function Search.refresh()
        if Search.active then
            local q = SearchBox.Text:match("^%s*(.-)%s*$")
            if q ~= "" then runSearch(q) end
        end
    end
    local tok = 0
    connect(SearchBox:GetPropertyChangedSignal("Text"), function()
        SearchClear.Visible = SearchBox.Text ~= ""
        tok = tok + 1
        local mine = tok
        task.delay(0.15, function()
            if mine ~= tok then return end
            local q = SearchBox.Text:match("^%s*(.-)%s*$")
            if q == "" then
                if Search.active then Search.exit() end
                return
            end
            if not Search.active then
                Search.active = true
                PageTitle.Text = "Search"
                PageSub.Text = PAGE_SUB.Search
                if activeTab then tabs[activeTab].page.hide() end
                searchPage.show()
            end
            runSearch(q)
        end)
    end)
    connect(SearchClear.MouseButton1Click, function()
        SearchBox.Text = ""
        if Search.active then Search.exit() end
    end)
end

-- ---------------------------------------------------------------------
--  Show / hide, dragging, launcher
-- ---------------------------------------------------------------------
function Perf.blurApply(on)
    pcall(function()
        if not blur.Parent then
            blur = new("BlurEffect", { Name = "TrigoBlur", Size = 0 }, Lighting)
        elseif blur.Parent ~= Lighting then
            blur.Parent = Lighting
        end
        blur.Enabled = true
    end)
end
task.spawn(function() -- keeps the blur alive if the game removes it
    while SG.Parent and not closing do
        if visible and blurOn then
            pcall(function()
                if not blur.Parent then blur = new("BlurEffect", { Name = "TrigoBlur", Size = Perf.BLUR }, Lighting) end
                if not blur.Enabled then blur.Enabled = true end
            end)
        end
        task.wait(1)
    end
end)

local animToken = 0
local function showUI()
    visible = true
    animToken = animToken + 1
    computeScale()
    Perf.blurApply(blurOn)
    Window.Visible = true
    WinScale.Scale = scaleBase * 0.94
    tw(WinScale, { Scale = scaleBase }, 0.22, ES.Quint)
    tw(blur, { Size = blurOn and Perf.BLUR or 0 }, 0.3)
    if Search.active and Search.page then Search.page.show()
    elseif activeTab then tabs[activeTab].page.show() end
end
local function hideUI()
    visible = false
    animToken = animToken + 1
    local tok = animToken
    tw(WinScale, { Scale = scaleBase * 0.94 }, 0.16, ES.Quad, ED.In)
    tw(blur, { Size = 0 }, 0.25)
    task.delay(0.17, function()
        if tok == animToken then Window.Visible = false end
    end)
end
Perf.openIntro = function() showUI() end

local minShift = 0
local function setMinimised(m)
    if m == minimised then return end
    minimised = m
    local p = Window.Position
    if m then minShift = (WIN_H - HEAD_H) / 2 * WinScale.Scale end
    tw(Window, {
        Size = UDim2.fromOffset(WIN_W, m and HEAD_H or WIN_H),
        Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + (m and -minShift or minShift)),
    }, 0.3, ES.Quint)
    if Perf.minBar then
        tw(Perf.minBar, {
            Size = m and UDim2.fromOffset(8, 8) or UDim2.fromOffset(10, 2),
            BackgroundTransparency = m and 1 or 0,
        }, 0.22, ES.Quint)
        tw(Perf.minStroke, { Transparency = m and 0 or 1 }, 0.22)
    end
end

local function makeDraggable(target, handle, onClick)
    local dragging, startInput, startPos, moved = false, nil, nil, false
    connect(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            startInput, startPos = input.Position, target.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    c:Disconnect()
                    if onClick and not moved then onClick() end
                end
            end)
        end
    end)
    connect(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                      or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startInput
            if d.Magnitude > 5 then moved = true end
            if moved or not onClick then
                target.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
end
makeDraggable(Window, Header)
makeDraggable(Window, Brand)

local TogHolder = new("Frame", {
    Name = "Launcher",
    Size = UDim2.fromOffset(44, 44),
    Position = UDim2.new(0, 12, 0.5, -22),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 50,
}, SG)
local TogBtn = new("TextButton", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = "$Surface",
    AutoButtonColor = false,
    Text = "",
    BorderSizePixel = 0,
}, TogHolder)
corner(TogBtn, 10)
do
    local lg = makeLogo(TogBtn, 28, "Accent")
    lg.AnchorPoint = Vector2.new(0.5, 0.5)
    lg.Position = UDim2.fromScale(0.5, 0.5)
end
local togStroke = stroke(TogBtn, "Stroke", 1)
local togScale = new("UIScale", { Scale = 1 }, TogBtn)
connect(TogBtn.MouseEnter, function() tw(togStroke, { Color = Theme.Accent }, 0.15) end)
connect(TogBtn.MouseLeave, function() tw(togStroke, { Color = Theme.Stroke }, 0.2) end)
local function toggleUI()
    if not ready or closing then return end
    tw(togScale, { Scale = 0.9 }, 0.08)
    task.delay(0.08, function() tw(togScale, { Scale = 1 }, 0.2, ES.Back) end)
    if visible then hideUI() else showUI() end
end
makeDraggable(TogHolder, TogBtn, toggleUI)
connect(UserInputService.InputBegan, function(input, gp)
    if gp then return end
    if input.KeyCode == TOGGLE_KEY then toggleUI() end
end)
connect(BtnMin.MouseButton1Click, function() setMinimised(not minimised) end)

-- ---------------------------------------------------------------------
--  Shutdown and close dialog
-- ---------------------------------------------------------------------
function TrigoRestoreHook()
    pcall(function()
        local h = TrigoHook
        if h and h.mt then
            TrigoHook = nil
            setreadonly(h.mt, false)
            h.mt.__namecall = h.orig
        end
    end)
end
local function shutdownNow()
    for k in pairs(_G) do
        if type(k) == "string" and type(_G[k]) == "boolean" and _G[k] == true then _G[k] = false end
    end
    TrigoRestoreHook()
    pcall(Loader.destroy)
    pcall(function() for _, fn in ipairs(Perf.onClose) do pcall(fn) end end)
    pcall(function() for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end end)
    pcall(function() SG:Destroy() end)
    pcall(function() blur:Destroy() end)
end
pcall(function()
    Players.PlayerRemoving:Connect(function(pl)
        if pl == player then shutdownNow() end
    end)
end)
pcall(function() player.OnTeleport:Connect(function() TrigoRestoreHook() end) end)
local function destroyUI()
    if closing then return end
    closing = true
    pcall(Loader.destroy)
    TrigoRestoreHook()
    _G.TrigoTravel, _G.TrigoEvent = false, false
    for _, fn in ipairs(Perf.onClose) do pcall(fn) end
    hideUI()
    tw(togScale, { Scale = 0 }, 0.25, ES.Back, ED.In)
    task.delay(0.45, function()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        SG:Destroy()
        blur:Destroy()
    end)
end
local confirmOpen = false
local function askClose()
    if closing or confirmOpen then return end
    if not visible then showUI() end
    confirmOpen = true
    local Dim = new("TextButton", {
        Name = "CloseConfirm", Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
        AutoButtonColor = false, Text = "", ZIndex = 60,
    }, Window)
    tw(Dim, { BackgroundTransparency = 0.5 }, 0.15)
    local Box = new("Frame", {
        Size = UDim2.fromOffset(250, 112),
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        BackgroundColor3 = "$Surface", BorderSizePixel = 0, ZIndex = 61,
    }, Dim)
    corner(Box, 8)
    stroke(Box, "Stroke", 1)
    local boxScale = new("UIScale", { Scale = 0.88 }, Box)
    tw(boxScale, { Scale = 1 }, 0.25, ES.Back)
    label(Box, {
        Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 20),
        Text = "Close Trigo Hub?", Font = FONT.Bold, TextSize = 14,
    })
    label(Box, {
        Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -32, 0, 30),
        Text = "This unloads the script and stops every running feature.",
        TextSize = 12, TextColor3 = "$Sub", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
    })
    local function popBtn(txt, x, key, textKey)
        local b = new("TextButton", {
            Size = UDim2.new(0.5, -20, 0, 30),
            Position = UDim2.new(x, x == 0 and 16 or 4, 1, -42),
            BackgroundColor3 = key, AutoButtonColor = false, Text = txt,
            Font = FONT.Medium, TextSize = 13, TextColor3 = textKey, BorderSizePixel = 0,
        }, Box)
        corner(b, 5)
        return b
    end
    local BtnCancel = popBtn("Cancel", 0, "$Surface2", "$Text")
    local BtnSure   = popBtn("Close", 0.5, "$Red", WHITE)
    local function dismiss()
        confirmOpen = false
        tw(Dim, { BackgroundTransparency = 1 }, 0.12)
        task.delay(0.14, function() Dim:Destroy() end)
        Box.Visible = false
    end
    BtnCancel.MouseButton1Click:Connect(dismiss)
    Dim.MouseButton1Click:Connect(dismiss)
    BtnSure.MouseButton1Click:Connect(function()
        confirmOpen = false
        Dim:Destroy()
        destroyUI()
    end)
end
connect(BtnClose.MouseButton1Click, askClose)
-- ---------------------------------------------------------------------
--  Home
-- ---------------------------------------------------------------------
Loader.step("Building home and stats")
local live = {}
local StatsService = game:GetService("Stats")
local function pingMs()
    local ok, v = pcall(function()
        return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and math.floor(v + 0.5) or nil
end
do
    local p = tabs.Home.page
    -- profile card
    local _, card = row(p, TOUCH_UI and 76 or 88)
    do
        local wash = new("Frame", {
            Size = UDim2.fromScale(1, 1), BackgroundColor3 = "$Accent", BorderSizePixel = 0,
        }, card)
        corner(wash, 10)
        new("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.6, 1),
                NumberSequenceKeypoint.new(1, 1),
            }),
        }, wash)
    end
    local avatar = new("ImageLabel", {
        Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(16, 18),
        BackgroundColor3 = "$Surface2", BorderSizePixel = 0,
    }, card)
    round(avatar)
    stroke(avatar, "Accent", 2, 0.2)
    local avatarMask = label(avatar, {
        Size = UDim2.fromScale(1, 1), Text = "?", Font = FONT.Bold, TextSize = 18, TextColor3 = "$Sub",
        TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 2,
    })
    task.spawn(function()
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId,
                Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if ok and avatar.Parent then avatar.Image = img end
    end)
    label(card, {
        Position = UDim2.fromOffset(82, 14), Size = UDim2.new(1, -210, 0, 12),
        Text = "WELCOME BACK", Font = FONT.Medium, TextSize = 9, TextColor3 = "$Mute",
    })
    local nameLbl = label(card, {
        Position = UDim2.fromOffset(82, 29), Size = UDim2.new(1, -210, 0, 22),
        Text = shownName(), Font = FONT.Bold, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local userLbl = label(card, {
        Position = UDim2.fromOffset(82, 52), Size = UDim2.new(1, -210, 0, 16),
        Text = "@" .. player.Name, TextSize = 11, TextColor3 = "$Mute",
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    -- status chip (executor)
    local function chip(y)
        local c = new("Frame", {
            Size = UDim2.fromOffset(60, 20), AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -12, 0, y), BackgroundColor3 = "$Surface2", BorderSizePixel = 0,
        }, card)
        round(c)
        local d = new("Frame", {
            Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(9, 7),
            BackgroundColor3 = Theme.Green, BorderSizePixel = 0,
        }, c)
        round(d)
        local t = label(c, {
            Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -27, 1, 0),
            Text = "", Font = FONT.Medium, TextSize = 11, TextColor3 = "$Sub",
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local function set(text, color)
            t.Text = text
            c.Size = UDim2.fromOffset(math.clamp(math.ceil(textW(text, 11, FONT.Medium)) + 32, 60, 140), 20)
            d.BackgroundColor3 = color
        end
        return set
    end
    local setExec, setEngine = chip(11), chip(35)
    pcall(function()
        local function executorName()
            local ok, n = pcall(function() return identifyexecutor() end)
            if ok and type(n) == "string" and n ~= "" then return n end
            ok, n = pcall(function() return getexecutorname() end)
            if ok and type(n) == "string" and n ~= "" then return n end
            return nil
        end
        local names = {
            "getrawmetatable", "setreadonly", "newcclosure", "getnamecallmethod",
            "getconnections", "getsenv", "getupvalues", "getgc", "getfenv",
            "cloneref", "setfpscap", "writefile", "readfile", "isfile",
            "fireproximityprompt", "queue_on_teleport", "hookfunction",
        }
        local env = _G
        if type(getgenv) == "function" then
            local okEnv, g = pcall(getgenv)
            if okEnv and type(g) == "table" then env = g end
        end
        local miss = 0
        for _, key in ipairs(names) do
            if type(env[key]) ~= "function" and type(_G[key]) ~= "function" then miss = miss + 1 end
        end
        local ex = executorName()
        if not ex then setExec("Unknown executor", Theme.Red)
        elseif miss == 0 then setExec(ex, Theme.Green)
        elseif miss <= 4 then setExec(ex, Theme.Yellow)
        else setExec(ex, Theme.Red) end
    end)

    setEngine("Engine loading", Theme.Yellow)
    function Perf.engineStatus(ok)
        if ok then setEngine("Engine ready", Theme.Green) else setEngine("Engine error", Theme.Red) end
    end

    -- FPS and ping tiles (plain text)
    local sessionStart = os.clock()
    local function fmtDur(sec)
        sec = math.max(0, math.floor(sec))
        if sec >= 3600 then return string.format("%dh %02dm", sec // 3600, (sec % 3600) // 60) end
        return string.format("%dm %02ds", sec // 60, sec % 60)
    end
    local function good(v, a, b, inverse)
        if inverse then return v < a and Theme.Green or (v < b and Theme.Yellow or Theme.Red) end
        return v >= a and Theme.Green or (v >= b and Theme.Yellow or Theme.Red)
    end
    local _, grid = row(p, 62, true)
    local function tile(idx, title)
        local c = new("Frame", {
            Size = UDim2.new(0.5, -4, 1, 0),
            Position = UDim2.new((idx - 1) * 0.5, (idx - 1) * 4, 0, 0),
            BackgroundColor3 = "$Surface", BorderSizePixel = 0,
        }, grid)
        corner(c, 9)
        stroke(c, "Stroke", 1, 0.62)
        label(c, {
            Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -18, 0, 14),
            Text = title, Font = FONT.Medium, TextSize = 11, TextColor3 = "$Mute",
        })
        return label(c, {
            Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -18, 0, 25),
            Text = "--", Font = FONT.Mono, TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd,
        })
    end
    local fpsV, pingV = tile(1, "FPS"), tile(2, "Ping")

    -- server card
    local _, srv = row(p, 152)
    local gameName = label(srv, {
        Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 20),
        Text = (game.Name ~= "" and game.Name or "Current server"), Font = FONT.Bold, TextSize = 14,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    task.spawn(function()
        local ok, info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)
        if ok and type(info) == "table" and info.Name and gameName.Parent then gameName.Text = info.Name end
    end)
    local jobShort = game.JobId ~= "" and (game.JobId:sub(1, 8) .. "...") or "n/a"
    label(srv, {
        Position = UDim2.fromOffset(16, 33), Size = UDim2.new(1, -32, 0, 14),
        Text = "Job " .. jobShort .. "  \194\183  Place " .. tostring(game.PlaceId),
        Font = FONT.Mono, TextSize = 10, TextColor3 = "$Mute", TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local function stat(idx, caption)
        local x = (idx - 1) / 3
        local v = label(srv, {
            Position = UDim2.new(x, 16, 0, 58), Size = UDim2.new(1 / 3, -16, 0, 20),
            Text = "--", Font = FONT.Mono, TextSize = 14,
        })
        label(srv, {
            Position = UDim2.new(x, 16, 0, 79), Size = UDim2.new(1 / 3, -16, 0, 14),
            Text = caption, Font = FONT.Medium, TextSize = 9, TextColor3 = "$Mute",
        })
        return v
    end
    local playersV, sessionV, ageV = stat(1, "PLAYERS"), stat(2, "SESSION"), stat(3, "SERVER AGE")
    local btnRow = new("Frame", {
        Position = UDim2.fromOffset(16, 102), Size = UDim2.new(1, -32, 0, 38), BackgroundTransparency = 1,
    }, srv)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, btnRow)
    local function srvBtn(order, text, fn)
        local b = new("TextButton", {
            Size = UDim2.new(1 / 3, -6, 1, 0), LayoutOrder = order, BackgroundColor3 = "$Surface2",
            AutoButtonColor = false, Text = text, Font = FONT.Medium, TextSize = 12,
            TextColor3 = "$Text", BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd,
        }, btnRow)
        corner(b, 8)
        local st = stroke(b, "Accent", 1, 1)
        local sc = new("UIScale", { Scale = 1 }, b)
        connect(b.MouseEnter, function() tw(st, { Transparency = 0.5 }, 0.12) end)
        connect(b.MouseLeave, function() tw(st, { Transparency = 1 }, 0.15) tw(sc, { Scale = 1 }, 0.12) end)
        connect(b.MouseButton1Down, function() tw(sc, { Scale = 0.96 }, 0.06) end)
        connect(b.MouseButton1Up, function() tw(sc, { Scale = 1 }, 0.2, ES.Back) end)
        connect(b.MouseButton1Click, function() pcall(fn) end)
    end
    srvBtn(1, "Rejoin", function()
        if game.JobId == "" then notify("Server", "Job ID not available here", 2) return end
        notify("Server", "Rejoining this server...", 2)
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
    end)
    srvBtn(2, "Copy Job ID", function()
        local ok = pcall(function() setclipboard(game.JobId) end)
        notify("Server", ok and "Job ID copied" or "Clipboard not supported", 2)
    end)
    srvBtn(3, "Copy Place ID", function()
        local ok = pcall(function() setclipboard(tostring(game.PlaceId)) end)
        notify("Server", ok and "Place ID copied" or "Clipboard not supported", 2)
    end)

    live.update = function(fps, ping)
        fpsV.Text = tostring(fps)
        fpsV.TextColor3 = good(fps, 50, 30, false)
        if ping then
            pingV.Text = ping .. " ms"
            pingV.TextColor3 = good(ping, 90, 180, true)
        else
            pingV.Text = "--"
            pingV.TextColor3 = Theme.Text
        end
        playersV.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
        sessionV.Text = fmtDur(os.clock() - sessionStart)
        pcall(function() ageV.Text = fmtDur(workspace.DistributedGameTime) end)
    end

    Section(p, "Privacy")
    local anonT = Toggle(p, "Anonymous Mode", false, function(v)
        anonymous = v
        nameLbl.Text = shownName()
        userLbl.Text = v and "@hidden" or ("@" .. player.Name)
        footName.Text = shownName()
        avatar.ImageTransparency = v and 1 or 0
        avatarMask.Visible = v
        footAvatar.ImageTransparency = v and 1 or 0
        footMask.Visible = v
        notify("Anonymous Mode", v and "Name and avatar hidden" or "Name and avatar visible", 2)
    end, "Hide your name and avatar across the hub")

end

-- ---------------------------------------------------------------------
--  Info: live server info in one section
--  Islands, sea entities, bosses, fruit on the map, normal + Mirage stock
--  with restock timers, and a short "recommended now" line.
-- ---------------------------------------------------------------------
Loader.step("Building server info")
do
  local okInfo, errInfo = pcall(function()
    local p = tabs.Info.page
    local RS = game:GetService("ReplicatedStorage")
    local WS = game:GetService("Workspace")
    local Light = game:GetService("Lighting")

    local okG, G = pcall(function() return getgenv() end)
    local ENV = (okG and type(G) == "table") and G or _G

    local function path(root, ...)
        local cur = root
        for _, n in ipairs({ ... }) do
            if not cur then return nil end
            cur = cur:FindFirstChild(n)
        end
        return cur
    end
    local function alive(m)
        local h = m and m:FindFirstChildOfClass("Humanoid")
        return (not h) or h.Health > 0
    end
    local function hex(c)
        return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
    end
    local function fmtCd(sec)
        sec = math.max(0, math.floor(sec))
        local h, m, s = sec // 3600, (sec % 3600) // 60, sec % 60
        if h > 0 then return string.format("%dh %02dm %02ds", h, m, s) end
        return string.format("%dm %02ds", m, s)
    end
    local function money(n)
        if n >= 1e6 then
            local v = math.floor(n / 1e5 + 0.5) / 10
            if v == math.floor(v) then return string.format("%dM", math.floor(v)) end
            return string.format("%.1fM", v)
        elseif n >= 1e3 then
            return string.format("%dK", math.floor(n / 1e3 + 0.5))
        end
        return tostring(math.floor(n))
    end
    local function lineCount(plain, size, width)
        local lines = 1
        pcall(function()
            local sz = TextService:GetTextSize(plain, size, FONT.Regular, Vector2.new(width, 1000))
            lines = math.max(1, math.floor(sz.Y / (size + 2) + 0.5))
        end)
        return lines
    end

    Section(p, "Server Info")

    -- plain row: name on the left, state on the right with a dot
    local function statusRow(title)
        local _, el = row(p, 34, true)
        label(el, {
            Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, -16, 1, 0),
            Text = title, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local dot = new("Frame", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0),
            Size = UDim2.fromOffset(7, 7), BackgroundColor3 = Theme.Mute, BorderSizePixel = 0,
        }, el)
        round(dot)
        local val = label(el, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -32, 0, 0),
            Size = UDim2.new(0.5, -32, 1, 0), Text = "--", Font = FONT.Medium, TextSize = 12,
            TextColor3 = "$Mute", TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local last
        return function(text, color)
            local key = text .. tostring(color)
            if key == last then return end
            last = key
            val.Text = text
            val.TextColor3 = color
            dot.BackgroundColor3 = color
        end
    end
    local function spawnRow(title)
        local set = statusRow(title)
        return function(on, onText)
            if on then set(onText or "Spawned", Theme.Green) else set("Not spawned", Theme.Mute) end
        end
    end

    -- stock row: title + restock timer, then the fruit list (height follows the list)
    local function stockRow(title)
        local holder, el = row(p, 60, true)
        local titleLbl = label(el, {
            Position = UDim2.fromOffset(16, 6), Size = UDim2.new(0.5, -16, 0, 22),
            Text = title, TextSize = 13,
        })
        local cd = label(el, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 6),
            Size = UDim2.new(0.5, -16, 0, 22), Text = "--", Font = FONT.Mono, TextSize = 11,
            TextColor3 = "$Mute", TextXAlignment = Enum.TextXAlignment.Right,
        })
        local list = label(el, {
            Position = UDim2.fromOffset(16, 30), Size = UDim2.new(1, -32, 1, -34),
            Text = "Loading...", TextSize = 12, TextColor3 = "$Sub", TextWrapped = true,
            RichText = true, TextYAlignment = Enum.TextYAlignment.Top,
        })
        local lastPlain
        local function setList(rich, plain)
            if plain == lastPlain then return end
            lastPlain = plain
            list.Text = rich
            holder.Size = UDim2.new(1, 0, 0, 40 + lineCount(plain, 12, 290) * 15)
        end
        return cd, setList, titleLbl
    end

    -- recommendation row (height follows the text)
    local function noteRow()
        local holder, el = row(p, 60, true)
        label(el, {
            Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -32, 0, 18),
            Text = "Recommended now", Font = FONT.Medium, TextSize = 11, TextColor3 = "$Mute",
        })
        local body = label(el, {
            Position = UDim2.fromOffset(16, 25), Size = UDim2.new(1, -32, 1, -29),
            Text = "", TextSize = 12, TextColor3 = "$Text", TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
        })
        local last
        return function(text)
            if text == last then return end
            last = text
            body.Text = text
            holder.Size = UDim2.new(1, 0, 0, 36 + lineCount(text, 12, 290) * 15)
        end
    end

    local setNote = noteRow()
    local rPre, rFro, rMir, rKit = spawnRow("Prehistoric Island"), spawnRow("Frozen Island"),
        spawnRow("Mirage Island"), spawnRow("Kitsune Island")
    local setMoon = statusRow("Full Moon")
    local rBeast, rLevi, rTerror = spawnRow("Sea Beast"), spawnRow("Leviathan"), spawnRow("Terrorshark")
    local rIndra, rDough = spawnRow("Rip Indra"), spawnRow("Dough King")
    local setMapFruit = statusRow("Fruit on map")
    local cdNormal, listNormal = stockRow("Normal Stock")
    local cdMirage, listMirage, titleMirage = stockRow("Mirage Stock")

    -- ---- fruit stock + restock timers --------------------------------
    -- Normal restocks every 4h, Mirage every 2h, same on every server. The exact
    -- clock offset is not published in-game, so the timer starts as a UTC-aligned
    -- estimate (~) and locks onto the real moment the first time a stock change is seen.
    local stock = {
        normal = { period = 4 * 3600, anchor = tonumber(ENV.TrigoStockAnchorNormal), sig = nil, items = nil },
        mirage = { period = 2 * 3600, anchor = tonumber(ENV.TrigoStockAnchorMirage), sig = nil, items = nil },
    }
    for _, s in pairs(stock) do
        s.learned = (s.anchor ~= nil)
        s.anchor = s.anchor or 0
    end

    local function stockRemaining(s)
        return s.period - ((os.time() - s.anchor) % s.period)
    end
    local function fetchStock(advanced)
        local ok, res = pcall(function()
            local cf = path(RS, "Remotes", "CommF_")
            if not cf then return nil end
            if advanced then return cf:InvokeServer("GetFruits", true) end
            return cf:InvokeServer("GetFruits")
        end)
        if not ok or type(res) ~= "table" then return nil end
        local out = {}
        for _, f in pairs(res) do
            if type(f) == "table" and f.OnSale then
                out[#out + 1] = { name = tostring(f.Name), price = tonumber(f.Price) or 0 }
            end
        end
        table.sort(out, function(a, b) return a.price > b.price end)
        return out
    end
    local function renderStock(setList, items)
        if not items then
            setList("Could not read the stock right now.", "Could not read the stock right now.")
            return
        end
        if #items == 0 then
            setList("Nothing on sale.", "Nothing on sale.")
            return
        end
        local rich, plain = {}, {}
        local hi = hex(Theme.Accent)
        for _, it in ipairs(items) do
            local txt = it.name .. " " .. money(it.price)
            plain[#plain + 1] = txt
            if it.price >= 1000000 then
                rich[#rich + 1] = string.format('<font color="%s">%s</font>', hi, txt)
            else
                rich[#rich + 1] = txt
            end
        end
        setList(table.concat(rich, "  \194\183  "), table.concat(plain, "  \194\183  "))
    end
    local function applyStock(key, setList, items)
        local s = stock[key]
        if items then
            local names = {}
            for _, it in ipairs(items) do names[#names + 1] = it.name end
            table.sort(names)
            local sig = table.concat(names, ",")
            if s.sig and sig ~= s.sig then
                local now = os.time()
                local off = (now - s.anchor) % s.period
                local err = math.min(off, s.period - off)
                if not s.learned or err > 45 then
                    s.anchor, s.learned = now - 8, true
                    ENV[key == "normal" and "TrigoStockAnchorNormal" or "TrigoStockAnchorMirage"] = s.anchor
                end
            end
            s.sig, s.items = sig, items
        end
        renderStock(setList, s.items)
    end

    -- ---- world state -------------------------------------------------
    local S = { mirage = false, kitsune = false, prehistoric = false, frozen = false,
                moon = 0, fruit = nil, fruitCount = 0 }
    local MOON = {
        ["http://www.roblox.com/asset/?id=9709149431"] = 5, ["http://www.roblox.com/asset/?id=9709149052"] = 4,
        ["http://www.roblox.com/asset/?id=9709143733"] = 3, ["http://www.roblox.com/asset/?id=9709150401"] = 2,
        ["http://www.roblox.com/asset/?id=9709149680"] = 1,
    }
    local function refreshWorld()
        local loc = path(WS, "_WorldOrigin", "Locations")
        S.mirage = loc ~= nil and loc:FindFirstChild("Mirage Island") ~= nil
        S.prehistoric = loc ~= nil and loc:FindFirstChild("Prehistoric Island") ~= nil
        S.frozen = loc ~= nil and loc:FindFirstChild("Frozen Dimension") ~= nil
        S.kitsune = path(WS, "Map", "KitsuneIsland") ~= nil
        rMir(S.mirage) rPre(S.prehistoric) rFro(S.frozen) rKit(S.kitsune)

        pcall(function()
            local id = Light:FindFirstChild("Sky") and Light.Sky.MoonTextureId
            S.moon = MOON[id] or 0
        end)
        if S.moon == 5 then setMoon("Full Moon", Theme.Green)
        else setMoon(S.moon .. "/5", Theme.Mute) end

        local beasts = WS:FindFirstChild("SeaBeasts")
        rBeast(beasts ~= nil and beasts:FindFirstChild("SeaBeast1") ~= nil)
        rLevi(beasts ~= nil and beasts:FindFirstChild("Leviathan") ~= nil)
        local enemies = WS:FindFirstChild("Enemies")
        local shark = false
        if enemies then
            for _, m in ipairs(enemies:GetChildren()) do
                if m.Name == "Terrorshark" and alive(m) then shark = true break end
            end
        end
        rTerror(shark)
        local function boss(...)
            for _, n in ipairs({ ... }) do
                if RS:FindFirstChild(n) or (enemies and enemies:FindFirstChild(n)) then return true end
            end
            return false
        end
        rIndra(boss("rip_indra True Form", "rip_indra"))
        rDough(boss("Dough King"))

        S.fruit, S.fruitCount = nil, 0
        for _, c in ipairs(WS:GetChildren()) do
            if string.find(c.Name, "Fruit", 1, true) then
                local h = c:FindFirstChild("Handle")
                if h and h:IsA("BasePart") then
                    S.fruitCount = S.fruitCount + 1
                    S.fruit = S.fruit or c.Name
                end
            end
        end
        if S.fruit then
            setMapFruit(S.fruitCount > 1 and (S.fruit .. "  +" .. (S.fruitCount - 1)) or S.fruit, Theme.Green)
        else
            setMapFruit("None", Theme.Mute)
        end
    end

    local function refreshNote()
        local tips = {}
        if S.fruit then
            tips[#tips + 1] = "A fruit is lying on the map (" .. S.fruit .. "). Grab it before it despawns."
        end
        local beli
        pcall(function() beli = player.Data.Beli.Value end)
        if beli then
            local best, from
            for key, label_ in pairs({ normal = "Normal", mirage = "Mirage" }) do
                for _, it in ipairs(stock[key].items or {}) do
                    if it.price <= beli and it.price >= 1000000 and (not best or it.price > best.price) then
                        best, from = it, label_
                    end
                end
            end
            if best then
                tips[#tips + 1] = "You can afford " .. best.name .. " (" .. money(best.price) .. ") from the " .. from .. " stock."
            end
        end
        if S.mirage and S.moon == 5 then
            tips[#tips + 1] = "Mirage Island is up on a Full Moon. Best window for race progress and the Advanced Fruit Dealer."
        elseif S.mirage then
            tips[#tips + 1] = "Mirage Island is up. The Advanced Fruit Dealer and Blue Gear are there."
        elseif S.moon == 5 then
            tips[#tips + 1] = "Full Moon is active. Keep an eye out for Mirage Island."
        end
        if S.kitsune then tips[#tips + 1] = "Kitsune Island is up. Collect Azure Embers." end
        if S.prehistoric then tips[#tips + 1] = "Prehistoric Island is up. Run the volcano event for Dino Bones and Dragon Eggs." end
        if S.frozen then tips[#tips + 1] = "Frozen Dimension is up. Leviathan hunt." end
        while #tips > 3 do tips[#tips] = nil end
        if #tips == 0 then
            setNote("Nothing special right now. Everything on this page updates by itself.")
        else
            setNote("\226\128\162 " .. table.concat(tips, "\n\226\128\162 "))
        end
    end

    local function refreshTimers()
        for key, cdLbl in pairs({ normal = cdNormal, mirage = cdMirage }) do
            local s = stock[key]
            cdLbl.Text = (s.learned and "" or "~") .. fmtCd(stockRemaining(s))
        end
        titleMirage.Text = S.mirage and "Mirage Stock" or "Mirage Stock  (dealer not up)"
    end

    local function infoOpen() return visible and activeTab == "Info" end

    task.spawn(function() -- world scan + countdowns
        local tick = 0
        while SG.Parent and not closing do
            if infoOpen() then
                tick = tick + 1
                pcall(refreshTimers)
                if tick % 2 == 1 then
                    pcall(refreshWorld)
                    pcall(refreshNote)
                end
            end
            task.wait(1)
        end
    end)
    task.spawn(function() -- stock polling (slower while the tab is hidden, still tracks restocks)
        task.wait(3)
        while SG.Parent and not closing do
            local n = fetchStock(false)
            if closing then break end
            pcall(applyStock, "normal", listNormal, n)
            local m = fetchStock(true)
            if closing then break end
            pcall(applyStock, "mirage", listMirage, m)
            task.wait(infoOpen() and 15 or 45)
        end
    end)
    setNote("Reading the server...")
    pcall(refreshWorld)
    pcall(refreshTimers)
  end)
  if not okInfo then warn("[TrigoHub] info page: " .. tostring(errInfo)) end
end


do -- FPS counter drives the footer and the Home tiles
    local frames, acc = 0, 0
    connect(RunService.Heartbeat, function(dt)
        frames = frames + 1
        acc = acc + dt
        if acc >= 0.5 then
            local fps = math.floor(frames / acc + 0.5)
            frames, acc = 0, 0
            if visible then
                local ping = pingMs()
                footStat.Text = fps .. " FPS" .. (ping and ("  \194\183  " .. ping .. " ms") or "")
                if live.update then live.update(fps, ping) end
            end
        end
    end)
end
local Features = {}
function Perf.unstuck()
    pcall(function()
        shouldTween = false
        getgenv().OnFarm = false
        local char = game:GetService("Players").LocalPlayer.Character
        if not char then return end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BodyMover") then
                d:Destroy()
            elseif d:IsA("BasePart") then
                if d.Anchored then d.Anchored = false end
            end
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
            hum.Sit = false
            if hum.WalkSpeed <= 0 then hum.WalkSpeed = 16 end
            if hum.UseJumpPower then
                if hum.JumpPower <= 0 then hum.JumpPower = 50 end
            elseif hum.JumpHeight <= 0 then
                hum.JumpHeight = 7.2
            end
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end)
end
pcall(function() getgenv().TrigoFeatures = Features end)
local Core = {
    loaded = false,
    Toggles = {}, Dropdowns = {}, Sliders = {}, defaults = {},
    ToggleList = {}, DropdownList = {}, SliderList = {}, ButtonList = {}, InputList = {},
    RenderedToggles = {}, RenderedDropdowns = {}, RenderedSliders = {},
}
do
local DEFAULT_DROPDOWNS = { ["Select Weapon"] = true, ["Select Island"] = true,
                            ["Choose Material"] = true, ["Select Boss"] = true, ["Quest Mode"] = true }
local DEFAULT_SLIDERS   = {}
Core.DEAD = {
    ["Auto Select Dungeon Chip"] = true,
    ["Buy Dungeon Chips [Devil Fruit]"] = true, ["Buy Microchip Law"] = true, ["Start Law Raids"] = true,
    ["Travel East Blue (World 1)"] = true,
    ["Travel Dressrosa (World 2)"] = true, ["Travel Zou (World 3)"] = true,
    ["requestEntrance"] = true, ["Select Portal"] = true, ["Rain Fruits (Client)"] = true,
}
local function stub()
    return setmetatable({}, { __index = function() return function() end end })
end
local function noop() end
local function makeBox(tabName, groupName)
    local b = {}
    local function meta(o)
        o = o or {}
        o.tab = tabName or "Miscellaneous"
        o.group = groupName or "Other"
        return o
    end
    function b:AddToggle(_, options)
        local o = meta(options)
        local label = o.Text or ("toggle" .. tostring(#Core.ToggleList + 1))
        if Core.DEAD[label] then return stub() end
        local e = { text = label, tab = o.tab, group = o.group,
                    cb = o.Callback or noop, state = o.Default and true or false }
        Core.ToggleList[#Core.ToggleList + 1] = e
        Core.Toggles[label] = e
        if e.state then Core.defaults[#Core.defaults + 1] = function() e.cb(true) end end
        return stub()
    end
    function b:AddDropdown(_, options)
        local o = meta(options)
        local label = o.Text or "dropdown"
        if Core.DEAD[label] then return stub() end
        local e = { text = label, tab = o.tab, group = o.group,
                    cb = o.Callback or noop, values = o.Values or {}, default = o.Default,
                    multi = o.Multi and true or false }
        Core.DropdownList[#Core.DropdownList + 1] = e
        Core.Dropdowns[label] = e
        if DEFAULT_DROPDOWNS[label] then
            Core.defaults[#Core.defaults + 1] = function()
                local d = e.default
                if type(d) == "number" then d = e.values[d] end
                if d ~= nil then e.value = d e.cb(d) end
            end
        end
        return stub()
    end
    function b:AddSlider(a, c)
        local o = meta(type(a) == "table" and a or c or {})
        local label = o.Text or "slider"
        local e = { text = label, tab = o.tab, group = o.group,
                    cb = o.Callback or noop, min = o.Min or 0, max = o.Max or 100,
                    default = o.Default or o.Min or 0 }
        Core.SliderList[#Core.SliderList + 1] = e
        Core.Sliders[label] = e
        if DEFAULT_SLIDERS[label] then
            Core.defaults[#Core.defaults + 1] = function() e.cb(e.default) end
        end
        return stub()
    end
    function b:AddButton(options)
        local o = meta(options)
        if Core.DEAD[o.Text] then return stub() end
        local e = {
            text = o.Text or "Button", tab = o.tab, group = o.group,
            cb = o.Func or o.Callback or noop,
        }
        Core.ButtonList[#Core.ButtonList + 1] = e
        local handle = stub()
        -- Btn:AddButton({...}) puts a second button beside this one in the same row
        rawset(handle, "AddButton", function(_, options2)
            local o2 = meta(options2)
            if Core.DEAD[o2.Text] or e.pair then return stub() end
            local e2 = {
                text = o2.Text or "Button", tab = o2.tab, group = o2.group,
                cb = o2.Func or o2.Callback or noop, pairedTo = e,
            }
            e.pair = e2
            Core.ButtonList[#Core.ButtonList + 1] = e2
            return stub()
        end)
        return handle
    end
    function b:AddLabel() return stub() end
    function b:AddInput(_, options)
        local o = meta(options)
        Core.InputList[#Core.InputList + 1] = {
            text = o.Text or "Input", tab = o.tab, group = o.group,
            default = o.Default or "", placeholder = o.Placeholder or "",
            cb = o.Callback or noop,
        }
        return stub()
    end
    return b
end
local function makeLib()
    local lib = {}
    function lib.ToggleUI() end
    function lib:Notify(o)
        o = o or {}
        local fix = function(s) return (tostring(s or ""):gsub("Trigo Hub", "Trigo Hub")) end
        notify(fix(o.Title), fix(o.Description), o.Duration or 3)
    end
    function lib:CreateWindow()
        local win = {}
        function win:AddTab(tabName)
            local tab = {}
            function tab:AddLeftGroupbox(groupName)  return makeBox(tabName, groupName) end
            function tab:AddRightGroupbox(groupName) return makeBox(tabName, groupName) end
            return tab
        end
        return win
    end
    return lib
end
local CoreUI = {}
function CoreUI.dropdown(page, text, label)
    local e = Core.Dropdowns[text]
    if not e or #e.values == 0 then return end
    Core.RenderedDropdowns[e] = true
    local default = e.value
    if default == nil then
        default = type(e.default) == "number" and e.values[e.default] or e.default
    end
    if default == nil then default = e.values[1] end
    local dd = Dropdown(page, label or text, e.values, default, function(opt)
        e.value = opt
        pcall(e.cb, opt)
    end, nil, "No live boss")
    if e.value == nil then
        e.value = default
        task.defer(function() pcall(e.cb, e.value) end)
    end
    return dd, e
end
function CoreUI.toggle(page, text, label)
    local e = Core.Toggles[text]
    if not e then return end
    Core.RenderedToggles[e] = true
    Toggle(page, label or text, e.state, function(on)
        e.state = on
        pcall(e.cb, on)
        if not on then pcall(TweenEvaluate) end
    end)
end
local function Feature(page, label, key, coreText)
    coreText = coreText or label
    local engineEntry = Core.Toggles[coreText]
    if engineEntry then Core.RenderedToggles[engineEntry] = true end
    Features[key or label] = false
    local t
    t = Toggle(page, label, false, function(on)
        local e = Core.Toggles[coreText]
        if on and not Core.loaded then
            notify(label, "Engine still loading, try again in a moment", 2)
            task.defer(function() t.Set(false) end)
            return
        end
        if on and not e then
            notify(label, "Not available in this world", 2)
            task.defer(function() t.Set(false) end)
            return
        end
        if not e then return end
        Features[key or label] = on
        e.state = on
        local ok, err = pcall(e.cb, on)
        if not on then pcall(TweenEvaluate) end
        if not ok then notify(label, "Error: " .. tostring(err):sub(1, 60), 3) end
        notify(label, on and "Enabled" or "Disabled", 2)
    end)
end
local Trv = { token = 0, island = nil }
local function engineReady()
    if not Core.loaded or type(_tp) ~= "function" then
        notify("Engine", "Still loading, try again in a moment", 2)
        return false
    end
    return true
end
local function myRoot()
    local c = player.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function cfOf(inst)
    if not inst then return nil end
    if inst:IsA("BasePart") then return inst.CFrame end
    if inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetPivot() end)
        if ok then return cf end
    end
    return nil
end
function Trv.stop(silent)
    Trv.token += 1
    _G.TrigoTravel = false
    pcall(function()
        if FPS.LastTween then FPS.LastTween:Cancel() end
    end)
    if not silent then notify("Travel", "Stopped", 2) end
end
function Trv.go(target, label, onDone)
    if not engineReady() then
        if onDone then pcall(onDone) end
        return
    end
    local cf = typeof(target) == "CFrame" and target or cfOf(target)
    if not cf then
        notify("Travel", (label or "Target") .. " not found here", 2)
        if onDone then pcall(onDone) end
        return
    end
    Trv.token += 1
    local tok = Trv.token
    -- The Locations markers are not always on the surface (some sit underground), so travel in two phases:
    -- 1) fly to a hover point well above the marker, 2) raycast down to the real ground and land there
    local base = cf.Position
    local dest = CFrame.new(base + Vector3.new(0, 400, 0))
    local final, nearSince
    _G.TrigoTravel = true
    -- Instant TP needs the Gravity fruit in hand: equip it now if we have it
    pcall(function()
        local ch = player.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local tool = ch and (ch:FindFirstChild("Gravity-Gravity") or player.Backpack:FindFirstChild("Gravity-Gravity"))
        if hum and tool and tool.Parent ~= ch then hum:EquipTool(tool) end
    end)
    notify("Travel", "Tweening to " .. tostring(label), 2)
    task.spawn(function()
        local t0, arrived = os.clock(), false
        while Trv.token == tok and not closing and os.clock() - t0 < 240 do
            local hrp = myRoot()
            if hrp then
                local pos = hrp.Position
                local flat = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(base.X, 0, base.Z)).Magnitude
                if final then
                    if (pos - final).Magnitude < 10 then
                        arrived = true
                        break
                    end
                    pcall(_tp, CFrame.new(final))
                elseif flat < 40 then
                    nearSince = nearSince or os.clock()
                    -- ground check straight down from above the island; skip non-collidable parts
                    local ignore = { player.Character }
                    for _, n in ipairs({ "Enemies", "Characters" }) do
                        local f = workspace:FindFirstChild(n)
                        if f then ignore[#ignore + 1] = f end
                    end
                    local params = RaycastParams.new()
                    params.FilterType = Enum.RaycastFilterType.Exclude
                    local origin = Vector3.new(base.X, pos.Y + 50, base.Z)
                    local hit
                    for _ = 1, 10 do
                        params.FilterDescendantsInstances = ignore
                        local r = workspace:Raycast(origin, Vector3.new(0, -3000, 0), params)
                        if not r then break end
                        if r.Instance.CanCollide or r.Instance:IsA("Terrain") then
                            hit = r
                            break
                        end
                        ignore[#ignore + 1] = r.Instance
                    end
                    if hit then
                        final = hit.Position + Vector3.new(0, 6, 0)
                    elseif os.clock() - nearSince > 4 then
                        -- ground never streamed in: fall back to the marker itself
                        final = base + Vector3.new(0, 30, 0)
                    end
                else
                    pcall(_tp, dest)
                end
            end
            task.wait(0.25)
        end
        if Trv.token == tok then
            _G.TrigoTravel = false
            notify("Travel", arrived and ("Arrived at " .. tostring(label)) or "Travel timed out", 2)
            if onDone then pcall(onDone, arrived) end
        end
    end)
end
local function locationsFolder()
    local ok, f = pcall(function() return workspace._WorldOrigin.Locations end)
    if ok then return f end
    return nil
end
local function islandNames()
    local names, seen = {}, {}
    local f = locationsFolder()
    if f then
        for _, c in ipairs(f:GetChildren()) do
            if not seen[c.Name] and cfOf(c) then
                seen[c.Name] = true
                names[#names + 1] = c.Name
            end
        end
    end
    table.sort(names)
    return names
end
local function travelWorld(label, remote, here)
    if here then
        notify("Travel", "You are already in " .. label, 2)
        return
    end
    notify("Travel", "Traveling to " .. label .. "...", 3)
    task.spawn(function()
        local ok, err = pcall(function()
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(remote)
        end)
        if not ok then notify("Travel", "Failed: " .. tostring(err):sub(1, 50), 3) end
    end)
end
local function buildTravel()
    local p = tabs["Travel"].page
    local sea = World3 and "Sea 3" or World2 and "Sea 2" or World1 and "Sea 1" or "Unknown sea"
    Section(p, "Worlds  (now: " .. sea .. ")")
    Button(p, "Travel to Sea 1", function() travelWorld("Sea 1", "TravelMain", World1) end)
    Button(p, "Travel to Sea 2", function() travelWorld("Sea 2", "TravelDressrosa", World2) end)
    Button(p, "Travel to Sea 3", function() travelWorld("Sea 3", "TravelZou", World3) end)
    Section(p, "Islands  (" .. sea .. ")")
    -- The old "Travel to Islands" engine group (Select Travelling + Auto Travel) is merged into this section,
    -- so hide its auto-listed copies from the fallback renderer
    for _, e in ipairs(Core.DropdownList) do
        if e.text == "Select Travelling" then Core.RenderedDropdowns[e] = true end
    end
    for _, e in ipairs(Core.ToggleList) do
        if e.text == "Auto Travel" then Core.RenderedToggles[e] = true end
    end
    -- Sea 3 only lists real islands and sea-event islands. Each entry is looked up live (Locations marker,
    -- then Map model, then a fixed position) so nothing like "Trial of Flames" shows up.
    local SEA3 = {
        { "Port Town",       keys = { "port town" },       pos = Vector3.new(-290, 44, 5450) },
        { "Hydra Island",    keys = { "hydra island" },    pos = Vector3.new(5228, 604, 345) },
        { "Great Tree",      keys = { "great tree", "greate tree" }, pos = Vector3.new(2682, 1682, -7190) },
        { "Floating Turtle", keys = { "floating turtle" }, pos = Vector3.new(-12000, 331, -8500) },
        { "Haunted Castle",  keys = { "haunted castle" },  map = "Haunted Castle", pos = Vector3.new(-9515, 142, 5536) },
        { "Sea of Treats",   keys = { "sea of treats" },   pos = Vector3.new(-1145, 13, -14450) },
        { "Castle on the Sea", keys = { "castle on the sea" }, pos = Vector3.new(-5036, 315, -3179) },
        { "Mansion",         keys = { "mansion" },         pos = Vector3.new(-12462, 375, -7552) },
        { "Tiki Outpost",    keys = { "tiki outpost" },    map = "TikiOutpost" },
        -- not reachable by flying: go to the submarine worker NPC at Tiki Outpost and ask him to take you
        { "Submerged Island", keys = {}, npc = CFrame.new(-16271.126, 25.5847301, 1371.98755) },
        { "Mirage Island [Event]",      keys = { "mirage island" },      event = true },
        { "Prehistoric Island [Event]", keys = { "prehistoric island" }, event = true },
        { "Frozen Dimension [Event]",   keys = { "frozen dimension" },   event = true },
        { "Kitsune Island [Event]",     keys = {}, map = "KitsuneIsland", event = true },
    }
    local function resolveSea3(entry)
        if entry.npc then return entry.npc end
        local f = locationsFolder()
        if f then
            for _, c in ipairs(f:GetChildren()) do
                local n = c.Name:lower()
                for _, k in ipairs(entry.keys) do
                    if n == k or n:find(k, 1, true) then
                        local cf = cfOf(c)
                        if cf then return cf end
                    end
                end
            end
        end
        if entry.map then
            local ok, m = pcall(function() return workspace.Map:FindFirstChild(entry.map) end)
            if ok and m then
                local cf = cfOf(m)
                if cf then return cf end
            end
        end
        if entry.pos then return CFrame.new(entry.pos) end
        return nil
    end
    local names, byLabel = {}, {}
    if World3 then
        for _, e in ipairs(SEA3) do
            names[#names + 1] = e[1]
            byLabel[e[1]] = e
        end
    else
        names = islandNames()
    end
    local autoT
    local function goSelected(onDone)
        local label = Trv.island
        local cf
        local e
        if World3 then
            e = byLabel[label]
            cf = e and resolveSea3(e)
            if e and e.npc then
                -- at the NPC: ask him and ride to Submerged Island (same remotes the farm code uses)
                local inner = onDone
                onDone = function(arrived)
                    if arrived then
                        pcall(function()
                            local Net = game:GetService("ReplicatedStorage").Modules.Net
                            Net["RF/SubmarineWorkerSpeak"]:InvokeServer("AskKilledTikiBoss")
                            task.wait(0.5)
                            Net["RF/SubmarineWorkerSpeak"]:InvokeServer("TravelToSubmergedIsland")
                        end)
                    end
                    if inner then inner(arrived) end
                end
            end
        else
            local f = locationsFolder()
            cf = cfOf(f and label and f:FindFirstChild(label))
        end
        Trv.go(cf, label, onDone)
    end
    if #names == 0 then
        Label(p, "No islands found in this world yet.")
    else
        Trv.island = names[1]
        _G.Island = names[1]
        Dropdown(p, "Island", names, names[1], function(opt)
            Trv.island = opt
            _G.Island = opt
        end)
        autoT = Toggle(p, "Auto Travel", false, function(on)
            _G.Teleport = on
            if on then
                goSelected(function()
                    -- finished (arrived, timed out or not found): switch the toggle back off
                    if autoT and autoT.Get() then autoT.Set(false) end
                end)
            else
                Trv.stop(true)
            end
        end)
    end
end
local function buildEvent()
    local p = tabs["Event"].page
    local _, el = row(p, 140)
    new("TextLabel", {
        Size = UDim2.new(1, -24, 1, 0),
        Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1,
        Text = "Coming soon...",
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        TextColor3 = Theme.Sub,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
    }, el)
end
local function buildTravelEvent()
    buildTravel()
    buildEvent()
end
local function buildFeaturePages()
    do
        local p = tabs["Main"].page
        Section(p, "Leveling")
        Feature(p, "Auto Farm Level",   "AutoFarmLevel")
        Feature(p, "Auto Farm Nearest", "AutoFarmNearest")
        Section(p, "Cake Prince")
        Feature(p, "Auto Farm Cake Prince",   "AutoFarmCakePrince")
        Feature(p, "Auto Summon Cake Prince", "AutoSummonCakePrince")
        Section(p, "Dough King")
        Feature(p, "Auto Dough King [Fully]",    "AutoDoughKingFully")
        Feature(p, "Auto Farm Dough King",       "AutoFarmDoughKing")
        Feature(p, "Auto Farm Dough King + Hop", "AutoFarmDoughKingHop")
        Section(p, "Bones")
        Feature(p, "Auto Farm Bone",           "AutoFarmBone")
        Feature(p, "Auto Soul Reaper",         "AutoSoulReaper")
        Feature(p, "Auto Random Bones",        "AutoRandomBones")
        Feature(p, "Auto Try Luck Gravestone", "AutoTryLuckGravestone")
        Feature(p, "Auto Pray Gravestone",     "AutoPrayGravestone")
        Section(p, "Bosses")
        Feature(p, "Auto Farm Tyrant of the Skies", "AutoFarmTyrant", "Auto Farm Boss TOTS")
        Feature(p, "Auto Summon Boss", "AutoSummonBoss")
        local bossDD, bossE = CoreUI.dropdown(p, "Select Boss")
        if bossDD then
            local allBosses = {}
            for _, v in ipairs(bossE.values) do allBosses[#allBosses + 1] = v end
            Button(p, "Refresh Boss List", function()
                local live, seen = {}, {}
                local function alive(mob)
                    local hum = mob and mob:FindFirstChildOfClass("Humanoid")
                    return mob ~= nil and (hum == nil or hum.Health > 0)
                end
                for _, name in ipairs(allBosses) do
                    pcall(function()
                        local near = workspace.Enemies:FindFirstChild(name)
                        local far = game:GetService("ReplicatedStorage"):FindFirstChild(name)
                        if (near and alive(near)) or (far and alive(far)) then
                            if not seen[name] then
                                seen[name] = true
                                live[#live + 1] = name
                            end
                        end
                    end)
                end
                bossDD.SetOptions(live)
                notify("Boss List", #live > 0 and ("Live bosses: " .. #live) or "No live boss right now", 3)
            end)
        end
        Feature(p, "Auto Farm Boss",     "AutoFarmBoss")
        Feature(p, "Auto Farm All Boss", "AutoFarmAllBoss")
        Section(p, "Materials")
        CoreUI.dropdown(p, "Choose Material", "Select Material")
        Feature(p, "Auto Farm Materials", "AutoFarmMaterials")
    end
    do
        local p = tabs["Auto"].page
        Section(p, "Raids")
        Feature(p, "Auto Factory Raid", "AutoFactoryRaid")
        Feature(p, "Auto Pirate Raid",  "AutoPirateRaid")
        Section(p, "Farming")
        Feature(p, "Auto Farm Ectoplasm",   "AutoFarmEctoplasm")
        -- Auto Farm All Island removed from the UI: mark its controls as rendered so the fallback does not list them
        for _, e in ipairs(Core.DropdownList) do
            if e.text == "Select Island" then Core.RenderedDropdowns[e] = true end
        end
        for _, e in ipairs(Core.ToggleList) do
            if e.text == "Auto Farm All Island" or e.text == "Accept Quests (Cake Prince)" or e.text == "Accept Quests (Bone)" then
                Core.RenderedToggles[e] = true
            end
        end
        Section(p, "Chests")
        Feature(p, "Auto Farm Chest",       "AutoFarmChest")
        Feature(p, "Auto Chest Hop",        "AutoChestHop")
        Slider(p, "Chests Before Hop", 1, 100, 20, 1, "", function(v)
            if TrigoChest then TrigoChest.hopAt = v end
        end)
        if Core.Sliders["Chests Before Hop"] then
            Core.RenderedSliders[Core.Sliders["Chests Before Hop"]] = true
        end
        Section(p, "Berries")
        Feature(p, "Auto Farm Berry",       "AutoFarmBerry")
        Feature(p, "Auto Farm Berry + Hop", "AutoFarmBerryHop")
        Section(p, "Elite")
        Feature(p, "Auto Farm Elite",       "AutoFarmElite")
        Feature(p, "Auto Farm Elite + Hop", "AutoFarmEliteHop")
        Section(p, "Misc")
        Feature(p, "Auto Attack Rip Indra", "AutoAttackRipIndra")
        Feature(p, "Auto Unlock Haki",      "AutoUnlockedHaki", "Auto Unlocked Haki")
    end
    do
        local p = tabs["Farm Settings"].page
        Section(p, "General")
        CoreUI.dropdown(p, "Select Weapon")
        CoreUI.toggle(p, "Fast Attack")
        CoreUI.toggle(p, "Double M1")
        CoreUI.toggle(p, "Bring Mobs")
        if Core.Sliders["Bring Mobs Distance"] then
            Core.RenderedSliders[Core.Sliders["Bring Mobs Distance"]] = true
        end
        CoreUI.toggle(p, "Auto Turn on Buso", "Auto Buso Haki")
        Slider(p, "Farm Height", 0, 30, FPS.FarmLift or 12, 1, "", function(v)
            FPS.FarmLift = v
        end)
        Section(p, "Quests & Safety")
        CoreUI.dropdown(p, "Quest Mode")
        CoreUI.toggle(p, "Accept Quests")
        CoreUI.toggle(p, "Anti AFK")
        CoreUI.toggle(p, "Stop Items")
        CoreUI.toggle(p, "Auto Anti - Admin Join Server", "Auto Hop If Admin Joins")
    end
    local ok, err = pcall(buildTravelEvent)
    if not ok then do end end
end
Perf.makeLib = makeLib
Perf.buildFeaturePages = buildFeaturePages
end
local LEGACY_TAB_MAP = {
    ["Info And Status"] = "Home",
    ["Farming"] = "Main",
    ["Setting"] = "Farm Settings",
    ["Fishing"] = "Fishing",
    ["Quest And Item"] = "Auto",
    ["Sea Event"] = "Sea Event",
    ["Mirage And Race"] = "Trial",
    ["Volcano Event"] = "Sea Event",
    ["Stats And Esp"] = "Misc",
    ["Fruit And Raid"] = "Dungeon",
    ["Teleport"] = "Travel",
    ["Shopping"] = "Shop",
    ["Miscellaneous"] = "Misc",
}
local function legacyTarget(tabName, groupName)
    local group = string.lower(tostring(groupName or ""))
    if group:find("fruit options", 1, true) then return "Fruit" end
    if group:find("esp", 1, true) then return "ESP" end
    if group:find("stats upgrade", 1, true) or group:find("stat upgrade", 1, true)
        or group:find("upgrade stats", 1, true) or group:find("upgrade stat", 1, true) then return "Stats" end
    if tabName == "Volcano Event" then return "Sea Event" end
    if tabName == "Quest And Item" and not (group:find("race", 1, true) or group:find("trial", 1, true)
        or group:find("mirage", 1, true) or group:find("mystic", 1, true) or group:find("full moon", 1, true)) then
        return "Auto"
    end
    if tabName == "Mirage And Race" or group:find("race", 1, true)
        or group:find("trial", 1, true) then return "Trial" end
    return LEGACY_TAB_MAP[tabName] or "Misc"
end
local function legacyPage(tabName)
    return tabs[legacyTarget(tabName)].page
end
local LABEL_FIX = {
    ["Skull Guitars / Misc"] = "Skull Guitar",
    ["True Triple Katana Sword"] = "True Triple Katana",
    ["Pole / God Enal's"] = "Pole, Swords & Accessories",
    ["Rengoku Sword"] = "Rengoku & Misc Swords",
    ["Cavender + Twin Hooks + Bigmom"] = "Cavendish + Twin Hooks + Big Mom",
    ["Buso/Aura Colours"] = "Haki Colors",
    ["Auto Quest Sea 2"] = "Sea Quests",
    ["Fruits Options"] = "Fruit Options",
    ["Fragments shop"] = "Fragment Shop",
    ["Weapon World1"] = "Weapons (Sea 1)",
    ["Accessory"] = "Accessories",
    ["Server - Function"] = "Server Functions",
    ["Player Gui / Others"] = "Player GUI / Others",
    ["Graphics / Haki Stats"] = "Graphics / Haki Stage",
    ["Configure - God"] = "Visual Settings",
    ["Entity Sea Event"] = "Sea Entities",
    ["Choose Sea Event"] = "Sailing & Boats",
    ["Auto Farm Cake Prince"] = "Cake Prince",
    ["Auto Farm Bones"] = "Bones",
    ["Auto Farm Mastery"] = "Mastery",
    ["Auto Unlocked Haki"] = "Auto Unlock Haki",
    ["Auto Unlocked DonSwan"] = "Auto Unlock Don Swan",
    ["Auto Anti - Admin Join Server"] = "Auto Anti-Admin (Hop If Admin Joins)",
    ["Auto Cybrog"] = "Auto Cyborg",
    ["Auto Canvendish Sword"] = "Auto Cavendish Sword",
    ["Auto Bigmom"] = "Auto Big Mom",
    ["Auto Done Bartilo Quest"] = "Auto Complete Bartilo Quest",
    ["Auto Done Citizen Quest"] = "Auto Complete Citizen Quest",
    ["Auto Get CDK [ Last Quest ]"] = "Auto Get CDK [Last Quest]",
    ["Buy Buso Colors"] = "Buy Haki Colors",
    ["Change Transparency can see"] = "Change Transparency (See Through)",
    ["Auto Teleport to Shrine Actived"] = "Auto Teleport to Activated Shrine",
    ["Talk with kitsune statue"] = "Talk to Kitsune Statue",
    ["Talk With Stone"] = "Talk to Stone",
    ["Trade Items Azure"] = "Trade Azure Items",
    ["Auto Attack PirateGrandBrigade"] = "Auto Attack Pirate Grand Brigade",
    ["Auto Attack Fish Boat"] = "Auto Attack Fish Boat",
    ["Auto Reset When Complete Volcano"] = "Auto Reset When Volcano Completes",
    ["Auto Complete Quest"] = "Auto Complete Fishing Quest",
    ["Disable Notify"] = "Disable Notifications",
    ["Remove Death & Respawned VFX"] = "Remove Death & Respawn VFX",
    ["Copy JobID"] = "Copy Job ID",
    ["Teleport [Job ID]"] = "Teleport to Job ID",
    ["Input Job Id"] = "Job ID",
    ["Select Travelling"] = "Select Island",
    ["requestEntrance"] = "Teleport to Portal",
    ["Auto Farm Boss TOTS"] = "Auto Farm Tyrant of the Skies",
    ["Auto DeathStep"] = "Auto Death Step",
    ["Auto ElectricClaw"] = "Auto Electric Claw",
    ["Auto DragonTalon"] = "Auto Dragon Talon",
    ["Auto SanguineArt"] = "Auto Sanguine Art",
    ["Buy DragonClaw"] = "Buy Dragon Claw",
    ["Buy ElectricClaw"] = "Buy Electric Claw",
    ["Buy DragonTalon"] = "Buy Dragon Talon",
    ["Buy SanguineArt"] = "Buy Sanguine Art",
    ["Craft SharkTooth"] = "Craft Shark Tooth",
    ["Craft TerrorJaw"] = "Craft Terror Jaw",
    ["Craft SharkAnchor"] = "Craft Shark Anchor",
    ["Craft LeviathanCrown"] = "Craft Leviathan Crown",
    ["Craft LeviathanShield"] = "Craft Leviathan Shield",
    ["Craft LeviathanBoat"] = "Craft Leviathan Boat",
    ["Craft LegendaryScroll"] = "Craft Legendary Scroll",
    ["Craft MythicalScroll"] = "Craft Mythical Scroll",
    ["Esp SeaEvent Island"] = "ESP Sea Event Island",
}
local function fixText(s)
    s = tostring(s or "")
    local hit = LABEL_FIX[s]
    if hit then return hit end
    s = s:gsub("Drago%f[^%a]", "Draco"):gsub("Droco", "Draco")
    s = s:gsub("^Esp ", "ESP "):gsub("^Esp$", "ESP")
    s = s:gsub("Turn on ", "Turn On ")
    return s
end
local function legacyLabel(entry)
    return fixText(entry.text or "Control")
end
local Layout = { PLACE = {} }
local function place(tab, section, list)
    for i, t in ipairs(list) do Layout.PLACE[t] = { tab = tab, section = section, ord = i } end
end
place("Misc", "Server Hopping", { "Rejoin Server", "Hop Server", "Input Job Id", "Teleport [Job ID]", "Copy JobID" })
place("Misc", "Role", { "Set Pirate Team", "Set Marine Team" })
place("Misc", "Codes & Menus", { "Redeem All Codes", "Open Awakenings Expert", "Open Title Selection" })
place("Misc", "Interface", { "Disable Chat GUI", "Disable Leader Board GUI" })
place("Misc", "Movement", { "Turn on Walk on Water", "Turn on Ice Walk", "Unlock All Portals" })
place("Performance", "FPS Boosters", { "Remove Sky Fog",
    "Remove Lighting Effect", "Remove Hit VFX", "Remove Death & Respawned VFX" })
place("Fruit", "Fruit Options", { "Auto Gacha Fruit", "Auto Store Fruit", "Auto Drop Fruit",
    "Auto Tween to Fruit", "Select Fruit Shop", "Auto Buy Fruit Shop" })
Layout.SEA_GROUPS = { ["Auto Sea Events + Auto Sail"] = true, ["Choose Sea Event to Farm"] = true,
    ["Auto Farm Sea Entities"] = true }
Layout.SEA_ORD = {}
for i, t in ipairs({ "Select Boats", "Select Sea Level", "Auto Sea", "Ship Speed Modifier",
    "Ship Speed", "No Clip Ship", "Auto Shark", "Auto Piranha", "Auto Terror Shark",
    "Auto Fish Crew Member", "Auto Haunted Crew Member", "Auto Attack PirateGrandBrigade",
    "Auto Attack Fish Boat", "Auto Attack Sea Beast" }) do Layout.SEA_ORD[t] = i end
Layout.ORDER = {
    Misc = { "Server Hopping", "Role", "Codes & Menus", "Interface", "Movement" },
    Performance = { "Low Performance", "FPS Boosters", "Frame Rate", "Automatic Cache Cleaning" },
}

function Layout.regroup(name, page)
    local items = {}
    for _, ch in ipairs(page.scroll:GetChildren()) do
        if ch:IsA("Frame") then items[#items + 1] = ch end
    end
    table.sort(items, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
    local rank = {}
    for i, n in ipairs(Layout.ORDER[name] or {}) do rank[n] = i end
    local entries, first, lastKey = {}, {}, ""
    for i, h in ipairs(items) do
        local head = h:GetAttribute("SHead")
        local key = head or (h:GetAttribute("STxt") and (h:GetAttribute("SSec") or "")) or lastKey
        lastKey = key
        if first[key] == nil then first[key] = i end
        entries[i] = { h = h, key = key, i = i, head = head ~= nil,
                       ord = h:GetAttribute("SOrd") or (1000 + i) }
    end
    local function groupRank(e)
        if e.key == "" then return 0 end
        return rank[e.key] or (100 + first[e.key])
    end
    table.sort(entries, function(a, b)
        local ra, rb = groupRank(a), groupRank(b)
        if ra ~= rb then return ra < rb end
        if a.head ~= b.head then return a.head end
        if a.ord ~= b.ord then return a.ord < b.ord end
        return a.i < b.i
    end)
    for i, e in ipairs(entries) do e.h.LayoutOrder = i end
end
-- Restore original control rows before a page is rebuilt.
function Layout.flatten(page)
    if not page.cardList then return end
    for _, c in ipairs(page.cardList) do
        for _, ch in ipairs(c.body:GetChildren()) do
            if ch:IsA("Frame") then ch.Parent = page.scroll end
        end
        local o = c.head:GetAttribute("O")
        if o then c.head.LayoutOrder = o end
        c.head.Parent = page.scroll
        c.card:Destroy()
    end
    if page.columnWrap then
        page.columnWrap:Destroy()
        page.columnWrap = nil
    end
    page.cardList, page.secToggle = nil, nil
end

-- Section cards are distributed into balanced columns on desktop and one
-- readable column on touch devices. The underlying holders remain intact
-- so Search can temporarily move individual controls without losing them.
function Layout.cards(page)
    local items = {}
    for _, ch in ipairs(page.scroll:GetChildren()) do
        if ch:IsA("Frame") then items[#items + 1] = ch end
    end
    table.sort(items, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
    local groups, cur = {}, nil
    for _, h in ipairs(items) do
        local head = h:GetAttribute("SHead")
        if head then
            cur = { name = head, head = h, rows = {}, order = h.LayoutOrder }
            groups[#groups + 1] = cur
        elseif cur then
            cur.rows[#cur.rows + 1] = h
        end
    end
    if #groups == 0 then return end

    page.cardList, page.secToggle = {}, {}
    page.collapsed = page.collapsed or {}
    local count = TOUCH_UI and 1 or 2
    local wrap = new("Frame", {
        Name = "SectionColumns", Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        BorderSizePixel = 0, LayoutOrder = groups[1].order,
    }, page.scroll)
    page.columnWrap = wrap
    local columns, loads = {}, {}
    for i = 1, count do
        local col = new("Frame", {
            Name = "Column" .. i,
            Size = UDim2.new(1 / count, count == 2 and -7 or 0, 0, 0),
            Position = UDim2.new((i - 1) / count, i == 2 and 7 or 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, BorderSizePixel = 0,
        }, wrap)
        new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, col)
        columns[i], loads[i] = col, 0
    end

    for _, g in ipairs(groups) do
        local weight = TOUCH_UI and 0 or 40
        for _, h in ipairs(g.rows) do weight = weight + h.Size.Y.Offset end
        local target = 1
        if count == 2 and loads[2] < loads[1] then target = 2 end
        loads[target] = loads[target] + weight + 10

        local card = new("Frame", {
            Name = "SectionCard",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "$Surface",
            BorderSizePixel = 0,
            LayoutOrder = g.order,
        }, columns[target])
        corner(card, 10)
        stroke(card, "Stroke", 1, 0.62)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, card)
        g.head:SetAttribute("O", g.head.LayoutOrder)
        g.head.LayoutOrder = 0
        g.head.Parent = card
        local band, fill
        do
            local ui0 = page.secUI and page.secUI[g.name]
            if ui0 and ui0.el then
                ui0.el.BackgroundTransparency = 1
                local oldB = ui0.el:FindFirstChild("HeadBand")
                if oldB then oldB:Destroy() end
                local oldF = ui0.el:FindFirstChild("HeadFill")
                if oldF then oldF:Destroy() end
                band = new("Frame", {
                    Name = "HeadBand", Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = "$Surface2", BorderSizePixel = 0, ZIndex = 0,
                }, ui0.el)
                corner(band, 10)
                fill = new("Frame", {
                    Name = "HeadFill", Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 0, 1, -10),
                    BackgroundColor3 = "$Surface2", BorderSizePixel = 0, ZIndex = 0,
                }, ui0.el)
            end
        end
        local body = new("Frame", {
            Name = "Body", Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
            ClipsDescendants = true, LayoutOrder = 1,
        }, card)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, body)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7),
            PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 7),
        }, body)
        local n = 0
        for i, h in ipairs(g.rows) do
            n = n + (h:GetAttribute("SN") or 0)
            h.Parent = body
            local dv = h:FindFirstChild("Divider")
            if not dv then
                dv = new("Frame", {
                    Name = "Divider", Size = UDim2.new(1, -24, 0, 1),
                    Position = UDim2.new(0, 12, 1, -1),
                    BackgroundColor3 = "$Stroke", BackgroundTransparency = 0.58,
                    BorderSizePixel = 0, ZIndex = 2,
                }, h)
            end
            dv.Visible = i < #g.rows and not h:GetAttribute("NoDiv")
        end
        local ui = page.secUI and page.secUI[g.name]
        if ui then ui.count.Text = n > 0 and tostring(n) or "" end
        local entry = { card = card, head = g.head, body = body, name = g.name }
        page.cardList[#page.cardList + 1] = entry
        local animTok = 0
        local function naturalH()
            local h = 11
            for _, ch in ipairs(body:GetChildren()) do
                if ch:IsA("GuiObject") and ch.Visible then h = h + ch.Size.Y.Offset end
            end
            return h
        end
        local function setCollapsed(c, instant)
            page.collapsed[g.name] = c or nil
            if fill then fill.Visible = not c end
            animTok = animTok + 1
            local my = animTok
            if ui then tw(ui.chev, { Rotation = c and 0 or 90 }, instant and 0 or 0.2, ES.Quint) end
            if instant then
                body.Visible = not c
                return
            end
            local full = naturalH()
            body.AutomaticSize = Enum.AutomaticSize.None
            if c then
                body.Size = UDim2.new(1, 0, 0, full)
                tw(body, { Size = UDim2.new(1, 0, 0, 0) }, 0.24, ES.Quint)
                task.delay(0.26, function()
                    if my == animTok then body.Visible = false end
                end)
            else
                body.Visible = true
                body.Size = UDim2.new(1, 0, 0, 0)
                tw(body, { Size = UDim2.new(1, 0, 0, full) }, 0.26, ES.Quint)
                task.delay(0.28, function()
                    if my == animTok then
                        body.AutomaticSize = Enum.AutomaticSize.Y
                        body.Size = UDim2.new(1, 0, 0, 0)
                    end
                end)
            end
        end
        page.secToggle[g.name] = function() setCollapsed(not page.collapsed[g.name]) end
        if page.collapsed[g.name] then setCollapsed(true, true) end
    end
end
function Layout.build(name, page)
    pcall(Layout.flatten, page)
    pcall(Layout.regroup, name, page)
    local ok, err = pcall(Layout.cards, page)
    if not ok then warn("[TrigoHub] layout: " .. tostring(err)) end
end
local function buildLegacyControls()
    do end
    local lastSec = {}
    local function ensureSection(e)
        local pl = Layout.PLACE[e.text]
        if not pl and Layout.SEA_GROUPS[e.group] then
            pl = { tab = "Sea Event", section = "Sea Events", ord = Layout.SEA_ORD[e.text] }
        end
        local target = pl and pl.tab or legacyTarget(e.tab, e.group)
        local sec = pl and pl.section or fixText(e.group or e.tab or "Other")
        local page = tabs[target].page
        if not (page.secHeads and page.secHeads[sec]) then Section(page, sec) end
        page.curSection = sec
        if lastSec[page] ~= sec then page.buttonRow = nil lastSec[page] = sec end
        page.curOrd = pl and pl.ord or nil
        return page
    end
    for _, e in ipairs(Core.ToggleList) do
        if not Core.RenderedToggles[e] then
            local page = ensureSection(e)
            local label = legacyLabel(e)
            Toggle(page, label, e.state, function(on)
                e.state = on
                local ok, err = pcall(e.cb, on)
                if not on then pcall(TweenEvaluate) end
                if not ok then notify(label, "Error: " .. tostring(err):sub(1, 65), 3) end
            end)
            Core.RenderedToggles[e] = true
        end
    end
    for _, e in ipairs(Core.DropdownList) do
        if not Core.RenderedDropdowns[e] and #e.values > 0 then
            local page = ensureSection(e)
            local default = e.value
            if default == nil then
                default = type(e.default) == "number" and e.values[e.default] or e.default
            end
            if default == nil then default = (not e.multi) and e.values[1] or {} end
            Dropdown(page, legacyLabel(e), e.values, default, function(value)
                e.value = value
                local ok, err = pcall(e.cb, value)
                if not ok then notify(e.text, "Error: " .. tostring(err):sub(1, 65), 3) end
            end, e.multi)
            if e.value == nil then
                e.value = default
                task.defer(function() pcall(e.cb, e.value) end)
            end
            Core.RenderedDropdowns[e] = true
        end
    end
    for _, e in ipairs(Core.SliderList) do
        if not Core.RenderedSliders[e] then
            local page = ensureSection(e)
            local sliderApi = Slider(page, legacyLabel(e), e.min, e.max, e.default, 1, "", function(value)
                local ok, err = pcall(e.cb, value)
                if not ok then notify(e.text, "Error: " .. tostring(err):sub(1, 65), 3) end
            end)
            task.defer(function()
                local okGet, cur = pcall(sliderApi.Get)
                if okGet and cur ~= nil then pcall(e.cb, cur) end
            end)
            Core.RenderedSliders[e] = true
        end
    end
    for _, e in ipairs(Core.ButtonList) do
        if not e.pairedTo then
            local page = ensureSection(e)
            local function runner(x)
                return function()
                    local ok, err = pcall(x.cb)
                    if not ok then notify(x.text, "Error: " .. tostring(err):sub(1, 65), 3) end
                end
            end
            if e.pair then
                Button(page, legacyLabel(e), runner(e), legacyLabel(e.pair), runner(e.pair))
            else
                Button(page, legacyLabel(e), runner(e))
            end
        end
    end
    for _, e in ipairs(Core.InputList) do
        local page = ensureSection(e)
        TextInput(page, legacyLabel(e), e.default, e.placeholder, e.cb)
    end
    local wasSearching = Search.active
    if wasSearching then pcall(Search.exit, true) end
    for name, tab in pairs(tabs) do
        tab.page.curOrd = nil
        tab.page.buttonRow = nil
        Layout.build(name, tab.page)
    end
    if wasSearching and activeTab then pcall(function() tabs[activeTab].page.show() end) end
end
local function luaMemMB()
    local ok, kb = pcall(collectgarbage, "count")
    if ok and type(kb) == "number" then return kb / 1024 end
end
function Perf.clean(manual)
    local before = luaMemMB()
    pcall(function()
        if FPS and FPS.ClearCache then FPS.ClearCache() end
    end)
    for i = #conns, 1, -1 do
        if not conns[i].Connected then table.remove(conns, i) end
    end
    RunService.Heartbeat:Wait()
    if manual then
        pcall(collectgarbage, "collect")
    else
        pcall(collectgarbage, "step", 200)
    end
    Perf.last = os.clock()
    if manual then
        local after = luaMemMB()
        if before and after then
            notify("Cache", string.format("Cleaned, %.1f MB freed", math.max(before - after, 0)), 2)
        else
            notify("Cache", "Cleaned", 2)
        end
    end
end
task.spawn(function()
    while not closing do
        task.wait(5)
        if Perf.auto and os.clock() - Perf.last >= Perf.interval then
            pcall(Perf.clean, false)
        end
    end
end)
do
local LowGraphicsState = {
    active = false,
    generation = 0,
    saved = setmetatable({}, { __mode = "k" }),
    connection = nil,
    renderingQuality = nil,
}
local function lowGraphicsSet(instance, property, value)
    if not instance then return end
    local props = LowGraphicsState.saved[instance]
    if not props then
        props = {}
        LowGraphicsState.saved[instance] = props
    end
    if props[property] == nil then
        local ok, original = pcall(function() return instance[property] end)
        if not ok then return end
        props[property] = { value = original }
    end
    pcall(function() instance[property] = value end)
end
local function lowGraphicsApply(instance)
    if not LowGraphicsState.active or not instance then return end
    if instance.Name == "TrigoBlur" then return end
    if instance:IsA("BasePart") then
        lowGraphicsSet(instance, "CastShadow", false)
        lowGraphicsSet(instance, "Reflectance", 0)
    elseif instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Beam")
        or instance:IsA("Fire") or instance:IsA("Smoke") or instance:IsA("Sparkles") then
        lowGraphicsSet(instance, "Enabled", false)
    elseif instance:IsA("PointLight") or instance:IsA("SpotLight") or instance:IsA("SurfaceLight") then
        lowGraphicsSet(instance, "Enabled", false)
    elseif instance:IsA("BloomEffect") or instance:IsA("BlurEffect")
        or instance:IsA("ColorCorrectionEffect") or instance:IsA("DepthOfFieldEffect")
        or instance:IsA("SunRaysEffect") then
        lowGraphicsSet(instance, "Enabled", false)
    elseif instance:IsA("Atmosphere") then
        lowGraphicsSet(instance, "Density", 0)
        lowGraphicsSet(instance, "Haze", 0)
        lowGraphicsSet(instance, "Glare", 0)
    end
end
local function setLowGraphics(enabled)
    enabled = enabled and true or false
    if LowGraphicsState.active == enabled then return end
    LowGraphicsState.active = enabled
    LowGraphicsState.generation += 1
    local generation = LowGraphicsState.generation
    if enabled then
        local lighting = game:GetService("Lighting")
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        lowGraphicsSet(lighting, "GlobalShadows", false)
        lowGraphicsSet(lighting, "FogEnd", 1000000000)
        lowGraphicsSet(lighting, "EnvironmentDiffuseScale", 0)
        lowGraphicsSet(lighting, "EnvironmentSpecularScale", 0)
        if terrain then
            lowGraphicsSet(terrain, "Decoration", false)
            lowGraphicsSet(terrain, "WaterWaveSize", 0)
            lowGraphicsSet(terrain, "WaterWaveSpeed", 0)
            lowGraphicsSet(terrain, "WaterReflectance", 0)
        end
        pcall(function()
            LowGraphicsState.renderingQuality = settings().Rendering.QualityLevel
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        for _, instance in ipairs(lighting:GetDescendants()) do
            lowGraphicsApply(instance)
        end
        task.spawn(function()
            local descendants = workspace:GetDescendants()
            for i, instance in ipairs(descendants) do
                if not LowGraphicsState.active or generation ~= LowGraphicsState.generation then return end
                lowGraphicsApply(instance)
                if i % 400 == 0 then task.wait() end
            end
        end)
        LowGraphicsState.connection = workspace.DescendantAdded:Connect(function(instance)
            lowGraphicsApply(instance)
        end)
    else
        if LowGraphicsState.connection then
            LowGraphicsState.connection:Disconnect()
            LowGraphicsState.connection = nil
        end
        for instance, properties in pairs(LowGraphicsState.saved) do
            for property, record in pairs(properties) do
                pcall(function() instance[property] = record.value end)
            end
        end
        table.clear(LowGraphicsState.saved)
        if LowGraphicsState.renderingQuality ~= nil then
            pcall(function() settings().Rendering.QualityLevel = LowGraphicsState.renderingQuality end)
            LowGraphicsState.renderingQuality = nil
        end
    end
end
Perf.onClose[#Perf.onClose + 1] = function()
    setLowGraphics(false)
end
setLowGraphics(true)
Perf.setLowGraphics = setLowGraphics
end
do
    local p = tabs["Interface"].page
    local syncing = false
    local themeDD, accentDD, hueS

    Section(p, "Theme")
    themeDD = Dropdown(p, "Theme", THEME_LIST, "Dark", function(name)
        if not Palettes[name] then return end
        Theme.name = name
        Theme.apply()
    end)
    accentDD = Dropdown(p, "Accent Color", ACCENT_LIST, "Iris", function(name)
        if syncing then return end
        if ACCENTS[name] then
            Theme.accent = ACCENTS[name]
            if hueS then
                local h = ACCENTS[name]:ToHSV()
                syncing = true
                hueS.Set(math.clamp(math.floor(h * 360 + 0.5), 0, 360))
                syncing = false
            end
        else
            local hue = hueS and hueS.Get() or 21
            Theme.accent = Color3.fromHSV(math.clamp(hue, 0, 359) / 360, 0.55, 0.9)
        end
        Theme.apply()
    end)
    do
        local holder, el = row(p, 46)
        tagRow(holder, p, "Accent presets swatches")
        label(el, {
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 90, 1, 0),
            Text = "Presets", Font = FONT.Regular,
        })
        local list = new("Frame", {
            Size = UDim2.fromOffset(#ACCENT_LIST * 26, 22), AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0), BackgroundTransparency = 1,
        }, el)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
        }, list)
        local sw = {}
        for i, name in ipairs(ACCENT_LIST) do
            if ACCENTS[name] then
                local b = new("TextButton", {
                    Size = UDim2.fromOffset(20, 20), LayoutOrder = i, Text = "",
                    AutoButtonColor = false, BackgroundColor3 = ACCENTS[name], BorderSizePixel = 0,
                }, list)
                round(b)
                local ring = stroke(b, "Text", 2, 1)
                local sc = new("UIScale", { Scale = 1 }, b)
                connect(b.MouseEnter, function() tw(sc, { Scale = 1.15 }, 0.1) end)
                connect(b.MouseLeave, function() tw(sc, { Scale = 1 }, 0.12) end)
                connect(b.MouseButton1Click, function() accentDD.Set(name) end)
                sw[name] = ring
            end
        end
        list.Size = UDim2.fromOffset(#ACCENT_LIST * 26 - 26, 22)
        Theme.listeners[#Theme.listeners + 1] = function()
            for name, ring in pairs(sw) do
                tw(ring, { Transparency = (Theme.accent == ACCENTS[name]) and 0 or 1 }, 0.15)
            end
        end
        for name, ring in pairs(sw) do
            ring.Transparency = (Theme.accent == ACCENTS[name]) and 0 or 1
        end
    end
    hueS = Slider(p, "Accent Hue", 0, 360, 246, 1, "\194\176", function(v)
        if syncing then return end
        Theme.accent = Color3.fromHSV(math.clamp(v, 0, 359) / 360, 0.55, 0.9)
        syncing = true
        accentDD.Set("Custom")
        syncing = false
        Theme.apply()
    end)

    Section(p, "Window")
    Slider(p, "UI Size", 70, 130, 100, 5, "%", function(v)
        userScale = v / 100
        applyScale()
    end)
    Slider(p, "Window Opacity", 50, 100, 100, 5, "%", function(v)
        Window.BackgroundTransparency = (100 - v) / 100
    end)
    Toggle(p, "Background Blur", true, function(v)
        blurOn = v
        if visible then
            Perf.blurApply(v)
            tw(blur, { Size = v and Perf.BLUR or 0 }, 0.3)
        end
    end, "Blur the game behind the hub")
    Label(p, "Use the floating Trigo logo to show or hide the hub. Drag the title bar to move it.")
end

do
    local p = tabs["Performance"].page
    Section(p, "Low Performance")
    Toggle(p, "Low Graphics Mode", true, Perf.setLowGraphics)
    Label(p, "Low Graphics starts ON. Turn it off to restore the original visual settings.")
    Section(p, "Automatic Cache Cleaning")
    Toggle(p, "Auto Clean Cache", true, function(v)
        Perf.auto = v
        Perf.last = os.clock()
    end)
    Label(p, "Automatically cleans rebuildable caches every 30 seconds.")
    Button(p, "Clean Cache Now", function()
        task.spawn(Perf.clean, true)
    end)
    Section(p, "One-Click Boosters")
    Button(p, "Fast Mode", function()
        task.spawn(function()
            for _, obj in pairs(workspace:GetDescendants()) do
                pcall(function()
                    if obj:IsA("BasePart") then
                        obj.Material = Enum.Material.Plastic
                        obj.Reflectance = 0
                    end
                end)
            end
            notify("Fast Mode", "Materials flattened to Plastic", 2)
        end)
    end)
    Button(p, "Low CPU", function()
        task.spawn(function()
            pcall(function()
                local terrain = workspace.Terrain
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 0
            end)
            pcall(function()
                Lighting.GlobalShadows = false
                Lighting.FogEnd = 9e9
                Lighting.Brightness = 1
            end)
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            for _, obj in pairs(game:GetDescendants()) do
                pcall(function()
                    if obj:IsA("BasePart") then
                        obj.Material = Enum.Material.Plastic
                        obj.Reflectance = 0
                    elseif obj:IsA("Decal") or obj:IsA("Texture") then
                        obj.Transparency = 1
                    elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
                        obj.Lifetime = NumberRange.new(0)
                    elseif obj:IsA("Fire") or obj:IsA("SpotLight") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
                        obj.Enabled = false
                    end
                end)
            end
            for _, e in pairs(Lighting:GetChildren()) do
                pcall(function()
                    if e.Name ~= "TrigoBlur" and (e:IsA("BlurEffect") or e:IsA("SunRaysEffect") or e:IsA("ColorCorrectionEffect")
                        or e:IsA("BloomEffect") or e:IsA("DepthOfFieldEffect")) then
                        e.Enabled = false
                    end
                end)
            end
            notify("Low CPU", "Visual effects disabled for max FPS", 2)
        end)
    end)
    Label(p, "Fast Mode flattens materials. Low CPU also kills particles, decals and post effects.")
    Section(p, "Frame Rate")
    Dropdown(p, "FPS Cap", { "30", "45", "60", "90", "120" }, "Not set", function(opt)
        local ok = pcall(function() setfpscap(tonumber(opt)) end)
        notify("FPS Cap", ok and ("Capped at " .. opt) or "Not supported by your executor", 2)
    end)
    Label(p, "A steady cap keeps frame times even. Menu animations pause by themselves while the hub is hidden.")
end
do
    local p = tabs["Settings"].page
    local HttpService = game:GetService("HttpService")
    local CONFIG_FILE = "TrigoHub_Config.json"
    local function collectConfig()
        local cfg = { toggles = {}, sliders = {}, dropdowns = {} }
        for name, t in pairs(VisibleToggles) do
            local ok, v = pcall(t.Get)
            if ok then cfg.toggles[name] = v end
        end
        for name, sl in pairs(VisibleSliders) do
            local ok, v = pcall(sl.Get)
            if ok then cfg.sliders[name] = v end
        end
        for name, d in pairs(Perf.VisibleDropdowns or {}) do
            local ok, v = pcall(d.Get)
            if ok and v ~= nil then
                if type(v) == "table" then
                    local list = {}
                    for k in pairs(v) do list[#list + 1] = k end
                    cfg.dropdowns[name] = list
                else
                    cfg.dropdowns[name] = v
                end
            end
        end
        return cfg
    end
    Perf.cfgReady = false
    local saveToken = 0
    function Perf.cfgDirty()
        if not Perf.cfgReady or type(writefile) ~= "function" then return end
        saveToken += 1
        local my = saveToken
        task.delay(1.5, function()
            if my ~= saveToken then return end
            pcall(function() writefile(CONFIG_FILE, HttpService:JSONEncode(collectConfig())) end)
        end)
    end
    function Perf.autoLoadConfig()
        pcall(function()
            if type(readfile) == "function" and type(isfile) == "function" and isfile(CONFIG_FILE) then
                local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
                if type(data) == "table" then
                    for name, v in pairs(data.toggles or {}) do
                        local t = VisibleToggles[name]
                        if t and type(v) == "boolean" and t.Get() ~= v then pcall(t.Set, v) end
                    end
                    for name, v in pairs(data.sliders or {}) do
                        local sl = VisibleSliders[name]
                        if sl and type(v) == "number" and sl.Get() ~= v then pcall(sl.Set, v) end
                    end
                    for name, v in pairs(data.dropdowns or {}) do
                        local d = (Perf.VisibleDropdowns or {})[name]
                        if d then pcall(d.Set, v) end
                    end
                end
            end
        end)
        Perf.cfgReady = true
    end
    local function stopAll()
        local stopped = 0
        for _, e in ipairs(Core.ToggleList) do
            if e.state then
                e.state = false
                pcall(e.cb, false)
                stopped += 1
            end
        end
        for name, t in pairs(VisibleToggles) do
            if Core.Toggles[name] then pcall(t.Set, false) end
        end
        notify("Stop All", stopped .. " feature(s) disabled", 3)
    end
    local function missingCaps()
        local names = {
            "getrawmetatable", "setreadonly", "newcclosure", "getnamecallmethod",
            "getconnections", "getsenv", "getupvalues", "getgc", "getfenv",
            "cloneref", "setfpscap", "writefile", "readfile", "isfile",
            "fireproximityprompt", "queue_on_teleport", "hookfunction",
        }
        local env = _G
        if type(getgenv) == "function" then
            local okEnv, g = pcall(getgenv)
            if okEnv and type(g) == "table" then env = g end
        end
        local miss = {}
        for _, key in ipairs(names) do
            if type(env[key]) ~= "function" and type(_G[key]) ~= "function" then
                miss[#miss + 1] = key
            end
        end
        return miss
    end
    local TeleportService = game:GetService("TeleportService")
    local rejoinConn
    local function setAutoRejoin(on)
        if on and not rejoinConn then
            pcall(function()
                rejoinConn = game:GetService("CoreGui").RobloxPromptGui.promptOverlay.ChildAdded:Connect(function(child)
                    if child.Name == "ErrorPrompt" and getgenv().TrigoAutoRejoin then
                        task.wait(1)
                        pcall(function()
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId)
                        end)
                    end
                end)
            end)
        elseif not on and rejoinConn then
            pcall(function() rejoinConn:Disconnect() end)
            rejoinConn = nil
        end
    end
    Section(p, "Panic")
    Button(p, "Stop All", stopAll)
    Label(p, "Turns off every running feature instantly.")
    Section(p, "Reconnect")
    Toggle(p, "Auto Rejoin", false, function(v)
        getgenv().TrigoAutoRejoin = v
        setAutoRejoin(v)
    end)
    Section(p, "Compatibility")
    Button(p, "Executor Check", function()
        local miss = missingCaps()
        if #miss == 0 then
            notify("Executor Check", "All required functions are available", 4)
        else
            notify("Executor Check", "Missing: " .. table.concat(miss, ", "), 6)
        end
    end)
    Label(p, "Shows which executor functions this script needs but yours lacks.")
    Section(p, "Danger Zone")
    Button(p, "Unstuck Character", function()
        Perf.unstuck()
        notify("Unstuck", "Released your character (farm lock, anchors, body movers)", 3)
    end)
end
Loader.step("Building feature pages")
pcall(Search.refresh)

Loader.step("Laying out sections")
for name, tab in pairs(tabs) do Layout.build(name, tab.page) end
switchTab("Home")

Loader.step("Loading profile")
do -- wait (max 2s) for the avatar thumbnail so the hub opens complete
    local t0 = os.clock()
    while footAvatar.Image == "" and os.clock() - t0 < 2 do task.wait(0.05) end
end

Loader.step("Starting engine", 0.12)
task.spawn(function()
    do end
    local ok, err = pcall(TrigoCore, Perf.makeLib())
    do end
    if not ok then
        do end
        do end
        pcall(Perf.engineStatus, false)
        task.wait(8)
        notify("Engine failed", tostring(err):sub(1, 80), 6)
        return
    end
    for _, fn in ipairs(Core.defaults) do pcall(fn) end
    do end
    Core.loaded = true
    pcall(Perf.engineStatus, true)
    Perf.unstuck()
    for _, t in ipairs({ 1, 3, 6, 10 }) do
        task.delay(t, function()
            local lt = FPS.LastTween
            if lt and lt.PlaybackState == Enum.PlaybackState.Playing then return end
            if _G.Level or _G.MasterAutoLevel or getgenv().AutoMaterial then return end
            Perf.unstuck()
        end)
    end
    Perf.buildFeaturePages()
    buildLegacyControls()
    pcall(Search.refresh)
    print(string.format("executed %.1f seconds", os.clock() - (TrigoT0 or os.clock())))
    task.spawn(Perf.autoLoadConfig)
    task.wait(5)
    notify("Engine ready", "All farm features are available", 3)
end)
task.spawn(function()
    while SG.Parent and not closing do
        if ready then
            TogHolder.Visible = true
            local ap, sz = TogHolder.AbsolutePosition, SG.AbsoluteSize
            if ap.X < -10 or ap.Y < -10 or ap.X > sz.X - 36 or ap.Y > sz.Y - 36 then
                TogHolder.Position = UDim2.new(0, 12, 0.5, -22)
            end
        end
        task.wait(1)
    end
end)
Loader.finish()
ready = true
TogHolder.Visible = true
togScale.Scale = 0
tw(togScale, { Scale = 1 }, 0.45, ES.Back)
Perf.openIntro()
task.delay(0.6, function()
    notify("Welcome, " .. shownName(), "Tap the logo button to show or hide the hub", 4)
end)
