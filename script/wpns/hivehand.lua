C_HL1_HRNTGUN = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_HL1_HRNTGUN.model	 = "mp5.xml" 			 -- Path to the XML model file

C_HL1_HRNTGUN.toolID   = "pwb2_hl1hrnt"  -- Used by the engine. Lowercase and no spaces
C_HL1_HRNTGUN.toolName = "Hive Hand" -- Shown in killfeed
C_HL1_HRNTGUN.toolSlot = 6
C_HL1_HRNTGUN.toolPos  = 1			-- placement in the hud column

C_HL1_HRNTGUN.ammoLoadedMax    = -1					 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_HL1_HRNTGUN.ammoAltLoadedMax = -1 	 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_HRNTGUN.ammoPickupSize   = 1 -- Defaults to full mag

C_HL1_HRNTGUN.flags = addFlags(0, FWPN_NONE) -- Weapon flags
C_HL1_HRNTGUN.snds  = 0 -- Prechached SFX list, set on INIT

C_HL1_HRNTGUN.recoilPosDecay  = 0.01 -- multiplier for recoil pos decay. Lower is slower, higher is faster

-- override initVars to add new variables
function C_HL1_HRNTGUN:initVars()
	baseWeap.initVars(self)

	self.nextRecharge = 0
end
--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_HRNTGUN:Sounds()
	return {
		{"ag_fire0.ogg", "sv", "fire"},
	}
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_HL1_HRNTGUN:PrimaryFire()
	if client then
		if self.ammoTotal <= 0 then
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0, GetRandomFloat(0, -0.02), GetRandomFloat(0.133, 0.166)))

		if self.isLocal then
			client.PUNCH_Reset()
			client.PUNCH_Axis(1, GetRandomFloat(-2, 2))

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(1, 1.25), GetRandomFloat(-0.6, 0.6), 0))
		end
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 10)

		local forward, right, up = GetDirectionalVectors(self.eyeTrans)
		local origin = VecCopy(self.eyeTrans.pos)
		origin = VecAdd(origin, VecScale(forward, 0.4064))
		origin = VecAdd(origin, VecScale(right, 0.2032))
		origin = VecAdd(origin, VecScale(up, -0.3048))
		DebugPrint(VecStr(origin) .. " " .. VecStr(self.eyeTrans.pos))
		self:FireProjectilePlayer(1, Transform(origin, self.eyeTrans.rot), 0)
	end

	baseWeap.DepleteAmmo(self, 1)

	self.nextFire = self:GetNextFireDelay(0.25)
	self.nextAltFire = self.nextFire
end

function C_HL1_HRNTGUN:SecondaryFire()
	if client then
		if self.ammoTotal <= 0 then
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0, GetRandomFloat(0, -0.02), GetRandomFloat(0.133, 0.166)))

		if self.isLocal then
			client.PUNCH_Reset()
			client.PUNCH_Axis(1, GetRandomFloat(-2, 2))

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(1, 1.25), GetRandomFloat(-0.6, 0.6), 0))
		end
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 10)

		self:FireProjectilePlayer(1, self.muzzleTrans, 0, true)
	end

	baseWeap.DepleteAmmo(self, 1)

	self.nextFire = self:GetNextFireDelay(0.1)
	self.nextAltFire = self.nextFire
end

function syncFire(times)
	CurEntSlot = CurEntSlot + times
end

function C_HL1_HRNTGUN:FireProjectilePlayer(shots, trans, spreadRad, dart)
	-- gave up on networking it properly, kept desyncing
	-- Have to make this server authoritative as fast firing weapons tend to miss client/server shots
	-- thus making CurEntSlot desync
	ClientCall(0, "syncFire", shots)

	self.nextRecharge = GetTime() + 0.5

	for i=1, shots do
		local posUse, dir = AIM_GetSpreadedAim(trans.pos, spreadRad, 80, self.owner, i)

		-- Apply aim recoil
		if spreadRad ~= -1 then dir = AIM_RecoilApply(self.owner, posUse, dir) end

		-- Entity based projectiles
		local hornet = E_HL1_HORNET.Fire(trans, self.owner)

		if server then
			if dart then
				hornet.velocity = VecScale(dir, 30.48)
				hornet.think = hornet.StartDart
			else
				hornet.velocity = VecScale(dir, 6.35)
			end
		end
	end

	-- Reset seed AFTER using it on both server and client
	-- Can be unreliable at high latency
	if server then shared.seed = GetRandomInt(0,10000) end
end

-- Regen ammo
function C_HL1_HRNTGUN:Update()
	if client then return end

	local changed
	while self.ammoTotal < 8 and self.nextRecharge < GetTime() do
		self.ammoTotal = self.ammoTotal + 1
		self.nextRecharge = self.nextRecharge + 0.5
		changed = true
	end

	if changed then
		SetToolAmmo(self.toolID, self.ammoTotal, self.owner)
	elseif self.ammoTotal > 8 then
		SetToolAmmo(self.toolID, 8, self.owner)
	end
end