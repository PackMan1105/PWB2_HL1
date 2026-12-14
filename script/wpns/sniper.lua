C_OP4_M40 = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_OP4_M40.model	= "m40a1.xml" -- Path to the XML model file
C_OP4_M40.casingOrg = Vec(0.02, 0.25, -0.1) -- Where casings are ejected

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


C_OP4_M40.scope = 0 -- Precached below

-- override initVars to add new variables
function C_OP4_M40:initVars(owner)
	baseWeap.initVars(self, owner)

	self.scoped = false
	self.pumpTime = math.huge

	C_OP4_M40.scope = LoadPathExternal(self.modID, "gfx/scope.png")
end

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_OP4_M40:Sounds()
	return {
		{"m40FR.ogg", "sv", "fire"},

		{"m40r.ogg",    "cl", "reload", 	  false, false, 4},
		{"m40r.ogg",    "cl", "reloadLoop",   true,  false, 4},

		{"m40rfll.ogg",    "cl", "reloadEmpty", 	  false, false, 4},
		{"m40rfll.ogg",    "cl", "reloadLoopEmpty",   true,  false, 4},

		{"m40scp.ogg",    "cl", "scope", 	 	 false, false, 3},

		{"m40bolt.ogg",    "cl", "bolt", 	 	 false, false, 3}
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

		self:MDL_PunchPos(Vec(0.0, 0.15, 0.3))
		if self.isLocal then
			self:ServerWpnCall("PrimaryAttack")

			client.VFX_DynLight(self.owner, 15, 0.5, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, 2)

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(10, 0, 0))
		end

		-- Doesn't have one in the original
		self:muzzleFlash(self.muzzleTrans, 0.5)

		if self.ammoLoaded > 1 then
			self.pumpTime = GetTime() + 0.842
		end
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
		PlayFireSound(self.snds["scope"], self.muzzleTrans.pos)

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
		PlaySound(self.snds["bolt"], self.muzzleTrans.pos)
		self.pumpTime = math.huge

		-- shell ejection
		client.TENT_EjectShell(self.owner, self.casingOrg, Vec(1, -0.2, 0), "MOD/models/xml/shell/casing_762.xml", FSFX_BRASS)

		self:MDL_PunchPos(Vec(0, 0.1, 0.1))
		if self.isLocal then
			self:MDL_PunchAng(Vec(GetRandomFloat(3, 4), GetRandomFloat(0, 1), GetRandomFloat(-6, -2)))
			client.PUNCH_Axis(3, -0.33)
			client.PUNCH_Axis(1, -0.33)
		end
	end
end

function C_OP4_M40:Reload()
	if not self:DefaultReload(self.ammoLoaded == 0 and 4.1 or 2.32) then return end

	if self.isLocal then
		if self.ammoLoaded == 0 then
			self:PlayFollowingSound(self.snds["reloadLoopEmpty"], 4.1)
			--self:KF_SetAnim(C_OP4_M40.ANIM_RELOADEMPTY)
		else
			self:PlayFollowingSound(self.snds["reloadLoop"], 2.32)
			--self:KF_SetAnim(C_OP4_M40.ANIM_RELOAD)
		end
	else
		PlaySound(self.snds[self.ammoLoaded == 0 and "reloadEmpty" or "reload"], GetPlayerPos(self.owner), 1)
	end
end

function C_OP4_M40:Draw()
	if self.scoped then
		UiPush()
			UiTranslate(UiCenter(), UiMiddle())
			UiAlign("center middle")
			UiImage(C_OP4_M40.scope)
		UiPop()
	end
	baseWeap.Draw(self)
end