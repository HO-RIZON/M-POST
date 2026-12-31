# Inputs #left and #right. XOR each nibble through the table initialized at load.
scoreboard players operation #high mv_data = #left mv_data
scoreboard players operation #high mv_data /= #sixteen mv_data
scoreboard players operation #high mv_data *= #sixteen mv_data
scoreboard players operation #tmp mv_data = #right mv_data
scoreboard players operation #tmp mv_data /= #sixteen mv_data
scoreboard players operation #high mv_data += #tmp mv_data
scoreboard players operation #left mv_data %= #sixteen mv_data
scoreboard players operation #right mv_data %= #sixteen mv_data
scoreboard players operation #left mv_data *= #sixteen mv_data
scoreboard players operation #left mv_data += #right mv_data
execute store result storage mpost_vitals:wire lookup.high int 1 run scoreboard players get #high mv_data
execute store result storage mpost_vitals:wire lookup.low int 1 run scoreboard players get #left mv_data
function mpost_vitals:encode/xor_lookup with storage mpost_vitals:wire lookup
scoreboard players operation #xor mv_data *= #sixteen mv_data
scoreboard players operation #xor mv_data += #tmp mv_data
