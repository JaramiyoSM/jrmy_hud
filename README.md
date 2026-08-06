# jrmy_hud ✿

A cute little HUD for FiveM in my cacao + rose style. Your vitals, money, a
vehicle HUD when you drive, and a mic indicator, all in soft rounded cards with
Lucide icons.

You can drag and resize every piece wherever you want it (there's an in-game
editor), it comes in 4 looks, and it plays nice with ESX, QBCore, Qbox, or on its
own.

## What's in it

- Health, armor, hunger, thirst, stamina, and oxygen when you go underwater. The
  rings go pulsy when something gets low.
- Cash and bank, with a little +/- pop when the number changes.
- Your server id, job and grade, and the in-game clock.
- A vehicle HUD: speedo (km/h or mph), gear, fuel, seatbelt, lights, engine and
  blinkers. Only shows up when you're actually driving.
- Voice: a mic that lights up when you talk, plus the range dots (needs pma-voice
  for the range).
- It also strips the default health/armor bars off the minimap and drops a cute
  pink frame around it.
- 4 skins: kawaii (rings), bars, neon and square. Just set `Config.Design`.

## The editor

Type `/hud` in game. Everything becomes draggable, grab the little pink corner to
resize a piece, then hit Save. It remembers your layout on that client, so each
player sets it up how they like.

## Setup

Drop the folder in your resources, put `ensure jrmy_hud` in your server.cfg after
your framework, and that's it. Everything you can change is in `config.lua` with a
short note next to each option.

Nothing is strictly required, but:

- a framework (es_extended / qb-core / qbx_core) gives you money and job,
- pma-voice gives you the voice range dots,
- hunger and thirst come from esx_status on ESX, or from metadata on QB / Qbox.

## Minimap

Under `Config.Minimap`:

- `hideBars` gets rid of the native health/armor bars on the minimap. It's done in
  code, no extra files needed.
- `frame` is that pink frame around the minimap. Open `/hud` and drag or resize it
  wherever you like.
- `fit` (off by default) snaps the native GTA map to sit exactly inside that pink
  frame. Turn it on, open `/hud`, and as you move or resize the frame the real
  minimap follows it (the game draws the map, so this resizes the actual minimap to
  match your frame). If the map does not cover the frame perfectly, raise `fitScale`
  a little, and use `fitOffset` to nudge it for your resolution. For perfectly
  straight corners, also turn on `reshape` (below).
- `showOnFoot` keeps the minimap up while you're on foot, not only in a car.
- `reshape` is off by default. If you want the minimap actually cut into a
  square/circle you need a mask `.ytd` in a `stream/` folder (there are free ones
  on the cfx forums). Leave it off if you already run a minimap script.

## Credits

Made by Jaramiyo ✿. Icons from [Lucide](https://lucide.dev) (ISC), font is
[Baloo 2](https://fonts.google.com/specimen/Baloo+2) (OFL).

## License

MIT, see [LICENSE](LICENSE).
