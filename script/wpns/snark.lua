C_HL1_SNARK = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_HL1_SNARK.model	 = "mp5.xml" 			 -- Path to the XML model file

C_HL1_SNARK.toolID   = "pwb2_hl1snark" -- Used by the engine. Lowercase and no spaces
C_HL1_SNARK.toolName = "Snarks" 	   -- Shown in killfeed and hud
C_HL1_SNARK.toolSlot = 4
C_HL1_SNARK.toolPos  = 2			   -- placement in the hud column

C_HL1_SNARK.ammoLoadedMax    = -1	-- Max clip 	-- -1 for no clip (pulls from reserve)
C_HL1_SNARK.ammoAltLoadedMax = 0 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_SNARK.ammoPickupSize   = 1  -- Defaults to full mag

C_HL1_SNARK.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM) -- Weapon flags
C_HL1_SNARK.snds  = 0 -- Prechached SFX list, set on INIT

C_HL1_SNARK.recoilPosDecay  = 0.01 -- multiplier for recoil pos decay. Lower is slower, higher is faster

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_SNARK:Sounds()
	return {
		{"ag_fire0.ogg", "sv", "fire"},
	}
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_HL1_SNARK:PrimaryFire()
	if client then
		if self.ammoTotal <= 0 then
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0, GetRandomFloat(0, -0.02), GetRandomFloat(0.133, 0.166)))

		if self.isLocal then
			self:ServerWpnCall("PrimaryFire")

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

		self:FireProjectilePlayer(1, Transform(origin, self.eyeTrans.rot), 0)
	end

	self:DepleteAmmo(1)

	self.nextFire = self:GetNextFireDelay(0.25)
	self.nextAltFire = self.nextFire
end

function syncFire(times)
	CurEntSlot = CurEntSlot + times
end

function C_HL1_SNARK:FireProjectilePlayer(shots, trans, spreadRad)
	-- gave up on networking it properly, kept desyncing
	-- Have to make this server authoritative as fast firing weapons tend to miss client/server shots
	-- thus making CurEntSlot desync
	ClientCall(0, "syncFire", shots)

	for i=1, shots do
		local posUse, dir = AIM_GetSpreadedAim(trans.pos, spreadRad, 80, self.owner, i)

		-- Apply aim recoil
		if spreadRad ~= -1 then dir = AIM_RecoilApply(self.owner, posUse, dir) end

		-- Entity based projectiles
		local hornet = E_HL1_SNARK.Fire(trans, self.owner)
		hornet.velocity = VecScale(dir, 5.08)
	end
end