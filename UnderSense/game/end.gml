if (global.us_god && instance_exists(obj_battlecontroller))
{
    if (obj_battlecontroller.runaway == 0)
    {
        with (obj_heart)
        {
            image_index = 0;
            image_speed = 0;
        }
    }
}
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
    for (var us_i = 31; us_i > 0; us_i--)
    {
        global.us_tx[us_i] = global.us_tx[us_i - 1];
        global.us_ty[us_i] = global.us_ty[us_i - 1];
    }
    global.us_tx[0] = us_who.x;
    global.us_ty[0] = us_who.y;
}
