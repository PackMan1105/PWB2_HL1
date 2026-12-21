C_OP4_SAW = {} -- goes in GLOBAL_WEAPONS

local belt_XML = [[
<group name="instance=MOD/prefab/casing_chain.xml" pos="0.0 0.0 0.0" rot="0.0 0.0 0.0">
	<body dynamic="false">
		<vox pos="0.0 0.0 0.0" rot="0.0 0.0 0.0" texture="17 0.7" blendtexture="4 0.2" collide="false" file="MOD/models/casing_chain.vox" scale="0.075"/>
	</body>
</group>
]]

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_OP4_SAW.model	 	= "saw.xml" 			-- Path to the XML model file
C_OP4_SAW.casingOrg = Vec(0.03, 0.0, -0.12) -- Where casings are ejected

C_OP4_SAW.toolID   = "pwb2_op4saw" -- Used by the engine. Lowercase and no spaces
C_OP4_SAW.toolName = "M249 SAW" 		   -- Shown in killfeed and hud
C_OP4_SAW.toolSlot = 3
C_OP4_SAW.toolPos  = 1			   -- placement in the hud column

C_OP4_SAW.ammoLoadedMax    = 50					 	 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_OP4_SAW.ammoAltLoadedMax = WEAPON_NOALTAMMO	 	 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_OP4_SAW.ammoPickupSize   = 100					 -- Defaults to full mag
C_OP4_SAW.dmg_world		   = 0.45				 	 -- Size of hole in meters
C_OP4_SAW.dmg_plyr		   = 0.15				 	 -- 0.0-1.0

C_OP4_SAW.flags = addFlags(0, FWPN_NONE) -- Weapon flags
C_OP4_SAW.snds  = 0 -- Prechached SFX list, set on INIT

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_OP4_SAW:Sounds()
	return {
		{"m249_fr0.ogg", "sv", "fire"},

		{"m249r.ogg",  "cl", "reload", 	   false, 4},
		{"m249r.ogg",  "cl", "reloadLoop", true,  4}
	}
end

function C_OP4_SAW:GetMuzzleFlashSprite()
	C_OP4_SAW.flashSPR = LoadSpriteExternal(self.modID, "gfx/mp5_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_OP4_SAW:GetSpread()
	local crouch = GetPlayerCrouch(self.owner)
	local pvel = GetPlayerVelocity(self.owner)

	local spread = GLOBAL_4DEGREES -- assuming spread is a radian value and this is the diameter of the cone
	if crouch > 0.1 then
		spread = GLOBAL_2DEGREES
	end

	if not IsPlayerGrounded(self.owner) or VecLength(pvel) > (GetPlayerWalkingSpeed() * 0.75) then
		spread = GLOBAL_10DEGREES
	end

	return spread
end

function C_OP4_SAW:PrimaryFire()
	if client then
		if self.ammoLoaded <= 0 then
			self:DryFire()
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0, GetRandomFloat(0, -0.02), GetRandomFloat(0.15, 0.18)))

		if self.isLocal then
			client.VFX_DynLight(self.owner, 15, 0.1, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, GetRandomFloat(-2, 2))
			client.PUNCH_Axis(2, GetRandomFloat(-1, 1))
			ShakeCamera(0.35)

			self:MDL_PunchAng(Vec(GetRandomFloat(-0.2, 1.25), GetRandomFloat(-0.8, 0.6), GetRandomFloat(-0.6, 0.6)))

			-- shell ejection
			local toEject
			local sound = FSFX_BRASS
			local vec

			if self.ammoLoaded % 2 == 0 then
				toEject = "MOD/models/xml/shell/casing_556.xml"
				vec = Vec(0, -0.95, 0)
			else
				toEject = LoadXML_External(belt_XML, self.modID)
				sound = FSFX_NONE
				vec = Vec(0, -0.85, 0)
			end

			client.TENT_EjectShell(self.owner, self.casingOrg, vec, toEject, sound)
		end

		self:muzzleFlash(self.muzzleTrans, 0.5)
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300)

		if IsPlayerGrounded(self.owner) and GetPlayerCrouch(self.owner) < 0.1 then
			local vecVelocity = GetPlayerVelocity(self.owner)
			local flZVel = vecVelocity[2]

			local vecInvPushDir = TransformToParentVec(GetPlayerTransform(self.owner), Vec(0, 0, -0.889))

			local flNewZVel = 10.1575

			if vecInvPushDir[2] >= 8.128 then
				flNewZVel = vecInvPushDir[2]
			end

			-- Compensate for Teardown's insane friction
			vecInvPushDir = VecScale(vecInvPushDir, 2.33)

			local newVel

			if IsMultiplayer() then
				newVel = VecSub(vecVelocity, vecInvPushDir)

				-- Restore Z velocity to make deathmatch easier.
				newVel[2] = flZVel
			else
				local flZTreshold = -1 * (flNewZVel + 2.54)

				newVel = vecVelocity

				if (vecVelocity[1] > flZTreshold) then
					newVel[1] = newVel[1] - vecInvPushDir[1]
				end

				if (vecVelocity[3] > flZTreshold) then
					newVel[3] = newVel[3] - vecInvPushDir[3]
				end

				newVel[2] = newVel[2] - vecInvPushDir[2]
			end

			SetPlayerVelocity( newVel, self.owner )
		end
	end

	self:DepleteAmmo(1, 1)

	self:FireBulletsPlayer(1, self.eyeTrans.pos, self:GetSpread(), 125)

	self.nextFire = self:GetNextFireDelay(0.067)
end

function C_OP4_SAW:Reload()
	if not self:ReloadStart(3.8) then return end

	if self.isLocal then
		self:PlaySound_Following(self.snds["reloadLoop"], 3.3333)
		--self:KF_SetAnim(C_OP4_SAW.ANIM_RELOAD)
	else
		PlaySound(self.snds["reload"], GetPlayerPos(self.owner), 1)
	end
end

function C_OP4_SAW:CL_init(wpnSlot)
	baseWeap.CL_init(self, wpnSlot)
end

function C_OP4_SAW:WeaponIdle()
	self.playEmptySound = true
end