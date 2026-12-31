# RGB foreground: health_hi, health_lo, max_hi. Shadow: max_lo, food, signature.
scoreboard players operation #health_hi mv_data = #health mv_data
scoreboard players operation #health_hi mv_data /= #byte mv_data
scoreboard players operation #health_lo mv_data = #health mv_data
scoreboard players operation #health_lo mv_data %= #byte mv_data
scoreboard players operation #max_hi mv_data = #max mv_data
scoreboard players operation #max_hi mv_data /= #byte mv_data
scoreboard players operation #max_lo mv_data = #max mv_data
scoreboard players operation #max_lo mv_data %= #byte mv_data
scoreboard players operation #seq_hi mv_data = @s mv_seq
scoreboard players operation #seq_hi mv_data /= #byte mv_data
scoreboard players operation #seq_lo mv_data = @s mv_seq
scoreboard players operation #seq_lo mv_data %= #byte mv_data
scoreboard players operation #signature mv_data = @s mv_mode
scoreboard players add #signature mv_data 84
# 0x80 is the shadow glyph alpha used by the M-POST vertex shader.
scoreboard players operation #shadow mv_data = #max_lo mv_data
scoreboard players operation #shadow mv_data *= #byte mv_data
scoreboard players operation #shadow mv_data += #food mv_data
scoreboard players operation #shadow mv_data *= #byte mv_data
scoreboard players operation #shadow mv_data += #signature mv_data
scoreboard players operation #shadow mv_data += #opaque_shadow mv_data
execute store result storage mpost_vitals:wire fields.shadow int 1 run scoreboard players get #shadow mv_data
# Short checksum = ink XOR shadow.gbr XOR sequence XOR identity XOR mask.
scoreboard players operation #xor mv_data = #health_hi mv_data
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players operation #right mv_data = #food mv_data
function mpost_vitals:encode/xor
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players set #right mv_data 116
function mpost_vitals:encode/xor
scoreboard players operation #check_r mv_data = #xor mv_data
scoreboard players operation #xor mv_data = #health_lo mv_data
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players operation #right mv_data = #signature mv_data
function mpost_vitals:encode/xor
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players operation #right mv_data = #seq_hi mv_data
function mpost_vitals:encode/xor
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players set #right mv_data 81
function mpost_vitals:encode/xor
scoreboard players operation #check_g mv_data = #xor mv_data
scoreboard players operation #xor mv_data = #max_hi mv_data
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players operation #right mv_data = #max_lo mv_data
function mpost_vitals:encode/xor
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players operation #right mv_data = #seq_lo mv_data
function mpost_vitals:encode/xor
scoreboard players operation #left mv_data = #xor mv_data
scoreboard players set #right mv_data 45
function mpost_vitals:encode/xor
scoreboard players operation #check_b mv_data = #xor mv_data
data modify storage mpost_vitals:wire hex_arg.key set value "health_hi"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #health_hi mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
data modify storage mpost_vitals:wire hex_arg.key set value "health_lo"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #health_lo mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
data modify storage mpost_vitals:wire hex_arg.key set value "max_hi"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #max_hi mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
data modify storage mpost_vitals:wire hex_arg.key set value "seq_hi"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #seq_hi mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
data modify storage mpost_vitals:wire hex_arg.key set value "seq_lo"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #seq_lo mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
data modify storage mpost_vitals:wire hex_arg.key set value "check_r"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #check_r mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
data modify storage mpost_vitals:wire hex_arg.key set value "check_g"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #check_g mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
data modify storage mpost_vitals:wire hex_arg.key set value "check_b"
execute store result storage mpost_vitals:wire hex_arg.value int 1 run scoreboard players get #check_b mv_data
function mpost_vitals:encode/hex with storage mpost_vitals:wire hex_arg
