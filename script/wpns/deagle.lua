C_OP4_357 = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_OP4_357.model	= "deagle.xml" -- Path to the XML model file
C_OP4_357.casingOrg = Vec(-0.02, 0.2, -0.1) -- Where casings are ejected

C_OP4_357.toolID   = "pwb2_op4357" -- Used by the engine. Lowercase and no spaces
C_OP4_357.toolName = "Desert Eagle"  -- Shown in killfeed
C_OP4_357.toolSlot = 3
C_OP4_357.toolPos  = 1			   -- placement in the hud column

C_OP4_357.ammoLoadedMax    = 7   					 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_OP4_357.ammoAltLoadedMax = WEAPON_NOALTAMMO 		 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_OP4_357.ammoPickupSize   = C_OP4_357.ammoLoadedMax -- Defaults to full mag
C_OP4_357.dmg_world		   = 0.45				 -- Size of hole in meters
C_OP4_357.dmg_plyr		   = 0.34				 -- 0.0-1.0

C_OP4_357.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM,
							  FWPN_SV_CALLONCE_SEC,
							  FWPN_CLICK_SEC) -- Weapon flags
C_OP4_357.snds  = 0 -- Prechached SFX list, set on INIT

-- override initVars to add new variables
function C_OP4_357:initVars(owner)
	baseWeap.initVars(self, owner)

	self.laser = true
end

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_OP4_357:Sounds()
	return {
		{"DeagFR.ogg", "sv", "fire"},

		{"DeagR.ogg",   	 "cl", "reload", 	 false, false, 4},
		{"DeagR.ogg",    	 "cl", "reloadLoop", true,  false, 4},

		{"DeagLaser.ogg",    "cl", 1, 	 	 false, false, 3},
		{"DeagLaserOff.ogg", "cl", 0, 	 	 false, false, 3},
	}
end

function C_OP4_357:GetMuzzleFlashSprite()
	C_OP4_357.flashSPR = LoadSpriteExternal(self.modID, "gfx/pistol_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_OP4_357:Deploy()
	if client then
		client.PWB_ANIMATOR[self.owner].forceActionPose = self.laser
		if self.isLocal and self.ammoLoaded == 0 then
			self:KF_SetAnim(C_OP4_357.ANIM_EMPTYIDLE)
		end
	end
end

function C_OP4_357:PrimaryAttack()
	if client then
		if self.ammoLoaded <= 0 then
			self:PlayEmptySound()
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0.0, 0.2, 0.3))
		if self.isLocal then
			self:KF_SetAnim(self.ammoLoaded <= 1 and C_OP4_357.ANIM_FIREEMPTY or C_OP4_357.ANIM_FIRE)

			self:ServerWpnCall("PrimaryAttack")

			client.VFX_DynLight(self.owner, 15, 0.33, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, 4)

			self:MDL_PunchAngReset()
			self:MDL_PunchAng(Vec(10, 0, 0))

			-- shell ejection
			client.TENT_EjectShell(self.owner, self.casingOrg, Vec(1, -0.2, 0), "MOD/models/xml/shell/casing_50ae.xml", FSFX_BRASS)
		end

		self:muzzleFlash(self.muzzleTrans, 0.6)
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300)
	end

	baseWeap.DepleteAmmo(self, 1, 1)

	local spread = 0.1
	if self.laser == true then
		spread = 0.001
	end
	self:FireBulletsPlayer(1, self.eyeTrans.pos, spread, 150)

	self.nextFire = self:GetNextAttackDelay(self.laser and 0.5 or 0.25)
	self.nextAltFire = GetTime() + 0.5
end

function C_OP4_357:SecondaryAttack()
	self.laser = not self.laser
	if client then
		PlayFireSound(self.snds[self.laser and 1 or 0], self.muzzleTrans.pos)

		client.PWB_ANIMATOR[self.owner].forceActionPose = self.laser

		if self.isLocal then
			self:ServerWpnCall("SecondaryAttack")
		end

		self.nextAltFire = GetTime() + 0.5
	end
end

function C_OP4_357:DrawLaserFlare(transform)
	if not transform then return end

	local size = 0.5

	if self.isLocal then
		transform.pos = VecAdd(transform.pos, VecScale(GetPlayerVelocity(), GLOBAL_DT))
	end

	local forward = TransformToParentVec(transform, Vec(0, 0,-1))
	local t = Transform(transform.pos)

	t.rot = QuatRotateQuat(GetCameraTransform().rot, QuatEuler(0,0,math.sin(GetTime())))

	DrawSprite(baseWeap.flashSPR, t, size, size, 1, 0, 0, 1.0, true, true, true)

	-- Extrude
	local multiplier = 0.2
	for i = 1, 2 do
		size = size * 0.5
		t.pos = VecAdd(t.pos, VecScale(forward, size * multiplier))
		t.rot = QuatRotateQuat(t.rot, QuatEuler(0,0,GetRandomFloat(-60, 60)))
		DrawSprite(baseWeap.flashSPR, t, size, size, 1, 0, 0, 1.0, true, true, true)
	end
end

function C_OP4_357:tickPlayer_cl()
	if self.laser then
		self:DrawLaserFlare(GetToolLocationWorldTransform("sight", self.owner))
	end

	baseWeap.tickPlayer_cl(self)

	if self.laser and self.eyeTrans then
		local forward = TransformToParentVec(self.eyeTrans, Vec(0, 0,-1))

		QueryInclude("player")
		QueryRejectPlayer(self.owner)
		local _, dist = QueryRaycast(self.eyeTrans.pos, forward, 150, 0, true)

		if client then
			local t = Transform()
			if self.isLocal and not GetBool("game.thirdperson") then
				t.pos = VecAdd(self.eyeTrans.pos, VecScale(forward, clamp(dist-0.5, 0, 10)))
			else
				t.pos = VecAdd(self.eyeTrans.pos, VecScale(forward, math.max(dist-0.33, 0)))
			end

			t.rot = QuatRotateQuat(GetCameraTransform().rot, QuatEuler(0,0,math.sin(GetTime())))

			DrawSprite(baseWeap.flashSPR, t, 1, 1, 1, 0, 0, 1.0, true, true, true)
		end
	end
end

function C_OP4_357:WeaponIdle()
	self.playEmptySound = true
end

function C_OP4_357:Reload()
	if not self:DefaultReload(1.5) then return end

	if self.isLocal then
		self:KF_SetAnim(self.ammoLoaded == 0 and C_OP4_357.ANIM_RELOADEMPTY or C_OP4_357.ANIM_RELOAD)

		self:PlayFollowingSound(self.snds["reloadLoop"], 1.1)
	else
		PlaySound(self.snds["reload"], GetPlayerPos(self.owner), 1)
	end
end