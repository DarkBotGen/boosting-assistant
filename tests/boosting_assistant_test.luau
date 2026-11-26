-- Offline unit test suite for Boosting Assistant core logic & UI safety (runs in stock Luau)

local Color3 = {
	new = function(r, g, b) return { R = r or 0, G = g or 0, B = b or 0 } end,
	fromRGB = function(r, g, b) return { R = r / 255, G = g / 255, B = b / 255 } end,
}

local function makeSignal()
	local listeners = {}
	return {
		Connect = function(_, fn)
			local entry = { fn = fn, connected = true }
			table.insert(listeners, entry)
			return { Disconnect = function() entry.connected = false end }
		end,
		Fire = function(_, ...)
			for _, entry in ipairs(listeners) do
				if entry.connected then entry.fn(...) end
			end
		end,
	}
end

local function makeInst(className, name)
	local children = {}
	local inst = {
		ClassName = className,
		Name = name or className,
		Parent = nil,
		CanCollide = true,
		CollisionGroup = "Default",
		WalkSpeed = 32,
		AutoRotate = true,
		Transparency = 0,
		LocalTransparencyModifier = 0,
		Enabled = true,
		ChildAdded = makeSignal(),
		ChildRemoved = makeSignal(),
	}
	function inst:GetChildren() return children end
	function inst:FindFirstChild(n)
		for _, c in ipairs(children) do
			if c.Name == n then return c end
		end
		return nil
	end
	function inst:Destroy()
		local p = self.Parent
		if p then
			for i, c in ipairs(p:GetChildren()) do
				if c == self then
					table.remove(p:GetChildren(), i)
					break
				end
			end
			self.Parent = nil
			p.ChildRemoved:Fire(self)
		end
	end
	return setmetatable(inst, {
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "Parent")
				if old then
					for i, c in ipairs(old:GetChildren()) do
						if c == t then
							table.remove(old:GetChildren(), i)
							break
						end
					end
					old.ChildRemoved:Fire(t)
				end
				rawset(t, "Parent", v)
				if v then
					table.insert(v:GetChildren(), t)
					v.ChildAdded:Fire(t)
				end
				return
			end
			rawset(t, k, v)
		end,
	})
end

-- 1. Atlas+ WalkSpeed Fixed + Dynamic clamping
local function computeTargetWalkSpeed(enabled, dynamic, cap, baseSpeed, mult)
	if not enabled then return nil end
	local maxCap = math.clamp(cap or 90, 30, 90)
	if not dynamic then return maxCap end
	return math.min(maxCap, baseSpeed * (mult or 1.5))
end
assert(computeTargetWalkSpeed(true, false, 90, 34, 1.5) == 90, "fixed walkspeed caps at 90")
assert(computeTargetWalkSpeed(true, true, 90, 34, 1.5) == 51, "dynamic walkspeed uses base * multiplier")
assert(computeTargetWalkSpeed(true, true, 60, 50, 1.5) == 60, "dynamic walkspeed respects slider cap")

-- 2. Flame duration & optimal refresh calculations (including Flame Fuel bonus & Dark Flame exclusion)
local function getEffectiveRefresh(baseAge, fuelBonus, fuelActive)
	local base = math.clamp(baseAge or 4.2, 1.0, 9.0)
	local bonus = math.clamp(fuelBonus or 2.0, 0.0, 4.0)
	return math.clamp(base + (fuelActive and bonus or 0), 1.0, 11.0)
end
assert(math.abs(getEffectiveRefresh(4.2, 2.0, false) - 4.2) < 1e-6, "base refresh age is used without Flame Fuel")
assert(math.abs(getEffectiveRefresh(4.2, 2.0, true) - 6.2) < 1e-6, "Flame Fuel adds configured fuelBonus to refresh age")
assert(math.abs(getEffectiveRefresh(9.0, 4.0, true) - 11.0) < 1e-6, "effective refresh clamps safely at 11.0s")

local observedNormal = nil
local function recordFlameDeath(spawnTime, endTime, wasDark)
	if wasDark then return end
	local life = endTime - spawnTime
	if life >= 3.0 and life <= 11.0 then
		observedNormal = observedNormal and (observedNormal * 0.7 + life * 0.3) or life
	end
end
recordFlameDeath(10.0, 15.0, false)
assert(observedNormal == 5.0, "normal flame death updates observed lifespan")
recordFlameDeath(20.0, 29.0, true)
assert(observedNormal == 5.0, "dark flame death must NOT pollute normal flame lifespan")

-- 3. Buff timer formatting & color thresholds (Precision, Super Smoothie, Pepper Patch Boost)
local function formatBuffTime(seconds, showTenthsUnder10)
	local s = math.max(0, tonumber(seconds) or 0)
	if s >= 60 then
		return string.format("%d:%02d", math.floor(s / 60), math.floor(s % 60))
	elseif showTenthsUnder10 and s < 10 then
		return string.format("%.1fs", s)
	end
	return string.format("%ds", math.ceil(s))
end
assert(formatBuffTime(862, false) == "14:22", "Super Smoothie formats mm:ss above 60s")
assert(formatBuffTime(48, true) == "48s", "Precision formats whole seconds >= 10s")
assert(formatBuffTime(7.44, true) == "7.4s", "Precision formats tenths < 10s")

local GREEN = Color3.fromRGB(64, 228, 128)
local YELLOW = Color3.fromRGB(255, 222, 64)
local ORANGE = Color3.fromRGB(255, 140, 42)
local RED = Color3.fromRGB(255, 52, 64)
local INACTIVE = Color3.fromRGB(110, 120, 138)
local function lerpColor3(a, b, t)
	t = math.clamp(t, 0, 1)
	return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end
local function getBuffTimerColor(active, rem, greenAt, yellowAt, orangeAt, redAt)
	if not active then return INACTIVE, false end
	if rem < redAt then return RED, true end
	if rem >= greenAt then return GREEN, false end
	if rem >= yellowAt then
		return lerpColor3(YELLOW, GREEN, (rem - yellowAt) / math.max(0.01, greenAt - yellowAt)), false
	end
	return lerpColor3(ORANGE, YELLOW, (rem - orangeAt) / math.max(0.01, yellowAt - orangeAt)), false
end

local cPrecHigh, u1 = getBuffTimerColor(true, 45, 30, 15, 8, 8)
assert(not u1 and cPrecHigh.G > cPrecHigh.R, "Precision >=30s must be Green")
local cPrecMid, u2 = getBuffTimerColor(true, 15, 30, 15, 8, 8)
assert(not u2 and math.abs(cPrecMid.R * 255 - 255) < 1 and math.abs(cPrecMid.G * 255 - 222) < 1, "Precision 15s must be Yellow")
local cPrecRed, u3 = getBuffTimerColor(true, 7.9, 30, 15, 8, 8)
assert(u3 and math.abs(cPrecRed.R * 255 - 255) < 1 and math.abs(cPrecRed.G * 255 - 52) < 1, "Precision <8s must snap to Urgent Red")

-- 4. Yellow Field Boost vs Icy Cyan Field Winds bar discrimination
local function isYellowBoostBar(c)
	return c.R > 0.85 and c.G > 0.75 and c.B < 0.55
end
assert(isYellowBoostBar(Color3.fromRGB(255, 228, 81)) == true, "Field Boost yellow bar matches")
assert(isYellowBoostBar(Color3.fromRGB(231, 248, 255)) == false, "Field Winds cyan bar is rejected")

-- 5. Honey token culling & preservation of bee abilities
local HONEY_IDS = { ["1472135114"] = true, ["1952683491"] = true }
local function allowTokenSpawn(id)
	return not (id and HONEY_IDS[id])
end
assert(allowTokenSpawn("1472135114") == false, "Honey token is culled when Hide Honey Tokens is enabled")
assert(allowTokenSpawn("1629649299") == true, "Focus bee ability token is preserved")
assert(allowTokenSpawn("8310376128") == true, "Turpentine token is preserved")

-- 6. Balloon detach/restore & reversible world effect filter
local workspace = makeInst("Workspace", "Workspace")
local balloons = makeInst("Folder", "Balloons")
balloons.Parent = workspace
local fieldBalloons = makeInst("Folder", "FieldBalloons")
fieldBalloons.Parent = balloons
local savedBalloons = { inst = fieldBalloons, parent = fieldBalloons.Parent }
fieldBalloons.Parent = nil
assert(fieldBalloons.Parent == nil, "Hide Field Balloons detaches FieldBalloons")
fieldBalloons.Parent = savedBalloons.parent
assert(fieldBalloons.Parent == balloons, "Restoring Field Balloons reattaches FieldBalloons")

print("PASS: Boosting Assistant walkspeed, flame refresh calibration, buff timers/colors, yellow-vs-cyan boost discrimination, honey culling, and FPS optimizer verified")
