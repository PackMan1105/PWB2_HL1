-- SERVER ENTITY
-- TO-DO: would be best to do what the RPG does where the client receives the body and does vfx

E_HL1_SNARK = {}

local rocket_XML = [[
<group name="instance=MOD/models/xml/gren_m203.xml" pos="0.0 0.0 0.0" rot="0.0 0.0 0.0">
	<body dynamic="false">
		<vox pos="0 -0.2 0" rot="0.0 0.0 0.0" tags="attachment" texture="17 0.7" blendtexture="4 0.2" collide="true" scale="0.66" file="MOD/models/snark.vox"/>
	</body>
</group>
]]

--=========================================================================
-- Define the entity and it's variables
--=========================================================================

-- Static values for this specific entity
-- These don't need redefined in a entity if a var is just the default value found in baseEnt

--=========================================================================
-- Define the entity's static functions
--=========================================================================

function E_HL1_SNARK:Sounds()
    return {
        {"sqk_blast1.ogg",  "sv", "explode"},
        {"sqk_die1.ogg",    "sv", "die"},
        {"sqk_deploy1.ogg", "sv", "bite"},
        {"sqk_hunt1.ogg",   "sv", "hunt1"},
        {"sqk_hunt2.ogg",   "sv", "hunt2"},
        {"sqk_hunt3.ogg",   "sv", "hunt3"},
    }
end

function E_HL1_SNARK:SpawnFlags()
    return addFlag(FENT_NONE, FENT_FAKEPHYSICS)
end

--=========================================================================
-- Entity's functions
--=========================================================================

local SQUEEK_DETONATE_DELAY = 15.0
local SQUEEK_DETONATE_DMG = 0.05

function E_HL1_SNARK:Spawn()
    self:MDL_SET_SV(LoadXML_External(rocket_XML, self.modID), 1)

    self.gravityMult = 0.5

	self.collideRadius = 0.133 -- TO-DO: hacked attempt to replicate bounding box

    self.stopAttack = GetTime() + SQUEEK_DETONATE_DELAY

    self.touch = self.SuperBounceTouch
    self.think = self.HuntThink
    self.nextThink = GetTime() + 0.1

    self.nextHunt = math.huge

    self.enemy = -1 -- Player number

    self.nextHit = 0
    self.nextAttack = 0

    self.actualOwner = self.owner

    self.pevDMG = SQUEEK_DETONATE_DMG

    self.vecTarget = Vec()

    self.posPrev = self.origin

	local mask = GetPlayerParam("CollisionMask", self.actualOwner)
	if mask == 255 then
		mask = 1 -- hack to not break bullet collision
		SetPlayerParam("CollisionMask", mask, self.actualOwner)
	end

	SetShapeCollisionFilter(GetBodyShapes(self.body)[1], 255-mask, 255-mask)

    SetBodyDynamic(self.body, false)
end

function E_HL1_SNARK:Killed()
    -- TO-DO: alien blood vfx here
    PlaySound(self.snds["explode"], self.origin, 0.35)

    -- this def doesn't work
    local radiusHU = self.pevDMG * 2.5
    local radiusMeters = radiusHU/39.37

    for id in Players() do
        local playerPos = TransformToParentPoint(GetPlayerTransform(id), Vec(0, 1))
        local dist = VecLength(VecSub(self.origin, playerPos))
        if dist <= radiusHU then
            local pHit = QueryRaycast(playerPos, VecNormalize(VecSub(self.origin, playerPos)), dist+0.1)
            if not pHit then
                dist = dist * 39.37
                local falloff = self.pevDMG / radiusHU
                local flAdjustedDamage = self.pevDMG - (dist * falloff)
                if flAdjustedDamage > 0 then ApplyPlayerDamage(id, flAdjustedDamage/100, C_HL1_SNARK.toolID, self.actualOwner) end
            end
        end
    end
    local dir = VecNormalize(self.velocity)
    server.YellowBloodDecal(self.origin, dir, 0.66, self.body)
    ClientCall(0, "client.YellowBloodParticles", self.origin, dir, 1)

    self:DeleteThis()
end

function E_HL1_SNARK:HuntThink()
	self.nextThink = GetTime() + 0.1

	-- explode when ready
	if GetTime() >= self.stopAttack or IsBodyBroken(self.body) then
		self:Killed()
		return
    end

	-- float
	if IsPointInWater(self.origin) then
		if self.gravityMult > 0 then
			self.gravityMult = 0
        end
		self.velocity = VecScale(self.velocity, 0.9)
		self.velocity[2] = self.velocity[2] + 0.2032
	elseif self.gravityMult == 0 then
		self.gravityMult = 0.5
    end

	-- return if not time to hunt
	if self.nextHunt > GetTime() then
		return end

	self.nextHunt = GetTime() + 2.0

	local vecDir

	local vecFlat = VecCopy(self.velocity)
	vecFlat[2] = 0
	vecFlat = VecNormalize(vecFlat)

	if self.enemy == -1 or GetPlayerHealth(self.enemy) <= 0 then
		-- find target, bounce a bit towards it.
		--Look(512)
		self.enemy = self:BestEnemy()
        if self.enemy ~= -1 then
            local mask = GetPlayerParam("CollisionMask", self.enemy)
            if mask == 255 then
                mask = 1 -- hack to not break bullet collision
                SetPlayerParam("CollisionMask", mask, self.enemy)
            end

            SetShapeCollisionFilter(GetBodyShapes(self.body)[1], 255-mask, 255-mask)

            --DebugPrint("MASK: " .. mask)
        end
    end

	-- squeek if it's about time blow up
	if (self.stopAttack - GetTime() <= 0.5) and (self.stopAttack - GetTime() >= 0.3) then
        PlaySound(self.snds["die"], self.origin, 0.4, true, GetRandomFloat(1, 1.63))
    end

	-- higher pitch as squeeker gets closer to detonation time
	local flpitch = (155.0 - 60.0 * ((self.stopAttack - GetTime()) / SQUEEK_DETONATE_DELAY)) / 100
	flpitch = math.max(0.8, flpitch)

	if self.enemy ~= -1 then
		if self:FVisible(self.enemy) then
			vecDir = VecSub(GetPlayerEyeTransform(self.enemy).pos, self.origin)
			self.vecTarget = VecNormalize(vecDir)
        end

		local flVel = VecLength(self.velocity)
		local flAdj = 1.27 / (flVel + 0.254)

        flAdj = math.min(1.2, flAdj)

		self.velocity = VecAdd(VecScale(self.velocity, flAdj), VecScale(self.vecTarget, 8))
	end

    local onGround = QueryRaycast(self.origin, Vec(0,-1,0), 0.1, 0)
	if onGround then
		self.angleVel = Vec()
	elseif VecEqual(self.angleVel, Vec(0,0,0)) then
		self.angleVel[1] = GetRandomFloat(-2.54, 2.54)
		self.angleVel[3] = GetRandomFloat(-2.54, 2.54)
    end

	if VecLength(VecSub(self.origin, self.posPrev)) < 0.0254 then
		self.velocity[1] = GetRandomFloat(-2.54, 2.54)
		self.velocity[3] = GetRandomFloat(-2.54, 2.54)
    end
	self.posPrev = VecCopy(self.origin)

	--self.angles = VectorAngles(self.velocity)
	self.angles[3] = 0
	self.angles[1] = 0
end

function E_HL1_SNARK:SuperBounceTouch()
	local _, _, plyrHit = self:PHYS_GetLastTouchTrace()

	-- don't hit the guy that launched this grenade
	if plyrHit == self.owner then
		return end

	-- at least until we've bounced once
    self.owner = 32 -- used baseEnt default (host)

	self.angles[1] = 0
	self.angles[3] = 0

	-- avoid bouncing too much
	if self.nextHit > GetTime() then
		return end

	-- higher pitch as squeeker gets closer to detonation time
	local flpitch = (155.0 - 60.0 * ((self.stopAttack - GetTime()) / SQUEEK_DETONATE_DELAY)) / 100

	if plyrHit > -1 and self.nextAttack < GetTime() then
		-- attack!

		-- TO-DO: make sure it's me who has touched them (instead of getting hit)

        ApplyPlayerDamage(plyrHit, 0.2, C_HL1_SNARK.toolName, self.actualOwner)
        self.pevDMG = self.pevDMG + SQUEEK_DETONATE_DMG

        -- make bite sound
        PlaySound(self.snds["bite"], self.origin, 0.3, true, flpitch)
        self.nextAttack = GetTime() + 0.5
	end

	self.nextHit = GetTime() + 0.1
	self.nextHunt = GetTime()

    local onGround = QueryRaycast(self.origin, Vec(0,-1,0), 0.1, 0)
	if not onGround then
		-- play bounce sound
		local flRndSound = GetRandomFloat(0, 1)

		if flRndSound <= 0.33 then
            PlaySound(self.snds["hunt1"], self.origin, 0.3, true, flpitch)
		elseif flRndSound <= 0.66 then
			PlaySound(self.snds["hunt2"], self.origin, 0.3, true, flpitch)
		else
			PlaySound(self.snds["hunt3"], self.origin, 0.3, true, flpitch)
        end
	end
end

function E_HL1_SNARK:PHYS_QuerySettings()
    QueryRequire('visible physical')
    QueryRejectBody(self.body)
end

-- Finds the closest player.
-- Tracking code handles visibility
function E_HL1_SNARK:BestEnemy()
    local closest = math.huge
    local toreturn = -1
    local forward = VecNormalize(self.velocity)
    for p in Players() do
        if p ~= self.owner and GetPlayerHealth(p) > 0 then
            local to = VecSub(GetPlayerPos(p), self.origin)
            local dot = VecDot(forward, VecNormalize(to))

            if dot >= 0 then
                local dist = VecLength(to)
                if dist < closest then
                    closest = dist
                    toreturn = p
                end
            end
        end
    end

    return toreturn
end

function E_HL1_SNARK:FVisible(p)
    local point = GetPlayerEyeTransform(p).pos

    if IsPointInWater(self.origin) ~= IsPointInWater(point) then
        return false end

    QueryInclude("player")
    QueryRejectPlayer(p)
    QueryRejectBody(self.body)

    local toEnemy = VecSub(point, self.origin)
    local hit = QueryRaycast(self.origin, VecNormalize(toEnemy), VecLength(toEnemy), 0, true)
    return not hit
end

--=========================================================================
-- Custom creation functions
--=========================================================================

function E_HL1_SNARK.Fire(transform, owner)
    local x, y, z = GetQuatEuler(transform.rot)

 	return baseEnt:Create(E_HL1_SNARK, transform.pos, Vec(x, y, z), owner)
end

function server.YellowBloodDecal(pos, dir, damage, ignore)
	local count = 1
	local noise = 0.1
	if damage < 0.1 then
		noise = 0.3
		count = 2
	elseif damage < 0.25 then
		noise = 0.35
		count = 5
	elseif damage > 0.8 then
		noise = 0.6
		count = 13
	else
		noise = 0.45
		count = 8
	end

	-- Impact for animators
	Paint(pos, GetRandomFloat(0.166, 0.3), "spraycan", GetRandomFloat(0.2, 0.3))

	for i=0, count do
		local newdir = VecNormalize(VecAdd(VecAdd(dir, GetRandomDirection(noise)), VecScale(GetGravity(), 0.025)))

		if ignore ~= nil then QueryRejectBody(ignore) end
		local bloodhit, blooddist = QueryRaycast(pos, newdir, 5.5)

		if bloodhit ~= 0 and blooddist > 0.33 then
			local splatDist = blooddist
			if splatDist > 1 then splatDist = 1 end
			local chance = GetRandomFloat(0.75, 1.0) * 1/splatDist * splatDist / 2
			Paint(VecAdd(pos, VecScale(newdir, blooddist)), GetRandomFloat(0.166, 0.3), "spraycan", chance)
		end
	end

	local newestdir = VecNormalize(VecAdd(dir, VecScale(GetGravity(), 0.025)))
	if ignore ~= nil then QueryRejectBody(ignore) end
	local bigbloodhit, bigblooddist = QueryRaycast(pos, newestdir, 4)

	if bigbloodhit ~= 0 then
		local splatDist = bigblooddist
		if splatDist > 1 then splatDist = 1 end
		local chance = splatDist/1
		Paint(VecAdd(pos, VecScale(dir, bigblooddist)), 0.5, "spraycan", chance)
	end
end

function client.YellowBloodParticles(pos, dir, damage)
	local impactsize = damage
	if impactsize > 0.4 then
		impactsize = 0.4
	end

	local size = impactsize/5
	size = clamp(size, 0.02, 0.035)

	local blooddir = VecScale(dir, -1)

	local dropsize = damage/3

	ParticleReset()
	ParticleRadius(dropsize)
	ParticleAlpha(5, 0, "easein")
	ParticleTile(5)
	ParticleStretch(10)
	ParticleColor(0.780, 0.765, 0.2157)
	ParticleCollide(0)
	for i=0, 4 do
		ParticleGravity(GetRandomFloat(-5, -10))
		local direct = VecAdd(blooddir, GetRandomDirection(0.25))
		SpawnParticle(pos, VecScale(direct, GetRandomFloat(0.8, 3.0)), 0.75)
	end

	ParticleReset()
	ParticleAlpha(1.0, 0, "linear", 0, 0.5)
	ParticleColor(0.780, 0.765, 0.2157)
	ParticleDrag(0.0)
	ParticleRadius(0.05)
	ParticleTile(1)
	ParticleStretch(1)
	ParticleSticky(0.1)
	local rand = math.random -- precache it for that sweet succulent 0.0001 ms saved
	for i=1, 100 do
		local offset = Vec(-1.0 + 2.0 * rand(), -1.0 + 2.0 * rand(), -1.0 + 2.0 * rand())
		offset = VecNormalize(offset)
		offset = VecScale(offset, 0.1)

		ParticleGravity(-5.0 + rand() * -5.0)
		SpawnParticle(VecAdd(pos, offset), VecScale(offset, 15.0), 1 + rand()^2 * 1.55)
	end
end

function VecEqual(vec1, vec2)
	for i=1, 3 do
		if vec1[i] ~= vec2[i] then return false end
	end

	return true
end

function VectorAngles(forward) -- TO-DO: broken
    local tmp, yaw, pitch

    if forward[2] == 0 and forward[1] == 0 then

        yaw = 0
        if forward[2] > 0 then
            pitch = 270
        else
            pitch = 90
        end
    else
        yaw = (math.atan2(forward[2], forward[1]) * 180 / math.pi)
        if yaw < 0 then
            yaw = yaw + 360
        end

        tmp = math.sqrt(forward[1]*forward[1] + forward[2]*forward[2])
        pitch = (math.atan2(-forward[3], tmp) * 180 / math.pi)
        if pitch < 0 then
            pitch = pitch + 360
        end
    end

    return Vec(pitch, yaw, 0)
end