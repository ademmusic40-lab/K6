UBSchool = {
 coords = vec3(-267.8,-958.4,31.2),
 order = {'AM','A','B','C','CE','D','F','BOAT','FLIGHT','HELI'},
 categories = {
 AM={column='cat_am',level=0,price=100,label='Mopedi i skuteri'},
 A={column='cat_a',level=1,price=250,label='Motocikli'},
 B={column='cat_b',level=0,price=350,label='Automobili i manji kombiji'},
 C={column='cat_c',level=1,price=550,label='Kamioni',requires='B'},
 CE={column='cat_ce',level=12,price=850,label='Kamioni s prikolicom',requires='C'},
 D={column='cat_d',level=8,price=750,label='Autobusi',requires='B'},
 F={column='cat_f',level=0,price=150,label='Traktori'},
 BOAT={column='boat',level=5,price=700,label='Plovila'},
 FLIGHT={column='flight',level=17,price=1200,label='Avioni'},
 HELI={column='heli',level=17,price=1500,label='Helikopteri'}
 },
 policy={privateDrivingWithoutLicense=true,theoryRequired=true,practicalRequired=true,pointsDecayPaydays=10,suspensionPaydays=10,suspensionThreshold=12,practicalRetake=true,physicalDocuments=true,documentTheft=false,weaponMinLevel=10}
}
UBSchool.registration = { enabled=true, cooldown=600, instructor='s_m_m_autoshop_01', heading=180.0 }
