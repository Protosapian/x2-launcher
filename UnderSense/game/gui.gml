external_call(global.us_frame);
var us_vx = 0;
var us_vy = 0;
var us_vw = room_width;
var us_vh = room_height;
if (view_enabled)
{
    us_vx = view_xview[0];
    us_vy = view_yview[0];
    us_vw = view_wview[0];
    us_vh = view_hview[0];
}
if (instance_exists(obj_battlecontroller))
{
    if (external_call(global.us_get, @espmonster))
    {
        for (var us_i = 0; us_i < 3; us_i++)
        {
            if (global.monster[us_i] == 1 && instance_exists(global.monsterinstance[us_i]))
            {
                with (global.monsterinstance[us_i])
                {
                    external_call(global.us_box, x, y, x + wd, y + ht, 1);
                    external_call(global.us_set, 210, global.monsterhp[us_i]);
                    external_call(global.us_set, 211, global.monstermaxhp[us_i]);
                    external_call(global.us_label, global.monstername[us_i]);
                }
            }
        }
    }
}
if (external_call(global.us_get, @espbullet))
{
    var us_p;
@bullets
    for (var us_i = 0; us_i < us_pn; us_i++)
    {
        with (us_p[us_i])
        {
            if (visible && bbox_right > bbox_left)
            {
                external_call(global.us_box, bbox_left, bbox_top, bbox_right + 1, bbox_bottom + 1, 0);
            }
        }
    }
}
if (external_call(global.us_get, @espheart))
{
    with (obj_heart)
    {
        external_call(global.us_box, bbox_left, bbox_top, bbox_right + 1, bbox_bottom + 1, 2);
    }
    with (obj_mainchara)
    {
        external_call(global.us_box, bbox_left, bbox_top, bbox_right + 1, bbox_bottom + 1, 2);
    }
}
if (external_call(global.us_get, @espdoor))
{
    with (obj_doorparent)
    {
        external_call(global.us_box, bbox_left, bbox_top, bbox_right + 1, bbox_bottom + 1, 3);
    }
}
if (external_call(global.us_get, @espthing))
{
    for (var us_i = 0; us_i < 3; us_i++)
    {
        var us_o = obj_solidnpcparent;
        if (us_i == 1)
        {
            us_o = obj_interactable;
        }
        if (us_i == 2)
        {
            us_o = obj_readable;
        }
        with (us_o)
        {
            if (bbox_right > bbox_left)
            {
                external_call(global.us_box, bbox_left, bbox_top, bbox_right + 1, bbox_bottom + 1, 4);
                external_call(global.us_label, object_get_name(object_index));
            }
        }
    }
}
if (external_call(global.us_get, @espwall))
{
    with (obj_solidsmall)
    {
        external_call(global.us_box, bbox_left, bbox_top, bbox_right + 1, bbox_bottom + 1, 5);
    }
}
external_call(global.us_set, 224, -1);
with (obj_heart)
{
    external_call(global.us_set, 224, (bbox_left + bbox_right + 1) / 2);
    external_call(global.us_set, 225, (bbox_top + bbox_bottom + 1) / 2);
}
external_call(global.us_set, 220, us_vx);
external_call(global.us_set, 221, us_vy);
external_call(global.us_set, 222, us_vw);
external_call(global.us_set, 223, us_vh);
var us_gui = min(display_get_gui_width() / 640, display_get_gui_height() / 480);
var us_sx = (us_gui * 640) / us_vw;
var us_sy = (us_gui * 480) / us_vh;
var us_who = -4;
if (instance_exists(obj_heart))
{
    us_who = obj_heart;
}
else if (instance_exists(obj_mainchara))
{
    us_who = obj_mainchara;
}
if (us_who != -4)
{
    if (external_call(global.us_get, @trail) && us_who.visible)
    {
        d3d_set_fog(true, external_call(global.us_get, @trailcol), 0, 0);
        var us_n = external_call(global.us_get, @traillen);
        with (us_who)
        {
            for (var us_i = us_n; us_i > 0; us_i--)
            {
                if (global.us_tx[us_i] > -9000 && point_distance(global.us_tx[us_i], global.us_ty[us_i], x, y) > 1 && point_distance(global.us_tx[us_i], global.us_ty[us_i], x, y) < 200)
                {
                    draw_sprite_ext(sprite_index, image_index, (global.us_tx[us_i] - us_vx) * us_sx, (global.us_ty[us_i] - us_vy) * us_sy, image_xscale * us_sx, image_yscale * us_sy, image_angle, c_white, 0.5 * (1 - (us_i / (us_n + 1))));
                }
            }
        }
        d3d_set_fog(false, c_black, 0, 0);
    }
}
var us_alpha = external_call(global.us_get, @chamalpha);
if (external_call(global.us_get, @chammonster) && instance_exists(obj_battlecontroller))
{
    d3d_set_fog(true, external_call(global.us_get, @monstercol), 0, 0);
    with (obj_monsterparent)
    {
        if (visible && sprite_exists(sprite_index))
        {
            draw_sprite_ext(sprite_index, image_index, (x - us_vx) * us_sx, (y - us_vy) * us_sy, image_xscale * us_sx, image_yscale * us_sy, image_angle, c_white, us_alpha);
        }
    }
    d3d_set_fog(false, c_black, 0, 0);
}
if (external_call(global.us_get, @chamheart))
{
    d3d_set_fog(true, external_call(global.us_get, @heartcol), 0, 0);
    with (obj_heart)
    {
        if (visible)
        {
            draw_sprite_ext(sprite_index, image_index, (x - us_vx) * us_sx, (y - us_vy) * us_sy, image_xscale * us_sx, image_yscale * us_sy, image_angle, c_white, us_alpha);
        }
    }
    d3d_set_fog(false, c_black, 0, 0);
}
if (external_call(global.us_get, @champlayer))
{
    d3d_set_fog(true, external_call(global.us_get, @playercol), 0, 0);
    with (obj_mainchara)
    {
        if (visible)
        {
            draw_sprite_ext(sprite_index, image_index, (x - us_vx) * us_sx, (y - us_vy) * us_sy, image_xscale * us_sx, image_yscale * us_sy, image_angle, c_white, us_alpha);
        }
    }
    d3d_set_fog(false, c_black, 0, 0);
}
