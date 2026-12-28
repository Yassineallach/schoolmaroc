class_name Story
## The Borrowed Light: why the windows are empty, told in short notes. It never opens on top of a pane.
##
## Save.told counts the parts that were shown: the letter, the line about the ground, then a note for each great
## window. The note of the last island comes after the ending.

const TITLE := "To the glazier"
const LETTER: Array[String] = [
	"We have forty windows and no glass. Please don't ask us how it happened.",
	"Bring your tools. We'll send the balloon.",
]
const GROUND := "You look for broken glass on the ground. There isn't any."
const FIRST_NOTE := 2  # parts before the note of the first island

## One line as a chapter opens. The first chapter begins with the letter.
const CHAPTERS: Array[String] = [
	"",
	"A ferry used to run between these islands. Ask where it is now, and people look at the clouds.",
	"In the Old Town, every street took down its own window. Nobody told them to.",
	"Beyond the town the lanterns lead out into the wild, one on every rock.",
	"On the Winter Shelf it is still that winter. The snow never left, and nor did the lanterns.",
	"There are small lights everywhere, and none of them says home. It will take one great one.",
]
const NOTES: Array[String] = [
	"The dog has his patch of sun back. He'd been lying in the same spot all this time, waiting.",
	"We gave the red first. Red carries furthest. I've said too much, so please take some roses.",
	"From the lookout you can count nine islands. That winter we couldn't see our own gate.",
	"Both towers say they took their glass down first. We've agreed to call it a draw.",
	"My notes from that night: cloud, cloud, cloud. At four in the morning, a bell, very far out. Then cloud.",
	"We ring at dusk, and then we listen. Visitors think it's a prayer. We're waiting for a bell to ring back.",

	"The ferry left from this quay. We still coil its rope every evening, so that it's ready.",
	"My sister Nell took the ferry to sell mittens. I've knitted forty more pairs since. Her hands are always cold.",
	"The toadstools here glow a little by themselves. We gave our window all the same.",
	"All three mills stopped at once that night. No wind at all. That's when cloud is thickest.",
	"We lit a fire in the stone ring. The next island told us later what they saw of it. Nothing.",
	"We keep back a row of apples for them every year, and every year we bake them into pies for whoever is here. Today that's you.",
	"Garden glass is thin, but ours was green, and somebody said that green shows through snow.",

	"A lantern needs a hoop. We made six hundred in two days, and nobody asked what we'd charge.",
	"For a week the market sold nothing but lamp oil, and it didn't sell that either. We gave it away.",
	"We left every door in the yard unlocked, in case they came home at night. They're still unlocked.",
	"Taking out a window is quick. Then you have a hole. We could have bricked it up in a morning. We never did.",
	"Forty windows make three thousand lanterns. This street made the candles for all of them.",
	"We put a mirror behind each lantern, so that one light would look like two. Now I wonder if that helped.",
	"We kept the carousel turning all that night, for the music. In case they could hear, if they couldn't see.",

	"The herons came back before the light did. We took it for a good sign. We needed one.",
	"Every stone here had a lantern on its head. It's the only time they've ever looked alike.",
	"Two of us keep watch each night and write down what we see. It's a very short book.",
	"The river took our lanterns, all lit, one behind the other. We stood and watched. Then we made more.",
	"Marsh lights wander about and lead people wrong. We asked ours to stop, that winter. I think they tried.",
	"Here's the count, in the ferryman's own hand. Seventy-six aboard, himself included. Before a journey, people scratch their name into the lead of a window. Have you been finding them?",
	"The old ones sleep under this hill. We asked if the ferry had come by. They said no. It's the best news we've had.",

	"Those two pines haven't agreed on anything in a hundred years. That night, both held up a lantern.",
	"The lanterns freeze to their hooks here. We warm them in our hands, one by one, and fill them up again.",
	"There's soup on the stove for seventy-six. We make it fresh every Friday. On Saturdays, all of us here eat a lot of soup.",
	"Look up. Some of those stars are ours. We've never let one go out.",
	"One ship went out to look for them and got as far as the ice. The crew walked home and asked for more lanterns.",
	"We counted the lights from the top of the slide. Three thousand and nine. Then the youngest asked which one was home.",

	"All glass begins as sand. Take as much as you like. We've been saving it for someone who'd know what to do with it.",
	"Did you wonder where your glass came from? Every time you lit a window, that island sent its lanterns back to us to melt. You've been using them all along.",
	"There's a rule about names in lead. You scratch yours when you leave, and you rub it out yourself when you're back. We haven't touched one.",
	"The last window was drawn the week the ferry was lost. It's the biggest anyone has drawn here. Nobody dared to cut it.",
	"I expect the Rose Garden told you that red carries furthest. They tell everyone. We've kept all our red for the last one.",
	"The scaffold is yours. Mind the third ladder. When you light it, don't look at the window. Look at the cloud.",
	"Kettle Ridge reports seventy-six bowls of soup, and not a drop left.",
]
## Who was on the ferry, by island. Each hidden pane has one of the names in its lead.
const NAMES: Array[Array] = [
	["Posy Latch"], ["Briar Thornby"], ["Hob Palister", "Edda Stake"], ["Osric Twain"], ["Selma Dusk"], ["Bram Tollman", "Agnes Quire"],
	["Finn Minnow", "Dory Nettle"], ["Nell Tuckett", "Wilf Bobbin"], ["Moss Underhay", "Greta Crook"], ["Gale Fenner", "Tobias Vane"],
	["Runa Ring", "Ivar Stennis"], ["Perry Mabbott", "Quince Mabbott"], ["Jenny Wrenfield", "Basil Hedger"],
	["Stave Hooper", "Hilda Hooper"], ["Marta Slate", "Penn Weigh"], ["Corwin Tumbler", "Ida Latchkey"], ["Nils Arkwell", "Petra Quoin"],
	["Wick Tallow", "Lucia Tallow"], ["Hannah Otto", "Otto Hannah"], ["Jolly Motley", "Coco Barker"],
	["Erne Heron", "Isla Heron"], ["Odd Haldane", "Una Cairn"], ["Reed Fenwick", "Marsha Fenwick"], ["Rill Miller", "Eddy Sluys"],
	["Lonan Marsh", "Tilly Marsh"], ["Tam Ferrier, ferryman", "Penny Ferrier"], ["Gwen Hollow", "Dell Hollow"],
	["Piers Needle", "Signe Halvard"], ["Ilse Rime", "Jory Rime"], ["Barley Kettleby", "Dot Kettleby"], ["Astra Vesper", "Noor Vesper"],
	["Skar Halloran", "Birgit Floe"], ["Tinsel May", "Bo Winterly"],
	["Sandor Dunn", "Amal Sahra"], ["Blaise Vetrari", "Vida Vetrari"], ["Plum Leadley", "Hugo Leadley"], ["Quilla Vellum", "Arlo Draft"],
	["Ruby Ashdown", "Cinder Ashdown"], ["Levi Plank", "Maud Scaffley"], ["Gloria Nave", "A baby, not named yet"],
]
const ENDING: Array[String] = [
	"The last window lights. For a while there is only the window, and the cloud.",
	"Then a bell. Not one of ours.",
	"\"We saw lights everywhere,\" says the ferryman. \"Small ones, all round us. We couldn't tell which was home.\" He looks up at the window. \"Then we saw that.\"",
	"Seventy-six people step off the boat.",
	"One of them asks how long they were gone. Nobody tells them until after supper.",
]
const ABOARD := 76
const LABELS: Array[String] = ["Letters", "No letters yet.", "Names in the lead", "Scratched into the lead", "Watch the ferry come home"]


## Great windows that shine, from the first island on.
static func reached() -> int:
	var n := Levels.open_count() - 1
	return n + 1 if n == NOTES.size() - 1 and Levels.stage(n) > 0 else n


## The notes that wait to be read, as pages of a title, a text and what Save.told becomes. The last note waits for the ending.
static func due() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if Save.told == FIRST_NOTE - 1:
		out.append({"title": "", "text": GROUND, "told": FIRST_NOTE})
	for i in range(maxi(0, Save.told - FIRST_NOTE), mini(reached(), NOTES.size() - 1)):
		out.append(note(i).merged({"told": FIRST_NOTE + i + 1}))
		var c := Isles.chapter(i + 1)
		if Isles.CHAPTERS[c].from == i + 1:
			out.append({"title": Isles.CHAPTERS[c].name, "text": CHAPTERS[c], "told": FIRST_NOTE + i + 1})
	return out


static func note(i: int) -> Dictionary:
	return {"title": Isles.LIST[i].name, "text": NOTES[i]}


## Whether the ferry may come home. Every note before it has been read by then.
static func ends() -> bool:
	return reached() == NOTES.size() and Save.told == FIRST_NOTE + NOTES.size() - 1


static func ended() -> bool:
	return Save.told >= FIRST_NOTE + NOTES.size()


## The name in the lead of a hidden pane, or nothing for any other.
static func name_in(id: String) -> String:
	if not Levels.panes.has(id) or not Levels.panes[id].hidden:
		return ""
	var i: int = Levels.panes[id].island
	return NAMES[i][Levels.hidden_ids(i).find(id)]


## Everybody on the ferry as [name, whether it was found].
static func names() -> Array:
	var out := []
	for i in NAMES.size():
		for id in Levels.hidden_ids(i):
			out.append([name_in(id), Save.is_solved(id)])
	return out


## Every sentence of the story, for the lists of the translations.
static func texts() -> Array[String]:
	var out: Array[String] = [TITLE, GROUND]
	out.append_array(LETTER)
	out.append_array(CHAPTERS.slice(1))
	out.append_array(NOTES)
	out.append_array(ENDING)
	for pair in NAMES:
		out.append_array(pair)
	out.append_array(LABELS)
	return out
