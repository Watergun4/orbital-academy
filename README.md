
# Orbital Academy

Name: Jack O'Sullivan, Man Gwan Cahill Wan, Arda Yuksel

Student Number: C23322693, C23416596, D23125299

Class Group: TU858

Video:

[![YouTube](http://img.youtube.com/vi/24zQOB5_vf8/0.jpg)](https://www.youtube.com/watch?v=24zQOB5_vf8)

# Description of the project

Orbital Academy is an XR experience for Meta Quest that teaches the user about the solar system. A model of the Sun, the eight planets and the Moon orbits in the user's own room using passthrough. The user selects any body to learn facts about it, plays a hands-on mini game for each one (10 in total), and can take a quiz at any time to test what they learned.

Every mini game follows the same learning loop: the user makes a guess, tries it with their hands, then gets feedback and an explanation of the real science.

# Instructions for use

1. Put on the headset. The solar system appears in front of you, wherever you are facing. Hold the Meta button at any time to recenter it.
2. Point at a planet with your right hand. A laser shows where you are aiming and the planet grows when targeted.
3. Pinch your thumb and index finger to select it. A panel opens with facts about that planet and a **Play mini game** button.
4. Pinch **Play mini game** to start that planet's game. Finish it with **Done**, or leave early with the **X** in the top-right corner. You are then brought back to the solar system.
5. Pinch **Take the Quiz** on the left at any time (even before playing the games) for a 10-question quiz on what the games teach.

No controllers are needed. The app uses hand tracking, but controllers also work (trigger to select).

# How it works

## Overview

The project has one main scene (`main.tscn`). Almost everything else is built in GDScript at runtime, including all 3D models, which are generated procedurally rather than imported. Each mini game lives in its own script, so team members could work in parallel without editing each other's scenes.

```
Start → passthrough on → solar system built in front of the player
  → point + pinch a planet → fact panel (facts, spinning model, Play button)
  → Play → manager hides the solar system and loads that planet's mini game
  → Done / X → game removed, solar system restored
  → Take the Quiz (any time) → 10 questions → score → back to the solar system
```

## Core systems

- **XR and passthrough** (`start_xr.gd`): starts OpenXR, enables passthrough through alpha blending with a transparent background, and recenters the experience on the player by rotating and moving the `XROrigin3D` node so the content always starts in front of them.
- **Planet data** (`planet_data.gd`): one data file holding every body's size, distance, orbit speed, axial tilt, spin and facts. All other scripts read from it, so a fact only changes in one place.
- **Planets** (`planet.gd`): builds one body procedurally: a textured sphere, the real axial tilt (Uranus lies on its side, Venus is upside down), spin, Saturn's rings, a floating name label and a collision shape so it can be targeted. Hovering grows it with a tween, and selecting it emits a `selected` signal.
- **Solar system** (`solar_system.gd`): builds the Sun, planets and Moon. Each planet sits on an invisible pivot at the Sun's centre; rotating the pivot moves the planet around its orbit. The Moon's pivot sits on Earth, so it orbits Earth and always shows Earth the same face.
- **Sun glow shader** (`sun_glow.gdshader`): a custom spatial shader that draws a pulsing halo around the Sun, using the angle between the surface and the camera.
- **Hand tracking and pinch** (`laser_pointer.gd`): reads hand joints from `XRHandTracker`. The laser aims from an estimated shoulder position through the index knuckle, which keeps it steady while pinching. A pinch is detected when the thumb tip and index tip come within 2 cm, and must open past 3.5 cm before the next pinch counts, so one pinch never fires twice. A `RayCast3D` finds what is being pointed at. Anything in the `selectable` group can be targeted, which is how the planets, buttons and games all share one pointer.
- **Fact panel** (`planet_inspector.gd`): shows a large spinning copy of the selected planet with its facts. The panel measures the text and resizes itself to fit, and plays a select sound.
- **Mini game manager** (`mini_game_manager.gd`): maps each planet name to its path in `MINIGAME_SCRIPTS`. It spawns the selected mini game in front of the player with `spawn_offset` and attaches an "X" close button. When a mini game is active, the manager hides the main solar system and disables its `Area3D` collision layers so the background planets don't get accidentally selected. It listens for each game's `game_finished` signal to restore the main view.
- **VR buttons** (`vr_button.gd`, `desktop_test.gd`): every game and the quiz use the `VRButton` script, which highlights on hover using a tween and works with both VR laser pinches and a mouse raycast in `desktop_test.gd` for testing without a headset.
- **Quiz** (`quiz.gd`, `quiz_launcher.gd`): 10 multiple choice questions, one for each mini game. Answers are shuffled every time, each answer shows green or red feedback with an explanation, and a final score is given. It is loaded by the manager like a mini game.
- **Sound** (`ambient_music.gd`, `sfx.gd`): a looping space ambience fades in at the start and dips during games. `sfx.gd` is a global autoload that listens for every new `VRButton` and gives it a click sound automatically, so no game needed its own sound code. Games opening and finishing, and correct and wrong quiz answers, have their own sounds.

## Mini games

**Sun - Fusion Reactor:** the user presses "Heat Core (+4M °C)" until the Sun's core reaches 15M °C, then selects the four hydrogen atoms to fuse them into helium. As the core heats up, `lerpf()` scales the glow on the Sun and changes its brightness. The hydrogen atoms orbit using `sin()` and `cos()` with `delta` in `_process()`, and speed up as the core gets hotter. When the core is hot enough, selecting a hydrogen atom triggers a tween that pulls it into the Sun's centre.

**Mercury - Hot and Cold:** Mercury slowly turns while the user moves a rover to keep it in the twilight zone between the burning day side and the frozen night side. The rover's temperature is calculated from the cosine of its angle to the Sun, showing why a planet with almost no atmosphere swings from about 430 °C to about -180 °C.

**Venus - Greenhouse Trap:** the user guesses whether Mercury or Venus is hotter by selecting a planet. Mercury shows 430 °C and Venus (with no atmosphere) about 190 °C, then the user presses "Add clouds" three times. Each press makes a transparent cloud layer more opaque, raises Venus's temperature bar and explains a step of the greenhouse effect, until Venus reaches 465 °C and is hotter than Mercury.

**Earth - Goldilocks Zone:** the user pinches Earth to pick it up and slides it along a track towards or away from the Sun, then pinches again to drop it. While carrying, `_process()` casts a ray from the laser pointer onto a `Plane` and clamps Earth's position to the track. Earth's shell and temperature label change as it moves (orange and boiling when too close, white and frozen when too far), and dropping it in the Goldilocks zone reveals the zone and completes the game.

**Moon - Moon Phases:** the user moves the Sun around the Moon using the "< Move Sun" and "Move Sun >" buttons to create three lunar phases (Full Moon, Half Moon, Crescent Moon), then presses "Check Phase" to see if they were correct. The Moon is placed on its own render layer with its own `OmniLight3D`, so the lights from the main solar system don't affect it. The Sun's 8 positions are calculated around the Moon with `TAU`, `sin()` and `cos()`, and a tween moves the Sun and its light to cast the shadow on the Moon.

**Mars - Gravity Drop:** the user guesses which ball will land first, then drops a ball onto an Earth platform and a Mars platform at the same time. The balls are `RigidBody3D`s that use Godot's physics, with `gravity_scale` set to 1.0 for Earth and 0.38 for Mars. Landing is detected with the `body_entered` signal and timed with `Time.get_ticks_msec()`, showing the Mars ball takes longer to fall because Mars has only 38% of Earth's gravity.

**Jupiter - How Many Earths?:** the user guesses how many Earths fit inside Jupiter, pinches Earths to send them flying into a see-through Jupiter, then fills it to 1,321 Earths. All the Earths are drawn with a single `MultiMesh`, so over a thousand objects stay smooth on the Quest.

**Saturn - The Bathtub:** the user tests the density of Earth, Mars and Saturn by pressing the button with each planet's name, which drops it into a tank of water. Earth and Mars sink to the bottom with a tween. Saturn uses two tweens, one to drop it and another to resurface it, then a continuous `sin()` wave in `_process()` makes it bob on the surface. Each result shows the planet's density compared with water (1.0 g/cm³).

**Uranus - Sideways Planet:** the user guesses how Uranus is tilted, then tilts it until it matches its real tilt of about 98°, next to a small Earth for comparison. Uranus then orbits the Sun once (84 Earth years). A dot product between the planet's axis and the direction to the Sun decides whether the north pole is in sunlight, darkness or an equinox.

**Neptune - The Hidden Planet:** Uranus orbits the Sun while an invisible planet pulls it off its expected path using inverse-square gravity, and its glowing trail bulges towards the hidden planet. The user picks where the hidden planet must be, and Neptune is revealed with the story of how it was found by maths in 1846.

# List of classes/assets in the project

| Class/asset                                      | Source                                                                                                                                    |
| ------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------- |
| start_xr.gd                                      | Self written, with AI assistance - Opus 5.5                                                                                               |
| planet_data.gd                                   | Self written, with AI assistance - Opus 5.5                                                                                               |
| planet.gd                                        | Self written, with AI assistance - Opus 5.5                                                                                               |
| solar_system.gd                                  | Self written, with AI assistance - Opus 5.5                                                                                               |
| laser_pointer.gd                                 | Self written, with AI assistance - Opus 5.5                                                                                               |
| planet_inspector.gd                              | Self written, with AI assistance - Opus 5.5                                                                                               |
| ambient_music.gd                                 | Self written, with AI assistance - Opus 5.5                                                                                               |
| sfx.gd                                           | Self written, with AI assistance - Opus 5.5                                                                                               |
| quiz.gd                                          | Self written, with AI assistance - Opus 5.5                                                                                               |
| quiz_launcher.gd                                 | Self written, with AI assistance - Opus 5.5                                                                                               |
| jupiter_game.gd                                  | Self written, with AI assistance - Opus 5.5                                                                                               |
| mercury_game.gd                                  | Self written, with AI assistance - Opus 5.5                                                                                               |
| uranus_game.gd                                   | Self written, with AI assistance - Opus 5.5                                                                                               |
| neptune_game.gd                                  | Self written, with AI assistance - Opus 5.5                                                                                               |
| sun_glow.gdshader                                | Self written, with AI assistance - Opus 5.5                                                                                               |
| earth_game.gd                                    | Self written, with AI assistance - Opus 5.5                                                                                               |
| mars_game.gd                                     | Self written, with AI assistance - Opus 5.5                                                                                               |
| venus_game.gd                                    | Self written, with AI assistance - Opus 5.5                                                                                               |
| minigame_sun.gd                                  | Self written, with AI assistance - Gemini                                                                                                 |
| minigame_moon.gd                                 | Self written, with AI assistance - Gemini                                                                                                 |
| minigame_saturn.gd                               | Self written, with AI assistance - Gemini                                                                                                 |
| mini_game_manager.gd                             | Self written, with AI assistance - Gemini                                                                                                 |
| vr_button.gd                                     | Self written, with AI assistance - Gemini                                                                                                 |
| desktop_test.gd                                  | Self written, with AI assistance - Gemini                                                                                                 |
| Planet textures (assets/textures)                | [Solar System Scope](https://www.solarsystemscope.com/textures/), CC BY 4.0                                                                |
| Sound effects (assets/audio)                     | [Mixkit](https://mixkit.co/free-sound-effects/), Mixkit Free License                                                                       |
| Space ambience (assets/audio/space_ambience.ogg) | [&#34;Deep Space Vibrations Ambience Loop&#34;](https://freesound.org/people/rhodesmas/sounds/321723/) by rhodesmas (Freesound), CC BY 4.0 |
| Godot OpenXR Vendors plugin                      | [GodotVR/godot_openxr_vendors](https://github.com/GodotVR/godot_openxr_vendors)                                                            |
| Godot XR Tools                                   | [GodotVR/godot-xr-tools](https://github.com/GodotVR/godot-xr-tools)                                                                        |

All 3D models (planets, rings, axes, the rover, tanks, platforms, panels and buttons) are generated in code. The only external assets are the planet surface textures and the sounds.

# References

- [Godot XR documentation](https://docs.godotengine.org/en/stable/tutorials/xr/)
- [Godot OpenXR Vendors manual](https://godotvr.github.io/godot_openxr_vendors/)
- [Godot XRHandTracker class reference](https://docs.godotengine.org/en/stable/classes/class_xrhandtracker.html)
- [Godot MultiMesh tutorial](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html)
- [Godot shading language](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shading_language.html)
- [NASA Solar System Exploration](https://science.nasa.gov/solar-system/) - planet facts used in the fact panels, games and quiz
- [Solar System Scope textures](https://www.solarsystemscope.com/textures/)

# What I am most proud of in the assignment

Jack - I am most proud of my Mars game as it uses the Godot physics engine and simulates what it would look like to drop the same ball on both Earth and Mars, and I think it's cool.

Arda - I am most proud of the hand tracking and the core of the experience. Being able to point at a planet orbiting in your own room and learning about it feels natural. I found pinch detection, the laser and the recentering really interesting while developing. I am also proud of the Jupiter game, where over 1,300 Earths fill a see-through Jupiter while staying smooth on the Quest.

Cahill - I am most proud of my Saturn mini game, where I used tweens and a sin() wave to make Saturn drop into the water, resurface, and bob up and down continuously on the surface. I am also proud of building MiniGameManager and VRButton, which allowed everyone's mini games to work together with the main solar system.

# What I learned

Jack - I learned how signals work and let the game react to the player. In my Venus game, the "Add clouds" button's pressed signal is connected to a function that makes the cloud around Venus thicker and raises its temperature. I learned to build everything in the script instead of the editor, which meant my games were in their own files and didn't clash with my teammates' scenes. I learned how materials work, using transparency and alpha to make Venus's clouds and Earth's shell see-through, and unshaded so the temperature bars always stay bright.

Arda - I learned how to set up a Godot project for the Quest from scratch, including OpenXR, passthrough, Android export and hand tracking. I learned how to read hand joints to detect a pinch and how to recenter an XR experience by moving the XR origin instead of the headset tracking. I also learned to work with feature branches so different parts of the project could be built and merged separately. I gained experience with several Godot features, like tweens for smooth animations and signals to connect the different parts of the project.

Cahill - I learned how to use tween animations for smooth transitions, and sin() and cos() maths in _process() to handle continuous motion. I also learned how lerpf() works to scale the Sun's glow and brightness and increase the hydrogen atoms' orbit speed. I learned how to use render layers so the Moon's shadows weren't affected by the main scene's lights, and how to disable Area3D collision layers in MiniGameManager so background planets aren't accidentally selected during a mini game.

# Proposal submitted earlier can go here:

## Project Brief

Orbital Academy is an XR experience for Meta Quest that teaches the user about the solar system. The user explores the planets in their own room, completes missions and takes a quiz to test what they learned.

## Team

- Arda Yüksel D23125299
- Man Gwan Cahill Wan C23416596
- Jack O'Sullivan C23322693

## What will the user learn?

The user will learn facts about our solar system including the Sun and the eight planets, their order, their sizes and what makes each planet unique.

## How will they learn it?

The experience takes place in the user's own room via passthrough with a model of the solar system hovering in front of them. The user can grab a planet to bring it closer and see a fact panel about it, with voiceover, which is where they learn the facts. They then use what they have learned in short, simple missions such as placing the planets around the Sun in the right order, finding the planet that matches a clue like "the planet with rings" and lining the planets up from biggest to smallest. Finally a multiple choice quiz in 3D UI checks what the user has learned giving feedback after each answer and a final score.

## Technology

The project will be built in Godot 4 and deployed to Meta Quest. It uses Godot OpenXR Vendors for passthrough and Godot XR Tools for grabbing, pointing and 3D UI, along with Godot systems including GDScript, signals, timers, tweens, particles and spatial audio.
