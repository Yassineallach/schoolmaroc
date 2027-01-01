"""The tunes of Boxwards, one for each world and a few for the places between.

A tune is written in steps of its scale: 0 is the home note, 7 the same note an octave up.
After a step: ' half a beat, " a quarter, nothing one beat, . one and a half, - two, -- three,
--- four. r is a rest and | a bar line. Chords are the steps they stand on, one to a bar.

`form` is the order of eight-bar parts. The letters say who plays: p pad, a arpeggio, b bass,
m melody, h second voice, d drums, s light drums. A capital B in front takes the second tune.

`up` lifts the melody by so many steps.

`idea` ties the tune to what the world teaches; music.py says how each one is done."""

MAJOR = [0, 2, 4, 5, 7, 9, 11]
LYDIAN = [0, 2, 4, 6, 7, 9, 11]
MIXO = [0, 2, 4, 5, 7, 9, 10]
DORIAN = [0, 2, 3, 5, 7, 9, 10]
MINOR = [0, 2, 3, 5, 7, 8, 10]

SCORE = {
    "map": dict(
        bpm=92, key=67, scale=MAJOR, lead="marimba", arp="kalimba", second="ocarina", idea="",
        chords=["0 5 3 4", "3 0 1 4"], arpeggio="0 2 4 2 6 4 2 4",
        tune=["4' 4' 2 4 5 | 7- 4- | 5' 5' 3 5 7 | 6. 5' 4-", "7. 5' 3 5 | 4- 2- | 1' 2' 3 5 3 | 4--- "],
        drums={"kick": "x.......x.......", "shaker": "..x...x...x...x.", "block": "......x.......x."},
        form="pa pam pabms Bpabms pabmhd Bpabmhd pab pabms"),
    "push": dict(
        bpm=104, key=60, scale=MAJOR, up=7, lead="marimba", arp="pluck", second="kalimba", idea="",
        chords=["0 3 0 4", "5 3 1 4"], arpeggio="0 4 2 4 0 4 2 4",
        tune=["7 4' 4' 5 4 | 3 5- r | 7 4' 4' 2 4 | 1' 2' 1 4- ", "5' 5' 7 9 7 | 5 3- r | 1' 1' 3 5 8 | 6 4- r"],
        drums={"kick": "x.......x.......", "block": "....x..x....x...", "shaker": "x.x.x.x.x.x.x.x."},
        form="pab abms pabmd Bpabmd pabs pabmhd Bpabmhd pabmd ab"),
    "enter": dict(
        bpm=84, key=65, scale=LYDIAN, lead="musicbox", arp="felt", second="marimba", idea="nest",
        chords=["0 1 5 4", "2 5 1 4"], arpeggio="0 2 4 5 4 2",
        tune=["4 6' 7' 9- | 8 5' 6' 8- | 7 9' 7' 5- | 6 4--", "2' 4' 6 9 6 | 5- 7- | 8' 7' 5 3 5 | 4---"],
        drums={"kick": "x...............", "shaker": "....x.......x...", "tick": "x...x...x...x..."},
        form="pa pam pabmh Bpabmhs pabmhs pab Bpabmh pam"),
    "carry": dict(
        bpm=112, key=62, scale=MIXO, up=7, lead="pluck", arp="marimba", second="ocarina", idea="",
        chords=["0 6 3 0", "4 3 6 0"], arpeggio="0 2 4 7 4 2 4 2",
        tune=["4' 5' 4' 2' 0 2 | 1' 3' 6 5 3 | 5' 7' 5' 3' 5- | 4 2 0 r", "4. 6' 8 6 | 5' 7' 5 3- | 6' 8' 10 8 6 | 7- r-"],
        drums={"kick": "x.....x.x.......", "brush": "....x.......x...", "shaker": "x.xxx.xxx.xxx.xx"},
        form="ab abms pabmd Bpabmd pabmd pas Bpabmhd pabmhd ab"),
    "doors": dict(
        bpm=98, key=58, scale=DORIAN, up=7, lead="reed", arp="felt", second="marimba", idea="aside",
        chords=["0 3 0 6", "2 6 3 0"], arpeggio="0 4 7 4",
        tune=["7. 6' 4- | 5 7 8- | 7' 6' 4 2 4 | 6-- r", "9- 8 6 | 8. 6' 5- | 3 5 7 9 | 7---"],
        drums={"kick": "x.........x.....", "tom": "......x.......x.", "brush": "........x......."},
        form="pb pbam pbamd Bpbamd pbad pbamhd Bpbamhd pbam"),
    "itself": dict(
        bpm=132, beats=3, key=64, scale=MINOR, lead="musicbox", arp="pluck", second="felt", idea="speeds",
        chords=["0 5 3 4", "2 6 5 4"], arpeggio="0 2 4 2 4 2",
        tune=["4 7 4 | 5 7 5 | 3 5 3 | 4-- ", "9 7 4 | 8 6 3 | 7 5 2 | 4- 6"],
        drums={"kick": "x...........", "block": "....x...x...", "shaker": "..x...x...x."},
        form="pa pam pabmh pabmhs Bpabmhs pab pabmhd Bpabmhd pabmh Bpabmhd pabmd pam"),
    "eat": dict(
        bpm=108, swing=0.16, key=64, scale=DORIAN, lead="clav", arp="marimba", second="reed", idea="swallow",
        chords=["0 0 3 0", "6 3 6 4"], arpeggio="0 7 4 7 2 7 4 7",
        tune=["0' 2' 4 r 6' 7' | 4' 2' 0 r- | 3' 5' 7 r 8' 7' | 5' 4' 2 0- ", "6. 8' 10 r | 9' 7' 5 r- | 6' 8' 6 3' 5' 6 | 4-- r"],
        drums={"kick": "x..x......x.....", "brush": "....x.......x...", "hat": "x.x.x.x.x.x.x.xx", "block": ".......x........"},
        form="bs bds pbamd pbamd Bpbamd bds pbamhd Bpbamhd pbamhd bd"),
    "endless_in": dict(
        bpm=63, key=61, scale=MINOR, lead="glass", arp="felt", second="ocarina", idea="falling",
        chords=["0 5 3 4", "5 2 3 0"], arpeggio="9 7 4 2",
        tune=["9- 7- | 7- 5- | 5- 3- | 4---", "7-- 6 | 6-- 4 | 5-- 3 | 2---"],
        drums={}, form="p pa pam Bpabm pabmh Bpam"),
    "endless_out": dict(
        bpm=66, key=64, scale=LYDIAN, lead="glass", arp="musicbox", second="ocarina", idea="rising",
        chords=["0 1 5 1", "3 4 5 1"], arpeggio="0 2 4 6 8 9 11 9",
        tune=["0- 4- | 1- 5- | 2- 7- | 8---", "5- 7- | 6- 8- | 7- 9- | 11---"],
        drums={}, form="p pa pam Bpabm pabmh Bpabmh pa"),
    "next_door": dict(
        bpm=106, key=69, scale=MAJOR, lead="marimba", arp="felt", second="kalimba", idea="doors",
        chords=["0 4 5 3", "3 4 0 5"], arpeggio="0 2 4 7 4 2 4 2",
        tune=["4' 2' 4' 2' 7 4 | 6' 4' 6' 4' 8 6 | 7' 5' 7' 5' 9 7 | 5' 3' 5 3- ", "7. 5' 3 5 | 8. 6' 4 6 | 9' 7' 4 2 4 | 5--- "],
        drums={"kick": "x.......x.x.....", "tick": "..x...x...x...x.", "block": "....x.......x..."},
        form="a abm pabms pabmd Bpabmd pabs pabmhd Bpabmhd pabm"),
    "mirror": dict(
        bpm=88, key=62, scale=DORIAN, lead="felt", arp="musicbox", second="felt", idea="mirror",
        chords=["0 3 6 0", "5 6 3 4"], arpeggio="0 2 4 7 4 2",
        tune=["4 5' 4' 2 0 | 3 5 7- | 8 6' 5' 3 1 | 4--- ", "7 9' 7' 5- | 8 6' 5' 3- | 5' 7' 5 3 2 | 1-- r"],
        drums={"kick": "x.......x.......", "tick": "x..x..x..x..x..x", "brush": "........x......."},
        form="pa pamh pabmh pabmhs Bpabmhs pab Bpabmhd pabmhd pamh"),
    "company": dict(
        bpm=110, swing=0.08, key=70, scale=MAJOR, lead="ocarina", arp="pluck", second="reed", idea="round",
        chords=["0 0 4 4", "3 3 0 4"], arpeggio="0 2 4 2 4 2 4 6",
        tune=["0 2 4 2 | 4' 5' 4 2- | 4 6 8 6 | 4' 3' 1 4- ", "5' 5' 3 5 7 | 7 5 3- | 4' 4' 2 4 7 | 6 4--"],
        drums={"kick": "x.......x.......", "clap": "....x.......x...", "shaker": "x.x.x.x.x.x.x.xx"},
        form="ab abm abmhs pabmhd Bpabmd pabmhd Bpabmhd abmh ab"),
    "eyes": dict(
        bpm=96, key=66, scale=MINOR, lead="reed", arp="kalimba", second="marimba", idea="handover",
        chords=["0 5 2 6", "3 0 5 6"], arpeggio="0 4 2 4 7 4 2 4",
        tune=["4. 3' 2 0 | 2' 4' 5- r | 6. 5' 4 2 | 3' 1' 6- r", "5- 7 8 | 7. 4' 2- | 5' 7' 9 7 5 | 6--- "],
        drums={"kick": "x.....x.........", "tick": "..x.x...x.x...x.", "brush": "............x..."},
        form="pa pam pabms pabmd Bpabmd pab pabmhd Bpabmhd pam"),
    "deep_sky": dict(
        bpm=58, key=59, scale=LYDIAN, lead="ocarina", arp="glass", second="glass", idea="both",
        chords=["0 4 1 5", "2 1 5 4"], arpeggio="0 4 7 9 11 9",
        tune=["4--- | 6- 8- | 8-- 5 | 7---", "9- 6- | 8--- | 7- 5- | 4---"],
        drums={}, form="p pa pam Bpabm pabmh Bpam"),
    "together": dict(
        bpm=122, key=67, scale=MIXO, lead="marimba", arp="pluck", second="ocarina", idea="",
        chords=["0 6 3 0", "3 0 6 4"], arpeggio="0 2 4 2 7 2 4 2",
        tune=["7' 7' 4 5' 6' 7 | 8' 8' 6 3- | 5' 7' 10 9' 8' 7 | 7. 4' 2- ", "10' 9' 7 5 7 | 9- 7 4 | 8' 6' 3 6 8 | 8-- r"],
        drums={"kick": "x...x...x...x...", "clap": "....x.......x...", "shaker": "x.xxx.xxx.xxx.xx", "block": "..x..x....x..x.."},
        form="abs abmd pabmd Bpabmd pabmhd pas abmd Bpabmhd pabmhd pabmhd abs"),
    "house_rules": dict(
        bpm=138, beats=3.5, key=62, scale=MAJOR, lead="clav", arp="marimba", second="kalimba", idea="",
        chords=["0 3 5 4", "1 4 0 5"], arpeggio="0 2 4 2 4 7 4",
        tune=["4 2 4' 5 | 5 3 5' 7 | 7 5 4' 2 | 4. 1- ", "8 5 3' 5 | 6 4 6' 8 | 9 7 4' 2 | 5--  r'"],
        drums={"kick": "x...x...x.....", "tick": "..x...x...x.x.", "block": "............x."},
        form="ab abms pabmd Bpabmd pabmd pabs Bpabmhd pabmhd abm Bpabmhd pabmd ab"),
    "appendix": dict(
        bpm=94, swing=0.1, key=60, scale=MAJOR, up=7, lead="kalimba", arp="felt", second="reed", idea="scraps",
        chords=["0 5 1 4", "3 4 2 5"], arpeggio="0 4 2 6 4 2 4 2",
        tune=["4 2 4 7 | 5-- r | 3 1 3 5 | 4-- r", "7 5 3 5 | 6-- r | 8 6 4 2 | 5-- r"],
        drums={"kick": "x.......x.......", "tick": "....x..x....x..x", "shaker": "..x...x...x...x."},
        form="pa pam pabms Bpabms pabmd pab Bpabmhd pabmhd pam"),
    "trays": dict(
        bpm=88, key=65, scale=MAJOR, up=7, lead="marimba", arp="pluck", second="ocarina", idea="spill",
        chords=["0 5 3 4", "3 4 2 5"], arpeggio="0 4 7 9 7 4",
        tune=["4. 2' 4 7 | 5- 3' 2' 0 | 3 5 7. 5' | 6-- r", "7. 5' 3 5 | 8- 6' 4' 6 | 4 6 9 6 | 7- 5-"],
        drums={"kick": "x.........x.....", "brush": "....x.......x...", "shaker": "..x...x...x...x."},
        form="pab pabm pabmh pabmhd Bpabmhd pam Bpabmhd pabmhd pab"),
    "swap": dict(
        bpm=102, swing=0.12, key=68, scale=MIXO, lead="kalimba", arp="felt", second="clav", idea="trade",
        chords=["0 1 3 0", "5 4 3 0"], arpeggio="0 4 2 7 4 2",
        tune=["0' 2' 4' 7' 6. 4' | 5 3 1- | 4' 5' 4' 2' 3. 1' | 0-- r", "9. 7' 8' 6' 7 | 4- 6- | 5' 7' 5' 3' 4 2 | 1' 2' 4' 6' 7-"],
        drums={"kick": "x.....x...x.....", "brush": "....x.......x...", "block": "..x..x....x..x.."},
        form="pa pabm pabmh pabmhd Bpabmhd pam Bpabmhd pabmhd pab"),
    "twins": dict(
        bpm=116, key=63, scale=MAJOR, up=7, lead="kalimba", arp="marimba", second="pluck", idea="twins",
        chords=["0 3 5 4", "1 4 2 5"], arpeggio="0 0 4 4 2 2 4 4",
        tune=["4' 4' 2' 2' 4 r | 5' 5' 3' 3' 5 r | 7' 7' 5' 5' 2' 2' 4 | 4- 1 r", "8 8 5 3 | 6' 6' 4' 4' 1- | 9' 9' 6' 6' 4 2 | 5-- r"],
        drums={"kick": "x.......x.......", "clap": "....xx......xx..", "shaker": "x.x.x.x.x.x.x.x."},
        form="ab abm pabms pabmd Bpabmd pabmhd pab Bpabmhd pabmhd abm"),
    "round": dict(
        bpm=144, beats=3, key=67, scale=DORIAN, lead="ocarina", arp="kalimba", second="musicbox", idea="back",
        chords=["0 3 6 0", "2 5 3 4"], arpeggio="0 2 4 7 4 2",
        tune=["0 2 4 | 7 5 3 | 6 8 6 | 4-- ", "9 7 6 | 5 7 9 | 7. 6' 5 | 4- 1"],
        drums={"kick": "x...........", "brush": "....x...x...", "tick": "x.x.x.x.x.x."},
        form="pa pam pabmh pabmhs Bpabmhs pabmhd pab Bpabmhd pabmhd Bpabmhd pabmh pam"),
    "lost": dict(
        bpm=72, key=57, scale=MINOR, up=7, lead="felt", arp="glass", second="reed", idea="lost",
        chords=["0 6 5 2", "3 0 5 4"], arpeggio="0 4 7 9 7 4",
        tune=["7 6' 7' 4- | 8 6 3- | 7' 9' 7' 5' 2- | 4--- ", "10. 9' 7 5 | 7- 4- | 5' 7' 9 7- | 6---"],
        drums={"tick": "x...........x...", "shaker": "....x.......x..."},
        form="pa pam pabm Bpabms pabmhs pab Bpabmhs pam"),
    "open": dict(
        bpm=126, beats=5, key=65, scale=MAJOR, lead="pluck", arp="felt", second="ocarina", idea="",
        chords=["0 4 3 0", "5 3 1 4"], arpeggio="0 2 4 7 9 7 4 2 4 2",
        tune=["4 7- 5 4 | 6 8- 6 4 | 5 7- 3 5 | 4--- r", "9- 7 5 7 | 7- 5 3 5 | 8 5 3 1- | 4--- r"],
        drums={"kick": "x.....x.....x.......", "tick": "..x...x...x...x...x.", "brush": "........x.......x..."},
        form="pa pam pabms pabmd Bpabmd pabs pabmhd Bpabmhd pabmd pam"),
    "long": dict(
        bpm=132, beats=6, key=60, scale=MIXO, up=7, lead="reed", arp="pluck", second="kalimba", idea="stretch",
        chords=["0 6 3 0", "4 3 6 0"], arpeggio="0 4 7 4 2 4 7 4 2 4 7 4",
        tune=["0- 4 5 4- | 3-- 6 5 3 | 5- 7 8 7- | 4--- r-", "8- 6 4 6- | 7-- 5 3 5 | 8- 10 8 6- | 7--- r-"],
        drums={"kick": "x...........x...........", "brush": "........x...........x...", "shaker": "x...x.x.x...x...x.x.x..."},
        form="ab pabm pabmh pabmd Bpabmd pabs pabmhd Bpabmhd pabm"),
    "small": dict(
        bpm=128, swing=0.06, key=69, scale=MAJOR, lead="musicbox", arp="marimba", second="kalimba", idea="tiny",
        chords=["0 5 3 4", "0 2 3 1"], arpeggio="0 4 2 4 0 4 2 4",
        tune=["4' r' 4' r' 2' 4' 7' r' | 5' r' 5' r' 4' 2' 0 | 3' r' 5' r' 7' 5' 3 | 4- r-", "7' 4' 2' 4' 7 r | 6' 4' 2' 4' 6 r | 5' 7' 5' 3' 5 7 | 3- r-"],
        drums={"tick": "x.x.x.x.x.x.x.x.", "block": "......x.......x.", "kick": "x.......x......."},
        form="a am abms abmd Babmd abs pabmhd Bpabmhd abmhs Bpabmhd am"),
    "walls": dict(
        bpm=90, key=55, scale=DORIAN, up=7, lead="clav", arp="felt", second="marimba", idea="stubborn",
        chords=["0 0 3 4", "5 6 3 4"], arpeggio="0 4 0 7 0 4",
        tune=["4' 4' 4 4' 4' 4 | 4' 4' 4 6 7 | 5' 5' 5 5' 3' 5 | 4-- r", "7' 7' 7 9' 7' 5 | 8' 8' 8 6 4 | 7' 7' 5 3' 3' 5 | 6-- r"],
        drums={"kick": "x..x....x..x....", "tom": "......x.......xx", "clap": "....x.......x...", "block": "..........x....."},
        form="bs bds pabmd pabmd Bpabmd bds pabmhd Bpabmhd pabmhd"),
    "nuts": dict(
        bpm=120, beats=3.5, key=64, scale=MINOR, lead="kalimba", arp="clav", second="reed", idea="back",
        chords=["0 5 6 4", "3 2 5 6"], arpeggio="0 4 2 7 4 2 4",
        tune=["7 4 5' 6 | 5 3 2' 0 | 6 8 7' 6 | 4. 2- ", "10 7 5' 7 | 9 6 4' 6 | 7 5 3' 5 | 6-- r'"],
        drums={"kick": "x.....x...x...", "tick": "x.x.x.x.x.x.x.", "brush": "....x.......x."},
        form="pa pabm pabms pabmd Bpabmd pab pabmhd Bpabmhd pabms Bpabmhd pabmhd pam"),
    "pause": dict(
        bpm=60, key=67, scale=MAJOR, lead="felt", arp="felt", second="ocarina", idea="",
        chords=["0 3 5 3", "3 5 1 4"], arpeggio="0 4 7 4",
        tune=["4- 7- | r 5-- | 4- 2- | r 3--", "7- 5- | r 4-- | 3- 5- | 4--- "],
        drums={}, form="pa pam Bpam pab"),
    "void": dict(
        bpm=48, key=62, scale=[0, 2, 4, 6, 7, 9, 11], lead="glass", arp="glass", second="glass", idea="both",
        chords=["0 1 0 1", "4 1 4 1"], arpeggio="0 4 8 11",
        tune=["r- 8- | r--- | 11- r- | r---", "r- 9- | r--- | 7- r- | r---"],
        drums={}, form="p pa Bpam pam"),
    "gallery": dict(
        bpm=80, swing=0.08, key=66, scale=LYDIAN, lead="clav", arp="felt", second="musicbox", idea="handover",
        chords=["0 1 5 3", "3 1 4 2"], arpeggio="0 4 7 4 6 4 2 4",
        tune=["7 4' 5' 6- | 8 5' 6' 4- | 9 7' 5' 4 2 | 3-- r", "5' 7' 9 8- | 6' 8' 10 8- | 11 9' 7' 6 4 | 4--- "],
        drums={"tick": "x.....x...x.....", "brush": "........x.......", "kick": "x..............."},
        form="pa pam pabmh pabms Bpabms pam Bpabmhs pabmh"),
    "ending": dict(
        bpm=76, key=67, scale=MAJOR, lead="musicbox", arp="kalimba", second="ocarina", idea="scraps",
        chords=["0 4 5 3", "1 4 2 5"], arpeggio="0 2 4 7 9 7 4 2",
        tune=["7- 4- | 8 7 4- | 9- 7 5 | 5--- ", "8. 7' 5- | 8 9 11- | 9. 7' 6 4 | 7--- "],
        drums={"shaker": "....x.......x...", "kick": "x.......x......."},
        form="p pa pam pabm pabmh Bpabmh pabmhs Bpabmhs pam"),
    "workshop": dict(
        bpm=100, swing=0.1, key=62, scale=MAJOR, up=7, lead="pluck", arp="marimba", second="kalimba", idea="",
        chords=["0 3 1 4", "5 1 3 4"], arpeggio="0 2 4 2 7 4 2 4",
        tune=["2' 2' 4 r 5' 4' | 5 3- r | 3' 3' 5 r 6' 5' | 4-- r", "7 5' 4' 2 0 | 3 1' 3' 5- | 7 5' 7' 8 5 | 4-- r"],
        drums={"block": "x..x..x...x.x...", "tick": "....x.......x..x", "kick": "x.......x......."},
        form="ab abm pabms pabmd Bpabms ab pabmhd Bpabmhd abms"),
}
