# Generates Morrowind NPCs, factions, towns, dungeons, quests and tables. Run from content/saltreach.
import json
true=True; false=False
n=[]
def N(id,name,race,cls,level,**kw):
    d=dict(id=id,name=name,race=race,cls=cls,level=level,glyph="@",color="d0c0a0",disp=40,gold=30); d.update(kw); n.append(d)
N('wrecker_chief','Melar Baram','cindermarked','kilnmage',1,color='ff8060',gold=0,job='Battlemage',hostile=True,loot='mage',gear=['iron_dagger', 'robe_common'],spells=['ember_touch'],boss=True)
N('warden_hesk','Sellus Gravius','dalesman','reaver',17,color='80a0ff',disp=50,faction='reach_wardens',gear=['steel_longsword', 'steel_cuirass', 'steel_helm', 'steel_shield'],services=['quests', 'join'],greet="You're free to go once Customs has finished with your papers. If you need directions, ask here before you leave.",topics={'work': "We've had reports of smugglers using Addamasartus near town.", 'Seyda Neen': 'Seyda Neen is an Imperial port on the Bitter Coast. Pelagiad lies east along the road, and Balmora farther north beyond the foyada.'})
N("socucius_ergalla","Socucius Ergalla","breton","factor",14,color="d0c0a0",disp=40,sex="male",gear=["steel_dagger","robe_common"],greet="This is the Census and Excise Office. What can I do for you?")
N("ganciele_douar","Ganciele Douar","dalesman","reaver",15,color="80a0ff",disp=40,sex="male",guard=True,gear=["steel_longsword","steel_cuirass","steel_helm","steel_shield"],greet="Move along, citizen.")
N("adraria_vandacia","Adraria Vandacia","dalesman","factor",11,color="d0c0a0",disp=40,sex="female",gear=["silver_stiletto","robe_fine"],greet="The warehouse is Imperial property.")
N("imperial_guard","Guard","dalesman","reaver",20,color="80a0ff",disp=40,sex="male",guard=True,generic=True,gear=["steel_longsword","steel_cuirass","steel_helm","steel_shield"],greet="Move along, citizen.")
N("chargen_dock_guard","Guard","dalesman","reaver",15,color="80a0ff",disp=40,sex="male",guard=True,generic=True,gear=["steel_longsword","steel_cuirass","steel_helm","steel_shield"],greet="Move along, citizen.")
N("chargen_boat_guard","Guard","saltborn","reaver",15,color="80a0ff",disp=40,sex="male",guard=True,generic=True,gear=["steel_longsword","steel_cuirass","steel_helm","steel_shield"],greet="Move along, citizen.")
N("trader_mirelle","Arrille","varnic","factor",15,color="e0c060",disp=45,gold=450,sex="male",services=["barter","repair","rest"],sells="general",greet="This is Arrille's Tradehouse. I have a little of everything an outlander needs, and beds upstairs.",topics={"rumors":"Travelers have seen ghost-light around Andrano Ancestral Tomb. Disturbing Dunmer dead is rarely wise."})
N("elone","Elone","saltborn","marshwarden",9,color="d0c0a0",disp=40,sex="female",gear=["steel_longsword","leather_cuirass"],greet="Welcome to Seyda Neen, outlander.")
N("old_brann","Raflod the Braggart","gravelborn","marshwarden",7,color="c0c0c0",disp=40,gold=120,sex="male",services=["training"],trains=["long_blade","block","athletics"],gear=["steel_longsword"],greet="You look soft, outlander. Pay attention and I may teach you how to stay alive on these roads.")
N("tandram_andalen","Tandram Andalen","cindermarked","bard",3,color="d0c0a0",disp=40,sex="male",gear=["iron_dagger"],greet="Arrille keeps a respectable tradehouse.")
N("fen_asha","Tolvise Othralen","cindermarked","factor",3,color="60e0a0",disp=45,gold=200,sex="female",services=["barter","training"],sells="alchemist",trains=["alchemy","restoration","unarmored"],greet="Marshmerrow, saltrice, mushrooms—Vvardenfell provides a patient alchemist with everything she needs.",topics={"alchemy":"Grind two things that share a virtue and you have a draught. The more you know, the more virtues you can read in a single leaf."})
N("albecius_colollius","Albecius Colollius","dalesman","kilnmage",6,color="d0c0a0",disp=40,sex="male",gear=["steel_war_axe","iron_boots","iron_greaves"],greet="Mind your business, outlander.")
N("hrisskar_flat_foot","Hrisskar Flat-Foot","gravelborn","rogue",8,color="d0c0a0",disp=40,sex="male",gear=["longbow","arrow_iron:30","steel_longsword","ring_shield","ring_cuirass"],greet="You look like someone who knows the value of a little coin.")
N("thavere_vedrano","Thavere Vedrano","cindermarked","factor",5,color="d0c0a0",disp=40,sex="female",greet="The lighthouse must be kept burning through every Bitter Coast fog.")
N('fisher_tull','Fargoth','hollin','factor',2,color='a0b0c0',sex='male',greet="Have you just come ashore? I'm looking for something I lost near the docks.",topics={'rumors': "People in town keep an eye on the path past Addamasartus. There's often someone coming or going after dark."},job='Commoner')
N("eldafire","Eldafire","varnic","factor",5,color="d0c0a0",disp=40,sex="female",greet="This swamp air does nothing for one's complexion.")
N("vodunius_nuccius","Vodunius Nuccius","dalesman","factor",4,color="d0c0a0",disp=40,sex="male",greet="I have had my fill of Seyda Neen.")
N("teruise_girvayne","Teruise Girvayne","cindermarked","factor",3,color="d0c0a0",disp=40,sex="female",greet="What do you want, outlander?")
N("draren_thiralas","Draren Thiralas","cindermarked","factor",4,color="d0c0a0",disp=40,sex="male",greet="What do you want, outlander?")
N("indrele_rathryon","Indrele Rathryon","cindermarked","factor",1,color="d0c0a0",disp=40,sex="female",greet="Wealth beyond measure, outlander.")
N("foryn_gilnith","Foryn Gilnith","cindermarked","factor",5,color="d0c0a0",disp=40,sex="male",gear=["processus_ring"],greet="What do you want?")
N("erene_llenim","Erene Llenim","cindermarked","factor",3,color="d0c0a0",disp=40,sex="male",greet="Wealth beyond measure, outlander.")
N("fine_mouth","Fine-Mouth","fenwalker","factor",2,color="d0c0a0",disp=40,sex="male",greet="The warm sun is welcome here.")
N("teleri_helvi","Teleri Helvi","cindermarked","factor",4,color="d0c0a0",disp=40,sex="female",greet="Wealth beyond measure, outlander.")
N("darvame_hleran","Darvame Hleran","cindermarked","marshwarden",1,color="d0c0a0",disp=40,sex="female",greet="The silt strider can carry you to the larger towns of Vvardenfell.")
N("smith_dorga","Meldor","hollin","reaver",10,color="ff9050",disp=40,gold=900,services=["barter","repair","training"],sells="smith",trains=["armorer","blunt","heavy_armor","axe"],greet="Meldor, armorer. I sell weapons and armor, and I repair what Vvardenfell does to them.")
N("covenant_marshal","Eydis Fire-Eye","gravelborn","reaver",12,color="ff6060",disp=45,faction="iron_covenant",services=["quests","join","training"],trains=["long_blade","medium_armor","spear"],gear=["steel_longsword","scale_cuirass"],greet="The Fighters Guild takes contracts throughout Vvardenfell. If you can handle a weapon, speak with me about joining.",topics={"Fighters Guild":"The Fighters Guild is chartered by the Empire. We take lawful contracts, guard caravans, and clear dangerous ruins."})
N("innkeep_pol","Drelasa Ramothran","cindermarked","factor",4,color="e0b080",disp=50,gold=300,services=["barter","rest"],sells="inn",greet="Welcome to the Halfway Tavern. A bed is ten drakes, and the food is better than the road dust.",topics={"rumors":"Arkngthand stands in the hills south of Balmora. The Dwemer are gone, but their metal guardians still walk."})
N("quiet_sela","Sugar-Lips Habasi","wyrdling","cutpurse",9,color="a080c0",disp=35,gold=400,faction="quiet_hand",services=["quests","join","training","barter"],sells="thief",trains=["sneak","security","short_blade","marksman"],greet="The Thieves Guild looks after its own. Show discretion, honor the rules, and there may be work for you.",topics={"Thieves Guild":"The Thieves Guild has three rules: don't steal from the Guild, don't kill on a job, and protect fellow thieves."})
N("farmer_wen","Drarayne Thelas","cindermarked","wayfarer",2,color="a0c080",greet="The creatures from a nearby cave have been prowling too close to my house. No one in Pelagiad seems willing to deal with them.")
N("tide_priest","Mehra Milo","cindermarked","wayfarer",8,color="80e0ff",disp=55,gold=200,faction="tide_shrine",services=["quests","join","training","spells","heal"],trains=["restoration","alteration","speechcraft"],teaches=["mend","greater_mend","second_wind","purge_venom","purge_blight","ward_flame","stoneskin","lightstep","rebuke_dead"],greet="The Tribunal watches over Morrowind. Are you hurt, outlander? The Temple offers healing to those who make an offering.",topics={"Tribunal Temple":"The Tribunal Temple tends the sick, guides pilgrims, and honors the ancestors of the Dunmer."})
N("lantern_magister","Ranis Athrys","cindermarked","kilnmage",14,color="60a0ff",disp=40,gold=800,faction="lanternwrights",services=["quests","join","training","spells","spellmaking","enchanting"],trains=["destruction","mysticism","enchant","conjuration","illusion"],teaches=["cinder_dart","kiln_burst","rime_lance","storm_lash","soul_bind","unravel","leech_touch","anchor","return","sense_life","call_marsh_wisp","call_bone_thrall","call_ember_imp","ghost_blade","dusk_veil","unseen","owl_sight","glowmote","mirror_haze","soothe","dread","numbing_grasp","hush","silver_tongue","tumbler_knock","vault_knock","ironbark","millstone","sap_strength","leaden_limbs","ox_heart","keen_edge","bog_rot"],spells=["storm_lash","ironbark"],greet="The Mages Guild offers training, spells, and services to members in good standing. There is always more work than apprentices.",topics={"Mages Guild":"The Mages Guild studies every school of magic. Dwemer ruins such as Arkngthand are of particular interest."})
N("enchanter_quill","Galbedir","hollin","kilnmage",9,color="c0a0ff",disp=45,gold=700,services=["barter","enchanting"],sells="mage",greet="Soul gems, scrolls, and enchantments. Do be careful around the guild's specimens.")
N("armorer_vesk","Wayn","saltborn","marshwarden",11,color="ffb060",disp=40,gold=1200,services=["barter","repair","training"],sells="armorer",trains=["marksman","light_armor","medium_armor"],greet="Wayn, armorer for the Fighters Guild. I sell dependable equipment and keep it in fighting condition.")
N("steward_caul","Nileno Dorvayn","cindermarked","factor",10,color="ffe080",disp=35,faction="house_morvane",services=["quests","join","training"],trains=["mercantile","speechcraft"],greet="House Hlaalu rewards enterprise, diplomacy, and useful friends. We also remember our enemies.",topics={"House Hlaalu":"House Hlaalu embraces trade and Imperial law. In Balmora, our councilors and merchants shape nearly every bargain."})
N("trader_bessa","Ra'Virr","wyrdling","factor",6,color="e0c060",disp=45,gold=600,services=["barter"],sells="general2",greet="Ra'Virr has fine wares at fair prices. Perhaps you seek something special, yes?")
N("brawler_kott","Caius Cosades","dalesman","reaver",8,color="c0c0c0",disp=40,gold=100,services=["training"],trains=["hand_to_hand","unarmored","athletics"],greet="You look like you could use some exercise. I can teach you to fight without steel, for a fair price.")
N("town_guard","Hlaalu Guard","cindermarked","reaver",9,color="6080e0",disp=50,guard=True,generic=True,gear=["steel_longsword","scale_cuirass","iron_helm","ring_shield"],greet="Keep the peace in Hlaalu territory, outlander.")
N('mulvisie_othril','Mulvisie Othril','cindermarked','assassin',2,color='c07050',gold=0,job='Assassin',hostile=True,loot='bandit',gear=['iron_dagger'],sex='female')
N('tanisie_verethi','Tanisie Verethi','cindermarked','cutpurse',1,color='c07050',gold=0,job='Thief',hostile=True,loot='bandit',gear=['iron_dagger'],sex='female')
N('okaw','Okaw','fenwalker','factor',1,color='c4ae90',gold=0,job='Slave',home_radius=0,greet='The smugglers are still in the cave. Keep your voice down.')
N('banalz','Banalz','fenwalker','factor',1,color='c4ae90',gold=0,job='Slave',home_radius=0,greet='They keep us here while they move their cargo.')
N('baadargo','Baadargo','wyrdling','factor',1,color='c4ae90',gold=0,job='Slave',home_radius=0,greet='Watch the passage. You can hear them coming through it.')
N('rolfish_gra_dugul','Rolfish gra-Dugul','orc','barbarian',10,color='c07050',gold=0,job='Barbarian',hostile=True,loot='bandit',gear=['iron_battleaxe'],sex='female')
N('durgash_gro_rushub','Durgash gro-Rushub','orc','wayfarer',15,color='c07050',gold=0,job='Healer',hostile=True,loot='mage',gear=['steel_mace', 'robe_common'],spells=['mend'],sex='male')
N('joncis_dalomax','Joncis Dalomax','breton','knight',14,color='c4ae90',gold=0,job='Knight',home_radius=0,greet='I serve in the Imperial Legion. The Orcs are watching the shrine.')
N('surus_velvus','Surus Velvus','dalesman','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('frink_ruuz','Frink Ruuz','saltborn','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('cristus_lync','Cristus Lync','gravelborn','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('bato_veranius','Bato Veranius','gravelborn','factor',4,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('coirtene_liore','Coirtene Liore','dalesman','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('irbran_kirbatha','Irbran Kirbatha','breton','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('red_livia','Red Livia','dalesman','factor',7,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('dathman_mochtuis','Dathman Mochtuis','gravelborn','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('lalaine_essagan','Lalaine Essagan','dalesman','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('idhdean_tailas','Idhdean Tailas','breton','factor',3,color='c07050',gold=0,job='Smuggler',hostile=True,loot='bandit',gear=['iron_dagger'])
N('boss_crito','Boss Crito','dalesman','kilnmage',5,color='c07050',gold=0,job='Battlemage',hostile=True,loot='bandit_chief',gear=['iron_battleaxe', 'iron_helm'],spells=['stoneskin'])
json.dump(n,open("npcs.json","w"),indent=0)
factions=[
{"id":"reach_wardens","name":"Imperial Legion","desc":"The Empire's soldiers and keepers of order on Vvardenfell.","skills":["long_blade","block","athletics","marksman","medium_armor","spear"],"attrs":["str","end"],"ranks":["Recruit","Spearman","Trooper","Agent","Champion","Knight Errant","Knight Bachelor","Knight Protector","Knight of the Garland","Knight of the Imperial Dragon"]},
{"id":"iron_covenant","name":"Fighters Guild","desc":"A chartered guild of warriors and mercenaries.","skills":["long_blade","axe","blunt","heavy_armor","block","armorer"],"attrs":["str","end"],"ranks":["Associate","Apprentice","Journeyman","Swordsman","Protector","Defender","Warder","Guardian","Champion","Master"]},
{"id":"quiet_hand","name":"Thieves Guild","desc":"A loose fellowship of thieves bound by guild rules.","skills":["sneak","security","short_blade","light_armor","marksman","mercantile"],"attrs":["agi","per"],"ranks":["Toad","Wet Ear","Footpad","Blackcap","Operative","Bandit","Captain","Ringleader","Mastermind","Master Thief"]},
{"id":"lanternwrights","name":"Mages Guild","desc":"The Imperial guild of magical study and services.","skills":["destruction","alteration","mysticism","enchant","alchemy","illusion"],"attrs":["int","wil"],"ranks":["Associate","Apprentice","Journeyman","Evoker","Conjurer","Magician","Warlock","Wizard","Master Wizard","Arch-Mage"]},
{"id":"tide_shrine","name":"Temple","desc":"The priesthood devoted to Almalexia, Sotha Sil, and Vivec.","skills":["restoration","speechcraft","alchemy","blunt","unarmored","conjuration"],"attrs":["wil","per"],"ranks":["Layman","Novice","Initiate","Acolyte","Adept","Curate","Disciple","Diviner","Master","Patriarch"]},
{"id":"house_morvane","name":"Great House Hlaalu","desc":"A Great House of merchants, diplomats, and ambitious outlanders.","skills":["mercantile","speechcraft","short_blade","light_armor","illusion","security"],"attrs":["per","int"],"ranks":["Hireling","Retainer","Oathman","Lawman","Kinsman","House Cousin","House Brother","House Father","Councilman","Grandmaster"]}]
json.dump(factions,open("factions.json","w"),indent=0)
towns=[
{"id":"gulls_rest","name":"Seyda Neen","x":14,"y":62,"w":42,"h":27,"start":[28,24],"anchor":[21,1],"ground":"grass",
 "buildings":[
  {"name":"Census and Excise Office","x":2,"y":2,"w":9,"h":6,"door":"s","npcs":["socucius_ergalla","ganciele_douar","warden_hesk"],"fixtures":[[2,1,"_","a customs counter with sorted landing forms"],[6,3,"&","a shelf of shipping registers"]]},
  {"name":"Census and Excise Warehouse","x":12,"y":2,"w":8,"h":6,"door":"s","npcs":["adraria_vandacia","imperial_guard"],"fixtures":[[1,1,"&","a stack of sealed cargo crates"],[5,3,"&","a rack of empty shipping baskets"]]},
  {"name":"Arrille's Tradehouse","x":21,"y":2,"w":13,"h":7,"door":"s","npcs":["trader_mirelle","elone","old_brann","tandram_andalen","fen_asha","albecius_colollius","hrisskar_flat_foot"],"fixtures":[[3,1,"_","a trade counter with a set of brass scales"],[2,3,"&","a rack of lamp oil and dried herbs"]]},
  {"name":"Lighthouse","x":36,"y":2,"w":5,"h":7,"door":"s","npcs":["thavere_vedrano"],"fixtures":[[2,3,"&","a rack of oil cans for the beacon"]]},
  {"name":"Draren Thiralas' House","x":2,"y":11,"w":6,"h":5,"door":"s","npcs":["draren_thiralas"],"fixtures":[[1,1,"=","a low bed with a rush mat"],[4,2,"_","a table set for supper"]]},
  {"name":"Eldafire's House","x":9,"y":11,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a bed with a woven cover"],[3,2,"_","a table covered in dry herbs"]]},
  {"name":"Erene Llenim's Shack","x":16,"y":11,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a reed sleeping mat"],[4,3,"&","a shelf of clay water jugs"]]},
  {"name":"Fargoth's House","x":23,"y":11,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a narrow bed with a patched quilt"],[4,2,"_","a worktable with cord and sailcloth"]]},
  {"name":"Fine-Mouth's Shack","x":30,"y":11,"w":5,"h":5,"door":"s","npcs":["fine_mouth"],"fixtures":[[1,1,"=","a straw bed raised off the floor"],[4,2,"&","a basket of mended nets"]]},
  {"name":"Foryn Gilnith's Shack","x":36,"y":11,"w":5,"h":5,"door":"s","npcs":["foryn_gilnith"],"fixtures":[[1,1,"=","a hammock tied to the beams"],[4,2,"&","a rack of drying fish"]]},
  {"name":"Indrele Rathryon's Shack","x":2,"y":19,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a bedroll on a wooden pallet"],[4,2,"_","a stool and a basket of reeds"]]},
  {"name":"Terurise Girvayne's House","x":10,"y":19,"w":7,"h":5,"door":"s","npcs":["teruise_girvayne"],"fixtures":[[1,1,"=","a neatly rolled bedroll"],[4,2,"&","a shelf of mismatched cooking pots"]]},
  {"name":"Vodunius Nuccius' House","x":19,"y":19,"w":7,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a bed beside a folded travel cloak"],[4,2,"&","a stack of empty travel cases"]]}
 ],
 "containers":[
  {"name":"corpse of Processus Vitellius","x":2,"y":25,"items":["seyda_neen_tax_record","gold:200"],"event":"processus_body"},
  {"name":"recovered freight box","x":17,"y":4,"items":["bell_ring"],"event":"freight_box"},
  {"name":"lighthouse lookout","x":38,"y":6,"type":"lookout","event":"harbor_watch"},
  {"name":"tide-gauge hatch","x":33,"y":23,"items":["beacon_oil"],"event":"beacon_cache","hidden":true}
 ],
 "patches":[
  {"x":0,"y":2,"w":2,"h":8,"terrain":"swamp"},
  {"x":0,"y":2,"w":1,"h":4,"terrain":"reeds"},
  {"x":0,"y":17,"w":9,"h":10,"terrain":"sand","name":"Lighthouse Mudflats"},
  {"x":0,"y":23,"w":1,"h":3,"terrain":"water"},
  {"x":27,"y":22,"w":5,"h":5,"terrain":"bridge","name":"Customs Landing"},
  {"x":40,"y":9,"w":2,"h":9,"terrain":"swamp","name":"Saltwood Verge"},
  {"x":41,"y":13,"w":1,"h":3,"terrain":"tree"},
  {"x":8,"y":16,"w":33,"h":1,"terrain":"road","name":"Market Lane"},
  {"x":19,"y":0,"w":2,"h":2,"terrain":"road","name":"North Causeway"},
  {"x":34,"y":0,"w":3,"h":2,"terrain":"bridge","name":"Strider Landing"}
 ],
 "fixtures":[
  [30,24,"!","a landing sign pointing toward Customs and Market Lane"],
  [20,16,"!","a sign pointing north to Addamasartus and inland to Pelagiad"],
  [35,1,"!","a posted silt strider departure board"]
 ],
 "posts":[
  {"npc":"fisher_tull","at":[29,20]}
 ],
 "encounters":[
  [1,5,"mud_rat"],
  [41,10,"marsh_hound"],
  [0,22,"shore_crab"],
  [40,24,"marsh_hopper"]
 ],
 "outdoor":["eldafire","vodunius_nuccius","indrele_rathryon","erene_llenim","teleri_helvi","darvame_hleran","imperial_guard","chargen_dock_guard","chargen_boat_guard"]
},
{"id":"harrowmead","name":"Pelagiad","x":58,"y":38,"w":37,"h":25,"buildings":[{"name":"Fort Pelagiad","x":2,"y":2,"w":14,"h":8,"door":"s","npcs":["covenant_marshal","harrowmead_guard_captain","shadbak_gra_burbug"],"stone":true,"former_name":"Fighters Guild"},{"name":"Guard Tower","x":16,"y":2,"w":6,"h":7,"door":"s","npcs":["harrowmead_guard"],"stone":true},{"name":"Armorer","x":26,"y":3,"w":9,"h":6,"door":"s","npcs":["smith_dorga"],"former_name":"Meldor: Armorer"},{"name":"Halfway Tavern","x":24,"y":15,"w":11,"h":7,"door":"n","npcs":["innkeep_pol","quiet_sela","ladia_flarugrius","nelos_onmar"]},{"name":"Chapel","x":2,"y":15,"w":10,"h":7,"door":"n","npcs":["tide_priest"],"altar":true,"former_name":"Tribunal Temple"},{"name":"Trader","x":14,"y":17,"w":7,"h":6,"door":"n","npcs":["mebestian_ence"],"former_name":"House"}],"outdoor":["dralas_gilu","farusea_salas","harrowmead_imperial_archer","kunthar"],"start":[30,12],"districts":{"south":{"w":30,"h":18,"paving":"sand","buildings":[{"name":"Cottage","x":2,"y":2,"w":8,"h":6,"door":"s","npcs":["adanja","erval"]},{"name":"Farmhouse","x":16,"y":2,"w":10,"h":7,"door":"s","npcs":["madres_navur","murberius_harmevus"]},{"name":"Storehouse","x":4,"y":12,"w":8,"h":5,"door":"e","npcs":[]}],"outdoor":[],"legacy_residents":{"townsfolk":["adanja","madres_navur"]}}},"legacy_residents":{"town_guard":["harrowmead_guard"],"townsfolk":["farusea_salas","dralas_gilu"],"farmer_wen":["mebestian_ence"]}},
{"id":"hla_oad","name":"Hla Oad","x":22,"y":40,"w":29,"h":24,"start":[3,11],"paving":"sand","buildings":[{"name":"Fatleg's Drop Off","x":4,"y":3,"w":12,"h":7,"door":"s","npcs":["trasteve","perien_aurelie","llemisa_marys","dalam_gavyn","falvis_tunel","ra_zhid","rabinna","relam_arinith"]},{"name":"Fishing shack","x":3,"y":15,"w":8,"h":6,"door":"n","npcs":["okur"]},{"name":"House","x":19,"y":3,"w":8,"h":6,"door":"s","npcs":["murudius_flaeus","shurkul_gro_sharga"]},{"name":"Boathouse","x":15,"y":14,"w":10,"h":7,"door":"n","npcs":["hrondar_highlander"]}],"posts":[{"npc":"baleni_salavel","at":[1,11]}],"outdoor":["glonagoth","pallia_ceno","relien_rirne","fadile_balvel","hla_oad_dreamer","hla_oad_hlaalu_guard"],"legacy_residents":{"boatmaster":["baleni_salavel"],"coastal_trader":["trasteve"],"townsfolk":["okur","murudius_flaeus"],"town_guard":["hla_oad_hlaalu_guard"]}},
{"id":"gnaar_mok","name":"Gnaar Mok","x":16,"y":15,"w":35,"h":24,"start":[3,19],"paving":"sand","buildings":[{"name":"Druegh-jigger's Rest","x":4,"y":10,"w":12,"h":8,"door":"s","npcs":["hinald","balan","wadarkhu"]},{"name":"Arenim Manor","x":22,"y":3,"w":11,"h":8,"door":"s","npcs":["almse_arenim","drarus_berano","dridas_salvani"],"stone":true},{"name":"Fishing shack","x":3,"y":2,"w":8,"h":6,"door":"s","npcs":["jerian_dolbanitte","rostlogi","mush_mere"]},{"name":"Shack","x":24,"y":15,"w":8,"h":6,"door":"s","npcs":["selvura_andrano","anas_ulven","sodrara_andalas","daren_adryn"]}],"posts":[{"npc":"valveli_arelas","at":[1,19]}],"outdoor":["andilo_thelas","anglalos","caryarel","nadene_rotheran","gnaar_mok_dreamer","gnaar_mok_hlaalu_guard"],"legacy_residents":{"boatmaster":["valveli_arelas"],"coastal_trader":["hinald"],"townsfolk":["jerian_dolbanitte","daren_adryn"],"town_guard":["gnaar_mok_hlaalu_guard"]}},
{"w":54,"h":37,"buildings":[{"name":"Eight Plates","x":2,"y":2,"w":8,"h":6,"door":"s","npcs":["dulnea_ralaal","traven_marvos","meril_hlaano","alvis_teri","itermerel"],"stone":true},
 {"name":"Guild of Mages","x":12,"y":2,"w":8,"h":7,"door":"s","npcs":["masalinie_merian","marayn_dren","sharn_gra_muzgob","ajira","estirdalin","lantern_magister","enchanter_quill"],"stone":true},
 {"name":"Guild of Fighters","x":22,"y":2,"w":7,"h":7,"door":"s","npcs":["eydis_fire_eye","armorer_vesk","fasile_charascel","flaenia_amiulusus","hasphat_antabolis"],"stone":true},
 {"name":"Temple","x":36,"y":2,"w":9,"h":7,"door":"s","npcs":["feldrelo_sadri","llathyno_hlaalu","llarara_omayn","telis_salvani","ilen_faveran","dralval_andrano"],"stone":true},
 {"name":"Western Guard Tower North","x":47,"y":2,"w":6,"h":6,"door":"s","npcs":["balmora_guard_inside"],"stone":true},
 {"name":"Meldor: Armorer","x":2,"y":11,"w":8,"h":6,"door":"s","npcs":["meldor"],"stone":true},
 {"name":"Ra'Virr: Trader","x":12,"y":11,"w":8,"h":6,"door":"s","npcs":["trader_bessa"],"stone":true},
 {"name":"Dorisa Darvel: Bookseller","x":22,"y":11,"w":7,"h":6,"door":"s","npcs":["dorisa_darvel"],"stone":true},
 {"name":"Clagius Clanler: Outfitter","x":36,"y":11,"w":9,"h":6,"door":"s","npcs":["clagius_clanler"],"stone":true},
 {"name":"The Razor Hole","x":47,"y":11,"w":6,"h":6,"door":"s","npcs":["thorek"],"stone":true},
 {"name":"Hlaalo Manor","x":2,"y":21,"w":8,"h":6,"door":"s","npcs":["uryne_nirith"],"stone":true},
 {"name":"Drarayne Thelas' House","x":12,"y":21,"w":8,"h":6,"door":"s","npcs":["drarayne_thelas"],"stone":true},
 {"name":"Hecerinde's House","x":22,"y":21,"w":7,"h":6,"door":"s","npcs":["hecerinde"],"stone":true},
 {"name":"South Wall Cornerclub","x":36,"y":21,"w":9,"h":7,"door":"s","npcs":["bacola_closcius","tappius_esdrecus","chirranirr","arathor","sottilde","sugar_lips_habasi","phane_rielle","only_he_stands_there"],"stone":true},
 {"name":"Tsiya's House","x":47,"y":21,"w":6,"h":6,"door":"s","npcs":["tsiya"],"stone":true},
 {"name":"Fast Eddie's House","x":2,"y":29,"w":8,"h":5,"door":"s","npcs":["edd_fast_eddie_theman"],"stone":true},
 {"name":"Karlirah's House","x":12,"y":29,"w":8,"h":5,"door":"s","npcs":["karlirah"],"stone":true},
 {"name":"Dralosa Athren's House","x":22,"y":29,"w":7,"h":5,"door":"s","npcs":[],"stone":true},
 {"name":"Itan's House","x":36,"y":30,"w":9,"h":5,"door":"s","npcs":["itan"],"stone":true},
 {"name":"Western Guard Tower South","x":47,"y":30,"w":6,"h":5,"door":"s","npcs":[],"stone":true}],"outdoor":["balyn_omavel","rararyn_radarys","dralosa_athren","heddvild","shargam_gro_shagdulg","llandras_belaal","balmora_guard_outside"],"containers":[{"name":"Body of Ralen Hlaalo","x":4,"y":23,"type":"corpse","resident":"ralen_hlaalo"}],"legacy_residents":{"town_guard":["balmora_guard_outside","balmora_guard_inside"],"townsfolk":["dralosa_athren","rararyn_radarys"]},"districts":{"west":{"w":45,"h":34,"buildings":[{"name":"Hlaalu Council Manor","x":3,"y":2,"w":12,"h":9,"door":"s","npcs":["steward_caul","danar_dalomo","aurnie_vanne","falvel_arenim","mervs_uvayn","bolnor_andrani","imare","dondos_driler"],"stone":true},
 {"name":"Morag Tong Guild","x":18,"y":2,"w":10,"h":8,"door":"s","npcs":["shannat_pansamsi","nachael","gilyan_sedas","ethasi_rilvayn","methas_hlaalu","angahran"],"stone":true},
 {"name":"Nerano Manor","x":31,"y":3,"w":10,"h":7,"door":"s","npcs":["ondres_nerano"],"stone":true},
 {"name":"Tyravel Manor","x":3,"y":15,"w":10,"h":7,"door":"s","npcs":["briras_tyravel"],"stone":true},
 {"name":"Nalcarya of White Haven: Fine Alchemist","x":15,"y":15,"w":13,"h":7,"door":"s","npcs":["nalcarya_of_white_haven"],"stone":true},
 {"name":"Milie Hastien: Fine Clothier","x":31,"y":14,"w":10,"h":7,"door":"s","npcs":["milie_hastien"],"stone":true},
 {"name":"Dralasa Nithryon: Pawnbroker","x":16,"y":25,"w":11,"h":6,"door":"s","npcs":["dralasa_nithryon"],"stone":true}],"outdoor":["stargel"]},"east":{"w":41,"h":33,"buildings":[{"name":"Caius Cosades' House","x":3,"y":3,"w":9,"h":6,"door":"s","npcs":["brawler_kott"],"stone":true},
 {"name":"Tyermaillin's House","x":15,"y":3,"w":9,"h":6,"door":"s","npcs":["tyermaillin"],"stone":true},
 {"name":"Astius Hanotepelus' House","x":27,"y":3,"w":10,"h":6,"door":"s","npcs":["astius_hanotepelus"],"stone":true},
 {"name":"Rithleen's House","x":3,"y":13,"w":9,"h":6,"door":"s","npcs":["rithleen"],"stone":true},
 {"name":"Nine Toes' House","x":15,"y":13,"w":9,"h":6,"door":"s","npcs":["nine_toes"],"stone":true},
 {"name":"Vorar Helas' House","x":27,"y":13,"w":10,"h":6,"door":"s","npcs":["vorar_helas"],"stone":true},
 {"name":"Balyn Omarel's House","x":3,"y":23,"w":9,"h":6,"door":"s","npcs":[],"stone":true},
 {"name":"Dralcea Arethi's House","x":15,"y":23,"w":9,"h":6,"door":"s","npcs":[],"stone":true},
 {"name":"Eastern Guard Tower","x":27,"y":23,"w":9,"h":6,"door":"s","npcs":[],"stone":true}],"outdoor":["dralsea_arethi"],"containers":[{"name":"Body of Balyn Omavel","x":5,"y":25,"type":"corpse","resident":"balyn_omavel_dead"}]},"south":{"w":32,"h":32,"buildings":[{"name":"Council Club","x":3,"y":4,"w":11,"h":8,"door":"s","npcs":["banor_seran","vadusa_sathryon","marasa_aren","madrale_thirith","sovor_trandel","thanelen_velas"],"stone":true},
 {"name":"Lucky Lockup","x":16,"y":4,"w":11,"h":8,"door":"s","npcs":["benunius_agrudilius","hickim","chuna","culumaire","todwendy"],"stone":true},
 {"name":"Dura gra-Bol's House","x":3,"y":20,"w":9,"h":6,"door":"s","npcs":["dura_gra_bol"],"stone":true},
 {"name":"Silt strider platform","x":16,"y":20,"w":11,"h":6,"door":"s","npcs":[],"stone":true}],"outdoor":["hul","tedryn_brenur","dranas_dradas"],"posts":[{"npc":"selvil_sareloth","at":[23,26]}]}},"id":"caldwick","name":"Balmora","x":79,"y":7,"start":[26,19]},
{"w":49,"h":27,"buildings":[{"name":"Interior","x":4,"y":2,"w":24,"h":9,"door":"s","npcs":["radd_hard_heart","amarie_charien","erla","urfing","somutis_vunnis","crulius_pontanian","peragon","naspis_apinia","larrius_varro"],"stone":true},
 {"name":"Prison Towers","x":34,"y":12,"w":11,"h":10,"door":"s","npcs":["solea_nuccusius"],"stone":true}],"outdoor":["moonmoth_legion_fort_guard","moonmoth_legion_fort_imperial_archer","moonmoth_legion_fort_guard_captain"],"id":"moonmoth_legion_fort","name":"Moonmoth Legion Fort","x":88,"y":50,"walled":true,"start":[29,23]},
{"w":52,"h":37,"buildings":[{"name":"Guild of Mages","x":2,"y":2,"w":12,"h":8,"door":"s","npcs":["ernand_thierry","medila_indaren","eraamion","folms_mirel","emelia_duronia"],"stone":true},
 {"name":"Governor's Hall","x":17,"y":2,"w":13,"h":8,"door":"s","npcs":["odral_helvi","cunius_pelelius","foves_arenim","llaros_uvayn","olumba_gro_boglar"],"stone":true},
 {"name":"Ghorak Manor","x":34,"y":2,"w":13,"h":9,"door":"s","npcs":["urul_gro_ghorak","lorzub_gro_bogla","ghoragdush_gro_kashug","gulfim_gra_borbul","duma_gro_lag"],"stone":true},
 {"name":"Shenk's Shovel","x":2,"y":12,"w":12,"h":7,"door":"s","npcs":["shenk","iratian_albarnian","ri_shajirr"],"stone":true},
 {"name":"Hodlismod: Armorer","x":17,"y":12,"w":9,"h":6,"door":"s","npcs":["hodlismod"],"stone":true},
 {"name":"Irgola: Pawnbroker","x":29,"y":13,"w":8,"h":6,"door":"s","npcs":["caldera_guard","irgola"],"stone":true},
 {"name":"Falanaamo: Clothier","x":40,"y":13,"w":8,"h":6,"door":"s","npcs":["falanaamo"],"stone":true},
 {"name":"Verick Gemain: Trader","x":2,"y":22,"w":10,"h":6,"door":"s","npcs":["verick_gemain"],"stone":true},
 {"name":"Canodia Felannus' House","x":14,"y":22,"w":8,"h":6,"door":"s","npcs":["canodia_felannus"],"stone":true},
 {"name":"Dro'Shavir's House","x":24,"y":22,"w":8,"h":6,"door":"s","npcs":["dro_shavir"],"stone":true},
 {"name":"Nedhelas' House","x":34,"y":22,"w":8,"h":6,"door":"s","npcs":[],"stone":true},
 {"name":"North Guard Towers","x":44,"y":22,"w":6,"h":6,"door":"s","npcs":[],"stone":true},
 {"name":"Bashuk gra-Bat's House","x":2,"y":30,"w":8,"h":5,"door":"s","npcs":["bashuk_gra_bat"],"stone":true},
 {"name":"Elmussa Damori's House","x":12,"y":30,"w":8,"h":5,"door":"s","npcs":["elmussa_damori"],"stone":true},
 {"name":"Odairan Ashummi-Ammus' House","x":22,"y":30,"w":8,"h":5,"door":"s","npcs":["odairan_ashummi_ammus"],"stone":true},
 {"name":"Surane Leoriane's House","x":32,"y":30,"w":8,"h":5,"door":"s","npcs":["surane_leoriane"],"stone":true},
 {"name":"Valvius Mevureius' House","x":42,"y":30,"w":8,"h":5,"door":"s","npcs":["valvius_mevureius"],"stone":true}],"outdoor":["nedhelas","keel_raniur"],"id":"caldera","name":"Caldera","x":68,"y":50,"start":[26,19],"districts":{"mine":{"w":34,"h":23,"buildings":[{"name":"Mining Company Office","x":3,"y":3,"w":14,"h":8,"door":"s","npcs":["stlennius_vibato","elynea_norvayn","meanen"],"stone":true},
 {"name":"Slave Shack One","x":22,"y":3,"w":8,"h":6,"door":"s","npcs":["kiseena"],"stone":true},
 {"name":"Slave Shack Two","x":22,"y":13,"w":8,"h":6,"door":"s","npcs":["dahleena"],"stone":true}],"outdoor":[]}}}]
json.dump(towns,open("towns.json","w"),indent=0)
dungeons=[
{"id":"wreckers_grotto","name":"Addamasartus","type":"cave","x":20,"y":44,"levels":2,"table":"cave_wreckers","boss":"npc:wrecker_chief","relic":"smuggled_silk","min_level":1,"residents":[[1,"mulvisie_othril"],[1,"tanisie_verethi"],[2,"okaw"],[2,"banalz"],[2,"baadargo"]],"wildlife_count":2},
{"id":"sedge_barrow","name":"Andrano Ancestral Tomb","type":"tomb","x":68,"y":66,"levels":2,"table":"tomb","boss":"barrow_king","relic":"barrow_seal","fixed_loot":["skull_of_llevule_andrano","dagger_of_judgement"],"min_level":3},
{"id":"boar_den","name":"Cave","type":"cave","x":70,"y":24,"levels":1,"table":"cave_beasts","boss":"reed_stalker","relic":"amber","min_level":2},
{"id":"undervault_kesh","name":"Arkngthand","type":"ruin","x":108,"y":48,"levels":3,"table":"ruin","boss":"kesh_warden","relic":"resonator","fixed_loot":["resonator"],"min_level":6,"residents":[[1,"surus_velvus"],[1,"frink_ruuz"],[1,"cristus_lync"],[2,"bato_veranius"],[2,"coirtene_liore"],[2,"irbran_kirbatha"],[3,"red_livia"],[3,"dathman_mochtuis"],[3,"lalaine_essagan"],[3,"idhdean_tailas"],[3,"boss_crito"]]},
{"id":"wight_barrow","name":"Samarys Ancestral Tomb","type":"tomb","x":84,"y":14,"levels":2,"table":"tomb","boss":"pale_shade","relic":"tax_ledger","fixed_loot":["mentors_ring","ashes_of_lord_brinne"],"min_level":4},
{"id":"hollow_shrine","name":"Ashurnibibi","type":"shrine","x":126,"y":70,"levels":3,"table":"shrine","boss":"hollow_herald","relic":"hollow_idol","min_level":9,"residents":[[2,"rolfish_gra_dugul"],[2,"durgash_gro_rushub"],[3,"joncis_dalomax"]]},
{"id":"stonevein_mine","name":"Shulk Egg Mine","type":"cave","x":60,"y":38,"levels":2,"table":"egg_mine","loot_profile":"egg_mine","boss":"bog_strider","relic":"bog_strider_gland","min_level":3}
]
json.dump(dungeons,open("dungeons.json","w"),indent=0)
quests=[
{"id":"q_wreckers","giver":"warden_hesk","faction":"reach_wardens","rank":0,"title":"The Addamasartus Smugglers","offer":"Melar Baram is one of the smugglers using Addamasartus. Deal with him and report back here.","type":"kill","target":"wrecker_chief","dungeon":"wreckers_grotto","done":"So Melar Baram is dead. Here's the payment we agreed on.","gold":150,"rep":10,"items":["potion_mending_strong"]},
{"id":"q_silk","giver":"warden_hesk","faction":"reach_wardens","rank":1,"title":"Contraband","offer":"The Addamasartus smugglers are moving raw ebony. Bring a sample back as evidence.","type":"fetch","target":"smuggled_silk","dungeon":"wreckers_grotto","done":"Raw ebony, as reported. This will be useful evidence.","gold":120,"rep":10},
{"id":"q_boars","giver":"covenant_marshal","faction":"iron_covenant","rank":0,"title":"Wildlife near Pelagiad","offer":"An alit in a cave east of Pelagiad is driving kagouti toward Pelagiad. Kill it before more settlers are mauled.","type":"kill","target":"reed_stalker","dungeon":"boar_den","done":"An alit, this close to Pelagiad? Good work. Contract paid.","gold":140,"rep":10},
{"id":"q_kesh","giver":"covenant_marshal","faction":"iron_covenant","rank":1,"title":"The Steam Centurion","offer":"The Mages Guild wants Arkngthand made safer for study. Destroy the Steam Centurion in its lowest hall.","type":"kill","target":"kesh_warden","dungeon":"undervault_kesh","done":"The Steam Centurion is scrap? Excellent. The Fighters Guild honors completed contracts.","gold":600,"rep":20,"items":["steel_greatsword"]},
{"id":"q_seal","giver":"tide_priest","faction":"tide_shrine","rank":0,"title":"The Andrano Ancestor","offer":"A Bonewalker lurks in the depths of Andrano Ancestral Tomb. Recover the family seal from the tomb.","type":"fetch","target":"barrow_seal","dungeon":"sedge_barrow","done":"The seal is back in the Temple's care. Thank you.","gold":250,"rep":15,"items":["scroll_purge","potion_mending_strong"]},
{"id":"q_resonator","giver":"lantern_magister","faction":"lanternwrights","rank":0,"title":"The Dwemer Puzzle Box","offer":"Deep in Arkngthand lies a Dwemer puzzle box. Recover it intact for the Mages Guild.","type":"fetch","target":"resonator","dungeon":"undervault_kesh","done":"Intact! A genuine Dwemer puzzle box. This will occupy our scholars for months.","gold":500,"rep":20,"items":["soulgem_greater","ring_silver"]},
{"id":"q_idol","giver":"steward_caul","faction":"house_morvane","rank":0,"title":"The Ashurnibibi Idol","offer":"House Hlaalu is looking for an idol kept at Ashurnibibi. Bring it back discreetly.","type":"fetch","target":"hollow_idol","dungeon":"hollow_shrine","done":"House Hlaalu is in your debt. We pay our debts.","gold":1200,"rep":25,"items":["ring_warding"]},
{"id":"q_herald","giver":"tide_priest","faction":"tide_shrine","rank":1,"title":"A Golden Saint","offer":"A Golden Saint has been seen at Ashurnibibi. Banish it before anyone else is hurt.","type":"kill","target":"hollow_herald","dungeon":"hollow_shrine","done":"The road is safer, and the Temple remembers your service. Go with ALMSIVI.","gold":1000,"rep":30,"items":["embertongue"]}
]
json.dump(quests,open("quests.json","w"),indent=0)
tables={
"loot":{
 "rat":[["rat_tail",60,1,1]],"crab":[["crab_meat",80,1,2],["pearl",3,1,1]],"hopper":[["gullwort",30,1,1]],
 "strider":[["bog_strider_gland",70,1,1]],"hound":[["hound_fang",70,1,2]],"boar":[["hound_fang",30,1,1]],
 "wisp":[["wisp_dust",80,1,1]],"bones":[["bone_meal",70,1,1],["iron_dagger",8,1,1]],
 "barrow":[["bone_meal",60,1,2],["grave_dust",40,1,1],["iron_longsword",15,1,1],["gold",60,5,30]],
 "shade":[["grave_dust",80,1,2],["soulgem_lesser",15,1,1]],
 "barrow_king":[["barrow_seal",100,1,1],["gravebrand",100,1,1],["gold",100,80,200],["soulgem_common",100,1,1]],
 "brass":[["brass_cog",70,1,2],["brass_filings",50,1,2],["brass_core",10,1,1]],
 "brass_boss":[["brass_core",100,2,3],["gold",100,150,300],["blacksteel_cuirass",100,1,1]],
 "imp":[["emberbloom",60,1,2]],"hollow":[["hollow_heart",35,1,1],["gold",50,20,80],["soulgem_common",10,1,1]],
 "hollow_boss":[["hollow_heart",100,2,2],["blacksteel_longsword",100,1,1],["gold",100,300,600],["soulgem_greater",100,1,1]],
 "bandit":[["gold",80,3,25],["bread",30,1,1],["potion_mending",15,1,1],["lockpick_crude",15,1,1]],
 "bandit_chief":[["gold",100,60,150],["potion_mending_strong",100,1,2],["ring_silver",50,1,1]],
 "mage":[["gold",70,10,40],["potion_clarity",40,1,2],["soulgem_petty",30,1,1],["scroll_flame",15,1,1]]},
"chest":{
 "cave":[["gold",90,10,60],["potion_mending",40,1,2],["arrow_iron",30,10,25],["lockpick_crude",30,1,2],["iron_shortsword",15,1,1],["leather_gauntlets",15,1,1],["amber",15,1,1],["probe_crude",20,1,1],["potion_vigor",30,1,2]],
 "tomb":[["gold",90,15,90],["grave_dust",40,1,2],["silver_cup",30,1,1],["scroll_ward",15,1,1],["soulgem_petty",25,1,1],["silver_stiletto",8,1,1],["amulet_bone",20,1,1],["potion_cure_disease",25,1,1],["ring_copper",20,1,1],["silver_longsword",5,1,1],["book_restoration",4,1,1],["book_mysticism",4,1,1]],
 "ruin":[["gold",90,30,150],["brass_cog",60,1,3],["brass_core",20,1,1],["soulgem_lesser",25,1,1],["scroll_knock",20,1,1],["steel_mace",10,1,1],["scale_gauntlets",10,1,1],["lockpick_fine",20,1,1],["book_armorer",5,1,1],["book_security",5,1,1],["book_enchant",5,1,1],["ring_mending",4,1,1]],
 "shrine":[["gold",90,50,250],["hollow_heart",20,1,1],["scroll_flame",25,1,1],["scroll_unseen",15,1,1],["soulgem_common",20,1,1],["potion_mending_strong",40,1,2],["blacksteel_tanto",6,1,1],["amulet_owl",6,1,1],["book_destruction",6,1,1],["book_conjuration",6,1,1],["blacksteel_gauntlets",5,1,1],["pearl",25,1,2]]},
"spawn":{
 "cave_wreckers":[["mud_rat",0]],
 "cave_beasts":[["mud_rat",0],["marsh_hound",0],["ash_boar",0],["bog_strider",0]],
 "egg_mine":[["marsh_hopper",0],["bog_strider",0],["bog_strider",2]],
 "tomb":[["mud_rat",0],["bone_thrall",0],["bone_thrall",0],["pale_shade",1],["barrow_guard",1]],
 "ruin":[["brass_scuttler",0],["brass_scuttler",0],["marsh_wisp",0],["brass_sentinel",1]],
 "shrine":[["ember_imp",0],["hollow_knight",1],["hollow_seer",1]]},
"wild":{
 "sand":["shore_crab","shore_crab","mud_rat"],"swamp":["marsh_hopper","bog_strider","mud_rat","marsh_wisp","marsh_hound"],
 "grass":["mud_rat","marsh_hound","marsh_hopper","ash_boar"],"ash":["ash_boar","reed_stalker","ember_imp","marsh_hound"]},
"flora":{"swamp":["marsh_lily","sedge_root","saltcap","glowcap","kresh_fiber"],"grass":["gullwort","sedge_root","kresh_fiber","saltcap","glowcap"],"sand":["gullwort"],"ash":["ashmoss","emberbloom"],"cave":["glowcap","saltcap"]},
"plants":{
 "marsh_lily":{"glyph":"╨","color":"9ec78c"},"sedge_root":{"glyph":"╥","color":"d6c27c"},
 "gullwort":{"glyph":"¥","color":"a0bb57"},"kresh_fiber":{"name":"Kreshweed","glyph":"╫","color":"6dcc93"},
 "saltcap":{"glyph":"♠","color":"caa2dc"},"glowcap":{"glyph":"♠","color":"a4d9d3"},
 "ashmoss":{"glyph":"¥","color":"bbad74"},"emberbloom":{"name":"Fire Fern","glyph":"☼","color":"e48c48"},
 "eel_oil": {'name': 'Muckspunge', 'glyph': '╫', 'color': '9eaa72'},
 "pearl": {'name': 'Kollop', 'glyph': '○', 'color': 'd9c7ed', 'water': True},
 "ampoule_pod": {'glyph': '♣', 'color': '86bfac', 'name': 'Draggle-Tail (Ampoule Pod)'},
 "ash_yam": {'glyph': '♥', 'color': 'd69b78'},
 "bittergreen_petals": {'glyph': '♣', 'color': 'a6c878', 'name': 'Bittergreen Plant'},
 "black_anther": {'glyph': '♣', 'color': 'ba83cc', 'name': 'Black Anther Plant'},
 "black_lichen": {'glyph': '▓', 'color': '9c79ae'},
 "bunglers_bane": {'glyph': '♠', 'color': 'd8a36f'},
 "coda_flower": {'glyph': '♣', 'color': 'f1a98d', 'name': 'Draggle-Tail (Coda Flower)'},
 "comberry": {'glyph': '♣', 'color': 'e6838b'},
 "corkbulb_root": {'glyph': '♥', 'color': 'c0ae78', 'name': 'Corkbulb'},
 "gold_kanet": {'glyph': '☼', 'color': 'f1d463', 'name': 'Gold Kanet Flower'},
 "green_lichen": {'glyph': '▓', 'color': '97b074'},
 "hackle_lo_leaf": {'glyph': '╨', 'color': 'b6cd72', 'name': 'Hackle-lo'},
 "heather": {'glyph': '☼', 'color': 'dc9bdc'},
 "hypha_facia": {'glyph': '♠', 'color': 'f1cf9f'},
 "red_lichen": {'glyph': '▓', 'color': 'ce766b'},
 "rolands_tear": {'glyph': '☼', 'color': 'ffec9f', 'name': 'Gold Kanet Flower', 'rare': True},
 "roobrush": {'glyph': '♣', 'color': 'c9a665'},
 "spore_pod": {'glyph': '╬', 'color': 'a0d472', 'name': 'Slough Fern'},
 "stoneflower_petals": {'glyph': '☼', 'color': '9daddf', 'name': 'Stoneflower'},
 "trama_root": {'glyph': '¥', 'color': 'd3a67c', 'name': 'Trama Shrub'},
 "wickwheat": {'glyph': '╥', 'color': 'f0cd85'},
 "willow_anther": {'glyph': '☼', 'color': 'b1c4e4', 'name': 'Willow Flower'}},
"shops":{
 "clothing":["robe_common:5","robe_fine:2"],
 "books":["book_mercantile", "book_speechcraft", "book_alchemy"],
 "secondhand":["ring_copper", "amulet_bone", "lantern", "lockpick_crude:3", "silver_stiletto"],
 "coastal":["bread:8","torch:5","potion_mending:2","potion_vigor:2","mortar_apprentice","crab_meat:5"],
 "general":["bread:8","torch:5","lockpick_crude:3","probe_crude:2","iron_dagger","iron_shortsword","hand_axe","club","iron_spear","shortbow","arrow_iron:60","leather_cuirass","leather_boots","leather_helm","buckler","potion_mending:3","potion_vigor:3","hammer_apprentice:2","mortar_apprentice","robe_common","scroll_wayshrine"],
 "general2":["bread:8","lantern","lockpick_fine:3","probe_fine:2","steel_dagger","steel_shortsword","steel_sabre","longbow","arrow_steel:80","eelskin_cuirass","eelskin_boots","eelskin_gauntlets","potion_mending_strong:3","potion_fleet:2","potion_oxblood:2","hammer_journeyman:2","mortar_journeyman","ring_copper","amulet_bone","robe_fine","book_mercantile","book_speechcraft"],
 "alchemist":["marsh_lily:6","sedge_root:6","gullwort:6","saltcap:4","glowcap:3","eel_oil:3","ashmoss:2","mortar_apprentice","mortar_journeyman","potion_mending:4","potion_cure_disease:2","potion_cure_poison:2","potion_clarity:2","book_alchemy"],
 "smith":["iron_longsword","steel_longsword","iron_greatsword","steel_war_axe","iron_battleaxe","iron_mace","steel_mace","iron_warhammer","steel_spear","iron_cuirass","iron_helm","iron_pauldrons","iron_greaves","iron_boots","iron_gauntlets","iron_shield","steel_cuirass","steel_helm","steel_shield","hammer_apprentice:3","hammer_journeyman:3","hammer_master","book_armorer","book_blunt"],
 "armorer":["ring_cuirass","ring_helm","ring_pauldrons","ring_greaves","ring_boots","ring_gauntlets","ring_shield","scale_cuirass","scale_helm","scale_greaves","scale_boots","steel_pauldrons","steel_greaves","steel_boots","steel_gauntlets","longbow","horn_bow","arrow_steel:100","arrow_silver:30","steel_halberd","steel_greatsword","silver_longsword","hammer_journeyman:2","book_marksman","book_medium_armor"],
 "mage":["soulgem_petty:3","soulgem_lesser:2","soulgem_common","scroll_flame:2","scroll_knock:2","scroll_return:2","scroll_ward:2","scroll_unseen","potion_clarity:5","oak_staff","robe_fine","ring_silver","amulet_silver","wisp_dust:2","grave_dust:2","book_enchant","book_destruction","book_illusion","book_alteration"],
 "thief":["lockpick_crude:4","lockpick_fine:3","lockpick_master","probe_crude:3","probe_fine:2","silver_stiletto","potion_shadow:3","eelskin_helm","book_sneak","book_security"],
 "inn":["bread:10","potion_vigor:4","potion_mending:2","torch:4"]},
"diseases":{
 "swamp_ague":{"name":"Swamp Fever","effects":[{"eff":"drain_attribute","arg":"end","mag":10},{"eff":"drain_attribute","arg":"str","mag":5}]},
 "marsh_mange":{"name":"Bitter Coast Mange","effects":[{"eff":"drain_attribute","arg":"per","mag":15},{"eff":"drain_attribute","arg":"agi","mag":5}]}}
}
json.dump(tables,open("tables.json","w"),indent=0)
items={i["id"] for i in json.load(open("items.json"))}
bad=[]
for sec in ("loot","chest"):
    for k,v in tables[sec].items():
        bad+=[e[0] for e in v if e[0]!="gold" and e[0] not in items]
for k,v in tables["shops"].items(): bad+=[e for e in v if e.split(":")[0] not in items]
for k,v in tables["flora"].items(): bad+=[e for e in v if e not in items]
for x in n: bad+=[g for g in x.get("gear",[]) if g.split(":")[0] not in items]
for c in json.load(open("classes.json")): bad+=[g for g in c["gear"] if g.split(":")[0] not in items]
for q in quests: bad+=[g for g in q.get("items",[]) if g not in items]
print("bad refs:",bad)
