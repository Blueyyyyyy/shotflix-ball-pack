# ShotFlix Ballpack 1

I made 10 balls including my own signature ball.

| Chalk Line | Bubble Wrap | Iron Bloom | ShotFlix | Riso Pop |
| :---: | :---: | :---: | :---: | :---: |
| ![Chalk Line](previews/chalk-line.png) | ![Bubble Wrap](previews/bubble-wrap.png) | ![Iron Bloom](previews/iron-bloom.png) | ![ShotFlix](previews/shotflix.png) | ![Riso Pop](previews/riso-pop.png) |

| Jelly Mold | Wood Inlay | Static Ball | Tornado | Magic 8 Ball |
| :---: | :---: | :---: | :---: | :---: |
| ![Jelly Mold](previews/jelly-mold.png) | ![Wood Inlay](previews/wood-inlay.png) | ![Static Ball](previews/static-ball.png) | ![Tornado](previews/tornado.png) | ![Magic 8 Ball](previews/magic-8-ball.png) |

Pick a ball in **Customize > Local**. The pack's **Settings** page lists what each ball does.

Requires Ballest Plugin Manager 0.40.5 or newer.

## Credits

If you use or adapt my original ball designs or artwork from ShotFlix Ballpack 1 in a future project, please credit @ShotFlix and link to my GitHub profile.

> Ball designs and artwork by @ShotFlix ([GitHub](https://github.com/Blueyyyyyy))

## Updates

### v1.1.2

Removed the laser re-equip workaround and temporary countdown model. Pack 1 now uses the host’s built-in recovery and no longer calls the unsupported Cosmetics::RemoveBall API. Jelly Mold retains its travel-based rotation.

The host handles finish detection and laser recovery. The pack applies no timing adjustment.

### v1.1.1

- Jelly Mold holds its pose in Customize. In play, its rotation follows the ball's travel. I also normalized the rotation after each roll to limit drift.
- Disabling Pack 1 clears its effects and removes its ten skins from Customize.
- I raised the script timeout to 125 ms to give the pack more time to load its models.

### v1.1.0

- I fixed how the pack restores ball skins after laser deaths and quick restarts. The ball starts at the same size, and the countdown runs once.
- I kept Tornado's lightning flashes inside the ball and anchored the clouds while the funnel moves.
- I tested all 10 balls in replays and personal-best ghosts. They use the Public skin you've selected in Ballest, and I added a note about that in Settings.
- I updated the plugin description to list all 10 balls, added an icon with the full lineup, and corrected the spelling of ShotFlix.
- I added a larger labeled lineup and white ball descriptions to Settings and removed the extra Ball Pack button from the Home Screen. The Home Screen uses simpler placeholder models.
