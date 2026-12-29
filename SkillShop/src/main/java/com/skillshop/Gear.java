package com.skillshop;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.enchantment.Enchantment;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.Item.ToolMaterial;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.StatCollector;
import net.minecraftforge.common.util.EnumHelper;
import net.minecraftforge.fml.common.registry.GameRegistry;

public enum Gear {
    ROOKIE_PICKAXE("Rookie Pickaxe", Skill.MINING, Rarity.COMMON, 50, 1, 6, 2, 0, 0, 0, 0),
    PROSPECTORS_PICK("Prospector's Pick", Skill.MINING, Rarity.UNCOMMON, 200, 3, 10, 3, 15, 0, 0, 0),
    COBALT_PICKAXE("Cobalt Pickaxe", Skill.MINING, Rarity.RARE, 600, 6, 16, 4, 30, 0, 0, 0),
    VEINSEEKER("Veinseeker", Skill.MINING, Rarity.RARE, 1500, 10, 24, 5, 50, 0, 0, 0, Perk.VEIN),
    MAGMA_PICK("Magma Pick", Skill.MINING, Rarity.EPIC, 3500, 15, 34, 6, 80, 0, 0, 0, Perk.SMELT),
    QUAKEBREAKER("Quakebreaker", Skill.MINING, Rarity.EPIC, 7000, 20, 46, 8, 120, 0, 0, 0, Perk.AREA),
    SUNFORGED_DRILL("Sunforged Drill", Skill.MINING, Rarity.LEGENDARY, 12000, 27, 64, 10, 175, 0, 0, 0, Perk.AREA, Perk.OVERDRIVE),
    ABYSSAL_DRILL("Abyssal Drill", Skill.MINING, Rarity.MYTHIC, 20000, 35, 90, 13, 250, 0, 0, 0, Perk.AREA, Perk.VEIN, Perk.OVERDRIVE),
    TITAN_DRILL("Titan Drill", Skill.MINING, Rarity.ANCIENT, 30000, 42, 100, 14, 280, 0, 0, 0, Perk.HUGE_AREA, Perk.VEIN, Perk.TELEKINESIS, Perk.OVERDRIVE),
    QUASAR_DRILL("Quasar Drill", Skill.MINING, Rarity.ANCIENT, 60000, 55, 140, 18, 400, 0, 0, 0, Perk.HUGE_AREA, Perk.VEIN, Perk.TELEKINESIS, Perk.OVERDRIVE),
    SINGULARITY_DRILL("Singularity Drill", Skill.MINING, Rarity.SUPREME, 120000, 70, 190, 24, 600, 0, 0, 0, Perk.TUNNEL, Perk.VEIN, Perk.TELEKINESIS, Perk.OVERDRIVE),
    GODFORGE_DRILL("Godforge Drill", Skill.MINING, Rarity.SUPREME, 250000, 85, 250, 32, 850, 0, 0, 0, Perk.MEGA_TUNNEL, Perk.VEIN, Perk.TELEKINESIS, Perk.OVERDRIVE),
    FARMHANDS_HOE("Farmhand's Hoe", Skill.FARMING, Rarity.COMMON, 50, 1, 6, 2, 0, 0, 0, 0, Perk.HARVEST),
    COPPER_TILLER("Copper Tiller", Skill.FARMING, Rarity.UNCOMMON, 200, 3, 10, 3, 15, 0, 0, 0, Perk.HARVEST),
    COBALT_SICKLE("Cobalt Sickle", Skill.FARMING, Rarity.RARE, 600, 6, 16, 4, 30, 0, 0, 0, Perk.HARVEST),
    GREENTHUMB_SCYTHE("Greenthumb Scythe", Skill.FARMING, Rarity.RARE, 1500, 10, 24, 5, 50, 0, 0, 0, Perk.HARVEST),
    EMBERFIELD_SCYTHE("Emberfield Scythe", Skill.FARMING, Rarity.EPIC, 3500, 15, 34, 6, 80, 0, 0, 0, Perk.HARVEST),
    BLOODHARVEST("Bloodharvest", Skill.FARMING, Rarity.EPIC, 7000, 20, 46, 8, 120, 0, 0, 0, Perk.HARVEST),
    SOLSTICE_SCYTHE("Solstice Scythe", Skill.FARMING, Rarity.LEGENDARY, 12000, 27, 64, 10, 175, 0, 0, 0, Perk.HARVEST),
    REAPER_OF_SEASONS("Reaper of Seasons", Skill.FARMING, Rarity.MYTHIC, 20000, 35, 90, 13, 250, 0, 0, 0, Perk.HARVEST),
    TITAN_SCYTHE("Titan Scythe", Skill.FARMING, Rarity.ANCIENT, 30000, 42, 100, 14, 280, 0, 0, 0, Perk.HARVEST, Perk.TELEKINESIS),
    HARVEST_MOON("Harvest Moon", Skill.FARMING, Rarity.ANCIENT, 60000, 55, 140, 18, 400, 0, 0, 0, Perk.HARVEST, Perk.TELEKINESIS),
    ETERNAL_BLOOM("Eternal Bloom", Skill.FARMING, Rarity.SUPREME, 120000, 70, 190, 24, 600, 0, 0, 0, Perk.HARVEST, Perk.TELEKINESIS),
    GODFORGE_SCYTHE("Godforge Scythe", Skill.FARMING, Rarity.SUPREME, 250000, 85, 250, 32, 850, 0, 0, 0, Perk.HARVEST, Perk.TELEKINESIS),
    SQUIRES_SWORD("Squire's Sword", Skill.COMBAT, Rarity.COMMON, 50, 1, 6, 5, 0, 0, 0, 0),
    DUELISTS_BLADE("Duelist's Blade", Skill.COMBAT, Rarity.UNCOMMON, 200, 3, 10, 7, 0, 10, 5, 50),
    FROSTFANG("Frostfang", Skill.COMBAT, Rarity.RARE, 600, 6, 16, 11, 0, 20, 10, 50, Perk.FROST),
    THORNWAVE_CLEAVER("Thornwave Cleaver", Skill.COMBAT, Rarity.RARE, 1500, 10, 24, 17, 0, 35, 15, 60, Perk.SHOCKWAVE),
    PHANTOM_KATANA("Phantom Katana", Skill.COMBAT, Rarity.EPIC, 3500, 15, 34, 26, 0, 50, 20, 75, Perk.BLINK),
    SANGUINE_EDGE("Sanguine Edge", Skill.COMBAT, Rarity.EPIC, 7000, 20, 46, 40, 0, 75, 25, 90, Perk.LIFESTEAL, Perk.SHOCKWAVE),
    STORMBRINGER("Stormbringer", Skill.COMBAT, Rarity.LEGENDARY, 12000, 27, 64, 62, 0, 110, 30, 120, Perk.STORM),
    WORLDSPLITTER("Worldsplitter", Skill.COMBAT, Rarity.MYTHIC, 20000, 35, 90, 95, 0, 160, 40, 160, Perk.LIFESTEAL, Perk.CATACLYSM),
    TITAN_GREATSWORD("Titan Greatsword", Skill.COMBAT, Rarity.ANCIENT, 30000, 42, 100, 125, 0, 200, 45, 200, Perk.LIFESTEAL, Perk.STORM),
    NOVA_BLADE("Nova Blade", Skill.COMBAT, Rarity.ANCIENT, 60000, 55, 140, 150, 0, 320, 55, 300, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.CATACLYSM),
    HORIZON_EDGE("Horizon Edge", Skill.COMBAT, Rarity.SUPREME, 120000, 70, 190, 215, 0, 480, 65, 450, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.FRACTURE),
    GODFORGE_BLADE("Godforge Blade", Skill.COMBAT, Rarity.SUPREME, 250000, 85, 250, 250, 0, 700, 75, 650, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.SOULREND),
    SPLITTER("Splitter", Skill.FORAGING, Rarity.COMMON, 50, 1, 6, 2, 0, 0, 0, 0),
    LUMBERJACKS_AXE("Lumberjack's Axe", Skill.FORAGING, Rarity.UNCOMMON, 200, 3, 10, 3, 15, 0, 0, 0),
    COBALT_AXE("Cobalt Axe", Skill.FORAGING, Rarity.RARE, 600, 6, 16, 4, 30, 0, 0, 0),
    GROVEKEEPER("Grovekeeper", Skill.FORAGING, Rarity.RARE, 1500, 10, 24, 5, 50, 0, 0, 0, Perk.TREE),
    CHARCOAL_AXE("Charcoal Axe", Skill.FORAGING, Rarity.EPIC, 3500, 15, 34, 6, 80, 0, 0, 0, Perk.TREE, Perk.SMELT),
    CRIMSON_FELLER("Crimson Feller", Skill.FORAGING, Rarity.EPIC, 7000, 20, 46, 8, 120, 0, 0, 0, Perk.TREE),
    SUNWOOD_AXE("Sunwood Axe", Skill.FORAGING, Rarity.LEGENDARY, 12000, 27, 64, 10, 175, 0, 0, 0, Perk.TREE, Perk.OVERDRIVE),
    ELDERROOT_CLEAVER("Elderroot Cleaver", Skill.FORAGING, Rarity.MYTHIC, 20000, 35, 90, 13, 250, 0, 0, 0, Perk.TREE, Perk.OVERDRIVE),
    TITAN_AXE("Titan Axe", Skill.FORAGING, Rarity.ANCIENT, 30000, 42, 100, 14, 280, 0, 0, 0, Perk.TREE, Perk.TELEKINESIS, Perk.OVERDRIVE),
    THUNDERWOOD_AXE("Thunderwood Axe", Skill.FORAGING, Rarity.ANCIENT, 60000, 55, 140, 18, 400, 0, 0, 0, Perk.TREE, Perk.TELEKINESIS, Perk.OVERDRIVE),
    WORLD_TREE_AXE("World Tree Axe", Skill.FORAGING, Rarity.SUPREME, 120000, 70, 190, 24, 600, 0, 0, 0, Perk.TREE, Perk.TELEKINESIS, Perk.OVERDRIVE),
    GODFORGE_AXE("Godforge Axe", Skill.FORAGING, Rarity.SUPREME, 250000, 85, 250, 32, 850, 0, 0, 0, Perk.TREE, Perk.TELEKINESIS, Perk.OVERDRIVE),
    DITCH_DIGGER("Ditch Digger", Skill.DIGGING, Rarity.COMMON, 50, 1, 6, 2, 0, 0, 0, 0),
    BRASS_SPADE("Brass Spade", Skill.DIGGING, Rarity.UNCOMMON, 200, 3, 10, 3, 15, 0, 0, 0),
    COBALT_SHOVEL("Cobalt Shovel", Skill.DIGGING, Rarity.RARE, 600, 6, 16, 4, 30, 0, 0, 0),
    BURROWER("Burrower", Skill.DIGGING, Rarity.RARE, 1500, 10, 24, 5, 50, 0, 0, 0, Perk.AREA),
    GLASSMAKERS_SPADE("Glassmaker's Spade", Skill.DIGGING, Rarity.EPIC, 3500, 15, 34, 6, 80, 0, 0, 0, Perk.AREA, Perk.SMELT),
    CRIMSON_EXCAVATOR("Crimson Excavator", Skill.DIGGING, Rarity.EPIC, 7000, 20, 46, 8, 120, 0, 0, 0, Perk.AREA),
    DUNE_MOVER("Dune Mover", Skill.DIGGING, Rarity.LEGENDARY, 12000, 27, 64, 10, 175, 0, 0, 0, Perk.HUGE_AREA),
    WORLDCARVER("Worldcarver", Skill.DIGGING, Rarity.MYTHIC, 20000, 35, 90, 13, 250, 0, 0, 0, Perk.HUGE_AREA, Perk.OVERDRIVE),
    TITAN_SPADE("Titan Spade", Skill.DIGGING, Rarity.ANCIENT, 30000, 42, 100, 14, 280, 0, 0, 0, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.OVERDRIVE),
    SANDSTORM_SPADE("Sandstorm Spade", Skill.DIGGING, Rarity.ANCIENT, 60000, 55, 140, 18, 400, 0, 0, 0, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.OVERDRIVE),
    TECTONIC_SPADE("Tectonic Spade", Skill.DIGGING, Rarity.SUPREME, 120000, 70, 190, 24, 600, 0, 0, 0, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.OVERDRIVE),
    GODFORGE_SPADE("Godforge Spade", Skill.DIGGING, Rarity.SUPREME, 250000, 85, 250, 32, 850, 0, 0, 0, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.OVERDRIVE),
    TWIG_ROD("Twig Rod", Skill.FISHING, Rarity.COMMON, 50, 1, 6, 2, 0, 0, 0, 0),
    ANGLERS_ROD("Angler's Rod", Skill.FISHING, Rarity.UNCOMMON, 200, 3, 10, 3, 10, 0, 0, 0),
    TIDECALLER("Tidecaller", Skill.FISHING, Rarity.RARE, 600, 6, 16, 4, 20, 0, 0, 0),
    REEDWEAVER("Reedweaver", Skill.FISHING, Rarity.RARE, 1500, 10, 24, 5, 35, 0, 0, 0),
    EMBERLINE("Emberline", Skill.FISHING, Rarity.EPIC, 3500, 15, 34, 6, 50, 0, 0, 0),
    LEVIATHAN_ROD("Leviathan Rod", Skill.FISHING, Rarity.EPIC, 7000, 20, 46, 8, 75, 0, 0, 0),
    SUNKEN_CROWN("Sunken Crown", Skill.FISHING, Rarity.LEGENDARY, 12000, 27, 64, 10, 100, 0, 0, 0),
    ABYSS_ANGLER("Abyss Angler", Skill.FISHING, Rarity.MYTHIC, 20000, 35, 90, 13, 150, 0, 0, 0),

    TITAN_ROD("Titan Rod", Skill.FISHING, Rarity.ANCIENT, 30000, 42, 100, 14, 200, 0, 0, 0),
    KRAKEN_ROD("Kraken Rod", Skill.FISHING, Rarity.ANCIENT, 60000, 55, 140, 18, 260, 0, 0, 0),
    POSEIDONS_REACH("Poseidon's Reach", Skill.FISHING, Rarity.SUPREME, 120000, 70, 190, 24, 330, 0, 0, 0),
    GODFORGE_ROD("Godforge Rod", Skill.FISHING, Rarity.SUPREME, 250000, 85, 250, 32, 420, 0, 0, 0),
    GLACIER_DRILL("Glacier Drill", Skill.MINING, Rarity.DIVINE, 30000, 37, 105, 15, 300, 0, 0, 0, Relic.FROSTBORN, 3, Perk.HUGE_AREA, Perk.VEIN, Perk.TELEKINESIS, Perk.OVERDRIVE),
    RIME_SCYTHE("Rime Scythe", Skill.FARMING, Rarity.DIVINE, 30000, 37, 105, 15, 300, 0, 0, 0, Relic.FROSTBORN, 3, Perk.HARVEST, Perk.TELEKINESIS),
    WINTERS_FANG("Winter's Fang", Skill.COMBAT, Rarity.DIVINE, 30000, 37, 105, 110, 0, 190, 45, 180, Relic.FROSTBORN, 3, Perk.LIFESTEAL, Perk.FROST, Perk.BLIZZARD),
    FROSTBITE_AXE("Frostbite Axe", Skill.FORAGING, Rarity.DIVINE, 30000, 37, 105, 15, 300, 0, 0, 0, Relic.FROSTBORN, 3, Perk.TREE, Perk.TELEKINESIS, Perk.OVERDRIVE),
    AVALANCHE_SPADE("Avalanche Spade", Skill.DIGGING, Rarity.DIVINE, 30000, 37, 105, 15, 300, 0, 0, 0, Relic.FROSTBORN, 3, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.OVERDRIVE),

    CONSTELLATION_DRILL("Constellation Drill", Skill.MINING, Rarity.DIVINE, 25000, 40, 120, 17, 350, 0, 0, 0, Relic.ASTRAL, 4, Perk.HUGE_AREA, Perk.VEIN, Perk.TELEKINESIS, Perk.STARBLESSED, Perk.OVERDRIVE),
    MOONREAP_SCYTHE("Moonreap Scythe", Skill.FARMING, Rarity.DIVINE, 25000, 40, 120, 17, 350, 0, 0, 0, Relic.ASTRAL, 4, Perk.HARVEST, Perk.STARBLESSED),
    STARFALL_SABER("Starfall Saber", Skill.COMBAT, Rarity.DIVINE, 25000, 40, 120, 130, 0, 220, 50, 200, Relic.ASTRAL, 4, Perk.LIFESTEAL, Perk.STARBLESSED, Perk.STARFALL),
    COMETCLEAVER("Cometcleaver", Skill.FORAGING, Rarity.DIVINE, 25000, 40, 120, 17, 350, 0, 0, 0, Relic.ASTRAL, 4, Perk.TREE, Perk.TELEKINESIS, Perk.STARBLESSED, Perk.OVERDRIVE),
    ORBIT_SPADE("Orbit Spade", Skill.DIGGING, Rarity.DIVINE, 25000, 40, 120, 17, 350, 0, 0, 0, Relic.ASTRAL, 4, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.STARBLESSED, Perk.OVERDRIVE),
    NULL_DRILL("Null Drill", Skill.MINING, Rarity.DIVINE, 60000, 45, 160, 22, 500, 0, 0, 0, Relic.GLITCH, 5, Perk.TUNNEL, Perk.VEIN, Perk.TELEKINESIS, Perk.DUPLICATION, Perk.OVERDRIVE),
    ERROR_SCYTHE("Error Scythe", Skill.FARMING, Rarity.DIVINE, 60000, 45, 160, 22, 500, 0, 0, 0, Relic.GLITCH, 5, Perk.HARVEST, Perk.DUPLICATION),
    FRACTURE_EXE("Fracture.exe", Skill.COMBAT, Rarity.DIVINE, 60000, 45, 160, 155, 0, 300, 60, 260, Relic.GLITCH, 5, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.FRACTURE),
    SEGFAULT_AXE("Segfault Axe", Skill.FORAGING, Rarity.DIVINE, 60000, 45, 160, 22, 500, 0, 0, 0, Relic.GLITCH, 5, Perk.TREE, Perk.TELEKINESIS, Perk.DUPLICATION, Perk.OVERDRIVE),
    BITSHIFT_SPADE("Bitshift Spade", Skill.DIGGING, Rarity.DIVINE, 60000, 45, 160, 22, 500, 0, 0, 0, Relic.GLITCH, 5, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.DUPLICATION, Perk.OVERDRIVE),
    MAW_OF_THE_DEEP("Maw of the Deep", Skill.MINING, Rarity.DIVINE, 120000, 50, 210, 30, 750, 0, 0, 0, Relic.ELDRITCH, 6, Perk.MEGA_TUNNEL, Perk.VEIN, Perk.TELEKINESIS, Perk.SHARD_HUNGER, Perk.OVERDRIVE),
    FAMINE("Famine", Skill.FARMING, Rarity.DIVINE, 120000, 50, 210, 30, 750, 0, 0, 0, Relic.ELDRITCH, 6, Perk.HARVEST, Perk.SHARD_HUNGER),
    SOULRENDER("Soulrender", Skill.COMBAT, Rarity.DIVINE, 120000, 50, 210, 185, 0, 400, 75, 350, Relic.ELDRITCH, 6, Perk.LIFESTEAL, Perk.SHARD_HUNGER, Perk.SOULREND),
    ROOTFLAYER("Rootflayer", Skill.FORAGING, Rarity.DIVINE, 120000, 50, 210, 30, 750, 0, 0, 0, Relic.ELDRITCH, 6, Perk.TREE, Perk.TELEKINESIS, Perk.SHARD_HUNGER, Perk.OVERDRIVE),
    GRAVEMOUTH("Gravemouth", Skill.DIGGING, Rarity.DIVINE, 120000, 50, 210, 30, 750, 0, 0, 0, Relic.ELDRITCH, 6, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.SHARD_HUNGER, Perk.OVERDRIVE),

    PENCIL_DRILL("Pencil Drill", Skill.MINING, Rarity.DIVINE, 200000, 50, 280, 42, 1000, 0, 0, 0, Relic.INKED, 5, Perk.ERASER, Perk.VEIN, Perk.TELEKINESIS, Perk.MASTERPIECE, Perk.OVERDRIVE),
    CROSSHATCH_SCYTHE("Crosshatch Scythe", Skill.FARMING, Rarity.DIVINE, 200000, 50, 280, 42, 1000, 0, 0, 0, Relic.INKED, 5, Perk.HARVEST, Perk.MASTERPIECE),
    THE_LAST_STROKE("The Last Stroke", Skill.COMBAT, Rarity.DIVINE, 200000, 50, 280, 210, 0, 550, 90, 450, Relic.INKED, 5, Perk.LIFESTEAL, Perk.MASTERPIECE, Perk.FINAL_STROKE),
    PAPERCUT("Papercut", Skill.FORAGING, Rarity.DIVINE, 200000, 50, 280, 42, 1000, 0, 0, 0, Relic.INKED, 5, Perk.TREE, Perk.TELEKINESIS, Perk.MASTERPIECE, Perk.OVERDRIVE),
    SMUDGE_SPADE("Smudge Spade", Skill.DIGGING, Rarity.DIVINE, 200000, 50, 280, 42, 1000, 0, 0, 0, Relic.INKED, 5, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.MASTERPIECE, Perk.OVERDRIVE),

    SPECTRUM_DRILL("Spectrum Drill", Skill.MINING, Rarity.DIVINE, 350000, 50, 400, 60, 1500, 0, 0, 0, Relic.PRISMATIC, 5, Perk.LIGHTSPEED, Perk.VEIN, Perk.TELEKINESIS, Perk.SPECTRUM, Perk.OVERDRIVE),
    PRISM_SCYTHE("Prism Scythe", Skill.FARMING, Rarity.DIVINE, 350000, 50, 400, 60, 1500, 0, 0, 0, Relic.PRISMATIC, 5, Perk.HARVEST, Perk.SPECTRUM),
    WHITELIGHT("Whitelight", Skill.COMBAT, Rarity.DIVINE, 350000, 50, 400, 235, 0, 750, 100, 600, Relic.PRISMATIC, 5, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.SPECTRUM, Perk.REFRACTION),
    FACET_SPLITTER("Facet Splitter", Skill.FORAGING, Rarity.DIVINE, 350000, 50, 400, 60, 1500, 0, 0, 0, Relic.PRISMATIC, 5, Perk.TREE, Perk.TELEKINESIS, Perk.SPECTRUM, Perk.OVERDRIVE),
    CHROMA_SPADE("Chroma Spade", Skill.DIGGING, Rarity.DIVINE, 350000, 50, 400, 60, 1500, 0, 0, 0, Relic.PRISMATIC, 5, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.SPECTRUM, Perk.OVERDRIVE),
    HELLFORGED_DRILL("Hellforged Drill", Skill.MINING, Rarity.TRANSCENDENT, 500000, 55, 320, 48, 1100, 0, 0, 0, Relic.INFERNAL, 6, Perk.HELLBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.HELLFIRE, Perk.OVERDRIVE),
    CINDER_SCYTHE("Cinder Scythe", Skill.FARMING, Rarity.TRANSCENDENT, 500000, 55, 320, 48, 1100, 0, 0, 0, Relic.INFERNAL, 6, Perk.HARVEST, Perk.TELEKINESIS, Perk.HELLFIRE),
    INFERNO_BLADE("Inferno Blade", Skill.COMBAT, Rarity.TRANSCENDENT, 500000, 55, 320, 150, 0, 800, 110, 750, Relic.INFERNAL, 6, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.HELLFIRE, Perk.ERUPTION),
    BRIMSTONE_AXE("Brimstone Axe", Skill.FORAGING, Rarity.TRANSCENDENT, 500000, 55, 320, 48, 1100, 0, 0, 0, Relic.INFERNAL, 6, Perk.TREE, Perk.TELEKINESIS, Perk.HELLFIRE, Perk.OVERDRIVE),
    MAGMA_SPADE("Magma Spade", Skill.DIGGING, Rarity.TRANSCENDENT, 500000, 55, 320, 48, 1100, 0, 0, 0, Relic.INFERNAL, 6, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.HELLFIRE, Perk.OVERDRIVE),

    THUNDERCLAP_DRILL("Thunderclap Drill", Skill.MINING, Rarity.TRANSCENDENT, 900000, 65, 420, 60, 1500, 0, 0, 0, Relic.TEMPEST, 7, Perk.STORMBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.EYE_OF_THE_STORM, Perk.OVERDRIVE),
    GALE_SCYTHE("Gale Scythe", Skill.FARMING, Rarity.TRANSCENDENT, 900000, 65, 420, 60, 1500, 0, 0, 0, Relic.TEMPEST, 7, Perk.HARVEST, Perk.TELEKINESIS, Perk.EYE_OF_THE_STORM),
    STORMCALLER("Stormcaller", Skill.COMBAT, Rarity.TRANSCENDENT, 900000, 65, 420, 200, 0, 1100, 120, 1000, Relic.TEMPEST, 7, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.EYE_OF_THE_STORM, Perk.THUNDERSTORM),
    LIGHTNING_AXE("Lightning Axe", Skill.FORAGING, Rarity.TRANSCENDENT, 900000, 65, 420, 60, 1500, 0, 0, 0, Relic.TEMPEST, 7, Perk.TREE, Perk.TELEKINESIS, Perk.EYE_OF_THE_STORM, Perk.OVERDRIVE),
    CYCLONE_SPADE("Cyclone Spade", Skill.DIGGING, Rarity.TRANSCENDENT, 900000, 65, 420, 60, 1500, 0, 0, 0, Relic.TEMPEST, 7, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.EYE_OF_THE_STORM, Perk.OVERDRIVE),

    CLOCKWORK_DRILL("Clockwork Drill", Skill.MINING, Rarity.TRANSCENDENT, 1600000, 75, 550, 78, 2100, 0, 0, 0, Relic.CHRONO, 8, Perk.TIMEBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.TIME_WARP, Perk.OVERDRIVE),
    HOURGLASS_SCYTHE("Hourglass Scythe", Skill.FARMING, Rarity.TRANSCENDENT, 1600000, 75, 550, 78, 2100, 0, 0, 0, Relic.CHRONO, 8, Perk.HARVEST, Perk.TELEKINESIS, Perk.TIME_WARP),
    PARADOX_BLADE("Paradox Blade", Skill.COMBAT, Rarity.TRANSCENDENT, 1600000, 75, 550, 270, 0, 1500, 135, 1400, Relic.CHRONO, 8, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.TIME_WARP, Perk.TIME_STOP),
    EPOCH_AXE("Epoch Axe", Skill.FORAGING, Rarity.TRANSCENDENT, 1600000, 75, 550, 78, 2100, 0, 0, 0, Relic.CHRONO, 8, Perk.TREE, Perk.TELEKINESIS, Perk.TIME_WARP, Perk.OVERDRIVE),
    TIMELINE_SPADE("Timeline Spade", Skill.DIGGING, Rarity.TRANSCENDENT, 1600000, 75, 550, 78, 2100, 0, 0, 0, Relic.CHRONO, 8, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.TIME_WARP, Perk.OVERDRIVE),

    NULLSPACE_DRILL("Nullspace Drill", Skill.MINING, Rarity.TRANSCENDENT, 3000000, 85, 720, 100, 3000, 0, 0, 0, Relic.VOID, 9, Perk.VOIDBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.EVENT_HORIZON, Perk.OVERDRIVE),
    OBLIVION_SCYTHE("Oblivion Scythe", Skill.FARMING, Rarity.TRANSCENDENT, 3000000, 85, 720, 100, 3000, 0, 0, 0, Relic.VOID, 9, Perk.HARVEST, Perk.TELEKINESIS, Perk.EVENT_HORIZON),
    VOIDREAVER("Voidreaver", Skill.COMBAT, Rarity.TRANSCENDENT, 3000000, 85, 720, 360, 0, 2100, 150, 2000, Relic.VOID, 9, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.EVENT_HORIZON, Perk.BLACK_HOLE),
    ABYSS_AXE("Abyss Axe", Skill.FORAGING, Rarity.TRANSCENDENT, 3000000, 85, 720, 100, 3000, 0, 0, 0, Relic.VOID, 9, Perk.TREE, Perk.TELEKINESIS, Perk.EVENT_HORIZON, Perk.OVERDRIVE),
    VOIDWALKER_SPADE("Voidwalker Spade", Skill.DIGGING, Rarity.TRANSCENDENT, 3000000, 85, 720, 100, 3000, 0, 0, 0, Relic.VOID, 9, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.EVENT_HORIZON, Perk.OVERDRIVE),

    CREATION_DRILL("Creation Drill", Skill.MINING, Rarity.TRANSCENDENT, 5000000, 95, 950, 130, 4200, 0, 0, 0, Relic.GENESIS, 10, Perk.GENESIS_BORE, Perk.VEIN, Perk.TELEKINESIS, Perk.CREATION, Perk.OVERDRIVE),
    EDEN_SCYTHE("Eden Scythe", Skill.FARMING, Rarity.TRANSCENDENT, 5000000, 95, 950, 130, 4200, 0, 0, 0, Relic.GENESIS, 10, Perk.HARVEST, Perk.TELEKINESIS, Perk.CREATION),
    FIRST_LIGHT("First Light", Skill.COMBAT, Rarity.TRANSCENDENT, 5000000, 95, 950, 480, 0, 3000, 175, 3000, Relic.GENESIS, 10, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.CREATION, Perk.BIG_BANG),
    YGGDRASIL_AXE("Yggdrasil Axe", Skill.FORAGING, Rarity.TRANSCENDENT, 5000000, 95, 950, 130, 4200, 0, 0, 0, Relic.GENESIS, 10, Perk.TREE, Perk.TELEKINESIS, Perk.CREATION, Perk.OVERDRIVE),
    GENESIS_SPADE("Genesis Spade", Skill.DIGGING, Rarity.TRANSCENDENT, 5000000, 95, 950, 130, 4200, 0, 0, 0, Relic.GENESIS, 10, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.CREATION, Perk.OVERDRIVE),

    WYRMFANG_DRILL("Wyrmfang Drill", Skill.MINING, Rarity.CELESTIAL, 6500000, 105, 1187, 162, 5250, 0, 0, 0, Relic.DRAGONBORN, 11, Perk.COLOSSAL_BORE, Perk.VEIN, Perk.TELEKINESIS, Perk.DRAGONHEART, Perk.OVERDRIVE),
    DRAGONREAP_SCYTHE("Dragonreap Scythe", Skill.FARMING, Rarity.CELESTIAL, 6500000, 105, 1187, 162, 5250, 0, 0, 0, Relic.DRAGONBORN, 11, Perk.HARVEST, Perk.TELEKINESIS, Perk.DRAGONHEART),
    DRAGONSLAYER("Dragonslayer", Skill.COMBAT, Rarity.CELESTIAL, 6500000, 105, 1187, 600, 0, 3750, 100, 3750, Relic.DRAGONBORN, 11, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.DRAGONHEART, Perk.DRAGON_BREATH),
    WYRMWOOD_AXE("Wyrmwood Axe", Skill.FORAGING, Rarity.CELESTIAL, 6500000, 105, 1187, 162, 5250, 0, 0, 0, Relic.DRAGONBORN, 11, Perk.TREE, Perk.TELEKINESIS, Perk.DRAGONHEART, Perk.OVERDRIVE),
    SCALEDIGGER("Scaledigger", Skill.DIGGING, Rarity.CELESTIAL, 6500000, 105, 1187, 162, 5250, 0, 0, 0, Relic.DRAGONBORN, 11, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.DRAGONHEART, Perk.OVERDRIVE),
    SPECTRAL_DRILL("Spectral Drill", Skill.MINING, Rarity.CELESTIAL, 8000000, 115, 1484, 203, 6562, 0, 0, 0, Relic.PHANTOM, 12, Perk.COLOSSAL_BORE, Perk.VEIN, Perk.TELEKINESIS, Perk.SPECTRAL, Perk.OVERDRIVE),
    SOUL_SCYTHE("Soul Scythe", Skill.FARMING, Rarity.CELESTIAL, 8000000, 115, 1484, 203, 6562, 0, 0, 0, Relic.PHANTOM, 12, Perk.HARVEST, Perk.TELEKINESIS, Perk.SPECTRAL),
    PHANTOM_EDGE("Phantom Edge", Skill.COMBAT, Rarity.CELESTIAL, 8000000, 115, 1484, 750, 0, 4687, 100, 4687, Relic.PHANTOM, 12, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.SPECTRAL, Perk.SOUL_STORM),
    WRAITH_AXE("Wraith Axe", Skill.FORAGING, Rarity.CELESTIAL, 8000000, 115, 1484, 203, 6562, 0, 0, 0, Relic.PHANTOM, 12, Perk.TREE, Perk.TELEKINESIS, Perk.SPECTRAL, Perk.OVERDRIVE),
    GHOSTDIGGER("Ghostdigger", Skill.DIGGING, Rarity.CELESTIAL, 8000000, 115, 1484, 203, 6562, 0, 0, 0, Relic.PHANTOM, 12, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.SPECTRAL, Perk.OVERDRIVE),
    GALAXY_DRILL("Galaxy Drill", Skill.MINING, Rarity.CELESTIAL, 10000000, 125, 1855, 253, 8203, 0, 0, 0, Relic.NEBULA, 13, Perk.COLOSSAL_BORE, Perk.VEIN, Perk.TELEKINESIS, Perk.COSMIC, Perk.OVERDRIVE),
    STARDUST_SCYTHE("Stardust Scythe", Skill.FARMING, Rarity.CELESTIAL, 10000000, 125, 1855, 253, 8203, 0, 0, 0, Relic.NEBULA, 13, Perk.HARVEST, Perk.TELEKINESIS, Perk.COSMIC),
    SUPERNOVA("Supernova", Skill.COMBAT, Rarity.CELESTIAL, 10000000, 125, 1855, 937, 0, 5859, 100, 5859, Relic.NEBULA, 13, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.COSMIC, Perk.STARBURST),
    NEBULA_AXE("Nebula Axe", Skill.FORAGING, Rarity.CELESTIAL, 10000000, 125, 1855, 253, 8203, 0, 0, 0, Relic.NEBULA, 13, Perk.TREE, Perk.TELEKINESIS, Perk.COSMIC, Perk.OVERDRIVE),
    COSMIC_SPADE("Cosmic Spade", Skill.DIGGING, Rarity.CELESTIAL, 10000000, 125, 1855, 253, 8203, 0, 0, 0, Relic.NEBULA, 13, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.COSMIC, Perk.OVERDRIVE),
    VENOM_DRILL("Venom Drill", Skill.MINING, Rarity.CELESTIAL, 13000000, 135, 2319, 317, 10253, 0, 0, 0, Relic.TOXIC, 14, Perk.COLOSSAL_BORE, Perk.VEIN, Perk.TELEKINESIS, Perk.VIRULENCE, Perk.OVERDRIVE),
    BLIGHT_SCYTHE("Blight Scythe", Skill.FARMING, Rarity.CELESTIAL, 13000000, 135, 2319, 317, 10253, 0, 0, 0, Relic.TOXIC, 14, Perk.HARVEST, Perk.TELEKINESIS, Perk.VIRULENCE),
    TOXIC_FANG("Toxic Fang", Skill.COMBAT, Rarity.CELESTIAL, 13000000, 135, 2319, 1171, 0, 7324, 100, 7324, Relic.TOXIC, 14, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.VIRULENCE, Perk.PLAGUE),
    ACID_AXE("Acid Axe", Skill.FORAGING, Rarity.CELESTIAL, 13000000, 135, 2319, 317, 10253, 0, 0, 0, Relic.TOXIC, 14, Perk.TREE, Perk.TELEKINESIS, Perk.VIRULENCE, Perk.OVERDRIVE),
    SLUDGE_SPADE("Sludge Spade", Skill.DIGGING, Rarity.CELESTIAL, 13000000, 135, 2319, 317, 10253, 0, 0, 0, Relic.TOXIC, 14, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.VIRULENCE, Perk.OVERDRIVE),
    SOLAR_FLARE_DRILL("Solar Flare Drill", Skill.MINING, Rarity.CELESTIAL, 16000000, 145, 2899, 396, 12817, 0, 0, 0, Relic.SOLAR, 15, Perk.STARBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.SUNFIRE, Perk.OVERDRIVE),
    SUNREAP_SCYTHE("Sunreap Scythe", Skill.FARMING, Rarity.CELESTIAL, 16000000, 145, 2899, 396, 12817, 0, 0, 0, Relic.SOLAR, 15, Perk.HARVEST, Perk.TELEKINESIS, Perk.SUNFIRE),
    DAWNBREAKER("Dawnbreaker", Skill.COMBAT, Rarity.CELESTIAL, 16000000, 145, 2899, 1464, 0, 9155, 100, 9155, Relic.SOLAR, 15, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.SUNFIRE, Perk.SOLAR_FLARE),
    HELIOS_AXE("Helios Axe", Skill.FORAGING, Rarity.CELESTIAL, 16000000, 145, 2899, 396, 12817, 0, 0, 0, Relic.SOLAR, 15, Perk.TREE, Perk.TELEKINESIS, Perk.SUNFIRE, Perk.OVERDRIVE),
    CORONA_SPADE("Corona Spade", Skill.DIGGING, Rarity.CELESTIAL, 16000000, 145, 2899, 396, 12817, 0, 0, 0, Relic.SOLAR, 15, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.SUNFIRE, Perk.OVERDRIVE),
    MOONBEAM_DRILL("Moonbeam Drill", Skill.MINING, Rarity.COSMIC, 20000000, 155, 3623, 495, 16021, 0, 0, 0, Relic.LUNAR, 16, Perk.STARBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.MOONTIDE, Perk.OVERDRIVE),
    CRESCENT_SCYTHE("Crescent Scythe", Skill.FARMING, Rarity.COSMIC, 20000000, 155, 3623, 495, 16021, 0, 0, 0, Relic.LUNAR, 16, Perk.HARVEST, Perk.TELEKINESIS, Perk.MOONTIDE),
    MOONLIGHT_GREATSWORD("Moonlight Greatsword", Skill.COMBAT, Rarity.COSMIC, 20000000, 155, 3623, 1831, 0, 11444, 100, 11444, Relic.LUNAR, 16, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.MOONTIDE, Perk.ECLIPSE),
    ECLIPSE_AXE("Eclipse Axe", Skill.FORAGING, Rarity.COSMIC, 20000000, 155, 3623, 495, 16021, 0, 0, 0, Relic.LUNAR, 16, Perk.TREE, Perk.TELEKINESIS, Perk.MOONTIDE, Perk.OVERDRIVE),
    TIDAL_SPADE("Tidal Spade", Skill.DIGGING, Rarity.COSMIC, 20000000, 155, 3623, 495, 16021, 0, 0, 0, Relic.LUNAR, 16, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.MOONTIDE, Perk.OVERDRIVE),
    CRYSTAL_DRILL("Crystal Drill", Skill.MINING, Rarity.COSMIC, 25000000, 165, 4529, 619, 20027, 0, 0, 0, Relic.CRYSTAL, 17, Perk.STARBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.RADIANCE, Perk.OVERDRIVE),
    GEODE_SCYTHE("Geode Scythe", Skill.FARMING, Rarity.COSMIC, 25000000, 165, 4529, 619, 20027, 0, 0, 0, Relic.CRYSTAL, 17, Perk.HARVEST, Perk.TELEKINESIS, Perk.RADIANCE),
    SHARDBLADE("Shardblade", Skill.COMBAT, Rarity.COSMIC, 25000000, 165, 4529, 2288, 0, 14305, 100, 14305, Relic.CRYSTAL, 17, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.RADIANCE, Perk.CRYSTAL_STORM),
    CRYSTAL_AXE("Crystal Axe", Skill.FORAGING, Rarity.COSMIC, 25000000, 165, 4529, 619, 20027, 0, 0, 0, Relic.CRYSTAL, 17, Perk.TREE, Perk.TELEKINESIS, Perk.RADIANCE, Perk.OVERDRIVE),
    GEODE_SPADE("Geode Spade", Skill.DIGGING, Rarity.COSMIC, 25000000, 165, 4529, 619, 20027, 0, 0, 0, Relic.CRYSTAL, 17, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.RADIANCE, Perk.OVERDRIVE),
    ETHER_DRILL("Ether Drill", Skill.MINING, Rarity.COSMIC, 32000000, 175, 5662, 774, 25033, 0, 0, 0, Relic.ETHEREAL, 18, Perk.STARBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.TRANSCENDENCE, Perk.OVERDRIVE),
    SPIRIT_SCYTHE("Spirit Scythe", Skill.FARMING, Rarity.COSMIC, 32000000, 175, 5662, 774, 25033, 0, 0, 0, Relic.ETHEREAL, 18, Perk.HARVEST, Perk.TELEKINESIS, Perk.TRANSCENDENCE),
    ETHEREAL_EDGE("Ethereal Edge", Skill.COMBAT, Rarity.COSMIC, 32000000, 175, 5662, 2861, 0, 17881, 100, 17881, Relic.ETHEREAL, 18, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.TRANSCENDENCE, Perk.ASCENSION),
    SPIRIT_AXE("Spirit Axe", Skill.FORAGING, Rarity.COSMIC, 32000000, 175, 5662, 774, 25033, 0, 0, 0, Relic.ETHEREAL, 18, Perk.TREE, Perk.TELEKINESIS, Perk.TRANSCENDENCE, Perk.OVERDRIVE),
    WISP_SPADE("Wisp Spade", Skill.DIGGING, Rarity.COSMIC, 32000000, 175, 5662, 774, 25033, 0, 0, 0, Relic.ETHEREAL, 18, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.TRANSCENDENCE, Perk.OVERDRIVE),
    CHAOS_DRILL("Chaos Drill", Skill.MINING, Rarity.COSMIC, 40000000, 185, 7078, 968, 31292, 0, 0, 0, Relic.CHAOS, 20, Perk.STARBORE, Perk.VEIN, Perk.TELEKINESIS, Perk.ENTROPY, Perk.OVERDRIVE),
    ENTROPY_SCYTHE("Entropy Scythe", Skill.FARMING, Rarity.COSMIC, 40000000, 185, 7078, 968, 31292, 0, 0, 0, Relic.CHAOS, 20, Perk.HARVEST, Perk.TELEKINESIS, Perk.ENTROPY),
    CHAOS_REAVER("Chaos Reaver", Skill.COMBAT, Rarity.COSMIC, 40000000, 185, 7078, 3576, 0, 22351, 100, 22351, Relic.CHAOS, 20, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.ENTROPY, Perk.CHAOS_RIFT),
    ANARCHY_AXE("Anarchy Axe", Skill.FORAGING, Rarity.COSMIC, 40000000, 185, 7078, 968, 31292, 0, 0, 0, Relic.CHAOS, 20, Perk.TREE, Perk.TELEKINESIS, Perk.ENTROPY, Perk.OVERDRIVE),
    ENTROPY_SPADE("Entropy Spade", Skill.DIGGING, Rarity.COSMIC, 40000000, 185, 7078, 968, 31292, 0, 0, 0, Relic.CHAOS, 20, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.ENTROPY, Perk.OVERDRIVE),
    INFINITY_DRILL("Infinity Drill", Skill.MINING, Rarity.INFINITE, 60000000, 195, 8847, 1210, 39115, 0, 0, 0, Relic.INFINITY, 25, Perk.INFINITY_BORE, Perk.VEIN, Perk.TELEKINESIS, Perk.INFINITE, Perk.OVERDRIVE),
    INFINITY_SCYTHE("Infinity Scythe", Skill.FARMING, Rarity.INFINITE, 60000000, 195, 8847, 1210, 39115, 0, 0, 0, Relic.INFINITY, 25, Perk.HARVEST, Perk.TELEKINESIS, Perk.INFINITE),
    INFINITY_BLADE("Infinity Blade", Skill.COMBAT, Rarity.INFINITE, 60000000, 195, 8847, 4470, 0, 27939, 100, 27939, Relic.INFINITY, 25, Perk.LIFESTEAL, Perk.DOUBLE_TAP, Perk.INFINITE, Perk.REALITY_BREAK),
    INFINITY_AXE("Infinity Axe", Skill.FORAGING, Rarity.INFINITE, 60000000, 195, 8847, 1210, 39115, 0, 0, 0, Relic.INFINITY, 25, Perk.TREE, Perk.TELEKINESIS, Perk.INFINITE, Perk.OVERDRIVE),
    INFINITY_SPADE("Infinity Spade", Skill.DIGGING, Rarity.INFINITE, 60000000, 195, 8847, 1210, 39115, 0, 0, 0, Relic.INFINITY, 25, Perk.HUGE_AREA, Perk.TELEKINESIS, Perk.INFINITE, Perk.OVERDRIVE);

    public static final Gear[] ALL = values();
    public static final int PER_SKILL = 12;
    static final float MARKUP = 1.2F;
    private static final int FIRST_BORE = 10;
    /** One relic tool for every skill except fishing. */
    public static final int PER_RELIC = 5;
    private static final int[] HARVEST_RADIUS = {0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 4, 4, 5, 5, 5, 6, 6, 6, 6, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8, 9, 9};

    /** Passive perk: {xp multiplier, shard multiplier, triple-drop percent}. */
    private static final Map<Perk, float[]> PASSIVES = new EnumMap<Perk, float[]>(Perk.class);

    static {
        PASSIVES.put(Perk.STARBLESSED, new float[] {1.2F, 1, 0});
        PASSIVES.put(Perk.MASTERPIECE, new float[] {1.4F, 3, 20});
        PASSIVES.put(Perk.SPECTRUM, new float[] {1.6F, 5, 40});
        PASSIVES.put(Perk.HELLFIRE, new float[] {1.8F, 6, 45});
        PASSIVES.put(Perk.EYE_OF_THE_STORM, new float[] {2F, 7, 50});
        PASSIVES.put(Perk.TIME_WARP, new float[] {2.2F, 8, 55});
        PASSIVES.put(Perk.EVENT_HORIZON, new float[] {2.4F, 10, 60});
        PASSIVES.put(Perk.CREATION, new float[] {2.7F, 12, 70});
        PASSIVES.put(Perk.DRAGONHEART, new float[] {3F, 14, 72});
        PASSIVES.put(Perk.SPECTRAL, new float[] {3.2F, 16, 74});
        PASSIVES.put(Perk.COSMIC, new float[] {3.4F, 18, 76});
        PASSIVES.put(Perk.VIRULENCE, new float[] {3.6F, 20, 78});
        PASSIVES.put(Perk.SUNFIRE, new float[] {3.8F, 22, 80});
        PASSIVES.put(Perk.MOONTIDE, new float[] {4F, 24, 82});
        PASSIVES.put(Perk.RADIANCE, new float[] {4.3F, 26, 84});
        PASSIVES.put(Perk.TRANSCENDENCE, new float[] {4.6F, 28, 86});
        PASSIVES.put(Perk.ENTROPY, new float[] {5F, 30, 90});
        PASSIVES.put(Perk.INFINITE, new float[] {6F, 40, 100});
    }

    public final String title;
    public final Skill skill;
    public final Rarity rarity;
    public final int price;
    public final int level;
    public final int speed;
    public final int damage;
    public final int fortune;
    public final int strength;
    public final int critChance;
    public final int critDamage;
    public final Relic relic;
    public final int shards;
    public final List<Perk> perks;
    public Item item;
    ToolMaterial material;

    Gear(String title, Skill skill, Rarity rarity, int price, int level, int speed, int damage, int fortune, int strength, int critChance, int critDamage, Perk... perks) {
        this(title, skill, rarity, price, level, speed, damage, fortune, strength, critChance, critDamage, null, 0, perks);
    }

    Gear(String title, Skill skill, Rarity rarity, int price, int level, int speed, int damage, int fortune, int strength, int critChance, int critDamage,
            Relic relic, int shards, Perk... perks) {
        this.title = title;
        this.skill = skill;
        this.rarity = rarity;
        this.price = Math.round(price * MARKUP);
        this.level = level;
        this.speed = speed;
        this.damage = damage;
        this.fortune = fortune;
        this.strength = strength;
        this.critChance = critChance;
        this.critDamage = critDamage;
        this.relic = relic;
        this.shards = shards;
        this.perks = Arrays.asList(perks);
    }

    public static void register() {
        for (Gear gear : ALL) {
            if (gear.skill == Skill.FISHING) {
                // Vanilla bobbers vanish unless the held item is exactly Items.fishing_rod, so rods are tagged vanilla ones.
                gear.item = Items.fishing_rod;
                continue;
            }
            String name = gear.name().toLowerCase();
            gear.material = EnumHelper.addToolMaterial("SKILLSHOP_" + gear.name(), 3 + gear.tier() / 4, 0, gear.speed, gear.damage, 10 + gear.tier() * 2);
            gear.item = GearItems.create(gear, gear.material)
                    .setMaxDamage(0).setUnlocalizedName(SkillShop.MODID + "." + name).setCreativeTab(CreativeTabs.tabTools);
            GameRegistry.registerItem(gear.item, name);
        }
    }

    public static Gear of(ItemStack stack) {
        if (stack == null) {
            return null;
        }
        if (stack.getItem() == Items.fishing_rod) {
            String id = stack.hasTagCompound() ? stack.getTagCompound().getString(SkillShop.MODID) : "";
            for (Gear gear : ALL) {
                if (gear.name().equals(id)) {
                    return gear;
                }
            }
            return null;
        }
        return stack.getItem() instanceof GearItems.Holder ? ((GearItems.Holder) stack.getItem()).gear() : null;
    }

    public static Gear at(Skill skill, int tier) {
        return ALL[skill.ordinal() * PER_SKILL + tier];
    }

    public static Gear at(Relic relic, int slot) {
        return ALL[(Skill.ALL.length * PER_SKILL) + relic.ordinal() * PER_RELIC + slot];
    }

    public int tier() {
        return relic != null ? PER_SKILL + relic.ordinal() : ordinal() % PER_SKILL;
    }

    /** Vanilla textures repeat across tiers, so the stronger of each pair gets the enchant glint. */
    public boolean shiny() {
        return relic != null || tier() >= 3 && tier() % 2 == 1;
    }

    public boolean isDrill() {
        return skill == Skill.MINING && tier() >= 6;
    }

    public boolean has(Perk perk) {
        return perks.contains(perk);
    }

    public float xpMultiplier() {
        for (Perk perk : perks) {
            if (PASSIVES.containsKey(perk)) {
                return PASSIVES.get(perk)[0];
            }
        }
        return 1;
    }

    public int shardMultiplier() {
        for (Perk perk : perks) {
            if (PASSIVES.containsKey(perk)) {
                return (int) PASSIVES.get(perk)[1];
            }
        }
        return has(Perk.SHARD_HUNGER) ? 3 : 1;
    }

    public boolean rollTriple(Random rand) {
        for (Perk perk : perks) {
            if (PASSIVES.containsKey(perk)) {
                return rand.nextInt(100) < PASSIVES.get(perk)[2];
            }
        }
        return has(Perk.DUPLICATION) && rand.nextInt(100) < 20;
    }

    /** Ticks of pause after each block. Vanilla uses 5. */
    public int breakDelay() {
        // A bore clears hundreds of blocks per swing. Without the pause one swing lands every tick and the game chokes.
        return tier() >= FIRST_BORE ? 6 : Math.max(2, 4 - tier() / 2);
    }

    public int harvestRadius() {
        return HARVEST_RADIUS[tier()];
    }

    public int treeSize() {
        return 20 * tier() + 20;
    }

    public Perk ability() {
        for (Perk perk : perks) {
            if (perk.mana > 0) {
                return perk;
            }
        }
        return null;
    }

    public ItemStack stack() {
        ItemStack stack = new ItemStack(item);
        if (skill == Skill.FISHING) {
            NBTTagCompound tag = new NBTTagCompound();
            tag.setString(SkillShop.MODID, name());
            tag.setBoolean("Unbreakable", true);
            tag.setInteger("HideFlags", 5);
            stack.setTagCompound(tag);
            stack.addEnchantment(Enchantment.lure, Math.min(6, tier() + 1));
            stack.addEnchantment(Enchantment.luckOfTheSea, Math.min(10, tier() + 1));
            stack.setStackDisplayName(EnumChatFormatting.RESET + StatCollector.translateToLocal("item.skillshop." + name().toLowerCase() + ".name"));
        }
        return stack;
    }

    public List<String> lore() {
        List<String> lines = new ArrayList<String>();
        if (skill == Skill.COMBAT) {
            stat(lines, "Damage", "+" + (damage + 4), EnumChatFormatting.RED);
            if (strength > 0) {
                stat(lines, "Strength", "+" + strength + "%", EnumChatFormatting.RED);
                stat(lines, "Crit Chance", "+" + critChance + "%", EnumChatFormatting.BLUE);
                stat(lines, "Crit Damage", "+" + critDamage + "%", EnumChatFormatting.BLUE);
            }
            stat(lines, "Rend", "+" + level, EnumChatFormatting.GOLD);
        } else if (skill == Skill.FISHING) {
            stat(lines, "Fishing Speed", "+" + Math.min(6, tier() + 1) * 5 + "s", EnumChatFormatting.AQUA);
            stat(lines, "Treasure Luck", "+" + Math.min(10, tier() + 1), EnumChatFormatting.GOLD);
            if (fortune > 0) {
                stat(lines, "Bonus Fishing XP", "+" + fortune + "%", EnumChatFormatting.DARK_AQUA);
            }
        } else {
            if (skill != Skill.FARMING) {
                stat(lines, skill.title + " Speed", "+" + speed, EnumChatFormatting.GREEN);
            }
        }
        if (isDrill()) {
            lines.addAll(Tool.drillLore(tier()));
            lines.add("");
            lines.add(EnumChatFormatting.GOLD + "Perk: Gem Cutter");
            wrap(lines, "Cuts gems. Mines ore a little slower than a pickaxe. Sneak to cut one gem at a time.");
        }
        for (Perk perk : perks) {
            lines.add("");
            boolean active = perk.mana > 0;
            lines.add(EnumChatFormatting.GOLD + (active ? "Ability: " : "Perk: ") + perk.title
                    + (active ? EnumChatFormatting.YELLOW + "" + EnumChatFormatting.BOLD + " RIGHT CLICK" : ""));
            int size = harvestRadius() * 2 + 1;
            String text = perk == Perk.HARVEST ? String.format(perk.text, size, size) : perk.text;
            wrap(lines, text);
            if (active) {
                lines.add(EnumChatFormatting.DARK_GRAY + "Mana Cost: " + EnumChatFormatting.DARK_AQUA + perk.mana);
            }
        }
        lines.add("");
        lines.add(rarity.chat + "" + EnumChatFormatting.BOLD + rarity.name() + " " + (isDrill() ? "DRILL" : skill.toolName)
                + (relic == null ? "" : " " + relic.chat + "[" + relic.title + "]"));
        return lines;
    }

    static void wrap(List<String> lines, String text) {
        StringBuilder line = new StringBuilder();
        for (String word : text.split(" ")) {
            if (line.length() + word.length() > 34) {
                lines.add(EnumChatFormatting.GRAY + line.toString().trim());
                line.setLength(0);
            }
            line.append(word).append(' ');
        }
        lines.add(EnumChatFormatting.GRAY + line.toString().trim());
    }

    private static void stat(List<String> lines, String name, String value, EnumChatFormatting color) {
        lines.add(EnumChatFormatting.GRAY + name + ": " + color + value);
    }
}
