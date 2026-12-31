# Run as the test player. Registration order determines the current PIDs.
function mpost:stop
posteffect remove @s mpost:halt
posteffect remove @s minecraft:end_of_frame
scoreboard objectives add mpost_session dummy
scoreboard players add @s mpost_session 1
execute if score @s mpost_session matches 2.. run scoreboard players set @s mpost_session 0
execute if score @s mpost_session matches 0 run posteffect add @s mpost:begin
execute if score @s mpost_session matches 1 run posteffect add @s mpost:begin_alt
posteffect add @s mpost:corner_control
posteffect add @s mpost:corner_control_1
posteffect add @s mpost:corner_control_2
posteffect add @s mpost:corner_control_3
posteffect add @s mpost:corner_dense_sender_slot_0
posteffect add @s mpost:corner_dense_sender_slot_1
posteffect add @s mpost:corner_dense_sender_slot_3
posteffect add @s mpost:corner_dense_sender_slot_4
posteffect add @s mpost:corner_dense_sender_slot_6
posteffect add @s mpost:corner_dense_sender_slot_7
posteffect add @s mpost:corner_dense_sender_slot_9
posteffect add @s mpost:corner_dense_sender_slot_10
posteffect add @s mpost:receiver
posteffect add @s mpost:multichannel_status
posteffect add @s mpost:seal
posteffect add @s minecraft:end_of_frame
function mpost:corner/dense_0
function mpost:corner/dense_1
function mpost:corner/slot_2
function mpost:corner/dense_6
function mpost:corner/dense_7
function mpost:corner/slot_8
function mpost:heartbeat/start
