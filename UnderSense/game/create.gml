global.us_get = external_define("version.dll", "us_get", dll_cdecl, ty_real, 1, ty_real);
global.us_set = external_define("version.dll", "us_set", dll_cdecl, ty_real, 2, ty_real, ty_real);
global.us_text = external_define("version.dll", "us_text", dll_cdecl, ty_real, 2, ty_real, ty_string);
global.us_box = external_define("version.dll", "us_box", dll_cdecl, ty_real, 5, ty_real, ty_real, ty_real, ty_real, ty_real);
global.us_label = external_define("version.dll", "us_label", dll_cdecl, ty_real, 1, ty_string);
global.us_command = external_define("version.dll", "us_command", dll_cdecl, ty_real, 0);
global.us_frame = external_define("version.dll", "us_frame", dll_cdecl, ty_real, 0);
global.us_god = 0;
global.us_onehit = 0;
global.us_perfect = 0;
global.us_spareable = 0;
global.us_speeding = 0;
global.us_phasing = 0;
global.us_stats = 0;
global.us_skipped = 0;
global.us_center = 0;
for (var us_i = 0; us_i < 32; us_i++)
{
    global.us_tx[us_i] = -9999;
    global.us_ty[us_i] = -9999;
}
for (var us_i = 0; room_exists(us_i); us_i++)
{
    external_call(global.us_text, 1000 + us_i, room_get_name(us_i));
}
for (var us_i = 1; us_i < 65; us_i++)
{
    var us_name = ds_map_find_value(global.text_data_en, "item_name_" + string(us_i));
    if (!is_undefined(us_name))
    {
        external_call(global.us_text, 2000 + us_i, us_name);
    }
}
