-- SHARED ENTITY

E_OP4_BALL = {}

--=========================================================================
-- Define the entity and it's variables
--=========================================================================

-- Static values for this specific entity
-- These don't need redefined in a entity if a var is just the default value found in baseEnt

--=========================================================================
-- Define the entity's static functions
--=========================================================================

function E_OP4_BALL:Sounds()
    return {
        {"displacer_teleport.ogg", "sv", "impact"}
    }
end

function E_OP4_BALL:SpawnFlags()
    return addFlags(FENT_NONE, FENT_FAKEPHYSICS, FENT_DONTBOUNCE)
end

--=========================================================================
-- Entity's functions
--=========================================================================

function E_OP4_BALL:Spawn()
    if client then
        self:MDL_SET_SPRITE(LoadSpriteExternal(self.modID, "gfx/portal.png"), true)
    end

    self.spriteScale = 1.5

    self.touch = self.BallTouch

    self.gravityMult = 0

    self.laser = LoadSpriteExternal(self.modID, "gfx/egonBeam.png")
    if client then
        self.think = self.clVFX
        self.nextLaser = GetTime() + 0.1
        self.nextThink = GetTime() + 0.1
        self.deleteTime = GetTime() + 10
    else
        self.think = self.BallTouch
        self.nextThink = GetTime() + 10
    end
end

function E_OP4_BALL:drawlaserDISP(vecSrc, vecDir, raycastDist)
	local t = Transform(VecLerp(vecSrc, VecAdd(vecSrc, VecScale(vecDir, raycastDist)), 0.5))

	local xAxis = VecNormalize(VecSub(VecAdd(vecSrc, VecScale(vecDir, raycastDist)), vecSrc))
	local zAxis = VecNormalize(VecSub(vecSrc, GetCameraTransform().pos))

	t.rot = QuatAlignXZ(xAxis, zAxis)

	DrawSprite(self.laser, t, raycastDist, 0.33, 0.36, 0.5, 0.063, 1.0, true, true)
end

function E_OP4_BALL:UpdateEffect(endpos, vecDir)
	--Draw laser line in ten segments with random offset -- NOTE: gluon gun actually does have something like this where the further you fire, the more the beam wanders
	local last = self.origin
	for i=1, 20 do
        local tt = i/20 -- tf is a tt??
		local p = VecLerp(last, endpos, tt)
		p = VecAdd(p, GetRandomDirection(tt))
		DrawLine(last, p, 0.72, 1.0, 0.126)

		local length = VecLength(VecSub(last, p))
		self:drawlaserDISP(last, vecDir, length) -- to-do: figure out how to get direction from 2 vectors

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

function E_OP4_BALL:clVFX()
    if self.deleteTime <= GetTime() then
        self:BallTouch()
    end

    PointLight(self.origin, 0.36, 0.5, 0.063, 5)
    self.nextThink = 0

    if self.nextLaser <= GetTime() then
        self.nextLaser = GetTime() + 0.01
        local vecDir = GetRandomDirection()
        local hit, dist = QueryRaycast(self.origin, vecDir, 10)
        if hit or GetRandomBool() then
            local endpos = VecAdd(self.origin, VecScale(vecDir, dist))
            self:UpdateEffect(endpos, vecDir)
        end
    end
end

function E_OP4_BALL:BallTouch()
    -- Client effects run a little before it actually explodes
    if client then
        self:MDL_SET_SPRITE(nil)
        self.distortTime = 0

        ParticleReset()
		ParticleGravity(0)
		ParticleRadius(0.6, 0.35-self.distortTime)
		ParticleAlpha(1, 0)
		ParticleTile(1)
		ParticleDrag(0)
		ParticleSticky(0)
		ParticleEmissive(5, 1)
		ParticleCollide(0)
		ParticleColor(0.36, 0.5, 0.063)
        for i=1, 3 do
            ParticleRotation(GetRandomFloat(10, -10), 0)
            SpawnParticle(self.origin, Vec(), 0.21)
        end

        -- Sparks
        ParticleReset()
        ParticleCollide(1)
        ParticleRadius(0.02, 0)
        ParticleGravity(-5)
        ParticleEmissive(1)
        ParticleStretch(5)
        ParticleTile(4)
        ParticleColor(0.906, 0.549, 0.155)
        for i=1, 6 do
            local vecDir = GetRandomDirection()
            local origin = VecAdd(self.origin, vecDir)
            local hit, dist = QueryRaycast(origin, vecDir, 15)
            if hit or GetRandomBool() then
                local endpos = VecAdd(origin, VecScale(vecDir, dist))
                self:UpdateEffect(endpos, vecDir)

                -- Spawn sparks
                SpawnParticle(origin, VecScale(vecDir, 10), 0.21)
            end
        end

        ParticleReset()
        ParticleColor(0.09, 0.859, 0.176)
        ParticleEmissive(0.75)
        ParticleRadius(0.25)
        ParticleAlpha(1, 0, "easeout")
        ParticleTile(1)
        for a=0, math.pi*2, 0.049 do -- 64 times
            local x = math.cos(a)*1
            local y = 0.25
            local z = math.sin(a)*1
            local d = VecNormalize(Vec(x, y, z))
            local d2 = VecNormalize(Vec(x, 0, z))
            SpawnParticle(VecAdd(self.origin, d), VecScale(d2, 10), 0.5)
        end

        ParticleReset()
        ParticleColor(0.906, 0.549, 0.155)
        ParticleEmissive(1)
        ParticleRadius(0.33)
        ParticleAlpha(1, 0, "easeout")
        ParticleTile(1)
        for a=0, math.pi*2, 0.049 do -- 64 times
            local x = math.cos(a)*1
            local y = 0.0
            local z = math.sin(a)*1
            local d = VecNormalize(Vec(x, y, z))
            local d2 = VecNormalize(Vec(x, 0, z))
            SpawnParticle(VecAdd(self.origin, d), VecScale(d2, 10), 0.5)
        end

        ParticleReset()
        ParticleColor(0.09, 0.859, 0.176)
        ParticleEmissive(0.75)
        ParticleRadius(0.25)
        ParticleAlpha(1, 0, "easeout")
        ParticleTile(1)
        for a=0, math.pi*2, 0.049 do -- 64 times
            local x = math.cos(a)*1
            local y = -0.25
            local z = math.sin(a)*1
            local d = VecNormalize(Vec(x, y, z))
            local d2 = VecNormalize(Vec(x, 0, z))
            SpawnParticle(VecAdd(self.origin, d), VecScale(d2, 10), 0.5)
        end
    end

    local _, _, plyrHit = self:PHYS_GetLastTouchTrace()
    -- "teleport" hit enemy BUGBUG: only removes them on host's client!
    -- ^^^ this might be fixed now
	if plyrHit > -1 then
		local bodyDisposal = Transform(Vec(9999))

		local playerAnimator = GetPlayerAnimator(plyrHit)
		local playerBodies = GetEntityChildren(playerAnimator, '', false, 'body')

		for j = 1, #playerBodies do
			local body = playerBodies[j]

			SetBodyTransform(body, bodyDisposal)
		end
	end

    self.velocity = Vec()

    self.touch = nil
    self.think = self.BallExplode
    self.nextThink = GetTime() + 0.2
end

function E_OP4_BALL:BallExplode()
    if server then
        PlaySound(self.snds["impact"], self.origin, 100)

        for i=1, 10 do MakeHole(self.origin, 3.5, 3.25, 3.0) end

        Paint(self.origin, 4.5, "explosion", 0.6)

        for id in Players() do
            local playerPos = TransformToParentPoint(GetPlayerTransform(id), Vec(0, 1))
            local dist = VecLength(VecSub(self.origin, playerPos))
            if dist <= 7.62 then
                local pHit = QueryRaycast(playerPos, VecNormalize(VecSub(self.origin, playerPos)), dist+0.1)
                if not pHit then
                    dist = dist * 39.37
                    local damage = 250
                    local falloff = damage / 300 -- 7.62 meters in approx HU
                    local flAdjustedDamage = damage - (dist * falloff)
                    if flAdjustedDamage > 0 then ApplyPlayerDamage(id, flAdjustedDamage/100, C_OP4_BFG.toolID, self.owner) end
                end
            end
        end

        -- Delete and suck in objects
        local strength = 10.0	--Strength of blower
        local maxMass = 1048576	--The maximum mass for a body to be affected
        local maxDist = 15	--The maximum distance for bodies to be affected
        local mi = VecAdd(self.origin, Vec(-maxDist/2, -maxDist/2, -maxDist/2))
        local ma = VecAdd(self.origin, Vec(maxDist/2, maxDist/2, maxDist/2))
        QueryRequire("physical dynamic")
        local bodies = QueryAabbBodies(mi, ma)

        for i=1,#bodies do
            local b = bodies[i]

            --Compute body center point and distance
            local bmi, bma = GetBodyBounds(b)
            local bc = VecLerp(bmi, bma, 0.5)
            local dir = VecSub(self.origin, bc)
            local dist = VecLength(dir)

            --Get body mass
            local mass = GetBodyMass(b)

            if dist <= 2 and mass < 128 then
                Delete(b) -- "teleport" small objects when close
            else -- suck in nearby remaining objects
                dir = VecScale(dir, 1.0/dist)

                --Check if body should be affected
                if dist < maxDist and mass < maxMass then
                    dir = VecNormalize(dir)

                    --Compute how much velocity to add
                    local massScale = 1 - math.min(mass/maxMass, 1.0)
                    local distScale = 1 - math.min(dist/maxDist, 1.0)
                    local add = VecScale(dir, strength * massScale * distScale)

                    --Add velocity to body
                    local vel = GetBodyVelocity(b)
                    vel = VecAdd(vel, add)
                    SetBodyVelocity(b, vel)
                end
            end
        end
    end

    if server then
        self:DeleteThis()
    else
        self.think = self.PostVFXThink
        self.death = GetTime()+2.66 -- wait till distortion effect is over
        self.nextThink = 0 -- wait till distortion effect is over
    end
end

function E_OP4_BALL:PostVFXThink()
    if self.death <= GetTime() then self:DeleteThis() return end

    if self.referenceScale then
        ParticleReset()
		ParticleGravity(0)
		ParticleRadius(GetRandomFloat(0.2, 0.35), self.referenceScale)
		ParticleAlpha(1, 0)
		ParticleTile(1)
		ParticleDrag(0)
		ParticleRotation(GetRandomFloat(10, -10), 0)
		ParticleSticky(0)
		ParticleEmissive(5, 1)
		ParticleCollide(0)
		ParticleColor(0.36, 0.5, 0.063)
		SpawnParticle(self.origin, Vec(), 0.125)

        local vecDir = GetRandomDirection()
        PointLight(VecAdd(self.origin, vecDir), 0.36, 0.5, 0.063, self.referenceScale*2)
        local hit, dist = QueryRaycast(self.origin, vecDir, self.referenceScale*2)
        if hit or GetRandomBool() then
            local endpos = VecAdd(self.origin, VecScale(vecDir, dist))
            self:UpdateEffect(endpos, vecDir)

            -- sparks
            ParticleReset()
            ParticleCollide(1)
            ParticleRadius(0.02, 0)
            ParticleGravity(-5)
            ParticleEmissive(1)
            ParticleStretch(5)
            ParticleTile(4)
            ParticleColor(0.906, 0.549, 0.155)
            for i=1,3 do
                SpawnParticle(VecAdd(self.origin, vecDir), VecAdd(VecScale(vecDir, self.referenceScale*3), GetRandomDirection(1)), 1)
            end
        end
    end

    self.nextThink = GetTime()+0.05
end

function E_OP4_BALL:PHYS_QuerySettings()
    QueryRequire('visible physical')
    QueryRejectBody(GetToolBody(self.owner))
end

-- Draw black hole VFX
function E_OP4_BALL:Draw()
    if not self.distortTime then return end
    self.distortTime = self.distortTime + GLOBAL_DT

    local x, y, dist = UiWorldToPixel(self.origin)
    if dist<0 then return end

    local referenceDistance = 10
    self.referenceScale = math.abs(math.sin(1.4 * math.pi * self.distortTime ^ 0.33333))

    local scale = 2 * self.referenceScale * (referenceDistance / dist)

    UiPush()
        UiAlign('center middle')
        UiTranslate(x, y)
        UiScale(scale)
        for i = 1, 50 do
            UiPush()
                UiBackgroundBlur(0.01)
                UiCircle(1.1 ^ i)
            UiPop()
        end
    UiPop()
end

--=========================================================================
-- Custom creation functions
--=========================================================================

function E_OP4_BALL.Fire(transform, owner)
    local rocket = baseEnt:Create(E_OP4_BALL, transform.pos, Vec(), owner)

    local angThrow = TransformToParentVec(transform, Vec(0, 0, -1))
    rocket.velocity = VecScale(angThrow, 12.7)

    return rocket
end

function E_OP4_BALL.FireDir(pos, dir, owner)
    local rocket = baseEnt:Create(E_OP4_BALL, pos, Vec(), owner)

    rocket.velocity = VecScale(dir, 12.7)

    return rocket
end