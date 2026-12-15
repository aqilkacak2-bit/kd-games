/// obj_game - Async Dialog: the phone's text box (get_string_async) for chat / your name came back
if (async_load[? "id"] == txt_req)
{
    txt_req  = -1;
    txt_done = async_load[? "status"] ? 1 : 2;
    txt_val  = is_undefined(async_load[? "result"]) ? "" : string(async_load[? "result"]);
}
