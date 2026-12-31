function mpost:corner/remove_effects
tag @s remove mpost_heartbeat_active
posteffect remove @s mpost:heartbeat
tag @s remove mpost_display_test
posteffect remove @s mpost:begin
posteffect remove @s mpost:begin_alt
posteffect remove @s mpost:dense_sender
posteffect remove @s mpost:cmd_sender
posteffect remove @s mpost:cmd_sender_b
posteffect remove @s mpost:dense_sender_b
posteffect remove @s mpost:control
posteffect remove @s mpost:corner_control
posteffect remove @s mpost:corner_cmd_sender
posteffect remove @s mpost:corner_cmd_sender_b
posteffect remove @s mpost:corner_dense_sender
posteffect remove @s mpost:corner_dense_sender_b
posteffect remove @s mpost:sender
posteffect remove @s mpost:receiver
posteffect remove @s mpost:status
posteffect remove @s mpost:seal
posteffect remove @s minecraft:end_of_frame
posteffect remove @s mpost:halt
posteffect add @s mpost:halt
posteffect add @s minecraft:end_of_frame
function mpost:display/clear
