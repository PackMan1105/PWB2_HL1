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
C_HL1_HRNTGUN.ammoAltLoadedMax = WEAPON_NOALTAMMO 	 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_HRNTGUN.ammoPickupSize   = C_HL1_HRNTGUN.ammoLoadedMax -- Defaults to full mag

C_HL1_HRNTGUN.flags = addFlags(0, FWPN_NONE) -- Weapon flags
C_HL1_HRNTGUN.snds  = 0 -- Prechached SFX list, set on INIT

C_HL1_HRNTGUN.recoilPosDecay  = 0.01 -- multiplier for recoil pos decay. Lower is slower, higher is faster

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_HRNTGUN:Sounds()
	return {
		{"hks0.ogg", "sv", "fire"},
	}
end

function C_HL1_HRNTGUN:GetMuzzleFlashSprite()
	C_HL1_HRNTGUN.flashSPR = LoadSpriteExternal(self.modID, "gfx/mp5_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_HL1_HRNTGUN:PrimaryAttack()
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

		self:muzzleFlash(self.muzzleTrans, 0.3)
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 10)
	end

	baseWeap.DepleteAmmo(self, 1)

	self:FireProjectilePlayer(4, self.muzzleTrans, GLOBAL_20DEGREES)

	self.nextFire = self:GetNextAttackDelay(0.1)
	self.nextAltFire = GetTime() + 0.1
end

function C_HL1_HRNTGUN:FireProjectilePlayer(shots, pos, spreadRad)
	for i=1, shots do
		local posUse, dir = AIM_GetSpreadedAim(pos, spreadRad, 80, self.owner, i)

		-- Apply aim recoil
		if spreadRad ~= -1 then dir = AIM_RecoilApply(self.owner, posUse, dir) end

		-- Entity based projectiles
		E_HL1_HORNET.Fire(Transform(self.muzzleTrans.pos, self.eyeTrans.rot), self.owner)
	end

	-- Reset seed AFTER using it on both server and client
	-- Can be unreliable at high latency
	if server then shared.seed = GetRandomInt(0,10000) end
end