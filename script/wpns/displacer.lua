C_OP4_BFG = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_OP4_BFG.model	 = "displacer.xml" 			 -- Path to the XML model file

C_OP4_BFG.toolID   = "pwb2_op4bfg"  -- Used by the engine. Lowercase and no spaces
C_OP4_BFG.toolName = "Displacer Cannon" -- Shown in killfeed
C_OP4_BFG.toolSlot = 6
C_OP4_BFG.toolPos  = 1			-- placement in the hud column

C_OP4_BFG.ammoLoadedMax    = WEAPON_NOCLIP		 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_OP4_BFG.ammoAltLoadedMax = WEAPON_NOCLIP 		 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_OP4_BFG.ammoPickupSize   = 2					 -- Defaults to full mag

C_OP4_BFG.flags = addFlags(0, FWPN_SV_CALLONCE_PRIM,
							  FWPN_SV_CALLONCE_SEC,
							  FWPN_CLICK_PRIM,
						  	  FWPN_CLICK_SEC) -- Weapon flags
C_OP4_BFG.snds  = 0 -- Prechached SFX list, set on INIT

C_OP4_BFG.recoilPosDecay  = 0.01 -- multiplier for recoil pos decay. Lower is slower, higher is faster

local DisplacerMode = {
	STARTED = 0,
	SPINNING_UP = 1,
	SPINNING = 2,
	FIRED = 3
}

-- Guesses
local ROTATIONS_PRIM = 4
local ROTATIONS_SEC = 3
local ROTATIONTIME_SPIN = 0.001 ^ (1.0 / 2 --[[TIME TO TRANSITION]])
local ROTATIONTIME_FIRE = 0.001 -- time was 1, so it cancelled

-- override initVars to add new variables
function C_OP4_BFG:createVariables()
	baseWeap.createVariables(self)

	self.think = function () end
	self.nextThink = math.huge

	self.mode = 0

	self.startTime = math.huge

	if self.isLocal then
		self.gunbody = nil
		self.cylinder = nil
		self.cylTransform = nil
		self.cylAngle = 0.0
		self.TargetCylAngle = 0.0

		self.rotateTime = 0.001 ^ (1.0 / 1.66 --[[TIME TO TRANSITION]])
	end

	self.laser = LoadSpriteExternal(self.modID, "gfx/egonBeam.png")
end


--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_OP4_BFG:Sounds()
	return {
		{"displacer_fire.ogg", 			  "sv", "fire"},
		{"displacer_teleport_player.ogg", "sv", "altfire"},
		{"displacer_self.ogg",  		  "sv", "endpoint"}, -- IMPLEMENT

		{"displacer_fail.ogg",  "cl", "fail",  false, 4},
		{"displacer_spin.ogg",  "cl", "spin1_loop", true, 4},
		{"displacer_spin2.ogg", "cl", "spin2_loop", true, 4},
		{"displacer_spin.ogg",  "cl", "spin1", false, 4},
		{"displacer_spin2.ogg", "cl", "spin2", false, 4},
	}
end

function C_OP4_BFG:GetMuzzleFlashSprite()
	C_OP4_BFG.flashSPR = LoadSpriteExternal(self.modID, "gfx/portal.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

-- Don't allow (and punish attempted) precharging
function C_OP4_BFG:Holster()
	if server then
		if self.think == self.SpinupThink then
			self:DepleteAmmo(1)
		elseif self.think == self.AltSpinupThink then
			self:DepleteAmmo(3)
		end
	end

	self.think = function() end
end

function C_OP4_BFG:SpinupThink()
	if self.mode == DisplacerMode.STARTED then
		self.mode = DisplacerMode.SPINNING_UP

		if self.isLocal	then
			self:PlaySound_Following(self.snds["spin1_loop"], 1.1547)

			self.rotateTime = ROTATIONTIME_SPIN

			self.cylAngle = self.TargetCylAngle
			self.TargetCylAngle = self.cylAngle + 360*ROTATIONS_PRIM
		else
			PlaySound(self.snds["spin1"], GetPlayerPos(self.owner), 1)
		end
	end

	if self.mode <= DisplacerMode.SPINNING_UP then
		if GetTime() > (self.startTime + 0.9) then
			self.mode = DisplacerMode.SPINNING

			self.think = self.FireThink
		end
	end

	self.nextThink = GetTime() + 0.1
end

function C_OP4_BFG:AltSpinupThink()
	if self.mode == DisplacerMode.STARTED then
		self.mode = DisplacerMode.SPINNING_UP

		if self.isLocal	then
			self:PlaySound_Following(self.snds["spin2_loop"], 1)

			self.rotateTime = ROTATIONTIME_SPIN

			self.cylAngle = self.TargetCylAngle
			self.TargetCylAngle = self.cylAngle + 360*ROTATIONS_SEC
		else
			PlaySound(self.snds["spin2"], GetPlayerPos(self.owner), 1)
		end
	end

	if self.mode <= DisplacerMode.SPINNING_UP then
		if GetTime() > (self.startTime + 0.9) then
			self.mode = DisplacerMode.SPINNING

			self.think = self.AltFireThink
		end
	end

	self.nextThink = GetTime() + 0.1
end

-- TO-DO: enable spin up following sound here
function C_OP4_BFG:PrimaryFire()
	if client then
		if self.ammoTotal == 0 then
			local nextFire = GetTime()+0.5
			self.nextFire = nextFire
			self.nextAltFire = nextFire
		else
			self.startTime = GetTime()
			self.think = self.SpinupThink
			self.nextThink = 0 -- now

			self.mode = DisplacerMode.STARTED

			local nextFire = GetTime()+2.5
			self.timeWeaponIdle = nextFire
			self.nextFire = nextFire
			self.nextAltFire = nextFire
		end
	end
end

function C_OP4_BFG:SecondaryFire()
	if client then
		if self.ammoTotal < 3 then
			local nextFire = GetTime()+0.5
			self.nextFire = nextFire
			self.nextAltFire = nextFire
		else
			self.startTime = GetTime()
			self.think = self.AltSpinupThink
			self.nextThink = 0 -- now

			self.mode = DisplacerMode.STARTED

			local nextFire = GetTime()+1.5
			self.timeWeaponIdle = nextFire
			self.nextFire = nextFire
			self.nextAltFire = nextFire
		end
	end
end

function C_OP4_BFG:FireThink()
	self:DepleteAmmo(1)

	if client then
		self:MDL_PunchPos(Vec(0.0, 0.2, 0.3))

		if self.isLocal then
			client.VFX_DynLight(self.owner, 15, 1, Vec(0.36, 0.5, 0.063), self.muzzleTrans)

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, 4)

			self:MDL_PunchAng(Vec(10, 0, 0))

			self:ServerWpnCall("FireThink")

			self.rotateTime = ROTATIONTIME_FIRE

			self.cylAngle = self.TargetCylAngle
			self.TargetCylAngle = self.cylAngle - 360
		end
	else
		PlayFireSound(self.snds["fire"], self.eyeTrans.pos, 50)
	end

	E_OP4_BALL.Fire(self.eyeTrans, self.owner)

	self.think = function () end
	self.nextThink = math.huge
end

function C_OP4_BFG:AltFireThink(sv_foundSpawn)
	self:DepleteAmmo(3)

	if client then
		self:MDL_PunchPos(Vec(0.0, 0.2, 0.3))

		if self.isLocal then
			client.VFX_DynLight(self.owner, 15, 1, Vec(0.36, 0.5, 0.063), self.muzzleTrans)

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, 4)

			self:MDL_PunchAng(Vec(10, 0, 0))

			self.rotateTime = ROTATIONTIME_FIRE

			self.cylAngle = self.TargetCylAngle
			self.TargetCylAngle = self.cylAngle - 360
		end

		local spawns = FindLocations("playerspawn", true)
		if spawns == nil or #spawns == 0 then
			PlaySound(self.snds["fail"], self.muzzleTrans.pos, 1)
			return
		end

		SetRandomSeed(shared.seed)
		local chosenSpawn = GetRandomInt(1, #spawns)
		if spawns[chosenSpawn] ~= nil then
			-- Teleport the Player
			if self.isLocal then
				self:ServerWpnCall("AltFireThink", spawns[chosenSpawn])
			end

			-- Cool VFX
			local lghtngPos = VecAdd(GetLocationTransform(spawns[chosenSpawn]).pos, GetPlayerUp(self.owner))
			for i=0, 6 do
				local vecDir = GetRandomDirection()
				local hit, dist = QueryRaycast(lghtngPos, vecDir, 30)
				if hit then
					local endpos = VecAdd(lghtngPos, VecScale(vecDir, dist))
					--client.UpdateEffectDISP(lghtngPos, endpos, vecDir, dist)
				end
			end
		end
	else
		shared.seed = GetRandomInt(0, 10000)
		-- Teleport the Player
		local playerVel = GetPlayerVelocity(self.owner)

		local trans = GetLocationTransform(sv_foundSpawn)

		SetPlayerTransform(trans, self.owner)
		SetPlayerVelocity(playerVel, self.owner)

		PlaySound(self.snds["altfire"], trans.pos, 50)
		PlaySound(self.snds["endpoint"], trans.pos, 50)
	end

	E_OP4_BALL.FireDir(self.eyeTrans.pos, Vec(0,-1,0), self.owner)

	self.think = function () end
	self.nextThink = math.huge
end

function C_OP4_BFG:WeaponIdle()
	self.playEmptySound = true
end

local voxSize = 0.0333
local attach = Transform(Vec(0, 6.66*voxSize, 6.66*voxSize))

function C_OP4_BFG:tickPlayer_cl()
	baseWeap.tickPlayer_cl(self)

	if self.isLocal then -- spin
		-- This can't be done (non-wastefully) using the keyframe system
		-- Animate Slide
		local GunBody = GetToolBody()
		if self.gunbody ~= GunBody then
			self.gunbody = GunBody
			-- Barrel is the second shape in vox file. Remember original position in attachment frame
			local shapes = GetBodyShapes(GunBody)
			self.cylinder = shapes[2]
			self.cylTransform = TransformToLocalTransform(attach, GetShapeLocalTransform(self.cylinder))
		end
		if self.cylinder then
			self.cylAngle = Lerp(self.cylAngle, self.TargetCylAngle,  1 - self.rotateTime ^ GLOBAL_DT)
			attach.rot = QuatEuler(0, 0, -self.cylAngle)
			local t = TransformToParentTransform(attach, self.cylTransform)
			SetShapeLocalTransform(self.cylinder, t)
		end
	end

	if self.nextThink < math.huge then
		local charge = GetTime() - self.startTime
		self:DrawMuzzleGlow(self.muzzleTrans, charge)

		if self.isLocal then
			ShakeCamera((charge*0.8)^2)
		end

		if self.nextThink <= GetTime() then
			self:think()

			local vecDir = VecAdd(TransformToParentVec(self.muzzleTrans, Vec(0,0,-1)), GetRandomDirection(0.5))
			local _, dist = QueryRaycast(self.muzzleTrans.pos, vecDir, charge)
			local endpos = VecAdd(self.muzzleTrans.pos, VecScale(vecDir, dist))
			self:UpdateEffect(endpos)
		end
	end
end

function C_OP4_BFG:tickPlayer_sv()
	baseWeap.tickPlayer_sv(self)

	if self.nextThink <= GetTime() then
		self:think()
	end
end

function C_OP4_BFG:UpdateEffect(endpos)
	--Draw laser line in ten segments with random offset -- NOTE: gluon gun actually does have something like this where the further you fire, the more the beam wanders
	local last = self.muzzleTrans.pos
	for i=1, 10 do
        local tt = i/10 -- tf is a tt??
		local p = VecLerp(last, endpos, tt)
		p = VecAdd(p, GetRandomDirection(tt))
		DrawLine(last, p, 0.72, 1.0, 0.126)

		ParticleReset()
		ParticleGravity(0)
		ParticleRadius(GetRandomFloat(0.15, 0.2), 0.35)
		ParticleAlpha(1, 0)
		ParticleTile(1)
		ParticleDrag(0)
		ParticleRotation(GetRandomFloat(10, -10), 0)
		ParticleSticky(0)
		ParticleEmissive(5, 1)
		ParticleCollide(0)
		ParticleColor(0.36, 0.5, 0.063)
		SpawnParticle(last, Vec(), 0.125)

		last = p
	end
end

function C_OP4_BFG:DrawMuzzleGlow(transform, size)
	if not transform then return end

	local particleSize = 0.1 + size/2
	size = size^2

	if self.isLocal then
		transform.pos = VecAdd(transform.pos, VecScale(GetPlayerVelocity(), GLOBAL_DT))
	end

	local forward = TransformToParentVec(transform, Vec(0, 0,-1))
	local t = Transform(transform.pos)

	t.rot = QuatRotateQuat(GetCameraTransform().rot, QuatEuler(0,0,math.sin(GetTime())))

	DrawSprite(self.flashSPR, t, size, size, 1, 1, 1, 1, true, true, true)

	-- muzzleflash
	ParticleReset()
	ParticleGravity(0)
	ParticleRadius(particleSize)
	ParticleAlpha(1, 0)
	ParticleTile(1)
	ParticleDrag(0)
	ParticleRotation(GetRandomFloat(10, -10), 0)
	ParticleSticky(0)
	ParticleEmissive(5, 1)
	ParticleCollide(0)
	ParticleColor(0.36, 0.5, 0.063)
	SpawnParticle(t.pos, GetPlayerVelocity(self.owner), 0.125)

	-- Fire a "beam"
	local multiplier = -1 * 1/math.log10(size)
	local beamsize = size
	local t1 = TransformCopy(t)
	for i = 1, 2 do
		beamsize = beamsize * 0.5
		particleSize = particleSize * 0.5

		t1.pos = VecAdd(t1.pos, VecScale(forward, beamsize * multiplier))
		t1.rot = QuatRotateQuat(t1.rot, QuatEuler(0,0,math.sin(GetTime())))
		DrawSprite(self.flashSPR, t1, beamsize, beamsize, 1, 1, 1, 1, true, true, true)

		-- muzzleflash
		ParticleReset()
		ParticleGravity(0)
		ParticleRadius(particleSize)
		ParticleAlpha(1, 0)
		ParticleTile(1)
		ParticleDrag(0)
		ParticleRotation(GetRandomFloat(10, -10), 0)
		ParticleSticky(0)
		ParticleEmissive(5, 1)
		ParticleCollide(0)
		ParticleColor(0.36, 0.5, 0.063)
		SpawnParticle(t1.pos, GetPlayerVelocity(self.owner), 0.125)
	end

	-- Extrude main flash
	multiplier = 0.66
	for j = 1, 2 do
		size = size * 0.5
		particleSize = particleSize * 0.5

		t.pos = VecAdd(t.pos, VecScale(forward, size * multiplier))
		t.rot = QuatRotateQuat(t.rot, QuatEuler(0,0,math.sin(GetTime())))
		DrawSprite(self.flashSPR, t, size, size, 1, 1, 1, 1, true, true, true)
		DebugPrint(size)
		-- muzzleflash
		ParticleReset()
		ParticleGravity(0)
		ParticleRadius(particleSize)
		ParticleAlpha(1, 0)
		ParticleTile(1)
		ParticleDrag(0)
		ParticleRotation(GetRandomFloat(10, -10), 0)
		ParticleSticky(0)
		ParticleEmissive(5, 1)
		ParticleCollide(0)
		ParticleColor(0.36, 0.5, 0.063)
		SpawnParticle(t.pos, GetPlayerVelocity(self.owner), 0.125)
	end
end