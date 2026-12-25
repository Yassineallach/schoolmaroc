# Moves and camera: Fall Guys and Wobble Rush, measured

Purpose: a work list for our own animations and camera. Nothing from Fall Guys is used in this game, and none of its
pictures are kept in this repository. All targets below are meant as original animations and our own camera settings.

**How it was measured.** Fall Guys: Kotaku's gameplay video (1080p, 60 pictures per second, launch version of August 2020,
one player on a console, five rounds), frame by frame. The camera was measured by tracking the marker above the player's head.
Wobble Rush: version 1.4, the same moves played by `tests/moves_test.tscn` through the real game camera.
Pixels are always for a 1920x1080 picture. "Px" at the camera = how far the player moves away from their usual place on the screen.

## Version 1.5: what was done about gaps 1 to 8 and 10

All clips and camera settings below were made for this game (`tools/blender/mascot_rig.py`, `scripts/follow_cam.gd`).

| Gap | 1.4 | 1.5 |
|---|---|---|
| 1 Arms while running, average on each side | 13 % of the body height | 22 %, up to 41 % at the widest point (the character's arms are short) |
| 2 Knocked over until standing | 1.0-1.8 s in 12 of 16 tries, 2.4 s or more in 4; stiff | 1.25-1.75 s in 12 of 12 tries; limp arms and legs, pushes itself up from where it lies |
| 3 Race flights, lowest share of course in the picture | 0-19 % | 32-47 %; Cannon Cove 6 and Brolly Drop 2, where the course itself crosses open sea |
| 4 Racer moves on the screen: jump / turn / hit | 128 / 43 / 157 px | 48 / 26 / 26 px |
| 4 Racer's size, standing and at full speed | 142 and 128 px | 153 and 149 px |
| 5 Hidden behind something | not visible | even grey shape, also with hats and things that are carried |
| 6 Start line | everybody only breathes | waving, dancing, stretching, crouching for GO; JUMP, DIVE and GRAB are emotes for the player |
| 7 Coming back, changing the watched racer | camera swings through the course | hard cut |
| 8 Dive | crawling pose | flat body, arms spread, own slide |
| 10 Invert the camera | no | Settings > *Invert camera up/down* |

Since version 1.7 the costumes swing too: tails, fins, tentacles, wings and leaves, the dinosaur's tail included.

Also new: braking when you let go at full speed, an own clip for climbing a ledge, cheering towards the camera.

**Mistake found on the way:** after every hit-pause the physics caught up in one go, so the racer jumped up to 1.6 m within one picture.
Now the physics really stands still during the pause. Most of the 157 px came from this.

**Version 1.6, gap 9:** there are staged scenes now, both invented for this game (`scripts/interlude.gd`). Between rounds a floating
grandstand and soap bubbles, 6 to 7 s, can be skipped after 1 s; for the winner a whale's water spout and a golden starfish, 5 s until the catch.
The rewards screen shows the hero beside the panel, with the trophy after a win.

The rest of this page is the comparison as it was measured with version 1.4.

## The gaps, most important first

1. **Run**: our arms stay at the body (13 % of the body height on each side, Fall Guys 30-37 %), so from behind the run hardly reads.
2. **Knocked over**: one stiff pose is spun. Arms and legs should hang loose, and the racer should push itself up. In 4 of 16 tries it rolled for 2.4 s or longer.
3. **Flights at the start of races**: in 10 of 11 race rounds there are moments when 0-10 % of the picture shows the course.
4. **Camera follow**: it trails behind in jumps (128 px), turns (43 px) and hits (up to 157 px), and the racer gets 10 % smaller at full speed.
5. **Hidden racer**: behind a crowd you cannot see yourself. Fall Guys shows a grey shape.
6. **Lifeless moments**: start line, stopping, cheering with the back to the camera. Six finished clips are never used: LookAround, Wave, JumpStart, Grab, KnockBack, Tumble.
7. **Cuts**: after a fall and when changing the watched racer our camera swings through the course instead of cutting.
8. **Dive**: from behind it looks like crawling. Flat body, arms wide.
9. **Between rounds and winner**: a list of names and a circling camera, against staged scenes.
10. **Settings**: no option to invert the camera.

## Animations

| Move | Fall Guys | Wobble Rush | Verdict |
|---|---|---|---|
| Standing | breathes, arms hang; pose changes in menus | breathes (3.2 s loop), arms hang | equal in play, plain in menus |
| Waiting at the start | many racers wave and dance (players' emotes) | 31 racers only breathe | **gap** |
| Walk | not visible in the footage | own walk below 4.2 m/s | not compared |
| Run, rhythm | 0.50 s per cycle, 4.0 steps/s (same in 5 stretches) | 0.42 s per cycle, 4.8 steps/s | slightly hectic |
| Run, arms | stick out 30-37 % of the body height, bent, swinging | 13 % | **biggest gap** |
| Run, body roll | 6-7 degrees each way | 5 degrees each way | equal |
| Turning | leans into it, strongly at speed | leans up to 18 degrees sideways, 27 forward/back | equal |
| Stopping | arms drop in 0.1 s, body stretches, settles by 0.4 s | leans, then stands | small gap |
| Jump | 0.70 s in the air, one calm pose, one arm forward, one back | 0.65 s, arms up, clear pose | ours is fine |
| Landing | visible squash for 2-3 pictures, runs on after 0.1 s | squash to 0.93, own landing pose only when standing | a little weak |
| Dive | flat body, arms spread like a star; can jump out of it | 0.3 s slide + 0.3 s getting up; can jump out of it | **gap** in the pose, equal in play |
| Light hit | not clearly visible | stumble, 0.3-0.45 s | not compared |
| Knocked over | 0.8 / 1.0 / 1.15 / 1.6 / 1.7 s (5 cases), limbs limp, rolls over | 1.0-1.8 s in 12 of 16 tries, 2.4 s or more in 4; stiff pose | **gap** |
| Getting up | pushes up with the arms, 0.3-0.45 s | turns upright in 0.3 s; pressing jump is quicker | gap in the pose, ours adds the quick way up |
| Grabbing a racer | leans back, arms forward, short "strain" lines | arms forward, holds and pushes | nearly equal |
| Carrying | hugs the object in front of the body | same idea, own clip | equal |
| Climbing a ledge | not visible in the footage | 0.4 s, no pulling up to see, uses the holding pose | needs an own clip |
| Falling off | arms up, stays full size on screen | arms up, shrinks to a dot, splash with rings | different; our splash is good |
| Qualified | racer disappears in the finish | jumps or dances in place, seen from behind | ours could face the camera |
| Eliminated | thrown out of the wall of racers | sad pose, 1.8 s | different |
| Winner | about 9 s act, face to the camera: thinks, turns, leaps | 1.0 s or 1.6 s loop | **gap** |
| Rewards screen | stands, folds the arms, cheers when the crown arrives, waves | stands or cheers | gap |
| Costumes | loose parts swing along | cape, propeller and halo move; the dinosaur suit is stiff | small gap |

## Camera

| Move | Fall Guys | Wobble Rush | Verdict |
|---|---|---|---|
| Follow sideways | 0 px in 4 of 5 rounds; up to 69 px in the crowded Door Dash, back in about 0.6 s | 0 px straight on, 43 px in turns | tighten |
| Follow in a jump | 3 px (Door Dash about 100 px) | 128 px | tighten |
| Looking ahead | none | up to 1.3 m | make smaller |
| Zoom with speed | none: body 120 px standing and running | view opens 2.4 degrees, racer 142 -> 128 px | remove most of it |
| Size on screen | 158 px, 15 % of the height (with costume) | 142 px, 13 % | go a little closer |
| Place on screen | feet at 66 % of the height | 68 % | equal |
| Hits | no shake, no freeze, no zoom | shake, 0.05-0.1 s freeze, zoom, buzz; racer up to 157 px off | a matter of taste: keep it, but keep the racer centred |
| Something in the way | stays put, racer shows as a grey shape | climbs over it or slides in front, no shape | add a shape |
| Falling off | falls with the racer, hard cut after 1.0 s, racer back after 1.6 s | stays up and looks down, racer back after 1.55 s, then swings to it | cut instead of swinging |
| Flight at the start | 9-11 s, Door Dash 19 s in three shots, course always centred | 4.6 s; races lose the course | **gap** in the aim; the shorter time suits a phone |
| Countdown | about 5 s, free to look around | 3.2 s, free to look around | equal |
| GO | nothing | short zoom kick, confetti | ours adds something |
| Qualified | camera stands still, banner 3.5 s | slow motion 0.4 s, zoom, text 1.4 s | ours is livelier |
| Round over | the world freezes for 2 s behind the banner | the world runs on, 2.8 s | equal |
| Between rounds | 15 s: pulls back from you to a wall of all racers | list of names | **gap** |
| Winner | still, straight at the face, moves back for the leap | circles at 6.5 m (0.35 rad/s), often behind the racer | **gap** |
| Watching others | hard cut, settles in 0.5 s | swings through the course | cut instead |
| Turning by hand | yes, can be inverted | yes, sensitivity, cannot be inverted | add the option |
| Turning by itself | cannot be told from a video | after 2.5 s in races, can be switched off | not compared |

## Flights at the start, all rounds

Share of the picture that shows the course (`tests/moves_test.tscn -- x.csv flights`), lowest moment of the flight:
Brolly Drop 0 %, Cannon Cove 0, Summit Scramble 0, Rattle Doors 0, Whirly Way 0, Lighthouse Dash 0, Puffer Hop 1, Teeter Trouble 6,
Hammer Heights 7, Tide Rush 10, Flume Frenzy 19. In Brolly Drop the rings do not count, so the real value is higher.
Arena rounds never drop below 13 %.

## Limits

One video of the launch version; later versions may differ. The player turned the camera by hand, so automatic turning cannot be judged.
The camera's opening angle cannot be read from a video. The winner scene of Wobble Rush is described from the code, not filmed.
