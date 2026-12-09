C_HL1_M727 = {} -- goes in GLOBAL_WEAPONS

--=========================================================================
-- Define the weapon and it's variables
--=========================================================================

-- Static values for this specific weapon
-- These don't need redefined in a weapon if a var is just the default value found in baseWeap

C_HL1_M727.model	 = "m727.xml" 			 -- Path to the XML model file
C_HL1_M727.casingOrg = Vec(-0.05, 0.13, -0.25) -- Where casings are ejected

C_HL1_M727.toolID   = "pwb2_hl1ar"  -- Used by the engine. Lowercase and no spaces
C_HL1_M727.toolName = "556mm AR" -- Shown in killfeed
C_HL1_M727.toolSlot = 3
C_HL1_M727.toolPos  = 1			-- placement in the hud column

C_HL1_M727.ammoLoadedMax    = 50					 -- Max clip 	 	-- -1 for no clip (pulls from reserve)
C_HL1_M727.ammoAltLoadedMax = 3 				 	 -- Max alt clip 	-- -1 for no clip (pulls from reserve)
C_HL1_M727.ammoPickupSize   = C_HL1_M727.ammoLoadedMax -- Defaults to full mag
C_HL1_M727.dmg_world		   = 0.45				 -- Size of hole in meters
C_HL1_M727.dmg_plyr		   = 0.12				 -- 0.0-1.0

C_HL1_M727.flags = addFlags(0, FWPN_SV_CALLONCE_SEC,
						  FWPN_CLICK_SEC) -- Weapon flags
C_HL1_M727.snds  = 0 -- Prechached SFX list, set on INIT

C_HL1_M727.recoilPosDecay  = 0.01 -- multiplier for recoil pos decay. Lower is slower, higher is faster

--=========================================================================
-- Define the weapon's SFX / VFX
--=========================================================================

function C_HL1_M727:Sounds()
	return {
		{"727_fr0.ogg", "sv", "fire"},
		{"hkgl.ogg", 	"sv", "altfire"},
		{"hkr.ogg",  	"cl", "reload", 	 false, false, 4},
		{"hkr.ogg",  	"cl", "reloadLoop",  true,  false, 4}
	}
end

function C_HL1_M727:GetMuzzleFlashSprite()
	C_HL1_M727.flashSPR = LoadSpriteExternal(self.modID, "gfx/556_flash.png")
end

--=========================================================================
-- Weapon functions
--=========================================================================

function C_HL1_M727:PrimaryAttack()
	if client then
		if self.ammoLoaded <= 0 then
			self:PlayEmptySound()
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0, GetRandomFloat(0, -0.02), GetRandomFloat(0.133, 0.166)))

		if self.isLocal then
			client.VFX_DynLight(self.owner, 15, 0.1, Vec(0.7, 0.5, 0.3), Vec(), "muzzle")

			client.PUNCH_Reset()
			client.PUNCH_Axis(1, GetRandomFloat(-2, 2))

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(1.33, 1.66), GetRandomFloat(-0.6, 0.6), 0))

			-- shell ejection
			client.TENT_EjectShell(self.owner, self.casingOrg, Vec(1, -0.2, 0), "MOD/models/xml/shell/casing_556.xml", FSFX_BRASS)
		end

		self:muzzleFlash(self.muzzleTrans, 0.5)
	else
		PlayFireSound(self.snds["fire"], self.muzzleTrans.pos, 300)
	end

	baseWeap.DepleteAmmo(self, 1, 1)

	self:FireBulletsPlayer(1, self.eyeTrans.pos, GLOBAL_5DEGREES, 100)

	self.nextFire = self:GetNextAttackDelay(0.1)
	self.nextAltFire = GetTime() + 0.1
end

function C_HL1_M727:SecondaryAttack()
	if client then
		local m203_transform = GetToolLocationWorldTransform("m203", self.owner)

		if self.ammoAltTotal <= 0 then
			self:PlayEmptySound()
			self.nextFire = GetTime() + 0.15
			self.nextAltFire = self.nextFire
			return
		end

		self:MDL_PunchPos(Vec(0.15, -0.15, GetRandomFloat(0.166, 0.2)))

		if self.isLocal then
			-- Manually call this, as having it be automatic causes the final shot to reliably fail
			self:ServerWpnCall("SecondaryAttack")

			client.VFX_DynLight(self.owner, 30, 0.25, Vec(0.7, 0.5, 0.3), Vec(), "m203")

			client.PUNCH_Axis(1, 5)

			self:MDL_PunchAngReset(-15)
			self:MDL_PunchAng(Vec(GetRandomFloat(3, 5), 0, GetRandomFloat(-10, -5)))
		end

		self:muzzleFlash(m203_transform, 0.5)

		self.ammoAltTotal = self.ammoAltTotal - 1
	else
		PlayFireSound(self.snds["altfire"], self.muzzleTrans.pos, 300)
	end

	self:FireProjectilePlayer(1, self.muzzleTrans.pos, GLOBAL_2DEGREES)

	self.nextFire = self:GetNextAttackDelay(0.5)
	self.nextAltFire = self.nextFire
end

function C_HL1_M727:Reload()
	if not self:DefaultReload(1.5) then return end

	if self.isLocal then
		self:PlayFollowingSound(self.snds["reloadLoop"], 1.366)
		--self:KF_SetAnim(C_HL1_M727.ANIM_RELOAD)
	else
		PlaySound(self.snds["reload"], GetPlayerPos(self.owner), 1)
	end
end

function C_HL1_M727:WeaponIdle()
	self.playEmptySound = true
end

function C_HL1_M727:FireProjectilePlayer(shots, pos, spreadRad)
	for i=1, shots do
		local posUse, dir = AIM_GetSpreadedAim(pos, spreadRad, 80, self.owner, i)

		-- Apply aim recoil
		if spreadRad ~= -1 then dir = AIM_RecoilApply(self.owner, posUse, dir) end

		-- Entity based projectiles
		--E_PWB2BASE_Gren.Fire(Transform(pos, QuatLookAt(pos, VecAdd(pos, dir))), self.owner)

		PostEvent("pwb_shot_m203", posUse, dir, self.dmg_world, self.dmg_plyr)
	end

	-- Reset seed AFTER using it on both server and client
	-- Can be unreliable at high latency
	if server then shared.seed = GetRandomInt(0,10000) end
end