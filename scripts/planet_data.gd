class_name PlanetData
extends RefCounted

# Sizes and distances are in metres for the model, NOT real scale.
# Order and relative size are kept real; the gaps are squashed to fit a room.
# speed = orbit speed in the model, spin = how fast it turns on its own axis
# tilt = real axial tilt in degrees

const SUN := {
	"name": "Sun", "type": "Star",
	"radius": 0.08, "tilt": 7.25, "spin": 0.1,
	"color": Color(1.0, 0.8, 0.2),
	"facts": [
		"The Sun holds about 99.8% of all the mass in the solar system.",
		"Sunlight takes about 8 minutes to reach Earth.",
	],
}

const MOON := {
	"name": "Moon", "type": "Earth's moon",
	"radius": 0.008, "distance": 0.05, "speed": 2.0, "tilt": 6.7, "spin": 0.0,
	"color": Color(0.75, 0.75, 0.75),
	"facts": [
		"The Moon is Earth's only natural satellite.",
		"The same side of the Moon always faces Earth.",
	],
}

const PLANETS := [
	{
		"name": "Mercury", "type": "Rocky planet",
		"radius": 0.012, "distance": 0.14, "speed": 0.8, "tilt": 0.0, "spin": 0.2,
		"color": Color(0.6, 0.6, 0.6),
		"facts": [
			"Mercury is the smallest planet and the closest to the Sun.",
			"A year on Mercury is only 88 Earth days.",
		],
	},
	{
		"name": "Venus", "type": "Rocky planet",
		"radius": 0.02, "distance": 0.19, "speed": 0.6, "tilt": 177.0, "spin": 0.1,
		"color": Color(0.9, 0.75, 0.45),
		"facts": [
			"Venus is the hottest planet because its thick atmosphere traps heat.",
			"Venus spins backwards, and a day there is longer than its year.",
		],
	},
	{
		"name": "Earth", "type": "Rocky planet",
		"radius": 0.021, "distance": 0.25, "speed": 0.5, "tilt": 23.4, "spin": 1.0,
		"color": Color(0.2, 0.45, 0.9),
		"facts": [
			"Earth is the only planet known to have life.",
			"Earth's tilt of 23.4 degrees is what gives us seasons.",
		],
	},
	{
		"name": "Mars", "type": "Rocky planet",
		"radius": 0.015, "distance": 0.31, "speed": 0.4, "tilt": 25.2, "spin": 1.0,
		"color": Color(0.85, 0.35, 0.2),
		"facts": [
			"Mars looks red because of rusty iron in its soil.",
			"Mars has the tallest volcano in the solar system, Olympus Mons.",
		],
	},
	{
		"name": "Jupiter", "type": "Gas giant",
		"radius": 0.055, "distance": 0.42, "speed": 0.22, "tilt": 3.1, "spin": 2.0,
		"color": Color(0.85, 0.7, 0.55),
		"facts": [
			"Jupiter is the biggest planet - more massive than all the others combined.",
			"Jupiter spins the fastest: a day there lasts under 10 hours.",
		],
	},
	{
		"name": "Saturn", "type": "Gas giant",
		"radius": 0.047, "distance": 0.55, "speed": 0.17, "tilt": 26.7, "spin": 1.8, "rings": true,
		"color": Color(0.95, 0.85, 0.6),
		"facts": [
			"Saturn is less dense than water - it would float in a giant bathtub.",
			"Saturn's rings are made of chunks of ice and rock.",
		],
	},
	{
		"name": "Uranus", "type": "Ice giant",
		"radius": 0.032, "distance": 0.66, "speed": 0.12, "tilt": 97.8, "spin": 1.3,
		"color": Color(0.6, 0.85, 0.9),
		"facts": [
			"Uranus spins on its side, tilted about 98 degrees.",
			"Uranus has the coldest atmosphere of any planet.",
		],
	},
	{
		"name": "Neptune", "type": "Ice giant",
		"radius": 0.031, "distance": 0.76, "speed": 0.1, "tilt": 28.3, "spin": 1.4,
		"color": Color(0.25, 0.4, 0.9),
		"facts": [
			"Neptune has the fastest winds in the solar system.",
			"Neptune takes about 165 Earth years to go around the Sun once.",
		],
	},
]
