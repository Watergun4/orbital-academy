# Orbital Academy

Name: Jack O'Sullivan , Man Gwan Cahill Wan , Arda Yuksel

Student Number: C23322693 , C23416596 , D23125299

Class Group: TU858

Video:

[![YouTube](http://img.youtube.com/vi/J2kHSSFA4NU/0.jpg)](https://www.youtube.com/watch?v=J2kHSSFA4NU)

# Description of the project
Orbital Academy is an XR experience for Meta Quest that teaches the user about the solar system. The user explores the planets in their own room, completes mini-games and takes a quiz to test what they learned.

# Instructions for use
On start the solar system is infront of you, you can then target them with the laser and pinch to select them. Selecting a planet will open a panel with facts about the planet and a button that allows you to enter a mini-game that is used to demonstrate/teach the user something about that planet also using pinch targeting. After completing a mini-game you will be brought back to the solar system. You can also select to do a quiz to test what you have learned from the experience.

# How it works



---Mini Games ---
Earth: The user pinches Earth to pick it up and slides it along a track towards or away from the Sun, then pinches again to drop it. While carrying, `_process()` casts a ray from the laser pointer onto a `Plane` and clamps Earth's position to the track. Earth's shell and temperature label change as it moves (orange and boiling when too close, white and frozen when too far), and dropping it in the Goldilocks zone reveals the zone and completes the game.
![Earth Frozen](images/earthFreeze.png)
![Earth Boiling](images/earthHot.png)
![Earth Goldi](images/earthRight.png)

Mars:
The user guesses which ball will land first, then drops a ball onto an Earth platform and a Mars platform at the same time. The balls are `RigidBody3D`s that use Godot's physics, with `gravity_scale` set to 1.0 for Earth and 0.38 for Mars. Landing is detected with the `body_entered` signal and timed with `Time.get_ticks_msec()`, showing the Mars ball takes longer to fall because Mars has only 38% of Earth's gravity.
![Mars Start](images/marsStart.png)
![Mars Drop](images/marsPostGuess.png)
![Mars End](images/marsEnd.png)

Venus:
The user guesses whether Mercury or Venus is hotter by selecting a planet. Mercury shows 430 °C and Venus (with no atmosphere) about 190 °C, then the user presses "Add clouds" three times. Each press makes a transparent cloud layer more opaque, raises Venus's temperature bar and explains a step of the greenhouse effect, until Venus reaches 465 °C and is hotter than Mercury.
![Venus Start](images/venusStart.png)
![Venus After initial guess](images/venusPostGuess.png)
![Venus End](images/venusEnd.png)

Moon:
The user moves the Sun around the Moon using the < Move Sun and Move Sun > buttons to create three different lunar phases (Full Moon, Half Moon, Crescent Moon), then presses "Check Phase" to see if they were correct. The Moon was placed on its own render layer with its own OmniLight3D to prevent the lights from the main solar system from affecting it. The 8 positions of the Sun are calculated with TAU using sin() and cos(). A tween moves the Sun and light source to cast the shadow on the Moon.

Sun:
The user clicks "Heat Core (+4M °C)" until the Sun's core reaches 15M °C, then clicks the four Hydrogen atoms to fuse them into Helium. When the core heats up, lerpf() scales the glow on the Sun and changes its brightness. The Hydrogen atoms also speed up with sin() and cos() using delta in _process(). When the core is hot enough, clicking on a Hydrogen atom triggers a tween animation that pulls it into the Sun's center.

Saturn:
The user checks the density of Earth, Mars, and Saturn by clicking the buttons with their respective names which drops them into a tank of water. Dropping Earth and Mars uses a tween to sink them to the bottom of the tank. Saturn uses two tweens, one for dropping it and another to resurface it, then it uses a continuous sin() wave in _process() to create a bobbing animation.

MiniGameManager & VR Buttons:
MiniGameManager maps each planet name to its path in MINIGAME_SCRIPTS. It spawns the selected minigame in front of the player with spawn_offset and attaches an "X" close button. When a minigame is active, the manager hides the main solar system and disables its Area3D collision layers so the background planets don't get accidentally selected. The buttons use the VRButton script that highlights on hover using a tween and works with VR laser pinches and mouse raycast in desktop_test.gd.

# List of classes/assets in the project

| Class/asset | Source |
|-----------|-----------|
| earth_game.gd | Self written, with AI assistance - Opus5.5 |
| mars_game.gd | Self written, with AI assistance - Opus5.5|
| venus_game.gd | Self written, with AI assistance - Opus5.5|
| minigame_sun.gd | Self written, with AI assistance - Gemini|
| minigame_moon.gd | Self written, with AI assistance - Gemini|
| minigame_saturn.gd | Self written, with AI assistance - Gemini|
| mini_game_manager.gd | Self written, with AI assistance - Gemini|
| vr_button.gd | Self written, with AI assistance - Gemini|
| desktop_test.gd | Self written, with AI assistance - Gemini|



# References


# What I am most proud of in the assignment
Jack - I am most proud of my Mars game as it uses the godot physics engine and simulates what it would look like to drop the same ball  on both earth and mars and I think its cool.

Cahill - I am most proud of my Saturn minigame where I used tweens and a sin() wave to make Saturn drop into the water, resurface, and bob up and down continuously on the surface. I am also proud of building MiniGameManager and VRButton, which allowed everyone's minigames to work together with the main solar system.

# What I learned
Jack - I learned how signals work and let the game react to the player. In my Venus game, the "Add clouds" buttons pressed signal is connected to a function that makes the cloud around Venus thicker and raises its temperature. I learned to build everything in the script instead of the editor, which meant my games were in their own files and didnt clash with my teammates scenes. I learned how materials work, using transparency and alpha to make Venus's clouds and Earths shell see-through, and unshaded so the temperature bars always stay bright.

Cahill - I learned how to use tween animations for smooth transitions and sin() and cos() math in _process() to handle continuous motion. I also learned how lerpf() works to scale the Sun's glow and brightness and also increase the H atom orbit speed. I learned how to use render layers so the Moon's shadows weren't affected by the main scene's lights and how to disable Area3D collision layers in MiniGameManager so background planets aren't accidentally selected during a minigame.

# Proposal submitted earlier can go here:
