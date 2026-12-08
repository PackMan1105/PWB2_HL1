local reload = Anim(
    {1, {0, 0, 0},      QuatEuler(0, 0, 0)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1}, -- Parented to the gun
    0,
    {1, {0, 0, 0},      QuatEuler(0, 0, -1)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0, 0, 0},      QuatEuler(0, 0, -3)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0.01, 0, 0},    QuatEuler(0, 0, -5)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0.03, 0, 0},    QuatEuler(0, 0, -10)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0.05, 0, 0},    QuatEuler(0, 0, -20)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0.07, 0, 0},    QuatEuler(0, 0, -30)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0.09, 0, 0},    QuatEuler(0, 0, -35)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0.11, 0, 0},   QuatEuler(0, 0, -40)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0,
    {1, {0.13, 0, 0},   QuatEuler(0, 0, -42)},
    {2, {0, 0, 0},      QuatEuler(0, 0, 0), 1},
    0, -- 10: START REMOVING MAG
    {1, {0.15, 0, 0},   QuatEuler(0, 0, -45)},
    {2, {0, 0, 0},      QuatEuler(5, 0, 1), 1},
    0,
    {1, {0.15, 0, 0},   QuatEuler(-1, 0, -45)},
    {2, {0, 0, 0},      QuatEuler(7, 0, 3), 1},
    0,
    {1, {0.15, 0, 0},   QuatEuler(-2, 0, -45)},
    {2, {0, 0, 0},      QuatEuler(12, 0, 7), 1},
    0, -- 13: MAG STARTS FALLING 
    {1, {0.15, 0, 0},   QuatEuler(-4, 0, -45)},
    {2, {0, -0.05, 0},  QuatEuler(13, 0, 9), 1},
    0,
    {1, {0.15, 0, 0},   QuatEuler(-7, 0, -45)},
    {2, {0, -0.1, 0.05},  QuatEuler(13, 0, 9), 1},
    0,
    {1, {0.15, 0, 0},   QuatEuler(-7, 0, -45)},
    {2, {0, -0.175, 0.05},  QuatEuler(13, 0, 9), 1},
    0, -- START RETURNING WEAPON TO NORMAL POS
    {1, {0.16, 0, 0},   QuatEuler(-7, 0, -43)},
    {2, {0, -0.25, 0.05},  QuatEuler(13, 0, 9), 1},
    0, -- 17: Mag is GONE
    {1, {0.165, 0.01, 0},   QuatEuler(-7, 0, -40)},
    {2, {0, -0.4, 0.05},  QuatEuler(13, 0, 9), 1},
    0,
    {1, {0.165, 0.01, 0},   QuatEuler(-7, 0, -40)},
    {2, {0, -0.5, 0.05},  QuatEuler(13, 0, 9), 1},
    0,
    -- 19
    0,
    -- 20
    0,
    -- 21
    0,
    -- 22
    0
    -- 23
)

C_HL1_MP5.ANIM_RELOAD = 1 -- just for readability

C_HL1_MP5.anims = {
    reload
}