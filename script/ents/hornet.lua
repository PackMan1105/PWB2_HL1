-- SERVER ENTITY
-- TO-DO: would be best to do what the RPG does where the client receives the body and does vfx

E_HL1_HORNET = {}

local rocket_XML = [[
<group name="instance=MOD/models/xml/gren_m203.xml" pos="0.0 0.0 0.0" rot="0.0 0.0 0.0">
	<body tags="hlgrenade" dynamic="false">
		<vox tags="nomerge unbreakable" pos="0 0 0" rot="0.0 0.0 0.0" texture="17 0.7" blendtexture="4 0.2" collide="false" file="MOD/models/rpg.vox" object="rocket" scale="0.2"/>
	</body>
</group>
]]

local HORNET_TYPE_RED = 0
local HORNET_TYPE_ORANGE = 1
local HORNET_RED_SPEED = 15.24
local HORNET_ORANGE_SPEED = 20.32
local HORNET_BUZZ_VOLUME = 0.2

--=========================================================================
-- Define the entity and it's variables
--=========================================================================

-- Static values for this specific entity
-- These don't need redefined in a entity if a var is just the default value found in baseEnt

--=========================================================================
-- Define the entity's static functions
--=========================================================================

function E_HL1_HORNET:Sounds()
    return {
        {"ag_buzz0.ogg", "sv", "buzz"},
        {"ag_hornethit0.ogg", "sv", "hit"}
    }
end

function E_HL1_HORNET:SpawnFlags()
    return addFlag(FENT_NONE, FENT_FAKEPHYSICS, FENT_DONTBOUNCE)
end

--=========================================================================
-- Entity's functions
--=========================================================================

function E_HL1_HORNET:Spawn()
    self:MDL_SET_SV(LoadXML_External(rocket_XML, self.modID), 1)

    self.gravityMult = 0

    self.stopAttack = GetTime() + 3.5

    if GetRandomInt(1, 5) <= 2 then
        self.hornetType = HORNET_TYPE_RED
        self.flySpeed = HORNET_RED_SPEED
    else
        self.hornetType = HORNET_TYPE_ORANGE
        self.flySpeed = HORNET_ORANGE_SPEED
    end

    self.touch = self.DieTouch
    self.think = self.StartTrack
    self.nextThink = GetTime() + 0.1

    self.enemy = -1 -- Player number
    self.vecEnemyLKP = self.origin
end

function E_HL1_HORNET:StartTrack()
    -- start trail here
    self.think = self.MultiThink
    self.touch = self.TrackTouch
    self.nextThink = GetTime() + 0.1
    self.nextTrack = GetTime() + 0.1
end

function E_HL1_HORNET:StartDart()
    self.nextTrack = math.huge
    self.stopAttack = GetTime() + 4

    self.touch = self.DieTouch
    self.think = self.MultiThink
    self.nextThink = GetTime() + 0.1
end

function E_HL1_HORNET:MultiThink()
    if GetTime() > self.stopAttack then
        self:DeleteThis()
        return
    end

    if self.nextTrack <= GetTime() then
        self:TrackTarget()
    end

    ParticleReset()
    ParticleRadius(0.1)
    ParticleAlpha(1, 0, "easein")
    ParticleTile(1)
    ParticleEmissive(1, 0, "easein")
    if self.hornetType == HORNET_TYPE_RED then
        ParticleColor(0.7, 0.15, 0.05)
    else -- ORANGE
        ParticleColor(1, 0.5, 0.0)
    end
    ParticleCollide(0)
    ParticleGravity(0)
    for i=1, 2 do
        SpawnParticle(self.origin, VecScale(self.velocity, 0.33), 0.66)
    end

    self.nextThink = 0
end

function E_HL1_HORNET:TrackTarget()
    local vecFlightDir
    local vecDirToEnemy
    local flDelta

    if self.enemy == -1 or GetPlayerHealth(self.enemy) <= 0 then
        -- Get new enemy
        -- Look(512) function seems extraneous for Teardown
        self.enemy = self:BestEnemy()
    end

    if self.enemy ~= -1 and self:FVisible(self.enemy) then
        self.vecEnemyLKP = GetPlayerPos(self.enemy)
    else
        self.vecEnemyLKP = VecAdd(self.vecEnemyLKP, VecScale(self.velocity, self.flySpeed * 0.1))
    end

    vecDirToEnemy = VecNormalize(VecSub(self.vecEnemyLKP, self.origin))

    if VecLength(self.velocity) < 0.0254 then
        vecFlightDir = vecDirToEnemy
    else
        vecFlightDir = VecNormalize(self.velocity)
    end

    flDelta = VecDot(vecFlightDir, vecDirToEnemy)

    if flDelta < 0.5 then
        -- hafta turn wide again. play sound
        PlaySound(self.snds["buzz"], self.origin, HORNET_BUZZ_VOLUME)
    end

    if flDelta <= 0 and self.hornetType == HORNET_TYPE_RED then
        -- no flying backwards, but we don't want to invert this, cause we'd go fast when we have to turn REAL far.
        flDelta = 0.25
    end

    self.velocity = VecNormalize(VecAdd(vecFlightDir, vecDirToEnemy))

    if self.owner then
        for i=1,3 do -- Scramble flight dir a bit
            self.velocity[i] = self.velocity[i] + GetRandomFloat(-0.1, 0.1)
        end
    end

    if self.hornetType == HORNET_TYPE_RED then
        self.velocity = VecScale(self.velocity, self.flySpeed * flDelta)
        self.nextTrack = GetTime() + GetRandomFloat(0.1, 0.3)
    else -- ORANGE
        self.velocity = VecScale(self.velocity, self.flySpeed) -- No slowdown on turn
        self.nextTrack = GetTime() + 0.1
    end

    -- SET ANGLE PROPERLY HERE
end

function E_HL1_HORNET:PHYS_QuerySettings()
    QueryRequire('visible physical')
    QueryRejectBody(self.body)
    QueryRejectBody(GetToolBody(self.owner))
    QueryRejectPlayer(self.owner)
end

function E_HL1_HORNET:TrackTouch()
    local _, _, plyrHit = self:PHYS_GetLastTouchTrace()

    if plyrHit < 0 or plyrHit == self.owner then -- reflect
        self.velocity = VecNormalize(self.velocity)

        -- NOTE: this causes the bees to strafe up and down walls instead of trying to "avoid" collision
        self.velocity[1] = self.velocity[1] * -1
        self.velocity[3] = self.velocity[3] * -1

        self.origin = VecAdd(self.origin, VecScale(self.velocity, 0.1016))
        self.velocity = VecScale(self.velocity, self.flySpeed)

        -- Termite bees are funny
        if server and GetRandomInt(0,3) == 3 then MakeHole(self.origin, 0.2) end

        return
    elseif GetPlayerHealth(plyrHit) <= 0 then
        return
    end

    self:DieTouch()
end

function E_HL1_HORNET:DieTouch()
    if server then
        local _, _, plyrHit = self:PHYS_GetLastTouchTrace()
        if plyrHit > -1 then
            ApplyPlayerDamage(plyrHit, 0.1, "Hornet", self.owner)
            PlaySound(self.snds["hit"], self.origin, 0.5)
        else
            MakeHole(self.origin, 0.3)
        end
    end

    self:DeleteThis()
end

-- Finds the closest player.
-- Tracking code handles visibility
function E_HL1_HORNET:BestEnemy()
    local closest = math.huge
    local toreturn = -1
    local forward = VecNormalize(self.velocity)
    for p in Players() do
        if p ~= self.owner then
            local to = VecSub(GetPlayerPos(p), self.origin)
            local dot = VecDot(forward, VecNormalize(to))

            if dot >= 0.9 then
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

function E_HL1_HORNET:FVisible(p)
    local point = GetPlayerEyeTransform(p).pos

    if IsPointInWater(self.origin) ~= IsPointInWater(point) then
        return false end

    QueryInclude("player")
    QueryRejectPlayer(p)
    QueryRejectBody(self.body)
    QueryRejectBody(GetToolBody(self.owner))

    local toEnemy = VecSub(point, self.origin)
    local hit = QueryRaycast(self.origin, VecNormalize(toEnemy), VecLength(toEnemy), 0, true)
    return not hit
end

--=========================================================================
-- Custom creation functions
--=========================================================================

function E_HL1_HORNET.Fire(transform, owner)
    local x, y, z = GetQuatEuler(transform.rot)

    local rocket = baseEnt:Create(E_HL1_HORNET, transform.pos, Vec(x, y, z), owner)

    rocket.collideRadius = 0.1 -- TO-DO: hacked attempt to replicate bounding box
    rocket.gravityMult = 0

    return rocket
end