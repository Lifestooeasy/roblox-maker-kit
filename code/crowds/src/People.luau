--!strict
-- People.luau: names, colours and what they say. Data only: change it to suit your game. {place} and {want} are filled in.
local People = {}

People.FIRST = string.split("Pip Mo Tilda Bram Suki Otto Nell Fitz Juno Wim Lola Gus Ivy Kip Dora Ravi Mabel Zeke Anouk Bo Clem Yuki Hetty Milo Odette Finn Priya Lars Tess Omar Wren Hugo Ines Jock Kiki Leo Nadia Basil Fern Ziggy", " ")
People.LAST = string.split("Pickle Buttons Marrow Tumble Noodle Sprocket Waffle Thimble Puddle Biscuit Crumpet Flint Gherkin Bobbin Tuppence Wobble Fiddle Parsnip Mittens Quill Radish Snorkel Trundle Umber Whisk Bramble Custard Dapple Figgins Humble", " ")
People.SHIRTS = { "E8453C", "FF9A3D", "FFD23F", "5CBF4A", "3F8CE8", "FF8FC0", "7D5BC4", "2FC4B2" }
People.SKINS = { "FFD9B8", "F2BE93", "D99A6C", "A86E46", "6F4630" }

-- What they say, by reason. "no:food" = wants food and there is none; "love:food" = has just had some.
People.LINES = {
	["hello"] = { "What a nice place!", "Where to first?", "I am so excited!" },
	["idle"] = { "Lovely weather today.", "La la la...", "I think I left the oven on.", "My shoes squeak." },
	["no:food"] = { "I am hungry, and there is no food here!", "My tummy rumbles. Is there a snack bar?", "I would eat my hat, if I had one." },
	["no:fun"] = { "I am bored. There is nothing to do!", "Is this all there is to see?" },
	["no:rest"] = { "My feet hurt, and there is no bench!", "I need to sit down somewhere." },
	["no"] = { "I would like some {want}, but where?" },
	["love:food"] = { "I love this donut!", "Yummy! Worth every coin.", "Best snack in the world!" },
	["love:fun"] = { "Again! Again!", "{place} was great!", "My hair stands on end!" },
	["love:rest"] = { "Ahh, that is better.", "My feet say thank you." },
	["love"] = { "{place} was lovely!" },
	["far"] = { "Too far to walk!", "{place} is miles away.", "Are we there yet?" },
	["line"] = { "That line is too long for me.", "All these people at {place}!" },
	["wait"] = { "This line does not move!", "I will be old before it is my turn." },
	["broke"] = { "{place} costs too much for me.", "My pockets are empty." },
	["smell"] = { "It smells here!", "Phew! Is that {place}?" },
	["pretty"] = { "How pretty!", "I must take a picture of {place}." },
	["lost"] = { "How do I get to {place}?", "No path leads to {place}!" },
	["held"] = { "Put me down!", "Wheee!", "Help! I can fly!", "Mind my hat!" },
	["dropped"] = { "Where am I now?", "Do that again!", "My knees!" },
	["thanks"] = { "Just what I wanted!", "How did you know? Thank you!" },
	["new"] = { "Look, something new!", "Hooray! {place}!", "I want to go there first!" },
	["home"] = { "Time to go home.", "That was a long day." },
} :: { [string]: { string } }

return People
