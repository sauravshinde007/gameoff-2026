# NPC face photos

Front-facing portraits projected onto the NPC heads by `tools/blender/make_retro_character.py`.
Source art only: the game loads the baked `.glb`, not these files.

## Files
- `guest_front.png` — Ms. Carter (check-in guest)
- `mysterious_front.png` — the Room 13 Stranger
- `player_front.png` — the player (the new night manager)
- `gray_front.png` — Mr. Gray (story NPC, docs/STORY_DRAFT.md)
- `tom_front.png` — Tom, the trucker (story NPC)
- `sheriff_front.png` — Sheriff Clark (story NPC)
- `landmarks.json` — pixel positions (origin top-left) of facial points in each photo:

```json
{
  "guest": {
    "eye_left": [x, y],    "eye_right": [x, y],
    "mouth": [x, y],       "chin": [x, y],       "hairline": [x, y]
  }
}
```
`eye_left` / `eye_right` are the eyes on the left / right side **of the image**.
Optional per entry: `"vertical_scale"` (stretch the face up/down, default 1.0),
`"oval_scale"` (size of the blended face area, default 1.05).

## Photo requirements
At least 1024 px wide. Square is preferred; portrait photos also work (the projection keeps
the photo's aspect ratio). Face centred and straight-on, neutral expression, mouth closed, eyes open,
flat even lighting (no strong shadows or highlights), plain grey background, hair visible,
no glasses, hands or jewellery covering the face.

## Prompts used
- guest: "Passport-style frontal photo of a woman in her early 30s, tired but polite,
  shoulder-length dark brown hair tied back, plain face, no makeup, 1990s, neutral expression,
  mouth closed, looking straight into the camera, flat soft even studio lighting, plain grey
  background, sharp focus, photorealistic"
- mysterious: "Passport-style frontal photo of a gaunt man around 60, pale greyish skin,
  slicked-back thin dark hair, sunken cheeks, faint unsettling calm, neutral expression,
  mouth closed, looking straight into the camera, flat soft even studio lighting, plain grey
  background, sharp focus, photorealistic"
- player: "Passport-style frontal photo of an attractive young woman around 23, fair Caucasian
  skin with a light warm undertone, soft natural features, long straight chestnut-brown hair
  parted in the centre and falling behind her shoulders so the whole face is unobstructed,
  clear hazel-brown eyes, subtle natural makeup, a faint hint of nervous curiosity, neutral
  expression, mouth closed, looking straight into the camera, wearing a burgundy collared shirt,
  flat soft even studio lighting, plain grey background, sharp focus, photorealistic"
- gray: "Passport-style frontal photo of an ordinary-looking man in his mid-40s, average Caucasian
  features, forgettable plain face, light olive-tan weathered skin, short neatly combed medium-brown
  hair with light grey at the temples, clean-shaven with a faint shadow of stubble, calm patient
  grey-blue eyes, a mild polite composure with nothing threatening about it, neutral expression,
  mouth closed, looking straight into the camera, wearing a tan canvas work jacket over a plain grey
  collared work shirt, 1990s, flat soft even studio lighting, plain grey background, sharp focus,
  photorealistic"
- tom: "Passport-style frontal photo of a good-looking man around 28, long-haul trucker, light tan
  Caucasian skin from time on the road, strong jaw, confident heavy-lidded eyes, short messy
  sandy-brown hair with a slightly cocky swept fringe, light stubble, a faint smug self-assured look
  as if he thinks he is charming, neutral expression, mouth closed, looking straight into the camera,
  no cap, wearing a faded red flannel shirt over a plain white t-shirt, 1990s, flat soft even studio
  lighting, plain grey background, sharp focus, photorealistic"
- sheriff: "Passport-style frontal photo of a man around 35, rural county sheriff, plain honest
  Caucasian face, lightly tanned skin, short tidy dark-brown regulation haircut, clean-shaven, steady
  patient brown eyes, calm and quietly trustworthy, neutral expression, mouth closed, looking straight
  into the camera, no hat, wearing a khaki-tan sheriff's uniform shirt with collar and a small badge
  on the chest, 1990s, flat soft even studio lighting, plain grey background, sharp focus,
  photorealistic"

The story NPCs' outfits (in `tools/blender/make_retro_character.py`, `RETRO`) copy the clothes in
their photos: Gray's open tan canvas work jacket over a grey shirt (built in 3D by
`add_work_jacket`: a shell copied from the body, cut open down the front and at the sleeve
ends with straight planes, with hem, fold-over collar and lapels and lower pockets; dark navy
trousers), Tom's open red plaid flannel over a
white tee with jeans (built the same way as Gray's jacket: an open plaid shirt shell with a
plaid shirt tail, shirt collar, chest pocket flaps and buttons, and a brown belt in the opening), and the sheriff's deputy uniform. The sheriff also gets real geometry on
top of the painted clothes (`add_uniform_gear`): duty belt with buckle, holster and gun grip,
magazine pouch, radio pouch, cuff case, epaulettes, chest pocket flaps, a star badge, a name
plate, short-sleeve hems, a watch and a brown felt cowboy hat (cord band with gold beads, gold star). Each part is skinned from the nearest
body vertex; the hat is skinned rigidly to the head.

## Rebuild
```
blender -b -P tools/blender/make_retro_character.py -- --variant guest --out assets/models/characters/guest.glb
blender -b -P tools/blender/make_retro_character.py -- --variant mysterious --out assets/models/characters/mysterious_guest.glb
blender -b -P tools/blender/make_retro_character.py -- --variant player --out assets/models/characters/player.glb
blender -b -P tools/blender/make_retro_character.py -- --variant player --headless --out assets/models/characters/player_fp.glb
blender -b -P tools/blender/make_retro_character.py -- --variant gray --out assets/models/characters/gray.glb
blender -b -P tools/blender/make_retro_character.py -- --variant tom --out assets/models/characters/tom.glb
blender -b -P tools/blender/make_retro_character.py -- --variant sheriff --out assets/models/characters/sheriff.glb
```
The player needs both: `player.glb` is the full body (CCTV, shadows), `player_fp.glb` is the
headless first-person body (`scripts/player/player_body.gd`).

A variant with no `<variant>_front.png` builds with the stock MakeHuman face.
