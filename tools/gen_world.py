# Generates Morrowind NPCs, factions, towns, dungeons, quests and tables. Run from content/saltreach.
import json
true=True; false=False
n=[]
def N(id,name,race,cls,level,**kw):
    d=dict(id=id,name=name,race=race,cls=cls,level=level,glyph="@",color="d0c0a0",disp=40,gold=30); d.update(kw); n.append(d)
N("wrecker","smuggler","saltborn","cutpurse",2,hostile=True,color="c07050",gear=["iron_dagger","leather_cuirass"],loot="bandit",generic=True)
N("wrecker_bow","smuggler archer","saltborn","marshwarden",3,hostile=True,color="c09050",gear=["shortbow","arrow_iron:20","iron_dagger","leather_cuirass"],loot="bandit",generic=True)
N("wrecker_bruiser","smuggler enforcer","gravelborn","reaver",5,hostile=True,color="e06040",gear=["iron_battleaxe","ring_cuirass","iron_helm"],loot="bandit",generic=True)
N("hedge_witch","rogue mage","varnic","kilnmage",6,hostile=True,color="c060e0",gear=["oak_staff","robe_common"],spells=["cinder_dart","stoneskin","rime_lance"],loot="mage",generic=True)
N("wrecker_chief","Addamasartus Smuggler Chief","gravelborn","reaver",8,hostile=True,color="ff4040",gear=["steel_war_axe","scale_cuirass","iron_helm","ring_shield","ring_greaves"],loot="bandit_chief",boss=True)
N("hollow_cultist","Daedra worshipper","cindermarked","gravespeaker",7,hostile=True,color="ff6080",gear=["steel_mace","robe_common","ring_cuirass"],spells=["cinder_dart","call_ember_imp"],loot="mage",generic=True)
N("warden_hesk","Sellus Gravius","dalesman","reaver",8,color="80a0ff",disp=50,faction="reach_wardens",gear=["steel_longsword","steel_cuirass","steel_helm","steel_shield"],services=["quests","join"],greet="Your papers are in order. Welcome to Vvardenfell. If you want Imperial work, the smugglers in Addamasartus are a good place to begin.",topics={"work":"Smugglers occupy Addamasartus, a cave north of Seyda Neen. The Legion will pay to see their leader removed.","Seyda Neen":"Seyda Neen is an Imperial port on the Bitter Coast. Pelagiad lies east along the road, and Balmora farther north beyond the foyada."})
N("trader_mirelle","Arrille","varnic","factor",5,color="e0c060",disp=45,gold=450,services=["barter","repair"],sells="general",greet="This is Arrille's Tradehouse. I have a little of everything an outlander needs, and beds upstairs.",topics={"rumors":"Travelers have seen ghost-light around Andrano Ancestral Tomb. Disturbing Dunmer dead is rarely wise."})
N("fen_asha","Tolvise Othralen","cindermarked","wayfarer",6,color="60e0a0",disp=45,gold=200,services=["barter","training"],sells="alchemist",trains=["alchemy","restoration","unarmored"],greet="Marshmerrow, saltrice, mushrooms—Vvardenfell provides a patient alchemist with everything she needs.",topics={"alchemy":"Grind two things that share a virtue and you have a draught. The more you know, the more virtues you can read in a single leaf."})
N("old_brann","Raflod the Braggart","gravelborn","reaver",9,color="c0c0c0",disp=40,gold=120,services=["training"],trains=["long_blade","block","athletics"],greet="You look soft, outlander. Pay attention and I may teach you how to stay alive on these roads.")
N("fisher_tull","Fargoth","hollin","marshwarden",2,color="a0b0c0",greet="Fresh off the ship? Keep an eye on your pockets around the tradehouse.",topics={"rumors":"Addamasartus lies north of town. Everyone knows it is a smuggler den, but the guards do nothing."})
N("smith_dorga","Meldor","hollin","reaver",10,color="ff9050",disp=40,gold=900,services=["barter","repair","training"],sells="smith",trains=["armorer","blunt","heavy_armor","axe"],greet="Meldor, armorer. I sell weapons and armor, and I repair what Vvardenfell does to them.")
N("covenant_marshal","Eydis Fire-Eye","gravelborn","reaver",12,color="ff6060",disp=45,faction="iron_covenant",services=["quests","join","training"],trains=["long_blade","medium_armor","spear"],gear=["steel_longsword","scale_cuirass"],greet="The Fighters Guild takes contracts throughout Vvardenfell. If you can handle a weapon, speak with me about joining.",topics={"Fighters Guild":"The Fighters Guild is chartered by the Empire. We take lawful contracts, guard caravans, and clear dangerous ruins."})
N("innkeep_pol","Drelasa Ramothran","cindermarked","factor",4,color="e0b080",disp=50,gold=300,services=["barter","rest"],sells="inn",greet="Welcome to the Halfway Tavern. A bed is ten drakes, and the food is better than the road dust.",topics={"rumors":"Arkngthand stands in the hills south of Balmora. The Dwemer are gone, but their metal guardians still walk."})
N("quiet_sela","Sugar-Lips Habasi","wyrdling","cutpurse",9,color="a080c0",disp=35,gold=400,faction="quiet_hand",services=["quests","join","training","barter"],sells="thief",trains=["sneak","security","short_blade","marksman"],greet="The Thieves Guild looks after its own. Show discretion, honor the rules, and there may be work for you.",topics={"Thieves Guild":"The Thieves Guild has three rules: don't steal from the Guild, don't kill on a job, and protect fellow thieves."})
N("farmer_wen","Drarayne Thelas","cindermarked","wayfarer",2,color="a0c080",greet="The creatures from Dry Reed Cave have been prowling too close to my house. No one in Pelagiad seems willing to deal with them.")
N("tide_priest","Mehra Milo","cindermarked","wayfarer",8,color="80e0ff",disp=55,gold=200,faction="tide_shrine",services=["quests","join","training","spells","heal"],trains=["restoration","alteration","speechcraft"],teaches=["mend","greater_mend","second_wind","purge_venom","purge_blight","ward_flame","stoneskin","lightstep","rebuke_dead"],greet="The Tribunal watches over Morrowind. Are you hurt, outlander? The Temple offers healing to those who make an offering.",topics={"Tribunal Temple":"The Tribunal Temple tends the sick, guides pilgrims, and honors the ancestors of the Dunmer."})
N("lantern_magister","Ranis Athrys","cindermarked","kilnmage",14,color="60a0ff",disp=40,gold=800,faction="lanternwrights",services=["quests","join","training","spells","spellmaking","enchanting"],trains=["destruction","mysticism","enchant","conjuration","illusion"],teaches=["cinder_dart","kiln_burst","rime_lance","storm_lash","soul_bind","unravel","leech_touch","anchor","return","sense_life","call_marsh_wisp","call_bone_thrall","call_ember_imp","ghost_blade","dusk_veil","unseen","owl_sight","glowmote","mirror_haze","soothe","dread","numbing_grasp","hush","silver_tongue","tumbler_knock","vault_knock","ironbark","millstone","sap_strength","leaden_limbs","ox_heart","keen_edge","bog_rot"],spells=["storm_lash","ironbark"],greet="The Mages Guild offers training, spells, and services to members in good standing. There is always more work than apprentices.",topics={"Mages Guild":"The Mages Guild studies every school of magic. Dwemer ruins such as Arkngthand are of particular interest."})
N("enchanter_quill","Galbedir","hollin","kilnmage",9,color="c0a0ff",disp=45,gold=700,services=["barter","enchanting"],sells="mage",greet="Soul gems, scrolls, and enchantments. Do be careful around the guild's specimens.")
N("armorer_vesk","Wayn","saltborn","marshwarden",11,color="ffb060",disp=40,gold=1200,services=["barter","repair","training"],sells="armorer",trains=["marksman","light_armor","medium_armor"],greet="Wayn, armorer for the Fighters Guild. I sell dependable equipment and keep it in fighting condition.")
N("steward_caul","Nileno Dorvayn","cindermarked","factor",10,color="ffe080",disp=35,faction="house_morvane",services=["quests","join","training"],trains=["mercantile","speechcraft"],greet="House Hlaalu rewards enterprise, diplomacy, and useful friends. We also remember our enemies.",topics={"House Hlaalu":"House Hlaalu embraces trade and Imperial law. In Balmora, our councilors and merchants shape nearly every bargain."})
N("trader_bessa","Ra'Virr","wyrdling","factor",6,color="e0c060",disp=45,gold=600,services=["barter"],sells="general2",greet="Ra'Virr has fine wares at fair prices. Perhaps you seek something special, yes?")
N("brawler_kott","Caius Cosades","dalesman","reaver",8,color="c0c0c0",disp=40,gold=100,services=["training"],trains=["hand_to_hand","unarmored","athletics"],greet="You look like you could use some exercise. I can teach you to fight without steel, for a fair price.")
N("town_guard","Hlaalu Guard","cindermarked","reaver",9,color="6080e0",disp=50,guard=True,generic=True,gear=["steel_longsword","scale_cuirass","iron_helm","ring_shield"],greet="Keep the peace in Hlaalu territory, outlander.")
N("census_watch","Census Watch","dalesman","reaver",6,color="80a0c0",disp=50,guard=True,generic=True,faction="reach_wardens",gear=["iron_longsword","ring_cuirass","buckler"],greet="Market Lane runs inland. Keep to the boards by the landing, especially after dark.")
N("reedbank_clerk","Tavia Cato","dalesman","factor",4,color="b8becc",disp=55,faction="reach_wardens",sex="female",home_radius=0,greet="Tavia Cato, customs clerk. What have you got for my desk?")
N("reedbank_partner","Neria Varro","dalesman","factor",3,color="dda870",disp=50,sex="female",home_radius=0,greet="If you are looking for company, I am waiting for someone.")
N("reedbank_suspect","Hadran Sorel","cindermarked","factor",3,color="c49676",disp=45,sex="male",home_radius=0,greet="Mind the dry crates. I still have to count them.")
N("tradehouse_host","Tradehouse Host","cindermarked","factor",3,color="dfba80",disp=50,generic=True,services=["rest"],greet="Ten gold buys you a dry bed for the night.")
N("townsfolk","commoner","cindermarked","factor",1,generic=True,greet="Wealth beyond measure, outlander.",topics={"rumors":"The roads near Balmora are safer than the Bitter Coast, but tombs, caves, and old ruins are best avoided."})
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
{
 "id":"gulls_rest",
 "name":"Seyda Neen",
 "x":9,
 "y":57,
 "w":40,
 "h":27,
 "ground":"grass",
 "start":[12,24],
 "anchor":[21,1],
 "patches":[{"x":0,"y":0,"w":7,"h":7,"terrain":"swamp","name":"Reedbank"},{"x":0,"y":1,"w":2,"h":5,"terrain":"reeds"},{"x":4,"y":0,"w":2,"h":3,"terrain":"reeds"},{"x":0,"y":11,"w":2,"h":7,"terrain":"water"},{"x":0,"y":18,"w":9,"h":9,"terrain":"sand","name":"Lighthouse Mudflats"},{"x":0,"y":21,"w":1,"h":4,"terrain":"water"},{"x":8,"y":23,"w":7,"h":4,"terrain":"water"},{"x":11,"y":20,"w":3,"h":7,"terrain":"bridge","name":"Customs Landing"},{"x":37,"y":2,"w":3,"h":14,"terrain":"swamp","name":"Saltwood Verge"},{"x":39,"y":3,"w":1,"h":7,"terrain":"tree"},{"x":37,"y":2,"w":2,"h":2,"terrain":"tree"},{"x":7,"y":17,"w":33,"h":1,"terrain":"road","name":"Market Lane"},{"x":16,"y":9,"w":1,"h":8,"terrain":"road"},{"x":7,"y":9,"w":30,"h":1,"terrain":"road"},{"x":21,"y":0,"w":1,"h":9,"terrain":"road","name":"North Causeway"},{"x":24,"y":0,"w":1,"h":4,"terrain":"reeds"},{"x":11,"y":18,"w":3,"h":2,"terrain":"road"},{"x":8,"y":18,"w":1,"h":6,"terrain":"road"},{"x":9,"y":23,"w":2,"h":1,"terrain":"road"},{"x":33,"y":1,"w":4,"h":3,"terrain":"bridge","name":"Strider Landing"}],
 "fixtures":[[11,23,"!","a landing sign pointing toward Customs and Market Lane"],[20,17,"!","a sign pointing north to Addamasartus and inland to Pelagiad"],[34,1,"!","a posted silt strider departure board"],[5,5,"%","the body of a customs collector","reedbank_body"]],
 "residents":[[13,20,"fisher_tull"],[15,17,"census_watch"]],
 "encounters":[[3,4,"reed_skitter"],[38,7,"saltback_beetle"],[1,18,"shore_crab"],[34,25,"marsh_hopper"]],
 "buildings":[
  {"name":"Census and Excise Office","x":14,"y":19,"w":9,"h":6,"door":"n","npcs":["warden_hesk","reedbank_clerk"],"fixtures":[[2,1,"_","a customs counter with sorted landing forms"],[6,3,"&","a shelf of shipping registers"]]},
  {"name":"Arrille's Tradehouse","x":17,"y":10,"w":11,"h":6,"door":"s","npcs":["trader_mirelle","fen_asha","old_brann"],"fixtures":[[3,1,"_","a trade counter with a set of brass scales"],[2,3,"&","a rack of lamp oil and dried herbs"]],"upper":{"name":"Tradehouse loft","stairs":[8,3],"npcs":["tradehouse_host","reedbank_partner"],"fixtures":[[2,1,"=","a row of folded wool blankets"],[5,2,"&","a washstand with a chipped basin"]]}},
  {"name":"Census and Excise Warehouse","x":24,"y":20,"w":8,"h":5,"door":"n","npcs":["reedbank_suspect"],"fixtures":[[1,1,"&","a stack of sealed cargo crates"],[5,3,"&","a rack of empty shipping baskets"]]},
  {"name":"Lighthouse","x":1,"y":20,"w":7,"h":6,"door":"e","npcs":[],"fixtures":[[2,3,"&","a rack of oil cans for the beacon"]],"upper":{"name":"Lighthouse lantern floor","stairs":[4,2],"fixtures":[[2,2,"*","the harbor beacon in its glass housing"],[2,3,"&","a bench of spare lamp fittings"]]}},
  {"name":"Draren Thiralas' House","x":8,"y":4,"w":6,"h":5,"door":"s","npcs":["townsfolk"],"fixtures":[[1,1,"=","a low bed with a rush mat"],[4,2,"_","a table set for supper"]]},
  {"name":"Terurise Girvayne's House","x":15,"y":4,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a neatly rolled bedroll"],[4,2,"&","a shelf of mismatched cooking pots"]]},
  {"name":"Fargoth's House","x":23,"y":4,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a narrow bed with a patched quilt"],[4,2,"_","a worktable with cord and sailcloth"]]},
  {"name":"Vodunius Nuccius' House","x":31,"y":4,"w":6,"h":5,"door":"s","npcs":["townsfolk"],"fixtures":[[1,1,"=","a bed beside a folded travel cloak"],[4,2,"&","a stack of empty travel cases"]]},
  {"name":"Eldafire's House","x":2,"y":7,"w":6,"h":5,"door":"e","npcs":["townsfolk"],"fixtures":[[1,1,"=","a bed with a woven cover"],[3,2,"_","a table covered in dry herbs"]]},
  {"name":"Erene Llenim's Shack","x":2,"y":13,"w":6,"h":5,"door":"e","npcs":[],"fixtures":[[1,1,"=","a reed sleeping mat"],[4,3,"&","a shelf of clay water jugs"]]},
  {"name":"Fine-Mouth's Shack","x":9,"y":11,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a straw bed raised off the floor"],[4,2,"&","a basket of mended nets"]]},
  {"name":"Foryn Gilnith's Shack","x":31,"y":10,"w":6,"h":5,"door":"s","npcs":[],"fixtures":[[1,1,"=","a hammock tied to the beams"],[4,2,"&","a rack of drying fish"]]},
  {"name":"Indrele Rathryon's Shack","x":33,"y":19,"w":6,"h":5,"door":"n","npcs":["townsfolk"],"fixtures":[[1,1,"=","a bedroll on a wooden pallet"],[4,2,"_","a stool and a basket of reeds"]]}
 ]
},
{"id":"harrowmead","name":"Pelagiad","x":58,"y":38,"w":34,"h":20,"buildings":[
 {"name":"Meldor: Armorer","x":2,"y":2,"w":9,"h":6,"door":"s","npcs":["smith_dorga"]},
 {"name":"Fighters Guild","x":13,"y":2,"w":10,"h":6,"door":"s","npcs":["covenant_marshal"]},
 {"name":"Halfway Tavern","x":25,"y":2,"w":8,"h":6,"door":"s","npcs":["innkeep_pol","quiet_sela"]},
 {"name":"Tribunal Temple","x":3,"y":12,"w":10,"h":7,"door":"e","npcs":["tide_priest"],"altar":true},
 {"name":"Drarayne Thelas' House","x":24,"y":13,"w":8,"h":6,"door":"w","npcs":["farmer_wen"]}],
 "outdoor":["town_guard","townsfolk","townsfolk"]},
{"id":"caldwick","name":"Balmora","x":98,"y":10,"w":36,"h":22,"walled":true,"buildings":[
 {"name":"Mages Guild","x":3,"y":3,"w":12,"h":7,"door":"s","npcs":["lantern_magister","enchanter_quill"]},
 {"name":"Hlaalu Council Manor","x":18,"y":3,"w":10,"h":6,"door":"s","npcs":["steward_caul"]},
 {"name":"Fighters Guild Armory","x":3,"y":13,"w":9,"h":6,"door":"e","npcs":["armorer_vesk"]},
 {"name":"Ra'Virr: Trader","x":16,"y":14,"w":8,"h":6,"door":"n","npcs":["trader_bessa"]},
 {"name":"Caius Cosades' House","x":26,"y":13,"w":7,"h":6,"door":"w","npcs":["brawler_kott"]}],
 "outdoor":["town_guard","town_guard","townsfolk","townsfolk"]}]
json.dump(towns,open("towns.json","w"),indent=0)
dungeons=[
{"id":"wreckers_grotto","name":"Addamasartus","type":"cave","x":20,"y":44,"levels":2,"table":"cave_wreckers","boss":"npc:wrecker_chief","relic":"smuggled_silk","min_level":1},
{"id":"sedge_barrow","name":"Andrano Ancestral Tomb","type":"tomb","x":50,"y":66,"levels":2,"table":"tomb","boss":"barrow_king","relic":"barrow_seal","min_level":3},
{"id":"boar_den","name":"Dry Reed Cave","type":"cave","x":70,"y":24,"levels":1,"table":"cave_beasts","boss":"reed_stalker","relic":"amber","min_level":2},
{"id":"undervault_kesh","name":"Arkngthand","type":"ruin","x":108,"y":48,"levels":3,"table":"ruin","boss":"kesh_warden","relic":"resonator","min_level":6},
{"id":"wight_barrow","name":"Samarys Ancestral Tomb","type":"tomb","x":84,"y":14,"levels":2,"table":"tomb","boss":"pale_shade","relic":"tax_ledger","min_level":4},
{"id":"hollow_shrine","name":"Ashurnibibi","type":"shrine","x":126,"y":70,"levels":3,"table":"shrine","boss":"hollow_herald","relic":"hollow_idol","min_level":9}]
json.dump(dungeons,open("dungeons.json","w"),indent=0)
quests=[
{"id":"q_wreckers","giver":"warden_hesk","faction":"reach_wardens","rank":0,"title":"The Addamasartus Smugglers","offer":"The smuggler chief leads the smugglers in Addamasartus, north of Seyda Neen. Kill him and the Legion pays 150 drakes.","type":"kill","target":"wrecker_chief","dungeon":"wreckers_grotto","done":"Their chief is dead? Good. The Bitter Coast is safer for it. Here are your drakes, with the Legion's thanks.","gold":150,"rep":10,"items":["potion_mending_strong"]},
{"id":"q_silk","giver":"warden_hesk","faction":"reach_wardens","rank":1,"title":"Contraband","offer":"The Addamasartus smugglers are moving raw ebony. Bring a sample back as evidence.","type":"fetch","target":"smuggled_silk","dungeon":"wreckers_grotto","done":"Raw ebony, as reported. This will be useful evidence.","gold":120,"rep":10},
{"id":"q_boars","giver":"covenant_marshal","faction":"iron_covenant","rank":0,"title":"Dry Reed Cave","offer":"An alit in Dry Reed Cave is driving kagouti toward Pelagiad. Kill it before more settlers are mauled.","type":"kill","target":"reed_stalker","dungeon":"boar_den","done":"An alit, this close to Pelagiad? Good work. Contract paid.","gold":140,"rep":10},
{"id":"q_kesh","giver":"covenant_marshal","faction":"iron_covenant","rank":1,"title":"The Steam Centurion","offer":"The Mages Guild wants Arkngthand made safer for study. Destroy the Steam Centurion in its lowest hall.","type":"kill","target":"kesh_warden","dungeon":"undervault_kesh","done":"The Steam Centurion is scrap? Excellent. The Fighters Guild honors completed contracts.","gold":600,"rep":20,"items":["steel_greatsword"]},
{"id":"q_ledger","giver":"quiet_sela","faction":"quiet_hand","rank":0,"title":"The Census Ledger","offer":"A Census and Excise ledger was hidden in Samarys Ancestral Tomb. The Guild wants it before House Hlaalu does.","type":"fetch","target":"tax_ledger","dungeon":"wight_barrow","done":"Excellent. Names, assessments, bribes—this ledger is worth more than gold to the Guild.","gold":200,"rep":10,"items":["lockpick_fine"]},
{"id":"q_seal","giver":"tide_priest","faction":"tide_shrine","rank":0,"title":"The Andrano Ancestor","offer":"Othrelas, an ancestral guardian, has become restless in Andrano Ancestral Tomb. Lay him to rest and recover the family seal.","type":"fetch","target":"barrow_seal","dungeon":"sedge_barrow","done":"The ancestors receive him. You have served the Temple well.","gold":250,"rep":15,"items":["scroll_purge","potion_mending_strong"]},
{"id":"q_resonator","giver":"lantern_magister","faction":"lanternwrights","rank":0,"title":"The Dwemer Puzzle Box","offer":"Deep in Arkngthand lies a Dwemer puzzle box. Recover it intact for the Mages Guild.","type":"fetch","target":"resonator","dungeon":"undervault_kesh","done":"Intact! A genuine Dwemer puzzle box. This will occupy our scholars for months.","gold":500,"rep":20,"items":["soulgem_greater","ring_silver"]},
{"id":"q_idol","giver":"steward_caul","faction":"house_morvane","rank":0,"title":"The Ashurnibibi Idol","offer":"Daedra worshippers at Ashurnibibi hold an idol House Hlaalu wants quietly removed. Bring it to me.","type":"fetch","target":"hollow_idol","dungeon":"hollow_shrine","done":"House Hlaalu is in your debt. We pay our debts.","gold":1200,"rep":25,"items":["ring_warding"]},
{"id":"q_herald","giver":"tide_priest","faction":"tide_shrine","rank":1,"title":"A Golden Saint","offer":"The cult at Ashurnibibi has summoned a Golden Saint. Banish it before more pilgrims disappear.","type":"kill","target":"hollow_herald","dungeon":"hollow_shrine","done":"The road is safer, and the Temple remembers your service. Go with ALMSIVI.","gold":1000,"rep":30,"items":["embertongue"]}]
json.dump(quests,open("quests.json","w"),indent=0)
tables={
"loot":{
 "reed_skitter":[["gullwort",45,1,1]],"saltback_beetle":[["saltback_shell",65,1,1]],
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
 "cave_wreckers":[["mud_rat",0],["shore_crab",0],["npc:wrecker",0],["npc:wrecker_bow",0],["npc:wrecker_bruiser",1]],
 "cave_beasts":[["mud_rat",0],["marsh_hound",0],["ash_boar",0],["bog_strider",0]],
 "tomb":[["mud_rat",0],["bone_thrall",0],["bone_thrall",0],["pale_shade",1],["barrow_guard",1]],
 "ruin":[["brass_scuttler",0],["brass_scuttler",0],["marsh_wisp",0],["brass_sentinel",1],["npc:hedge_witch",1]],
 "shrine":[["ember_imp",0],["npc:hollow_cultist",0],["hollow_knight",1],["hollow_seer",1]]},
"wild":{
 "sand":["shore_crab","shore_crab","mud_rat"],"swamp":["marsh_hopper","bog_strider","mud_rat","marsh_wisp","marsh_hound"],
 "grass":["mud_rat","marsh_hound","marsh_hopper","ash_boar"],"ash":["ash_boar","reed_stalker","ember_imp","marsh_hound"]},
"flora":{"swamp":["marsh_lily","sedge_root","saltcap"],"grass":["gullwort","sedge_root"],"sand":["gullwort"],"ash":["ashmoss","emberbloom"],"cave":["glowcap","saltcap"]},
"shops":{
 "general":["bread:8","torch:5","lockpick_crude:3","probe_crude:2","iron_dagger","iron_shortsword","hand_axe","club","iron_spear","shortbow","arrow_iron:60","leather_cuirass","leather_boots","leather_helm","buckler","potion_mending:3","potion_vigor:3","hammer_apprentice:2","mortar_apprentice","robe_common"],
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
