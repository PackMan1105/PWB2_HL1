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

C_OP4_BFG.ammoLoadedMax    = -1					 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_OP4_BFG.ammoAltLoadedMax = 3 				 	 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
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

-- override initVars to add new variables
function C_OP4_BFG:initVars(owner)
	baseWeap.initVars(self, owner)

	self.think = function () end
	self.nextThink = math.huge

	self.mode = 0

	self.startTime = math.huge
end


--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_OP4_BFG:Sounds()
	return {
		{"displacer_fire.ogg", 			  "sv", "fire"},
		{"displacer_teleport_player.ogg", "sv", "altfire"},
		{"displacer_self.ogg",  		  "sv", "endpoint"},

		{"displacer_fail.ogg",  "cl", "fail",  false, false, 4},
		{"displacer_spin.ogg",  "cl", "spin1", true,  false, 4},
		{"displacer_spin2.ogg", "cl", "spin2", true,  false, 4},
	}
end

function C_OP4_BFG:GetMuzzleFlashSprite()
	C_OP4_BFG.flashSPR = LoadSpriteExternal(self.modID, "gfx/mp5_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

-- Don't allow (and punish attempted) precharging
function C_OP4_BFG:Holster()
	if server then
		if self.think == self.SpinupThink then
			baseWeap.DepleteAmmo(self, 1)
		elseif self.think == self.AltSpinupThink then
			baseWeap.DepleteAmmo(self, 3)
		end
	end

	self.think = function() end
end

function C_OP4_BFG:SpinupThink()
	if self.mode == DisplacerMode.STARTED then
		self.mode = DisplacerMode.SPINNING_UP

		-- START SPINNING HERE
		-- since spinning will be handled with math, this might be useless

		self.startTime = GetTime()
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

		-- START SPINNING HERE
		-- since spinning will be handled with math, this might be useless

		self.startTime = GetTime()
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
function C_OP4_BFG:PrimaryAttack()
	if client then
		if self.ammoTotal == 0 then
			local nextFire = GetTime()+0.5
			self.nextFire = nextFire
			self.nextAltFire = nextFire
		else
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

function C_OP4_BFG:SecondaryAttack()
	if client then
		if self.ammoTotal < 3 then
			local nextFire = GetTime()+0.5
			self.nextFire = nextFire
			self.nextAltFire = nextFire
		else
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
	baseWeap.DepleteAmmo(self, 1)

	if client then
		if self.isLocal then
			client.VFX_DynLight(self.owner, 15, 1, Vec(0.36, 0.5, 0.063), Vec(), "muzzle")

			self:ServerWpnCall("FireThink")
		end
	end

	-- Fire ball here

	self.think = function () end
end

function C_OP4_BFG:AltFireThink(sv_foundSpawn)
	baseWeap.DepleteAmmo(self, 3)

	if client then
		self:MDL_PunchPos(Vec(0.0, 0.2, 0.3))

		if self.isLocal then
			client.VFX_DynLight(self.owner, 15, 1, Vec(0.36, 0.5, 0.063), self.muzzleTrans)

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, 4)

			self:MDL_PunchAng(Vec(10, 0, 0))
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
		-- Teleport the Player
		local playerVel = GetPlayerVelocity(self.owner)

		local trans = GetLocationTransform(sv_foundSpawn)

		SetPlayerTransform(trans, self.owner)
		SetPlayerVelocity(playerVel, self.owner)

		PlayFireSound(self.snds["altfire"], trans.pos, 50)
	end
end

function C_OP4_BFG:WeaponIdle()
	self.playEmptySound = true
end

function C_OP4_BFG:tickPlayer_cl()
	baseWeap.tickPlayer_cl(self)

	if self.nextThink <= GetTime() then
		self.think()
	end
end

function C_OP4_BFG:tickPlayer_sv()
	baseWeap.tickPlayer_sv(self)

	if self.nextThink <= GetTime() then
		self.think()
	end
end