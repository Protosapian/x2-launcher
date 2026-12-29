global.us_god = external_call(global.us_get, @god);
global.us_onehit = external_call(global.us_get, @onehit);
global.us_perfect = external_call(global.us_get, @perfect);
global.us_spareable = external_call(global.us_get, @spareable);
var us_fight = instance_exists(obj_battlecontroller);
var us_player = instance_exists(obj_mainchara);
if (global.us_god)
{
    if (us_fight || (us_player && global.interact == 0) || instance_exists(obj_fakeheart))
    {
        if (global.hp < global.maxhp)
        {
            global.hp = global.maxhp;
        }
        global.invc = max(global.invc, 3);
    }
    if (instance_exists(obj_flowey_master))
    {
        if (global.my_hp > 0 && global.my_hp < 50)
        {
            global.my_hp = 50;
        }
    }
}
if (external_call(global.us_get, @goldlock))
{
    global.gold = external_call(global.us_get, @gold);
}
var us_stats = 0;
if (external_call(global.us_get, @maxhpon))
{
    us_stats = 1;
    global.maxhp = external_call(global.us_get, @maxhp);
}
if (external_call(global.us_get, @atkon))
{
    us_stats = 1;
    global.at = external_call(global.us_get, @atk);
}
if (external_call(global.us_get, @defon))
{
    us_stats = 1;
    global.df = external_call(global.us_get, @def);
}
if (global.us_stats && !us_stats)
{
    global.maxhp = 16 + (global.lv * 4);
    global.at = 8 + (global.lv * 2);
    global.df = 9 + ceil(global.lv / 4);
    if (global.lv >= 20)
    {
        global.maxhp = 99;
        global.at = 30;
        global.df = 30;
    }
    global.hp = min(global.hp, global.maxhp);
}
global.us_stats = us_stats;
var us_speed = external_call(global.us_get, @speed);
if (us_speed != 1)
{
    room_speed = max(3, round(30 * us_speed));
    global.us_speeding = 1;
}
else if (global.us_speeding)
{
    room_speed = 30;
    global.us_speeding = 0;
}
var us_noclip = external_call(global.us_get, @noclip);
if (us_noclip)
{
    global.phasing = 1;
}
else if (global.us_phasing)
{
    global.phasing = 0;
}
global.us_phasing = us_noclip;
if (us_noclip || external_call(global.us_get, @noencounter))
{
    global.encounter = 0;
}
var us_walk = external_call(global.us_get, @walk);
if (us_player && us_walk > 0 && global.interact == 0)
{
    with (obj_mainchara)
    {
        if (movement == 1)
        {
            var us_dx = obj_time.right - obj_time.left;
            var us_dy = obj_time.down - obj_time.up;
            repeat (us_walk)
            {
                if (us_dx != 0 && (global.phasing || !place_meeting(x + (us_dx * 6), y, obj_solidparent)))
                {
                    x += (us_dx * 3);
                }
                if (us_dy != 0 && (global.phasing || !place_meeting(x, y + (us_dy * 6), obj_solidparent)))
                {
                    y += (us_dy * 3);
                }
            }
        }
    }
}
if (external_call(global.us_get, @heartspeedon) && instance_exists(obj_heart))
{
    global.sp = external_call(global.us_get, @heartspeed);
}
if (global.us_center > 0)
{
    global.us_center -= 1;
    if (global.us_center == 0)
    {
        window_center();
    }
}
var us_skip = 0;
if (us_fight)
{
    if (external_call(global.us_get, @skipturn) && global.mnfight == 2 && global.turntimer > 2)
    {
        global.turntimer = 2;
    }
    if (global.us_spareable)
    {
        global.mercy = 0;
    }
    if (obj_battlecontroller.active == 1 && obj_battlecontroller.won == 0 && global.us_skipped == 0)
    {
        us_skip = external_call(global.us_get, @autoskip);
        for (var us_i = 0; us_i < 3; us_i++)
        {
            if (global.monster[us_i] == 1 && instance_exists(global.monsterinstance[us_i]))
            {
                var us_o = global.monsterinstance[us_i].object_index;
                if (@story)
                {
                    us_skip = 0;
                }
            }
        }
    }
}
else
{
    global.us_skipped = 0;
}
for (var us_c = external_call(global.us_command); us_c != 0; us_c = external_call(global.us_command))
{
    var us_a = external_call(global.us_get, @arg1);
    var us_b = external_call(global.us_get, @arg2);
    switch (us_c)
    {
        case 1:
            global.gold = us_a;
            break;
        case 2:
            global.hp = us_a;
            break;
        case 3:
            var us_xp;
            us_xp[1] = 0;
            us_xp[2] = 10;
            us_xp[3] = 30;
            us_xp[4] = 70;
            us_xp[5] = 120;
            us_xp[6] = 200;
            us_xp[7] = 300;
            us_xp[8] = 500;
            us_xp[9] = 800;
            us_xp[10] = 1200;
            us_xp[11] = 1700;
            us_xp[12] = 2500;
            us_xp[13] = 3500;
            us_xp[14] = 5000;
            us_xp[15] = 7000;
            us_xp[16] = 10000;
            us_xp[17] = 15000;
            us_xp[18] = 25000;
            us_xp[19] = 50000;
            us_xp[20] = 99999;
            global.lv = us_a;
            global.xp = us_xp[us_a];
            global.maxhp = 16 + (us_a * 4);
            global.at = 8 + (us_a * 2);
            global.df = 9 + ceil(us_a / 4);
            if (us_a == 20)
            {
                global.maxhp = 99;
                global.at = 30;
                global.df = 30;
            }
            global.hp = global.maxhp;
            break;
        case 4:
            global.item[us_a] = us_b;
            break;
        case 5:
            scr_weaponeq(-1, us_a);
            break;
        case 6:
            scr_armoreq(-1, us_a);
            break;
        case 7:
            if (us_player && !us_fight && !instance_exists(obj_battler) && !instance_exists(obj_battleblcon))
            {
                room_persistent = false;
                global.interact = 0;
                global.entrance = 0;
                global.us_tx[0] = -9999;
                room_goto(us_a);
            }
            break;
        case 8:
            us_skip = 1;
            break;
        case 9:
            us_skip = 2;
            break;
        case 10:
            if (us_player && !us_fight && global.interact == 0)
            {
                scr_save();
            }
            break;
        case 11:
            if (us_player && !us_fight && global.interact == 0)
            {
                global.battlegroup = us_a;
                global.border = 0;
                instance_create(0, 0, obj_battleblcon);
            }
            break;
        case 12:
            global.kills = us_a;
            break;
        case 13:
            global.flag[us_a] = us_b;
            break;
        case 14:
            external_call(global.us_set, @r_flag, global.flag[us_a]);
            break;
        case 15:
            global.plot = us_a;
            break;
        case 16:
            window_set_size(640 * us_a, 480 * us_a);
            global.us_center = 5;
            break;
    }
}
if (us_skip > 0 && us_fight)
{
    if (obj_battlecontroller.active == 1 && obj_battlecontroller.won == 0 && global.us_skipped == 0)
    {
        global.us_skipped = 1;
        global.bmenuno = 0;
        global.myfight = 0;
        global.mnfight = 0;
        with (OBJ_WRITER)
        {
            instance_destroy();
        }
        for (var us_i = 0; us_i < 3; us_i++)
        {
            if (global.monster[us_i] == 1 && instance_exists(global.monsterinstance[us_i]))
            {
                with (global.monsterinstance[us_i])
                {
                    killed = us_skip - 1;
                    instance_destroy();
                }
            }
        }
    }
}
if (us_fight && global.us_skipped == 1)
{
    if (obj_battlecontroller.won == 1)
    {
        global.us_skipped = 2;
        with (OBJ_WRITER)
        {
            instance_destroy();
        }
        with (obj_battlecontroller)
        {
            event_user(0);
        }
    }
}
if (external_call(global.us_get, @fasttext))
{
    with (obj_base_writer)
    {
        if (halt == 0 && stringpos < string_length(originalstring))
        {
            stringpos = string_length(originalstring);
        }
    }
}
external_call(global.us_set, @r_hp, global.hp);
external_call(global.us_set, @r_maxhp, global.maxhp);
external_call(global.us_set, @r_gold, global.gold);
external_call(global.us_set, @r_lv, global.lv);
external_call(global.us_set, @r_xp, global.xp);
external_call(global.us_set, @r_at, global.at + global.wstrength);
external_call(global.us_set, @r_df, global.df + global.adef);
external_call(global.us_set, @r_kills, global.kills);
external_call(global.us_set, @r_room, room);
external_call(global.us_set, @r_battle, us_fight);
external_call(global.us_set, @r_free, us_player && !us_fight && global.interact == 0);
external_call(global.us_set, @r_plot, global.plot);
external_call(global.us_set, @r_weapon, global.weapon);
external_call(global.us_set, @r_armor, global.armor);
external_call(global.us_set, @r_group, global.battlegroup);
for (var us_i = 0; us_i < 8; us_i++)
{
    external_call(global.us_set, 200 + us_i, global.item[us_i]);
}
