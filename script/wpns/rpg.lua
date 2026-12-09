C_HL1_RPG = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap
C_HL1_RPG.model	= "rpg.xml" -- Path to the XML model file

C_HL1_RPG.toolID   = "pwb2_hl1rpg" -- Used by the engine. Lowercase and no spaces
C_HL1_RPG.toolName = "Guided RPG"  -- Shown in killfeed
C_HL1_RPG.toolSlot = 6
C_HL1_RPG.toolPos  = 1			      -- placement in the hud column

C_HL1_RPG.ammoLoadedMax    = WEAPON_NOCLIP    -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_HL1_RPG.ammoAltLoadedMax = WEAPON_NOALTAMMO -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_RPG.ammoPickupSize   = 3 			   -- Defaults to full mag

C_HL1_RPG.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM,
							  FWPN_SV_CALLONCE_SEC,
						  	  FWPN_CLICK_PRIM,
							  FWPN_CLICK_SEC) -- Weapon flags
C_HL1_RPG.snds  = 0 -- Prechached SFX list, set on INIT

-- override initVars to add new variables
function C_HL1_RPG:initVars(owner)
	baseWeap.initVars(self, owner)

	self.rocket = 0

	self.laser = true

	self.laserHitPos = Vec()
end

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_RPG:Sounds()
	return {
		{"launcher_fire.ogg", "sv", "fire"},

		{"sgshellin0.ogg",    "cl", "reload", false, false, 4},

		{"DeagLaser.ogg",    "cl", 1, 	 	 false, false, 3},
		{"DeagLaserOff.ogg", "cl", 0, 	 	 false, false, 3},
	}
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_HL1_RPG:Deploy()
	if client then
		client.PWB_ANIMATOR[self.owner].forceActionPose = self.laser
	end
end

function C_HL1_RPG:PrimaryAttack()
	if client then
		if self.ammoTotal <= 0 then
			self:PlayEmptySound()
			self.nextFire = GetTime() + 0.15
			return
		end

		self:MDL_PunchPos(Vec(0.02, 0.15, 0.2))

		if self.isLocal then
			self:ServerWpnCall("PrimaryAttack")

			client.VFX_DynLight(self.owner, 30, 0.25, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(4, 6), GetRandomFloat(-4, 4), GetRandomFloat(-2, 1)))

			client.PUNCH_Vec(Vec(5, GetRandomFloat(-0.5, 0.5), 0))
		end

		self:muzzleFlash(self.muzzleTrans, 5, Vec(0.7, 0.5, 0.3))
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300)
	end

	self.rocket = E_HL1_ROCKET.Fire(self, Transform(self.muzzleTrans.pos, self.eyeTrans.rot), self.owner).slot

	baseWeap.DepleteAmmo(self, 1)

	self.nextFire = math.huge
	self.nextAltFire = GetTime() + 0.5
end

function C_HL1_RPG:SecondaryAttack()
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

function C_HL1_RPG:DrawLaserFlare(transform)
	if not transform then return end

	local size = 0.5

	if self.isLocal then
		transform.pos = VecAdd(transform.pos, VecScale(GetPlayerVelocity(), GLOBAL_DT))
	end

	local forward = TransformToParentVec(transform, Vec(0, 0,-1))
	local t = Transform(transform.pos)

	t.rot = QuatRotateQuat(GetCameraTransform().rot, QuatEuler(0,0,math.sin(GetTime())))

	DrawSprite(self.flashSPR, t, size, size, 1, 0, 0, 1.0, true, true, true)

	-- Extrude
	local multiplier = 0.2
	for i = 1, 2 do
		size = size * 0.5
		t.pos = VecAdd(t.pos, VecScale(forward, size * multiplier))
		t.rot = QuatRotateQuat(t.rot, QuatEuler(0,0,GetRandomFloat(-60, 60)))
		DrawSprite(self.flashSPR, t, size, size, 1, 0, 0, 1.0, true, true, true)
	end
end

function C_HL1_RPG:tickPlayer_cl()
	if self.laser then
		self:DrawLaserFlare(GetToolLocationWorldTransform("sight", self.owner))
	end

	baseWeap.tickPlayer_cl(self)

	if self.pumpTime > 0 and self.pumpTime <= GetTime() then
		PlaySound(self.snds["reload"], self.muzzleTrans.pos)

		self.pumpTime = 0
	end
end

function C_HL1_RPG:ShouldWeaponIdle() return true end

function C_HL1_RPG:WeaponIdle()
	if self.rocket ~= 0 then -- rocket has been fired
		if GLOBAL_SPAWNED_ENTITIES[self.rocket] == nil then
			self.rocket = 0

			if client then
				self.nextFire = GetTime() + 1
				self.pumpTime = GetTime() + 0.75
			end
		end
	end

	if self.laser and self.eyeTrans then
		local forward = TransformToParentVec(self.eyeTrans, Vec(0, 0,-1))

		QueryInclude("player")
		QueryRejectPlayer(self.owner)
		local _, dist = QueryRaycast(self.eyeTrans.pos, forward, 200, 0, true)

		self.laserHitPos = VecAdd(self.eyeTrans.pos, VecScale(forward, dist))

		if client then
			local t = Transform()
			if self.isLocal and not GetBool("game.thirdperson") then
				t.pos = VecAdd(self.eyeTrans.pos, VecScale(forward, clamp(dist-0.5, 0, 10)))
			else
				t.pos = VecAdd(self.eyeTrans.pos, VecScale(forward, math.max(dist-0.33, 0)))
			end

			t.rot = QuatRotateQuat(GetCameraTransform().rot, QuatEuler(0,0,math.sin(GetTime())))

			DrawSprite(self.flashSPR, t, 1, 1, 1, 0, 0, 1.0, true, true, true)
		end
	end
end