C_HL1_G17 = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_HL1_G17.model	 = "glock.xml" 			 -- Path to the XML model file
C_HL1_G17.casingOrg = Vec(-0.03, 0.1, -0.05) -- Where casings are ejected

C_HL1_G17.toolID   = "pwb2_hl1g17"  -- Used by the engine. Lowercase and no spaces
C_HL1_G17.toolName = "9mm Handgun" -- Shown in killfeed
C_HL1_G17.toolSlot = 3
C_HL1_G17.toolPos  = 1			-- placement in the hud column

C_HL1_G17.ammoLoadedMax    = 17					 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_HL1_G17.ammoAltLoadedMax = WEAPON_NOCLIP 	 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_G17.ammoPickupSize   = C_HL1_G17.ammoLoadedMax -- Defaults to full mag
C_HL1_G17.dmg_world		   = 0.4				 -- Size of hole in meters
C_HL1_G17.dmg_plyr		   = 0.12				 -- 0.0-1.0

C_HL1_G17.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM) -- Weapon flags
C_HL1_G17.snds  = 0 -- Prechached SFX list, set on INIT

C_HL1_G17.recoilPosDecay  = 0.005 -- multiplier for recoil pos decay. Lower is slower, higher is faster

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_G17:Sounds()
	return {
		{"glockFR.ogg",   "cl", "fire_local"},
		{"glockFRnc.ogg", "cl", "fire"},
		{"glockR.ogg",    "cl", "reload", 	  false, false, 4},
		{"glockR.ogg",    "cl", "reloadLoop", true,  false, 4}
	}
end

function C_HL1_G17:GetMuzzleFlashSprite()
	C_HL1_G17.flashSPR = LoadSpriteExternal(self.modID, "gfx/pistol_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

-- This weapon is very bad networking wise.
-- 
function C_HL1_G17:Deploy()
	if self.isLocal and self.ammoLoaded == 0 then
		self:KF_SetAnim(C_HL1_G17.ANIM_EMPTYIDLE)
	end
end

function C_HL1_G17:PrimaryAttack()
	local notEmpty = self:Shoot(0.01, 0.3)
	if self.isLocal and notEmpty then
		self:ServerWpnCall("PrimaryAttack")
	end
end

function C_HL1_G17:SV_DontFireAltCond() 	return false end
function C_HL1_G17:SecondaryAttack()
	self:Shoot(0.1, 0.2)
end

function C_HL1_G17:Shoot(flSpread, flCycleTime)
	if client then
		if self.ammoLoaded <= 0 then
			self:PlayEmptySound()
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return false
		end

		self:MDL_PunchPos(Vec(0.0, -0.02, GetRandomFloat(0.2, 0.3)))

		if self.isLocal then
			self:KF_SetAnim(self.ammoLoaded <= 1 and C_HL1_G17.ANIM_FIREEMPTY or C_HL1_G17.ANIM_FIRE)

			client.VFX_DynLight(self.owner, 15, 0.1, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, 2)

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(4.5, 5.5), 0, 0))

			-- shell ejection
			client.TENT_EjectShell(self.owner, self.casingOrg, Vec(1, -0.2, 0), "MOD/models/xml/shell/casing_9mm.xml", FSFX_BRASS)

			PlayFireSound(self.snds["fire_local"], self.muzzleTrans.pos, 300)
		else
			PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300)
		end

		self:muzzleFlash(self.muzzleTrans, 0.25)
	end

	baseWeap.DepleteAmmo(self, 1, 1)

	self:FireBulletsPlayer(1, self.eyeTrans.pos, flSpread, 100)

	self.nextFire = self:GetNextAttackDelay(flCycleTime)
	self.nextAltFire = self.nextFire

	return true
end

function C_HL1_G17:Reload()
	if not self:DefaultReload(1.5) then return end

	if self.isLocal then
		self:KF_SetAnim(self.ammoLoaded == 0 and C_HL1_G17.ANIM_RELOADEMPTY or C_HL1_G17.ANIM_RELOAD)

		self:PlayFollowingSound(self.snds["reloadLoop"], 1.577)
	else
		PlaySound(self.snds["reload"], GetPlayerPos(self.owner), 1)
	end
end

function C_HL1_G17:WeaponIdle()
	self.playEmptySound = true
end