C_HL1_SG = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap
C_HL1_SG.model	  = "shotgun.xml" 		   -- Path to the XML model file
C_HL1_SG.casingOrg = Vec(0.02, 0.08, 0.022) -- Where casings are ejected

C_HL1_SG.toolID   = "pwb2_hl1sg"  	  -- Used by the engine. Lowercase and no spaces
C_HL1_SG.toolName = "Assault Shotgun" -- Shown in killfeed and hud
C_HL1_SG.toolSlot = 3
C_HL1_SG.toolPos  = 2			  -- placement in the hud column

C_HL1_SG.ammoLoadedMax 	  = 8				     -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_HL1_SG.ammoAltLoadedMax = WEAPON_NOALTAMMO 	 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_SG.ammoPickupSize	  = C_HL1_SG.ammoLoadedMax -- Defaults to full mag
C_HL1_SG.dmg_world		  = 0.35					 -- Size of hole in meters
C_HL1_SG.dmg_plyr		  = 0.1					 -- 0.0-1.0

C_HL1_SG.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM,
							FWPN_SV_CALLONCE_SEC,
							FWPN_CLICK_PRIM,
							FWPN_CLICK_SEC) -- Weapon flags
C_HL1_SG.snds = 0 -- Prechached SFX list, set on INIT

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_SG:Sounds()
	return {
		{"sbarrel.ogg", 	  "sv", "fire"},
		{"dbarrel.ogg", 	  "sv", "fireAlt"},

		{"sgcock.ogg", 		  "cl", "pump"},
		{"sgshellin0.ogg",    "cl", "load"},
		{"sgreloadstart.ogg", "cl", "reload"},
	}
end

function C_HL1_SG:GetMuzzleFlashSprite()
	C_HL1_SG.flashSPR = LoadSpriteExternal(self.modID, "gfx/pistol_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_HL1_SG:PrimaryFire()
	if client then
		if self.ammoLoaded <= 0 then
			self:DryFire()
			self:Reload()
			return
		end

		if self.pumpTime == -1 then
			self.specialReload = 0
			self.timeWeaponIdle = GetTime() + 1.5

			self.nextFire = self:GetNextFireDelay(0.25)
			self.pumpTime = 0

			-- reload debounce has timed out
			if self.isLocal then
				self:KF_SetAnim(C_HL1_SG.ANIM_PUMP)
			end

			PlaySound(self.snds["pump"], self.muzzleTrans.pos)
			return
		end

		self:MDL_PunchPos(Vec(0, 0.1, GetRandomFloat(0.15, 0.2)))

		if self.isLocal then
			self:ServerWpnCall("PrimaryFire")

			client.VFX_DynLight(self.owner, 30, 0.25, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(2, 3), GetRandomFloat(-0.5, 0.5), GetRandomFloat(-2, 1)))

			client.PUNCH_Axis(1, 5)
			client.PUNCH_Axis(2, GetRandomFloat(-0.5, 0.5))
			ShakeCamera(0.4)

			-- shell ejection
			client.TENT_EjectShell(self.owner, self.casingOrg, Vec(1, -0.2, 0), "MOD/models/xml/shell/casing_shtgn.xml", FSFX_SHTGN)
		end

		self:muzzleFlash(self.muzzleTrans, 0.8)

		self.specialReload = 0

		self.pumpTime = GetTime() + 0.5

		if self.ammoLoaded == 0 then
			self.timeWeaponIdle = 1
		end
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300, 0.1)
	end

	self:DepleteAmmo(1, 1)

	self:FireBulletsPlayer(6, self.eyeTrans.pos, GLOBAL_10DEGREES, 80)

	self.nextFire = self:GetNextFireDelay(0.75)
	self.nextAltFire = self.nextFire
end

function C_HL1_SG:SecondaryFire()
	if client then
		if self.ammoLoaded <= 1 then
			self:PrimaryFire()
			return
		end

		if self.pumpTime == -1 then
			self.specialReload = 0
			self.timeWeaponIdle = GetTime() + 1.5

			self.nextFire = self:GetNextFireDelay(0.25)
			self.pumpTime = 0

			-- reload debounce has timed out
			if self.isLocal then
				self:KF_SetAnim(C_HL1_SG.ANIM_PUMP)
			end

			PlaySound(self.snds["pump"], self.muzzleTrans.pos)
			return
		end

		self:MDL_PunchPos(Vec(0, 0.2, GetRandomFloat(0.2, 0.3)))

		if self.isLocal then
			self:ServerWpnCall("SecondaryFire")

			client.VFX_DynLight(self.owner, 40, 0.5, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(4, 5), GetRandomFloat(-0.5, 0.5), GetRandomFloat(-5, -1)))

			client.PUNCH_Axis(1, 10)
			client.PUNCH_Axis(2, GetRandomFloat(-0.5, 0.5))
			ShakeCamera(0.5)

			-- shell ejection
			client.TENT_EjectShell(self.owner, self.casingOrg, Vec(1, -0.2, 0), "MOD/models/xml/shell/casing_shtgn.xml", FSFX_SHTGN)
			client.TENT_EjectShell(self.owner, self.casingOrg, Vec(1, -0.1, 0), "MOD/models/xml/shell/casing_shtgn.xml", FSFX_SHTGN)
		end

		self:muzzleFlash(self.muzzleTrans, 1.2, Vec(1.33, 1, 1))

		self.specialReload = 0

		self.pumpTime = GetTime() + 0.95

		if self.ammoLoaded == 0 then
			self.timeWeaponIdle = 1.5
		end
	else
		PlayFireSound(self.snds["fireAlt"], self.muzzleTrans.pos, 300, 0.1)
	end

	self:DepleteAmmo(2, 2)

	self:FireBulletsPlayer(12, self.eyeTrans.pos, GLOBAL_10DEGREES, 80)

	self.nextFire = self:GetNextFireDelay(1.5)
	self.nextAltFire = self.nextFire
end

function C_HL1_SG:Reload()
	if self.ammoTotal <= 0 or self.ammoLoaded == self.ammoLoadedMax or self.ammoTotal == self.ammoLoaded then
		return end

	local curTime = GetTime()

	-- check to see if we're ready to reload
	if self.specialReload == 0 then
		-- don't reload until recoil is done
		if self.nextFire > curTime then
			return end

		if self.isLocal then
			self:MDL_PunchAng(Vec(0, 2, -10))
			PlaySound(self.snds["reload"], self.muzzleTrans.pos)
		end

		if self.ammoLoaded == 0 then self.pumpTime = -1 end

		-- hold gun straight
		client.PWB_ANIMATOR[self.owner].timeSinceFire = 0.0

		self.specialReload = 1

		self.timeWeaponIdle = curTime + 0.6

		self.nextFire = self:GetNextFireDelay(1.0)
		self.nextAltFire = curTime + 1.0
	elseif self.specialReload == 1 then
		-- waiting for gun to move to side
		if self.timeWeaponIdle > curTime then
			return end

		self.ammoLoaded = self.ammoLoaded + 1

		self.specialReload = 2

		PlayFireSound(self.snds["load"], self.muzzleTrans.pos)

		self:MDL_PunchPos(Vec(0, 0.1, 0.1))
		if self.isLocal then
			self:MDL_PunchAng(Vec(GetRandomFloat(3, 4), GetRandomFloat(0, 1), GetRandomFloat(-6, -2)))
			client.PUNCH_Axis(3, -0.33)
			client.PUNCH_Axis(1, -0.33)
			ShakeCamera(0.15)
		end

		self.timeWeaponIdle = curTime + 0.5
	else
		self.specialReload = 1

		-- hold gun straight
		client.PWB_ANIMATOR[self.owner].timeSinceFire = 0.0
	end
end

function C_HL1_SG:WeaponIdle()
	if server then return end

	self.playEmptySound = true

	local curTime = GetTime()

	if self.timeWeaponIdle > curTime then
		return
	end

	if self.ammoLoaded == 0 and self.specialReload == 0 and self.ammoLoaded ~= self.ammoTotal then
		self:Reload()
	elseif self.specialReload ~= 0 then
		if self.ammoLoaded ~= self.ammoLoadedMax and self.ammoLoaded ~= self.ammoTotal then
			self:Reload()
			return
		end

		self.specialReload = 0
		self.timeWeaponIdle = curTime + 1.5

		if self.pumpTime == -1 then
			self.nextFire = self:GetNextFireDelay(0.25)
			self.pumpTime = 0

			-- reload debounce has timed out
			if self.isLocal then
				self:KF_SetAnim(C_HL1_SG.ANIM_PUMP)
			end

			PlaySound(self.snds["pump"], self.muzzleTrans.pos)
		end
	end
end

function C_HL1_SG:tickPlayer_cl()
	baseWeap.tickPlayer_cl(self) -- must be before to set muzzleTrans

	if self.pumpTime > 0 and self.pumpTime <= GetTime() then
		PlaySound(self.snds["pump"], self.muzzleTrans.pos)

		if self.isLocal then
			self:KF_SetAnim(C_HL1_SG.ANIM_PUMP)

			-- Ejection moved from here to be more game accurate
		end

		self.pumpTime = 0
	end
end