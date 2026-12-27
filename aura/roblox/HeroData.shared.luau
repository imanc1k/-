-- The ten heroes: names, colours, prices and the numbers of their powers. Shared by the server (rules), the clients (effects) and the buttons.
-- The first three keep their older powers (wave, rain, skill, ult) in CombatServer; everything with a `hit` here is played by HeroPowers and the *Hero effects.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any

local Heroes = {}
Heroes.SLOTS = { "wave", "rain", "skill", "four", "five", "ult" }
Heroes.KEYS = { wave = "R", rain = "T", skill = "G", four = "Z", five = "B", ult = "X", stolen = "C" }
Heroes.order = { "dragon", "ice", "atom", "wind", "water", "poison", "earth", "bolt", "light", "demon", "void" } -- as in the menu: the dearer the later
Heroes.ELEMENTS = 10 -- the first ten are elements: each has a land of its own and belongs to one player on a server. The one after them is for whoever has bought him

local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end

-- hit / last: { damage, push, lift, heavy? }. impact: seconds from the button to the release, lock: until the next action, cd: cooldown.
-- time: how long it lasts, radius: of the damage, range: how far away it may be aimed (0: around or straight ahead of the caster).
local function P(name: string, about: string, cd: number, pose: { any }, hit: { any }, last: { any }?, more: { [string]: any }?): any
	local out: any = { name = name, about = about, cd = cd, pose = pose[1], duration = pose[2], impact = pose[3], lock = pose[4], hit = hit, last = last or hit, range = 0 }
	for key, value in more or {} do out[key] = value end
	return out
end
local function old(name: string, about: string): any return { name = name, about = about } end

Heroes.list = {
	dragon = {
		tag = "DragonArms", name = "ОГОНЬ", price = 0, about = "Боец ближнего боя. Удары поджигают врага.",
		pale = rgb(255, 214, 120), main = rgb(255, 125, 35), deep = rgb(205, 32, 4), dark = rgb(60, 10, 4),
		powers = {
			wave = old("ВОЛНА", "Огненный дракон бежит вперёд"),
			rain = old("МЕТЕОРЫ", "Метеориты сыплются из круга в небе"),
			skill = old("ЛУЧ", "Столб огня бьёт с неба и взрывается"),
			-- share: part of the hero's health, time: how long they live, birth: until they step out, sight and leap: how far they look for an enemy, fly and radius: of the blast
			four = P("КЛОНЫ", "Два клона бьются. Ещё нажатие: взрыв", 18, { "split", 1.15, 0.6, 0.95 }, { 2, 6, 0 }, { 14, 55, 46, true },
				{ share = 0.7, time = 8, birth = 0.55, apart = 6, speed = 21, sight = 70, leap = 46, fly = 0.5, radius = 10 }),
			-- time: how long he can be steered, turn: radians a second, bite: how close he must come, carry: how long he keeps somebody, radius: of the blast, leash and high: how far away and how high,
			-- breaks: so much damage to the hero and the dragon goes out
			five = P("ОХОТА", "Веди дракона: он хватает врага и взрывается", 20, { "birth", 1.6, 0.77, 1 }, { 8, 0, 0 }, { 24, 70, 46, true },
				{ time = 6.5, speed = 46, turn = 2.7, bite = 5.5, carry = 2, radius = 11, leash = 130, high = 55, breaks = 35 }),
			ult = old("ДРАКОН", "Верхом на драконе в небо и вниз на врагов"),
		},
	},
	ice = {
		tag = "IceMode", name = "ЛЁД", price = 0, about = "Замедляет и замораживает. В руках два ледяных шара.",
		pale = rgb(225, 248, 255), main = rgb(110, 205, 255), deep = rgb(30, 100, 235), dark = rgb(6, 22, 70),
		powers = {
			-- time: how long he can ride, turn: radians a second, crest: how high he stands, radius: of the breaker at the end, guard: part of the damage he takes on it
			wave = P("СЁРФ", "Едешь на ледяной волне, веди её. Кого задел, тот замёрз", 11, { "surf", 0.95, 0.34, 0.5 }, { 12, 20, 20, true }, { 12, 50, 40, true },
				{ time = 2.8, speed = 46, turn = 2.6, reach = 60, width = 15, crest = 4.4, radius = 12, guard = 0.75 }),
			-- count: spears, stay: how long they wait, fly: seconds to the enemy, sight: how far away he may be, big: radius of the last one
			rain = P("КОПЬЯ", "Шесть копий за спиной. Каждое нажатие бросает одно", 15, { "command", 0.8, 0.3, 0.45 }, { 6, 8, 0 }, { 16, 50, 40, true }, { count = 6, stay = 14, fly = 0.26, sight = 64, big = 9 }),
			-- count: mirrors, ring: how far they stand, rise: until the first blow, dash and pause: from one to the next
			skill = P("ЗЕРКАЛА", "Прячешься в зеркалах вокруг врага и бьёшь из каждого", 15, { "blink", 0.6, 0.18, 0.5 }, { 5, 0, 0 }, { 16, 50, 40, true }, { range = 44, radius = 9.5, count = 5, ring = 11, rise = 0.6, dash = 0.24, pause = 0.13 }),
			-- small and big: radius of the ball at the start and at the end, most: how many stick to it
			four = P("КОМ", "Шары сливаются в огромный ком, враги прилипают к нему", 12, { "heave", 0.95, 0.52, 0.8 }, { 8, 0, 0 }, { 23, 70, 50, true }, { length = 66, time = 1.75, small = 1.7, big = 6.6, most = 6, radius = 14 }),
			-- first, second, third: when the blows land, reach: of the sword, length and width: of the ice that breaks out after the third
			five = P("МЕЧ", "Два взмаха ледяным мечом, третий удар вздымает лёд", 14, { "great", 2.4, 0.5, 1.95 }, { 9, 24, 8 }, { 20, 50, 60, true }, { length = 44, width = 14, first = 0.17, second = 0.6, third = 1.2, reach = 17, time = 0.4, stay = 1.5 }),
			-- the times of the walk are in Moves.SNAP. frost: until the ice has reached everybody, lane: so wide a way stays free for him, beyond: so far behind the middle he stops
			ult = P("ЩЕЛЧОК", "Все замирают статуями. Щелчок, и они разбиты", 1, { "kneel", 0.9, 0.36, 5.3 }, { 6, 0, 0 }, { 88, 60, 60 }, { range = 44, radius = 22, most = 10, frost = 0.4, time = 0.4 + Moves.SNAP.snap, lane = 3.6, beyond = 17, after = Moves.SNAP.rest - Moves.SNAP.snap }),
		},
	},
	atom = {
		tag = "AtomMode", name = "АТОМ", price = 0, about = "Копит заряды на враге и взрывает их.",
		pale = rgb(240, 200, 255), main = rgb(190, 70, 255), deep = rgb(85, 25, 225), dark = rgb(24, 5, 60),
		powers = {
			-- catch: how close to the aim an enemy has to be, generations: 1, 2, 4 atoms, jump: how far they look for the next one, grow: so much harder every time
			wave = P("РЕАКЦИЯ", "Атом делится надвое и летит в новых врагов", 7, { "throw", 0.8, 0.3, 0.6 }, { 13, 16, 14 }, { 17, 66, 40, true },
				{ range = 56, catch = 9, speed = 95, generations = 3, jump = 28, fly = 0.34, gap = 0.1, grow = 0.3, radius = 6 }),
			-- burst: when the limb goes, rest: seconds until it is ready again after a boss; otherwise only when he or his enemy has died
			rain = P("РАСПАД", "Враг теряет руку или ногу. Снова: после смерти", 3, { "point", 0.8, 0.22, 0.6 }, { 30, 24, 12 }, nil, { range = 46, catch = 9, time = 5, burst = 4.05, rest = 14 }),
			skill = P("ДЫРА", "Чёрная дыра кружит врагов и схлопывается", 13, { "pull", 0.9, 0.37, 0.75 }, { 2, 26, 2 }, { 22, 74, 48, true }, { range = 46, radius = 17, high = 7.5, open = 0.35, time = 3, ticks = 7, most = 6, soft = true }),
			four = P("УСКОРИТЕЛЬ", "Кольцо разгоняется, и из ладоней бьёт луч", 11, { "accel", 2.5, 1.05, 2.2 }, { 4, 6, 0 }, { 14, 70, 34, true }, { length = 68, width = 8, time = 1, ticks = 7, soft = true }),
			five = P("КОПИИ", "Пять копий бьют врага со всех сторон", 10, { "blink", 0.5, 0.14, 0.4 }, { 5, 0, 0 }, { 18, 58, 38, true }, { range = 44, catch = 10, radius = 8, count = 5, start = 0.24, gap = 0.1, back = 0.3, soft = true }),
			ult = old("ЯДЕРКА", "Сжимаешь куб с врагами и давишь его в кулаке"),
		},
	},
	demon = {
		tag = "DemonMode", name = "ДЕМОН", price = 0, title = "РУКИ БЕЗДНЫ", about = "Чёрная плоть и шесть фиолетовых щупалец. Каждый удар возвращает немного здоровья.",
		pale = rgb(255, 150, 140), main = rgb(226, 34, 48), deep = rgb(120, 6, 20), dark = rgb(14, 5, 10), trait = "Вампир", calm = true, lamp = rgb(255, 226, 214), -- no red light on the floor
		powers = {
			-- catch: how close to the aim an enemy has to be, fly: until the arm is there, stay: how long it holds him, high: how far up, throw: how far, time: how long he flies, radius: of the landing
			wave = P("ХВАТКА", "Огромная рука из-за спины хватает врага. Ещё нажатие: бросок куда смотришь", 10, { "heave", 0.8, 0.26, 0.5 }, { 9, 0, 0 }, { 26, 40, 44, true }, { range = 46, catch = 9, fly = 0.2, stay = 2.2, high = 4.5, throw = 30, time = 0.42, radius = 9 }),
			-- stay: how long the heart lies in his hand, count: how often it can be squeezed, squeeze: so much harder than the first blow, close: from the press to the pain, heal: for him, every time
			rain = P("СЕРДЦЕ", "Вырываешь кристальное сердце врага. Три нажатия сжимают его, и это лечит тебя", 14, { "pull", 0.95, 0.3, 0.5 }, { 8, 0, 0 }, { 25, 0, 20, true }, { range = 40, catch = 9, fly = 0.3, stay = 8, count = 3, squeeze = 1.5, close = 0.12, pause = 0.45, heal = 4, soft = true }),
			-- time: from gate to gate, stay: how long they are open, radius: how far the hands reach out of them
			skill = P("ВРАТА", "Шаг в чёрные врата и выход из других. Ещё нажатие: назад. Руки бьют у обоих", 12, { "dash", 0.5, 0.12, 0.4 }, { 18, 34, 24, true }, nil, { range = 40, time = 0.46, stay = 5, radius = 9 }),
			-- share: the part of the damage that the other one takes, the last blow comes when the thread tears
			four = P("ДОГОВОР", "Огненная нить связывает тебя с врагом: половину твоего урона получает он", 15, { "command", 0.95, 0.34, 0.6 }, { 9, 0, 0 }, { 18, 20, 20, true }, { range = 40, catch = 9, time = 5, share = 0.5, soft = true }),
			-- armor: this part of the damage gets through, radius: of the birth, long: how far the claws reach, heal: for every blow that finds somebody
			five = P("ИСТИННЫЙ ОБЛИК", "Шесть секунд ты огромный демон с четырьмя руками. Удары достают далеко и лечат", 18, { "clench", 1, 0.5, 0.7 }, { 12, 12, 0 }, { 24, 60, 40, true }, { reach = 12, time = 6, armor = 0.65, radius = 12, long = 17, most = 6, heal = 3 }),
			-- the times are in Moves.DROWN
			ult = P("БЕЗДНА", "Пол становится чёрной водой, сотни рук поднимают врагов и уносят на дно", 1, { "kneel", 1.6, 0.4, 0.4 + Moves.DROWN.rest }, { 6, 0, 0 }, { 88, 0, 0 }, { range = 58, radius = 22, most = 10, time = Moves.DROWN.still }),
		},
	},
	bolt = {
		tag = "BoltMode", name = "МОЛНИЯ", price = 0, title = "БЫСТРЕЕ ГРОМА", about = "Самый быстрый. От ударов молния бьёт и по соседям.",
		pale = rgb(255, 246, 214), main = rgb(255, 200, 84), deep = rgb(150, 96, 22), dark = rgb(16, 18, 28), trait = "Скорость",
		powers = {
			-- catch: how close to the aim an enemy has to be, fly: until the rod bites, stay: how long it waits for the second press, call: from the press to the bolt, radius: of the bolt
			wave = P("ГРОМООТВОД", "Бросаешь во врага железный штырь. Ещё нажатие: в штырь бьёт молния", 8, { "throw", 0.75, 0.28, 0.5 }, { 6, 8, 0 }, { 21, 46, 44, true }, { range = 50, catch = 9, radius = 7, fly = 0.24, stay = 5, call = 0.35 }),
			-- radius: of the first two beats, sight and most: whom the bolts of the third find, stay: how long the drums wait for the next press, air and high: how the second throws them up, strike: until the bolts are down
			rain = P("БАРАБАНЫ", "Три удара в барабаны: толчок, подброс, молнии. Каждое нажатие один удар", 14, { "stomp", 0.75, 0.3, 0.5 }, { 8, 44, 10 }, { 20, 40, 34, true }, { range = 0, radius = 15, sight = 24, most = 6, stay = 4, air = 1.1, high = 8, strike = 0.14 }),
			-- jump: from one to the next, leg: seconds for that, wait: until all the blows land, length: when there is nobody
			skill = P("РЫВОК", "Летишь ломаной линией сквозь врагов. Остановился, и все удары приходят разом", 11, { "dash", 0.5, 0.08, 0.45 }, { 0, 0, 0 }, { 17, 40, 34, true }, { reach = 26, most = 5, jump = 22, leg = 0.1, wait = 0.25, length = 28 }),
			-- wait: they are marked, pull: until they meet
			four = P("МАГНИТ", "Враги получают плюс и минус и сталкиваются лбами", 13, { "clench", 1.1, 0.32, 0.75 }, { 4, 0, 0 }, { 20, 40, 36, true }, { range = 46, radius = 13, most = 6, wait = 0.5, pull = 0.26, soft = true }),
			-- fall: until all rods stand, pause: so long the wall leaves somebody alone after a blow, shut: from the last flash to the blow inside
			five = P("КЛЕТКА", "Штыри встают кольцом вокруг врага, между ними ток. Кто выйдет, того ударит", 17, { "command", 0.95, 0.34, 0.7 }, { 10, 0, 0 }, { 14, 30, 40, true }, { range = 44, radius = 10, count = 7, fall = 0.55, time = 4, pause = 0.8, shut = 0.18, soft = true }),
			-- the times are in Moves.THUNDER
			ult = P("БЫСТРЕЕ ГРОМА", "Молния застывает в небе. Сбегаешь по ней, касаешься каждого, и только потом гремит гром", 1, { "nuke", 0.9, 0.4, 0.4 + Moves.THUNDER.rest }, { 6, 0, 0 }, { 88, 60, 50 }, { range = 52, radius = 22, most = 10, time = Moves.THUNDER.boom }),
		},
	},
	water = {
		tag = "WaterMode", name = "ВОДА", price = 0, title = "ДНО ОКЕАНА", about = "Вода течёт по его рукам и слушается. Режет, топит и зовёт акул.",
		pale = rgb(206, 236, 244), main = rgb(58, 156, 196), deep = rgb(14, 74, 116), dark = rgb(6, 20, 36), trait = "Живая вода",
		powers = {
			-- cut: the jet runs along the floor, wait: nothing happens, time: the water comes out
			wave = P("ЛЕЗВИЕ", "Тонкая струя режет пол, и из разреза бьёт вода", 8, { "loose", 0.95, 0.36, 0.6 }, { 10, 0, 0 }, { 27, 26, 78, true }, { length = 60, width = 10, cut = 0.3, wait = 0.36, time = 0.26 }),
			-- fall: it rains, still: the drops hang in the air, shoot: they fly
			rain = P("СТОП-ДОЖДЬ", "Ливень замирает в воздухе, и все капли летят во врагов", 13, { "clench", 2.6, 0.22, 1.5 }, { 8, 6, 0 }, { 22, 44, 34, true }, { range = 50, radius = 13, fall = 0.72, still = 0.74, shoot = 0.36, ticks = 3 }),
			-- the times are in Moves.WHIP
			skill = P("ПЛЕТИ", "Две водяные плети бьют врагов об пол и швыряют вперёд", 13, { "loose", 0.8, 0.28, 0.6 }, { 9, 0, 0 }, { 21, 104, 36, true }, { range = 32, radius = 10, most = 2 }),
			-- the times are in Moves.SHARKS, leap: how far the great one jumps
			four = P("АКУЛЫ", "Две акулы кусают врага, третья выпрыгивает из-под него", 13, { "command", 1.1, 0.4, 0.8 }, { 8, 6, 0 }, { 26, 40, 54, true }, { range = 50, radius = 9, leap = 15 }),
			-- hold: so much damage breaks the sphere, heal: only if it stays whole
			five = P("СФЕРА", "Вода закрывает от ударов. Выдержит до конца: взорвётся и подлечит", 17, { "ward", 0.9, 0.3, 0.5 }, { 0, 0, 0 }, { 16, 74, 34, true }, { time = 3, radius = 14, hold = 40, heal = 12 }),
			-- the times are in Moves.OCEAN
			ult = P("ОКЕАН", "Арена уходит на дно океана. Из темноты приходит кит", 1, { "sky", 0.95, 0.4, 0.4 + Moves.OCEAN.rest }, { 6, 0, 0 }, { 88, 20, 14 }, { range = 52, radius = 22, most = 10, time = Moves.OCEAN.land }),
		},
	},
	earth = {
		tag = "EarthMode", name = "ЗЕМЛЯ", price = 0, title = "КАНЬОН", about = "Медленный, но крепкий. Правая рука в каменной перчатке, пол проседает под шагами.",
		pale = rgb(226, 206, 176), main = rgb(168, 132, 92), deep = rgb(92, 66, 44), dark = rgb(34, 27, 23), trait = "Каменная кожа",
		powers = {
			-- time: how long the slab flies, big: radius of the place where it breaks
			wave = P("ТАРАН", "Выбивает плиту из пола и бьёт по ней: плита сгребает врагов и разбивается", 8, { "palm", 0.8, 0.34, 0.62 }, { 8, 0, 0 }, { 22, 54, 34, true }, { length = 50, width = 11, time = 0.72, big = 9, most = 4 }),
			-- fold: the floor trembles, one can still leave; shut: until the halves meet; stay: how long they stay shut
			rain = P("КАПКАН", "Пол вокруг врага складывается, как книга, и захлопывается", 12, { "clench", 1.1, 0.3, 0.8 }, { 6, 0, 0 }, { 28, 26, 56, true }, { range = 48, radius = 8, fold = 0.34, shut = 0.36, stay = 0.4, most = 4 }),
			-- time: under the floor at most, speed: down there, radius: of the blow when he comes out
			skill = P("ПОД ЗЕМЛЁЙ", "Ныряешь в пол и плывёшь под ним. Ещё нажатие: удар снизу", 14, { "kneel", 0.7, 0.24, 0.24 }, { 26, 24, 92, true }, nil, { range = 0, time = 2, speed = 30, radius = 9, leap = 0.62 }),
			-- hold: so much damage breaks the golem, slow: how much slower he is with it, reach and radius: where its fists land, late: how long after his own blow
			four = P("ГОЛЕМ", "Каменный великан за спиной повторяет твои удары. С ним ты медленнее и без рывка", 18, { "ward", 0.9, 0.34, 0.6 }, { 4, 14, 6 }, { 10, 50, 36, true }, { range = 0, time = 5, hold = 45, slow = 0.8, reach = 9, radius = 6.5, late = 0.22 }),
			-- steps: how often the floor sinks under them, time: until they are thrown up
			five = P("ТЯЖЕСТЬ", "Врагов прижимает к полу, пол проседает под ними, потом их швыряет вверх", 15, { "clench", 1.2, 0.34, 0.9 }, { 8, 0, 0 }, { 28, 10, 96, true }, { range = 44, radius = 11, time = 1.5, steps = 3, most = 5 }),
			-- the times are in Moves.CANYON. path: how far ahead the ground tears, radius: half of its width
			ult = P("КАНЬОН", "Удар ногой, и земля впереди раскалывается пополам. Кто упал, над тем она закроется", 1, { "stomp", 0.95, 0.4, 0.4 + Moves.CANYON.rest }, { 6, 0, 0 }, { 88, 0, 0 }, { range = 52, radius = 13, path = Moves.CANYON.start + Moves.CANYON.length, most = 10, time = Moves.CANYON.shut }),
		},
	},
	wind = {
		tag = "WindMode", name = "ВЕТЕР", price = 0, title = "ВЫШЕ ОБЛАКОВ", about = "Парит над землёй в плаще бури. Плащ умеет быть ястребом и крыльями.",
		pale = rgb(236, 250, 244), main = rgb(120, 206, 190), deep = rgb(34, 116, 120), dark = rgb(10, 40, 48), trait = "Лёгкий шаг",
		powers = {
			-- out, turn, back: the hawk flies there, turns over, flies home
			wave = P("ЯСТРЕБ", "Плащ срывается с плеч и летит на врагов огромным ястребом", 9, { "loose", 0.95, 0.36, 0.6 }, { 13, 54, 34, true }, { 11, 26, 22 }, { length = 62, width = 19, out = 0.72, turn = 0.34, back = 0.6 }),
			-- draw: until the air is gone, time: how long nobody can move, clap: the last part of it, in which they fly together
			rain = P("БЕЗ ВОЗДУХА", "Воздух исчезает, враги замирают, потом их сбивает в кучу", 14, { "clench", 1.5, 0.42, 0.8 }, { 6, 0, 0 }, { 24, 56, 44, true }, { range = 48, radius = 13, draw = 0.22, time = 1.5, clap = 0.16, most = 8 }),
			skill = P("КОМБО", "Подбрасываешь врага и бьёшь его в небе со всех сторон", 13, { "uppercut", 0.8, 0.3, 0.6 }, { 5, 0, 0 }, { 20, 44, 26, true }, { range = 32, radius = 10, high = 17,
				rise = Moves.DANCE.rise, gap = Moves.DANCE.gap, count = Moves.DANCE.count, wind = Moves.DANCE.wind, drop = Moves.DANCE.drop }),
			-- time: how long he flies, high: above the floor, leash: how far, sight: how far away he finds somebody for the dive, wind: turns over before it, fall: studs a second down
			four = P("КРЫЛЬЯ", "Плащ становится крыльями: лети куда хочешь. Ещё нажатие: удар вниз", 16, { "spread", 0.95, 0.32, 0.45 }, { 8, 34, 20 }, { 30, 64, 48, true }, { time = 5, speed = 56, width = 13, high = 30, leash = 150, sight = 48, wind = 0.16, fall = 120, radius = 11 }),
			-- arm: so far in front of him he stops, far: how far the enemy flies
			five = P("ПАЛЕЦ", "Одно касание, тишина, и врага уносит через всю арену", 14, { "point", 0.8, 0.26, 1.7 }, { 14, 60, 40, true }, { 36, 90, 50, true }, { range = 30, radius = 9, arm = 4.1, far = 66,
				step = Moves.FINGER.step, still = Moves.FINGER.still, fly = Moves.FINGER.fly }),
			-- the times are in Moves.SKY
			ult = P("НЕБО", "Уносит всех выше облаков и разрубает небо. Кто упал, тот погиб", 1, { "sky", 0.95, 0.4, 0.4 + Moves.SKY.rest }, { 6, 0, 0 }, { 88, 60, 60 }, { range = 52, radius = 22, most = 10, time = Moves.SKY.land }),
		},
	},
	light = {
		tag = "LightMode", name = "СВЕТ", price = 0, title = "ОТРЕЗАННАЯ ТЕНЬ", about = "Белый фарфор, золото и цветное стекло. Понемногу лечится сам.",
		pale = rgb(255, 244, 214), main = rgb(255, 196, 92), deep = rgb(176, 112, 30), dark = rgb(26, 24, 38), trait = "Благодать", calm = true, -- wears white himself: his aura adds hardly any light
		powers = {
			-- radius: whom the rays find, most: rays for one enemy, out: how far before him the prism hangs, split: until the ray breaks, gap: from ray to ray, fly: until one lands
			wave = P("ПРИЗМА", "Луч бьёт в стеклянную призму, и семь цветных лучей сами находят врагов", 7, { "palm", 0.8, 0.3, 0.55 }, { 7, 6, 0 }, { 9, 20, 10 }, { range = 48, radius = 22, count = 7, most = 4, out = 7, split = 0.26, gap = 0.06, fly = 0.08, soft = true }),
			-- time: until the feathers stand, stay: how long they wait for the second press, fly: how long they need for the way home, most and back: how many of them one enemy feels on each way
			rain = P("ПЕРЬЯ", "Крылья выпускают стеклянные перья. Ещё нажатие: все летят назад сквозь врагов", 11, { "spread", 0.95, 0.32, 0.5 }, { 6, 6, 0 }, { 8, 14, 8 }, { reach = 34, length = 34, angle = 54, count = 10, wide = 2.4, time = 0.3, stay = 5, fly = 0.36, most = 3, back = 4, soft = true }),
			-- length and time: of one dash, stay: how long he may think about the next one, pause: so long a burning line leaves somebody alone, wait: from the last dash to the flash
			skill = P("ТРЕУГОЛЬНИК", "Три рывка лучом, каждый по нажатию. Линии горят, внутри всё вспыхивает", 14, { "dash", 0.5, 0.06, 0.24 }, { 6, 0, 0 }, { 24, 46, 48, true }, { length = 20, time = 0.16, stay = 2.5, pause = 0.7, wait = 0.32, wide = 3.2, soft = true }),
			-- time: how long the scales weigh, full: so much damage fills the pan, fall: until it is down, more: a full pan hits so many times harder on top
			four = P("ВЕСЫ", "Четыре секунды весы копят твой урон по врагу, потом чаша падает на него", 15, { "command", 0.95, 0.34, 0.6 }, { 6, 0, 0 }, { 14, 24, 44, true }, { range = 40, radius = 10, time = 4, full = 60, fall = 0.22, more = 3.6, soft = true }),
			-- left: how much the glass takes, fly: until the pieces are there, more: a glass full of cracks hits so many times harder on top
			five = P("ВИТРАЖ", "Стена из цветного стекла держит удары спереди, потом осколки летят во врагов", 14, { "ward", 0.8, 0.22, 0.4 }, { 15, 56, 28, true }, nil, { reach = 28, left = 60, time = 2.8, fly = 0.2, most = 6, more = 2.7 }),
			-- the times are in Moves.DUSK
			ult = P("ТЕНЬ", "За врагами встаёт солнце. Один разрез по их теням, и они рассыпаются", 1, { "sky", 0.95, 0.4, 0.4 + Moves.DUSK.rest }, { 6, 0, 0 }, { 88, 0, 0 }, { range = 56, radius = 22, most = 10, time = Moves.DUSK.fall }),
		},
	},
	poison = {
		tag = "PoisonMode", name = "ЯД", price = 0, title = "ПОСЛЕДНЯЯ КАПЛЯ", about = "Каждый удар отравляет: урон идёт сам. По плечам ползает живая змея.",
		pale = rgb(206, 180, 232), main = rgb(116, 74, 160), deep = rgb(64, 24, 104), dark = rgb(12, 7, 20), trait = "Отрава",
		powers = {
			-- fly: until the snake bites, wait: until the wound bursts, big: radius of that
			wave = P("КЛЫК", "Змея из яда кусает врага, через секунду рана лопается", 8, { "throw", 0.75, 0.3, 0.55 }, { 8, 8, 0 }, { 11, 36, 30, true }, { range = 46, radius = 6, fly = 0.3, wait = 1, big = 8 }),
			-- creep: until the snakes have them, time: how long they hold
			rain = P("ГНЕЗДО", "Из пола лезут змеи и держат врагов за ноги", 14, { "kneel", 0.95, 0.36, 0.7 }, { 3, 0, 0 }, { 10, 30, 34, true }, { range = 44, radius = 11, creep = 0.45, time = 1.7, ticks = 3, most = 5, soft = true }),
			-- length and time: of the dash, stay: how long the empty skin waits, touch: how close somebody must come, radius: of the blast
			skill = P("ЛИНЬКА", "Сбрасываешь кожу и ускользаешь. Кто тронет кожу, того взорвёт", 13, { "dash", 0.6, 0.1, 0.45 }, { 22, 50, 38, true }, nil, { length = 30, time = 0.3, stay = 6, arm = 0.5, touch = 5, radius = 9 }),
			-- the times are in Moves.STING. reach: of the tail
			four = P("ЖАЛО", "Хвост скорпиона бьёт трижды, последний удар пробивает пол", 13, { "command", 0.7, 0.26, 0.26 + Moves.STING.rest }, { 7, 6, 0 }, { 16, 50, 46, true }, { range = 20, radius = 5, reach = 18, big = 9 }),
			-- reach: how far he leaps, time: until the plague jumps on, jump: how far, weaker: each time, times: how often
			five = P("ЗАРАЗА", "Заражаешь врага. Через 2 секунды зараза прыгает на соседей", 16, { "palm", 0.7, 0.2, 0.5 }, { 4, 0, 0 }, { 16, 26, 26, true }, { reach = 16, time = 2, jump = 12, weaker = 0.7, times = 3, most = 3, radius = 1 }),
			-- the times are in Moves.BLOOM
			ult = P("КАПЛЯ", "Тишина. Падает одна капля, и сквозь врагов растут чёрные цветы", 1, { "command", 0.9, 0.4, 0.4 + Moves.BLOOM.rest }, { 6, 0, 0 }, { 88, 0, 0 }, { range = 46, radius = 22, most = 10, time = Moves.BLOOM.wither }),
		},
	},
	void = { -- shards: he costs shards of the eclipse (ShardData) or Robux (ShopData), never coins
		tag = "VoidMode", name = "ПОГЛОТИТЕЛЬ", price = 0, shards = 1000, title = "ВСЕ ЗА ОДНОГО", about = "Бьёт врагов их же силой.",
		pale = rgb(200, 235, 255), main = rgb(56, 146, 255), deep = rgb(20, 54, 200), dark = rgb(6, 10, 40), trait = "Кража", calm = true,
		powers = {
			-- catch: how close to the aim an enemy has to be, fly: until the threads have him, home: until what they have torn out is in his hand, time: how long he keeps it
			wave = P("КРАЖА", "Бьёт врага и копирует его способность на 20 секунд", 12, { "pull", 0.85, 0.3, 0.5 }, { 12, 0, 0 }, nil, { range = 48, catch = 10, fly = 0.22, home = 0.35, time = 20, rest = 1 }),
			-- radius: whom the feathers look for, most: how many of them one enemy feels, fan: until they turn to their goals, fly: from there, gap: from one to the next
			rain = P("ПЕРЬЯ", "Веер светящихся перьев. Каждое само находит врага", 9, { "spread", 0.95, 0.32, 0.5 }, { 5, 6, 0 }, { 8, 26, 14 }, { range = 50, radius = 22, count = 9, most = 6, fan = 0.36, fly = 0.18, gap = 0.05, soft = true }),
			-- fall: until the blade is down
			skill = P("КЛИНОК", "Клинок вырастает и рассекает всё впереди", 9, { "axe", 0.85, 0.3, 0.6 }, { 30, 56, 34, true }, nil, { length = 44, width = 9, fall = 0.26 }),
			-- enter: until he is in the tear, first: the first cut, gap: from one to the next, out: he steps out behind the enemy, time: everything bursts, beyond: how far behind him
			four = P("РАЗЛОМ", "Ныряет в разлом, рубит врага со всех сторон и выходит у него за спиной", 12, { "dash", 0.5, 0.08, 0.3 }, { 3, 2, 0 }, { 14, 44, 40, true }, { range = 46, radius = 9, enter = 0.12, first = 0.24, gap = 0.08, cuts = 5, out = 0.66, time = 0.82, beyond = 6 }),
			-- time: how long the mirror stands, more: what comes back is so much stronger, least and top: but at least and at most so many times the first number
			five = P("ЗЕРКАЛО", "Одну секунду отбрасывает удары обратно в того, кто бьёт", 13, { "ward", 0.7, 0.08, 0.35 }, { 10, 60, 30, true }, nil, { time = 1.2, radius = 4, more = 1.4, least = 1.2, top = 4 }),
			-- the times are in Moves.TEN
			ult = P("ВСЕ СТИХИИ", "Чёрная дыра затягивает всех, а он сжимает её в кулаке", 1, { "sky", 0.95, 0.4, 0.4 + Moves.TEN.rest }, { 6, 0, 0 }, { 88, 40, 30 }, { range = 54, radius = 22, most = 10, time = Moves.TEN.cut }),
		},
	},
} :: { [string]: any }

-- Poses and damage of everything above go to the same table as the blows, so a hit is always (hero, number).
function Heroes.index(slot: string): number
	return Moves.POWERS + 2 * ((table.find(Heroes.SLOTS, slot) :: number) - 1)
end
local ULT = Heroes.index("ult")
function Heroes.slot(index: number): string? -- which button a number of a hit belongs to
	return Heroes.SLOTS[(index - Moves.POWERS) // 2 + 1]
end
function Heroes.isUlt(index: number): boolean
	return index == Moves.ULT or index == Moves.ULT_END or index >= ULT
end
for kind, hero in Heroes.list do
	hero.kind = kind
	for _, slot in Heroes.SLOTS do
		local p = hero.powers[slot]
		p.slot, p.kind = slot, kind
		if not p.hit then continue end
		local index = Heroes.index(slot)
		for i, h in { p.hit, p.last } do
			Moves.kits[kind][index + i - 1] = {
				duration = p.duration, impact = p.impact, lock = p.lock, damage = h[1], push = h[2], lift = h[3], heavy = h[4], dash = 0, limb = "R", keys = Moves.poses[p.pose],
				soft = if i == 1 then p.soft else p.softLast, -- one of many small hits: does not stop the victim
			}
		end
	end
end
-- The older powers of the first three heroes: which number and which cooldown.
local OLD = {
	wave = { Moves.WAVE, Moves.wave.cooldown }, rain = { Moves.RAIN, Moves.rain.cooldown }, skill = { Moves.SKILL, Moves.skill.cooldown }, ult = { Moves.ULT, Moves.ult.cooldown },
}
function Heroes.move(kind: string, slot: string): (number, number) -- number of the move, cooldown
	local hero = Heroes.list[kind]
	local p = hero and hero.powers[slot]
	if p and p.hit then return Heroes.index(slot), p.cd end
	local o = OLD[slot]
	return if o then o[1] else 0, if o then o[2] else 0
end
-- What the thief has taken: the attribute Stolen of his body, "hero_button". Some powers cannot be taken: the ultimates, a whole new body, the one that waits for a death.
local KEPT = { demon_five = true, atom_rain = true }
function Heroes.stealable(kind: string, slot: string): boolean
	return slot ~= "ult" and slot ~= "stolen" and kind ~= "void" and Heroes.list[kind] ~= nil and not KEPT[kind .. "_" .. slot]
end
function Heroes.stolen(character: Model?): (string?, string?)
	local words = character and character:GetAttribute("Stolen")
	if type(words) ~= "string" then return nil, nil end
	local kind, slot = string.match(words, "^(%a+)_(%a+)$")
	return kind, slot
end
function Heroes.plays(character: Model?, kind: string): boolean -- may a power of this hero go on in these hands?
	local mode = Heroes.modeOf(character)
	return mode == kind or mode == "void"
end
-- Where somebody held by a power is, `t` seconds after it took hold. Either { orbit = centre, ... } or a list of { seconds, CFrame, ease }.
Heroes.mouths = {} :: { [Model]: CFrame } -- on the screen: where the jaws of somebody's dragon are now (RideFX, DiveFX)
Heroes.radii = {} :: { [Model]: number } -- on the screen: how big the ball of the ice hero is now (FrostFX), its middle is in `mouths`
Heroes.crowns = {} :: { [Model]: CFrame } -- the same: the place on his head where his owner stands
Heroes.pull = function(_owner: Model) end -- puts everybody that dragon carries where he belongs, at once (CombatClient)
function Heroes.along(path: any, from: CFrame, t: number): CFrame
	if path.mouth then
		local jaws = Heroes.mouths[path.mouth]
		return if not jaws then from elseif path.seat then jaws * CFrame.new(path.seat) else jaws
	end
	if path.crown then -- leaps on to the head, rides on it into the ground, leaps out of the fire and comes down where he stood
		local top = Heroes.crowns[path.crown]
		if not top then return from end
		if t < path.off then
			local k = math.min(t / path.leap, 1)
			return from:Lerp(top, k * k * (3 - 2 * k)) + Vector3.new(0, 14 * math.sin(k * math.pi), 0)
		end
		local k = math.min((t - path.off) / (path.time - path.off), 1)
		local flat = top:Lerp(from, k)
		return flat + Vector3.new(0, 26 * math.sin(k * math.pi), 0)
	end
	if path.ball then -- sticks to the ball that rolls, `spot`: where on it
		local ball, radius = Heroes.mouths[path.ball], Heroes.radii[path.ball]
		if not ball or not radius then return from end
		local out = (ball.Rotation * path.spot) :: Vector3
		local side = (ball.Rotation * path.along) :: Vector3
		return CFrame.fromMatrix(ball.Position + out * (radius + 0.6), side, out, side:Cross(out))
	end
	if path.orbit then
		local k = math.clamp(t / path.time, 0, 1)
		local angle = path.angle + path.turns * 2 * math.pi * k ^ (path.wind or 1)
		local rise = path.low + (path.high - path.low) * math.sin(k * math.pi * 0.5)
		if path.fall and t > path.fall then rise *= 1 - math.min((t - path.fall) / (path.time - path.fall), 1) ^ 2 end
		local far = path.wide + (path.near - path.wide) * k
		local at = path.orbit + Vector3.new(math.cos(angle) * far, rise, math.sin(angle) * far)
		return from:Lerp(CFrame.new(at) * CFrame.Angles(t * 2.6, -angle, 0.5 * math.sin(t * 3)), math.min(t / 0.4, 1))
	end
	local was, last = 0, from
	for _, key in path do
		if t < key[1] then
			local k = (t - was) / (key[1] - was)
			if key[3] == "in" then k *= k elseif key[3] == "out" then k = 1 - (1 - k) ^ 2 end
			return last:Lerp(key[2], k)
		end
		was, last = key[1], key[2]
	end
	return last
end
function Heroes.roll(k: number): number return k * k * 0.45 + k * 0.55 end -- how much of its way the ball of the ice hero has made after a part `k` of its time
function Heroes.soar(k: number): number return 1 - (1 - k) ^ 1.7 end -- the same for the hawk of the wind hero
function Heroes.has(kind: string, slot: string): boolean -- the plain fighter only has the two oldest powers
	return Heroes.list[kind] ~= nil or slot == "wave" or slot == "rain"
end
-- What a second press of the button does right now, as the word for the button; nil if there is nothing going on.
function Heroes.again(character: Model?, kind: string, slot: string): string?
	if not character then return nil end
	if kind == "dragon" then
		if slot == "four" and character:GetAttribute("Clones") or slot == "five" and character:GetAttribute("Riding") then return "ВЗРЫВ" end
	elseif kind == "ice" then
		if slot == "wave" and character:GetAttribute("Surfing") then return "УДАР" end
		if slot == "rain" and character:GetAttribute("Spears") then return `КОПЬЁ {character:GetAttribute("Spears")}` end
	end
	if kind == "wind" and slot == "four" and character:GetAttribute("Winging") then return "ПИКЕ" end
	if kind == "earth" and slot == "skill" and character:GetAttribute("Burrowed") then return "УДАР" end
	if kind == "bolt" and slot == "wave" and character:GetAttribute("Rod") then return "УДАР" end
	if kind == "bolt" and slot == "rain" and character:GetAttribute("Drums") then return `УДАР {character:GetAttribute("Drums")}` end
	if kind == "light" then
		if slot == "rain" and character:GetAttribute("Plumes") then return "НАЗАД" end
		if slot == "skill" and character:GetAttribute("Lines") then return `РЫВОК {character:GetAttribute("Lines")}` end
		if slot == "five" and character:GetAttribute("Glazed") then return "ОСКОЛКИ" end
	end
	if kind == "demon" then
		if slot == "wave" and character:GetAttribute("Grip") then return "БРОСОК" end
		if slot == "rain" and character:GetAttribute("Heart") then return `СЖАТЬ {character:GetAttribute("Heart")}` end
		if slot == "skill" and character:GetAttribute("Gates") then return "НАЗАД" end
	end
	return nil
end
function Heroes.waits(character: Model?, kind: string, slot: string): boolean -- no clock brings it back: his enemy or he himself has to die first (HeroAtom)
	return character ~= nil and kind == "atom" and slot == "rain" and character:GetAttribute("Decay") == true
end
function Heroes.modeOf(character: Model?): string
	if character then
		for kind, hero in Heroes.list do
			if game:GetService("CollectionService"):HasTag(character, hero.tag) then return kind end
		end
	end
	return "normal"
end

-- One element for one player on a server, for as long as he stays. The attribute Hero of the players says who has which, the server (CombatServer) decides with the same functions.
function Heroes.owns(player: Player, kind: string): boolean return Heroes.list[kind].price <= 0 and not Heroes.list[kind].shards or player:GetAttribute("Own_" .. kind) == true end
function Heroes.offer(hero: any, shards: number): (string, Color3) -- the button for a hero who costs shards: its words and its colour
	if shards >= hero.shards then return `КУПИТЬ ЗА {hero.shards}`, Color3.fromRGB(110, 84, 214) end
	return `НУЖНО ЕЩЁ {hero.shards - shards}`, Color3.fromRGB(110, 60, 62)
end
function Heroes.holder(kind: string, me: Player?): Player? -- somebody else who has this element on this server
	if Heroes.list[kind].shards then return nil end -- everybody who has paid for him may play him
	for _, other in Players:GetPlayers() do
		if other ~= me and other:GetAttribute("Hero") == kind then return other end
	end
	return nil
end
function Heroes.lent(player: Player): string? -- everything he owns is taken: the cheapest one that is left is his for this visit
	if player:GetAttribute("Coins") == nil then return nil end -- his save has not come yet: nobody knows what he owns
	local left: string? = nil
	for _, kind in Heroes.order do
		if Heroes.holder(kind, player) or Heroes.list[kind].shards then continue end
		if Heroes.owns(player, kind) then return nil end
		left = left or kind
	end
	return left
end
function Heroes.watch(changed: () -> ()) -- called when somebody takes or gives back an element
	local function look(player: Player) player:GetAttributeChangedSignal("Hero"):Connect(changed) end
	Players.PlayerAdded:Connect(look)
	Players.PlayerRemoving:Connect(function() task.defer(changed) end)
	for _, player in Players:GetPlayers() do look(player) end
end

return Heroes
