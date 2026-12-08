-- SHARED ENTITY

E_HL1_ROCKET = {}

local m203_XML = [[
<group name="instance=MOD/models/xml/gren_m203.xml" pos="0.0 0.0 0.0" rot="0.0 0.0 0.0">
	<body tags="hlgrenade" dynamic="false">
		<vox tags="nomerge unbreakable" pos="0 0 0" rot="0.0 0.0 0.0" texture="17 0.7" blendtexture="4 0.2" collide="false" file="MOD/models/rpg.vox" object="rocket" scale="0.2"/>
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

function E_HL1_ROCKET:Sounds()
    return {
        {"tools/booster-loop.ogg", "cl", "fly", true, true, 50}
    }
end

function E_HL1_ROCKET:SpawnFlags()
    return addFlag(FENT_NONE, FENT_FAKEPHYSICS)
end

--=========================================================================
-- Entity's functions
--=========================================================================

function E_HL1_ROCKET:Spawn()
    if client then
        if not E_HL1_ROCKET.flare then
            E_HL1_ROCKET.flare = {}
            for i=1, 4 do
                E_HL1_ROCKET.flare[i] = LoadSpriteExternal(self.modID, "gfx/flare" .. i .. ".png")
            end
        end

        self.curFlare = 1
    end

    self.think = self.Ignite
    self.nextThink = GetTime() + 0.4

    self.gravityMult = 0.5
end

function E_HL1_ROCKET:Ignite()
    self.gravityMult = 0.0

    self.velocity = self.idealVel

    self.think = self.FlyThink

    self.startFlightTime = GetTime()
    self.nextTrajectoryCall = GetTime()
    self.nextThink = GetTime() + 0.1
end

function E_HL1_ROCKET:FlyThink()
    if self.nextTrajectoryCall < GetTime() then
        self:Trajectory()
    end

    if client then
        PlayLoop(self.snds["fly"], self.origin)

        PointLight(self.origin, 1, 1, 1, 4)

        ParticleReset()
        ParticleRadius(0.2, 0.5)
        ParticleAlpha(5, 0, "easein")
        ParticleTile(1)
        ParticleColor(0.8, 0.8, 0.8)
        ParticleCollide(0)
        ParticleGravity(-0.1)
        for i=1, 2 do
            SpawnParticle(self.origin, Vec(), 0.66)
        end

        -- make it FPS dependent WHO CARES
        self.curFlare = self.curFlare + 1 + GetRandomInt(0, 3)
        if self.curFlare > 5 then
            self.curFlare = self.curFlare - 5
        end

        if self.curFlare ~= 5 then
            local t = Transform(self.origin, GetCameraTransform().rot)

            DrawSprite(E_HL1_ROCKET.flare[self.curFlare], t, 2, 2, 1, 1, 1, 1.0, true, true, true)
        end
    end

    self.nextThink = 0 -- tick
end

function E_HL1_ROCKET:Trajectory()
    local vecTarget = VecNormalize(self.velocity)
    local vecDir
    local flDist, flMax, flDot
    local dist

    flMax = 4096

    if self.rpg.laser then
        self:PHYS_QuerySettings()
        local toLaser = VecSub(self.rpg.laserHitPos, self.origin)
        local length = VecLength(toLaser)
        _, dist = QueryRaycast(self.origin, toLaser, length, 0, true)
        if dist > (length*0.9) then
            vecDir = toLaser
            flDist = length
            flDot = VecDot(vecTarget, vecDir)
            if (flDot > 0) and (flDist * (1 - flDot) < flMax) then
                flMax = flDist * (1 - flDot) -- We only check our laser, useless.
                vecTarget = vecDir
            end
        end
    end

    local flSpeed = VecLength(self.velocity)
    if true or (GetTime() - self.startFlightTime) < 1.0 then -- broken in orginal?
        self.velocity = VecAdd(VecScale(self.velocity, 0.2), VecScale(vecTarget, (flSpeed * 0.8 + 10.16)))
        if self.waterlevel == 3 then
            -- go slow underwater
            if VecLength(self.velocity) > 7.62 then
                self.velocity = VecScale(VecNormalize(self.velocity), 7.62)
            end
        elseif VecLength(self.velocity) > 50.8 then
            self.velocity = VecScale(VecNormalize(self.velocity), 50.8)
        end
    else
    end

    if self.startFlightTime + 10 <= GetTime() then
        self:Explode()
        return
    end

    self.nextTrajectoryCall = GetTime() + 0.1
end

function E_HL1_ROCKET:Explode()
    if server then
        Explosion(self.origin, 2, self.owner)
    end

    self:DeleteThis()
end

function E_HL1_ROCKET:PHYS_QuerySettings()
    QueryRequire('visible physical')
    QueryRejectBody(self.body)
    QueryRejectBody(GetToolBody(self.owner))
end

--=========================================================================
-- Custom creation functions
--=========================================================================

function E_HL1_ROCKET.Fire(ownerRPG, transform, owner)
    local x, y, z = GetQuatEuler(transform.rot)

    local rocket = baseEnt:Create(E_HL1_ROCKET, transform.pos, Vec(x, y, z), owner)

    rocket:MDL_SET_SV(LoadXML_External(m203_XML, E_HL1_ROCKET.modID), 1)
    rocket.collideRadius = 0.02
    rocket.rpg = ownerRPG

    local angThrow = TransformToParentVec(transform, Vec(0, 0, -1))

    rocket.velocity = VecScale(angThrow, 6.35)
    rocket.idealVel = VecCopy(rocket.velocity)

    rocket.touch = rocket.Explode

    return rocket
end