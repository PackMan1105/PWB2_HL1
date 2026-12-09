C_OP4_M40 = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_OP4_M40.model	= "python.xml" -- Path to the XML model file

C_OP4_M40.toolID   = "pwb2_op4m40" -- Used by the engine. Lowercase and no spaces
C_OP4_M40.toolName = "M40a1"  -- Shown in killfeed
C_OP4_M40.toolSlot = 6
C_OP4_M40.toolPos  = 1			   -- placement in the hud column

C_OP4_M40.ammoLoadedMax    = 5    					 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_OP4_M40.ammoAltLoadedMax = WEAPON_NOALTAMMO 		 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_OP4_M40.ammoPickupSize   = C_OP4_M40.ammoLoadedMax -- Defaults to full mag
C_OP4_M40.dmg_world		   = 0.6				 -- Size of hole in meters
C_OP4_M40.dmg_plyr		   = 0.75				 -- 0.0-1.0

C_OP4_M40.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM,
							  FWPN_SV_CALLONCE_SEC,
						  	  FWPN_CLICK_PRIM,
							  FWPN_CLICK_SEC) -- Weapon flags
C_OP4_M40.snds  = 0 -- Prechached SFX list, set on INIT

-- override initVars to add new variables
function C_OP4_M40:initVars(owner)
	baseWeap.initVars(self, owner)

	self.scoped = false
end

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_OP4_M40:Sounds()
	return {
		{"357FR0.ogg", "sv", "fire"},

		{"357R.ogg",    "cl", "reload", 	  false, false, 4},
		{"357R.ogg",    "cl", "reloadLoop", true,  false, 4},

		{"DeagLaser.ogg",    "cl", 1, 	 	 false, false, 3},
		{"DeagLaserOff.ogg", "cl", 0, 	 	 false, false, 3},
	}
end

function C_OP4_M40:GetMuzzleFlashSprite()
	C_OP4_M40.flashSPR = LoadSpriteExternal(self.modID, "gfx/pistol_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_OP4_M40:Deploy()
	if client then
		client.PWB_ANIMATOR[self.owner].forceActionPose = self.scoped
	end
end

function C_OP4_M40:Holster()
	self.scoped = false
	if self.isLocal then
		client.FOV_set(1)
	end
end

function C_OP4_M40:PrimaryAttack()
	if client then
		if self.ammoLoaded <= 0 then
			self:PlayEmptySound()
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0.0, 0.3, 0.4))
		if self.isLocal then
			self:ServerWpnCall("PrimaryAttack")

			client.VFX_DynLight(self.owner, 15, 0.5, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, IsMultiplayer() and 10 or 4)

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(25, 0, 0))
		end

		self:muzzleFlash(self.muzzleTrans, 0.5)
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300)
	end

	baseWeap.DepleteAmmo(self, 1, 1)

	self:FireBulletsPlayer(1, self.eyeTrans.pos, GLOBAL_1DEGREE, 150)

	self.nextFire = self:GetNextAttackDelay(2)
	self.nextAltFire = GetTime() + 0.75
end

function C_OP4_M40:SecondaryAttack()
	self.scoped = not self.scoped
	if client then
		PlayFireSound(self.snds[self.scoped and 1 or 0], self.muzzleTrans.pos)

		client.PWB_ANIMATOR[self.owner].forceActionPose = self.scoped

		if self.isLocal then
			if self.scoped then
				client.FOV_set(0.2)
			else
				client.FOV_set(1)
			end

			self:ServerWpnCall("SecondaryAttack")
		end

		self.nextAltFire = GetTime() + 0.5
	end
end

function C_OP4_M40:ShouldWeaponIdle() return true end

function C_OP4_M40:WeaponIdle()
	self.playEmptySound = true

	if client and self.pumpTime <= GetTime() then
		--- Cycle bolt
	end
end

function C_OP4_M40:Reload()
	if not self:DefaultReload(2) then return end

	if self.isLocal then
		--self:KF_SetAnim(self.ammoLoaded == 0 and C_HL1_G17.ANIM_RELOADEMPTY or C_HL1_G17.ANIM_RELOAD)

		self:PlayFollowingSound(self.snds["reloadLoop"], 2.35)
	else
		PlaySound(self.snds["reload"], GetPlayerPos(self.owner), 1)
	end
end