local fire = Anim(
    {2, {0, 0, 0.0},     QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.03},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.05},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.07},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.08},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.075},   QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.06},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.05},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.04},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.02},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.01},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.0},     QuatEuler(0, 0, 0)}
)

local fireEmpty = Anim(
    {2, {0, 0, 0.0},     QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.03},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.05},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.07},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.08},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.075},   QuatEuler(0, 0, 0)}
)

C_OP4_357.ANIM_FIRE = 1 -- just for readability
C_OP4_357.ANIM_FIREEMPTY = 2 -- just for readability

local reload = Anim(
)

local reloadEmpty = Anim(
    {2, {0, 0, 0.075},   QuatEuler(0, 0, 0)},
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    0,0,0,
    {1, {0, 0, 0},   QuatEuler(0, 0, 0)},
    {2, {0, 0, 0.06},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.05},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.04},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.02},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.01},    QuatEuler(0, 0, 0)},
    0,
    {2, {0, 0, 0.0},     QuatEuler(0, 0, 0)}
)

C_OP4_357.ANIM_RELOAD      = 3 -- just for readability
C_OP4_357.ANIM_RELOADEMPTY = 4 -- just for readability

local idleEmpty = Anim(
    {2, {0, 0, 0.075},   QuatEuler(0, 0, 0)}
)

C_OP4_357.ANIM_EMPTYIDLE = 5 -- just for readability

C_OP4_357.anims = {
    fire,
    fireEmpty,
    reload,
    reloadEmpty,
    idleEmpty
}