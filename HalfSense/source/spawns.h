#pragma once

struct Npc { const char *group, *label, *entity, *weapon, *keyvalues; };
struct Entity { const char *label, *entity; };

static const char* NPC_WEAPON_LABELS[] = { "Default", "SMG", "Pulse rifle", "Shotgun", "Pistol", "Stunstick", "RPG" };
static const char* NPC_WEAPON_CLASSES[] = { "", "weapon_smg1", "weapon_ar2", "weapon_shotgun", "weapon_pistol", "weapon_stunstick", "weapon_rpg" };

static const Npc NPCS[] = {
    { "Combine", "Combine soldier", "npc_combine_s", "weapon_smg1", "" },
    { "Combine", "Combine elite", "npc_combine_s", "weapon_ar2", "model models/combine_super_soldier.mdl" },
    { "Combine", "Prison guard", "npc_combine_s", "weapon_shotgun", "model models/combine_soldier_prisonguard.mdl" },
    { "Combine", "Metrocop", "npc_metropolice", "weapon_pistol", "" },
    { "Combine", "Manhack", "npc_manhack", "", "" },
    { "Combine", "City scanner", "npc_cscanner", "", "" },
    { "Combine", "Shield scanner", "npc_clawscanner", "", "" },
    { "Combine", "Rollermine", "npc_rollermine", "", "" },
    { "Combine", "Floor turret", "npc_turret_floor", "", "" },
    { "Combine", "Stalker", "npc_stalker", "", "" },
    { "Combine", "Strider", "npc_strider", "", "" },
    { "Combine", "Gunship", "npc_combinegunship", "", "" },
    { "Combine", "Helicopter", "npc_helicopter", "", "" },

    { "Zombies", "Zombie", "npc_zombie", "", "" },
    { "Zombies", "Zombie torso", "npc_zombie_torso", "", "" },
    { "Zombies", "Fast zombie", "npc_fastzombie", "", "" },
    { "Zombies", "Poison zombie", "npc_poisonzombie", "", "" },
    { "Zombies", "Headcrab", "npc_headcrab", "", "" },
    { "Zombies", "Fast headcrab", "npc_headcrab_fast", "", "" },
    { "Zombies", "Poison headcrab", "npc_headcrab_black", "", "" },

    { "Aliens", "Antlion", "npc_antlion", "", "" },
    { "Aliens", "Antlion guard", "npc_antlionguard", "", "" },
    { "Aliens", "Vortigaunt", "npc_vortigaunt", "", "" },
    { "Aliens", "Ichthyosaur", "npc_ichthyosaur", "", "" },

    { "Humans", "Rebel", "npc_citizen", "weapon_smg1", "citizentype 3" },
    { "Humans", "Medic", "npc_citizen", "weapon_smg1", "citizentype 3 spawnflags 131072" },
    { "Humans", "Refugee", "npc_citizen", "weapon_pistol", "citizentype 2" },
    { "Humans", "Citizen", "npc_citizen", "", "citizentype 1" },
    { "Humans", "Alyx", "npc_alyx", "weapon_alyxgun", "" },
    { "Humans", "Barney", "npc_barney", "weapon_ar2", "" },
    { "Humans", "Father Grigori", "npc_monk", "weapon_annabelle", "" },
    { "Humans", "Dog", "npc_dog", "", "" },
    { "Humans", "Kleiner", "npc_kleiner", "", "" },
    { "Humans", "Eli", "npc_eli", "", "" },
    { "Humans", "Mossman", "npc_mossman", "", "" },
    { "Humans", "Breen", "npc_breen", "", "" },
    { "Humans", "G-Man", "npc_gman", "", "" },

    { "Birds", "Crow", "npc_crow", "", "" },
    { "Birds", "Pigeon", "npc_pigeon", "", "" },
    { "Birds", "Seagull", "npc_seagull", "", "" },

    { "Episodes only", "Zombine", "npc_zombine", "", "" },
    { "Episodes only", "Hunter", "npc_hunter", "", "" },
};

static const Entity WEAPONS[] = {
    { "Crowbar", "weapon_crowbar" },
    { "Gravity gun", "weapon_physcannon" },
    { "Pistol", "weapon_pistol" },
    { ".357 Magnum", "weapon_357" },
    { "SMG", "weapon_smg1" },
    { "Pulse rifle", "weapon_ar2" },
    { "Shotgun", "weapon_shotgun" },
    { "Crossbow", "weapon_crossbow" },
    { "Grenade", "weapon_frag" },
    { "RPG", "weapon_rpg" },
    { "Bugbait", "weapon_bugbait" },
    { "Stunstick", "weapon_stunstick" },
    { "Annabelle", "weapon_annabelle" },
    { "Alyx's gun", "weapon_alyxgun" },
};

static const Entity ITEMS[] = {
    { "HEV suit", "item_suit" },
    { "Health kit", "item_healthkit" },
    { "Health vial", "item_healthvial" },
    { "Suit battery", "item_battery" },
    { "Health charger", "item_healthcharger" },
    { "Suit charger", "item_suitcharger" },
    { "Pistol ammo", "item_ammo_pistol" },
    { "SMG ammo", "item_ammo_smg1" },
    { "SMG grenade", "item_ammo_smg1_grenade" },
    { "Pulse ammo", "item_ammo_ar2" },
    { "Combine ball", "item_ammo_ar2_altfire" },
    { "Shotgun shells", "item_box_buckshot" },
    { ".357 rounds", "item_ammo_357" },
    { "Crossbow bolts", "item_ammo_crossbow" },
    { "RPG rounds", "item_rpg_round" },
    { "Hopper mine", "combine_mine" },
};
