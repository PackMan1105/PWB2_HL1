C_HL1_357 = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_HL1_357.model	= "python.xml" -- Path to the XML model file

C_HL1_357.toolID   = "pwb2_hl1357" -- Used by the engine. Lowercase and no spaces
C_HL1_357.toolName = "Python 357"  -- Shown in killfeed and hud
C_HL1_357.toolSlot = 3
C_HL1_357.toolPos  = 1			   -- placement in the hud column

C_HL1_357.ammoLoadedMax    = 6    					 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_HL1_357.ammoAltLoadedMax = WEAPON_NOALTAMMO 		 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_357.ammoPickupSize   = C_HL1_357.ammoLoadedMax -- Defaults to full mag
C_HL1_357.dmg_world		   = 0.45				 -- Size of hole in meters
C_HL1_357.dmg_plyr		   = 0.4				 -- 0.0-1.0

C_HL1_357.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM,
							  FWPN_SV_CALLONCE_SEC,
						  	  FWPN_CLICK_PRIM,
							  FWPN_CLICK_SEC) -- Weapon flags
C_HL1_357.snds  = 0 -- Prechached SFX list, set on INIT

-- override initVars to add new variables
function C_HL1_357:createVariables()
	baseWeap.createVariables(self)

	self.laser = false
end

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_357:Sounds()
	return {
		{"357FR0.ogg", "sv", "fire"},

		{"357R.ogg",    "cl", "reload", 	  false, 4},
		{"357R.ogg",    "cl", "reloadLoop", true,    4},

		{"DeagLaser.ogg",    "cl", 1, 	 	 false, 3},
		{"DeagLaserOff.ogg", "cl", 0, 	 	 false, 3},
	}
end

function C_HL1_357:GetMuzzleFlashSprite()
	C_HL1_357.flashSPR = LoadSpriteExternal(self.modID, "gfx/pistol_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_HL1_357:Deploy()
	if client then
		client.PWB_ANIMATOR[self.owner].forceActionPose = self.laser
	end
end

function C_HL1_357:Holster()
	self.laser = false
	if self.isLocal then
		client.FOV_set(1)
	end
end

function C_HL1_357:PrimaryFire()
	if client then
		if self.ammoLoaded <= 0 then
			self:DryFire()
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0.0, 0.3, 0.4))
		if self.isLocal then
			self:ServerWpnCall("PrimaryFire")

			client.VFX_DynLight(self.owner, 15, 0.5, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, IsMultiplayer() and 10 or 4)
			ShakeCamera(0.4)

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(25, 0, 0))
		end

		self:muzzleFlash(self.muzzleTrans, 0.5)
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300)
	end

	self:DepleteAmmo(1, 1)

	self:FireBulletsPlayer(1, self.eyeTrans.pos, GLOBAL_1DEGREE, 150)

	self.nextFire = self:GetNextFireDelay(0.75)
	self.nextAltFire = GetTime() + 0.5
end

function C_HL1_357:SecondaryFire()
	self.laser = not self.laser
	if client then
		PlayFireSound(self.snds[self.laser and 1 or 0], self.muzzleTrans.pos)

		client.PWB_ANIMATOR[self.owner].forceActionPose = self.laser

		if self.isLocal then
			if self.laser then
				client.FOV_set(0.444)
			else
				client.FOV_set(1)
			end

			self:ServerWpnCall("SecondaryFire")
		end

		self.nextAltFire = GetTime() + 0.5
	end
end

function C_HL1_357:DrawLaserFlare(transform)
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

function C_HL1_357:tickPlayer_cl()
	if self.laser then
		self:DrawLaserFlare(GetToolLocationWorldTransform("sight", self.owner))
	end

	baseWeap.tickPlayer_cl(self)
end

function C_HL1_357:ShouldAlwaysRunIdle() return true end

function C_HL1_357:WeaponIdle()
	self.playEmptySound = true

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

function C_HL1_357:Tick()
	if server then return end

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

function C_HL1_357:Reload()
	if not self:ReloadStart(2) then return end

	if self.isLocal then
		--self:KF_SetAnim(self.ammoLoaded == 0 and C_HL1_G17.ANIM_RELOADEMPTY or C_HL1_G17.ANIM_RELOAD)

		self:PlaySound_Following(self.snds["reloadLoop"], 2.35)
	else
		PlaySound(self.snds["reload"], GetPlayerPos(self.owner), 1)
	end
end