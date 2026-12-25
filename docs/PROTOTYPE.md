# Prototype 1 Document

**Project:** Mountain World — survival, trekking, and learning to live with the land  
**Working pack:** Anira, a fictional Himalayan-style valley  
**Document purpose:** lock what Prototype 1 is, how it is built, and how later mountains reuse the same format  
**Status:** design lock, with a first playable build in `game/`. Findings and changes are in [REVIEW.md](./REVIEW.md)  
**Audience:** design, engineering, art, audio, and anyone improvising a new mountain pack

This document is the source of truth for Prototype 1. If a later idea conflicts with this file, either change this file on purpose or leave the idea for a later prototype.

---

## 1. One-sentence prototype

A solo player’s jeep dies on a wet mountain road; they leave the modern cabin, walk a short Himalayan-style forest, stay alive through dusk and a storm, and learn a few real items and practices by doing them.

If that first walk, about 20–35 minutes for a new player, feels like being there, the format is proven.

---

## 2. What this prototype is for

Prototype 1 exists to answer five questions:

1. Does the shift from **car** to **trail** feel clear and emotional?
2. Does **walking, weather, cold, and fire** feel physical?
3. Can a player **learn items and practices** without a classroom?
4. Can the valley be authored as a **reusable mountain pack**?
5. Does a new player want to keep walking into the rest of the mountain?

Prototype 1 is a proof of feel and format. It is not the full studio game, not a Roblox-scale platform, and not a cinematic final product.

---

## 3. Product locks

These decisions are fixed for Prototype 1 unless this document is revised.

| Topic | Lock |
| --- | --- |
| World | Fictional valley, inspired by Himalayan forest and high-mountain life |
| Pack 1 name | Anira |
| Fantasy | Arrive by machine, continue by older ways of living with nature |
| Camera | First-person |
| Players | Solo |
| Session | About 20–35 minutes for a first walk |
| Difficulty | Story survival: recoverable failure |
| Goal of play | Reach shelter, survive the night, learn, arrive at the trail end |
| Engine | Godot 4 |
| Language | GDScript |
| Platform | Desktop, local save |
| Multiplayer | None |
| Accounts / backend | None |
| Combat | None |
| Summit fantasy | Not in this prototype |

### Why these locks

- A fictional valley keeps design freedom and avoids turning a real people’s land into a game map.
- First-person sells rain, breath, fire, and inspection of items.
- Solo keeps the first proof about the mountain, not netcode.
- Recoverable failure lets testers learn.
- Godot 4 is enough to prove walk, weather, journal, and pack data.
- Roblox-like social systems come after the walk feels true.

---

## 4. Relationship to Roblox and real game stacks

Prototype 1 matches the **game client** layer of a real game app: world, input, simulation, UI, local save.

It does **not** include the platform layers that make Roblox or a live online game:

- hosted multiplayer
- accounts and friends
- chat, voice, moderation
- cloud saves
- payments, avatars, creator tools
- phone-to-console publishing

That is intentional. Copy Roblox’s later habits — data-driven places, streamed worlds, server authority, safety — after Prototype 1 works.

| Phase | Stack | What it proves |
| --- | --- | --- |
| Prototype 1 | Godot 4 desktop client, local save | The trek feels real |
| Vertical slice | Same, stronger art and audio | The first day in Anira can ship as a demo |
| Co-op | Dedicated session, 2–4 players | Shared fire and trail work |
| Live mountain | Backend: auth, cloud journal, friends, events | People return |
| Studio platform | Hosting, creator tools, many packs | Reuse at studio scale |

If the product later becomes a Roblox experience, this document’s **pack format, items, practices, and first-hour beats** still apply. Only the engine and platform change.

---

## 5. Reusable mountain format

Every mountain, including Anira, fills the same slots. Prototype 1 must already use this format so Pack 2 is an improvisation, not a rewrite.

| Slot | Always the same | Prototype 1 fill (Anira) |
| --- | --- | --- |
| Arrival | Modern threshold | Jeep on the Broken Road |
| Break | Modern route fails | Landslide / flood, engine dies, phone loses signal |
| Walk | Trek and read the land | Road → cedar path → river → spring → cave |
| Needs | Body systems | Warmth, wetness, stamina, hunger-lite, orientation |
| Items | Inspectable, journaled objects | 14 items |
| Practices | Watch, try, need later | About 6 practices |
| People | At least one local teacher | One trail keeper |
| Journal | Items, Practices, Places | Same three tabs |
| Hub | Shelter and save | Car and cave |
| End | A reason to stop or continue | Viewpoint / Kel’s edge, then rest |
| Climate | Day cycle + weather states | Day, dusk, night; rain, fog, clearing cold |
| Data | Pack files, not hardcoded one-offs | `packs/anira/` |

### Improvisation rule

To invent a new mountain:

1. Copy the pack template.
2. Keep core systems unchanged.
3. Replace arrival, break, bands, items, practices, people, sounds, and manners.
4. Keep the journal structure, HUD, save flow, and inspect gesture the same.

A new pack is successful when a Prototype 1 player can start it without relearning the game.

See [MOUNTAIN_PACK_FORMAT.md](./MOUNTAIN_PACK_FORMAT.md) for the blank template and [packs/anira.md](./packs/anira.md) for the filled Anira pack.

---

## 6. Player experience, beat by beat

### Beat 0 — Title and start

- Game title, one line of purpose, Start, Continue if a save exists.
- No long lore dump.

### Beat 1 — In the jeep

- First-person or seated view inside the jeep.
- Rain on glass, wipers optional, heater feel, dying radio.
- Player can look, open the glovebox, and read a short trail note signed by the keeper. The note carries the first two rules, “river first, then spring” and “in cloud, listen”, because the player needs them long before meeting the keeper.
- Teach: look, interact, pack.

### Beat 2 — The break

- Road ends. Engine dies. Lights weaken. Phone map fails.
- The car remains as shelter, storage, and landmark.
- Player chooses what to carry. Overpacking slows the walk.

### Beat 3 — Leave the road

- First steps on mud and forest path.
- Footsteps change. River sound becomes the compass.
- Fog arrives when the player reaches the cedars, or at 17:10 if they are slow. This is the fog beat that `fog_river` depends on.
- Objective, spoken by the world more than by UI: follow water to the spring.

### Beat 4 — Forest and river

- Cedar belt, poor sightlines, wet wood vs dry wood.
- River water looks easy and is the wrong first drink if silty; spring is better.
- Optional inspect of berry and lookalike.

### Beat 5 — Spring

- Drink or fill. Journal entry for water.
- Path continues to cave or rest wall.

### Beat 6 — Keeper

- One local person at or near the shelter edge.
- They show, they do not lecture: fire in a windbreak, or trail manners, or both.
- Greeting and not trampling the camp edge matter.

### Beat 7 — Dusk, fire, storm

- Light falls. Temperature drops. Rain or wind returns.
- Player builds fire, uses clothing layers, stays dry enough.
- Night tests what was learned. The player rests until first light, and the cold wakes them early if the fire was not good enough.

### Beat 8 — Trail end and journal

- In the morning, a short walk to Kel’s edge. The player may also go up at night, and the ending says so.
- One strong vista.
- Journal shows discovered items, practices, and places.
- Rest saves. Player may return toward the car.

### Failure and recovery

- If warmth runs out, or the player is exhausted while already very cold, they wake cold at the last shelter: car or cave. Two hours are lost.
- No harsh permadeath.
- The journal keeps what was already learned.

---

## 7. World slice

Prototype 1 is one connected bowl, not an open world.

### Required places

| Place ID | Name | Role |
| --- | --- | --- |
| `broken_road` | Broken Road | Arrival, car, first shelter |
| `jeep` | The jeep | Threshold, storage, heater memory |
| `cedar_path` | Cedar Path | First forest walk, wood, getting turned around |
| `river_anira` | River Anira | Sound compass, wrong or risky water |
| `high_spring` | High Spring | Safe water lesson |
| `rest_cave` | Rest Cave | Night shelter, save |
| `keeper_camp` | Keeper’s edge | Teaching beat |
| `trail_end` | Kel’s edge / viewpoint | Vista and prototype ending |

### Required world behaviors

- Day, dusk, night with readable light change
- Rain, fog, clearing cold
- Footing change: road, mud, forest path, wet rock
- Landmarks the player can name after one session
- Fog reduces useful distance and weakens the car compass
- The car stays in the world after the player leaves

### Out of the slice

Full valley, high pass, seasons, monsoon week, large village, rope bridge, climb system, second mountain.

---

## 8. Core systems

Each system below must exist in a simple form. Depth can grow later; absence cannot.

### 8.1 Movement and feel

- Walk, look, crouch, interact, hold to listen
- Keyboard and a default controller layout
- Slope and pack weight slow the player
- Stamina drains on faster movement and steep ground
- Footsteps depend on surface
- Cold breath, rain on view, wind in trees
- No parkour, no full climbing

### 8.2 Body

| Need | Prototype meaning |
| --- | --- |
| Warmth | Drops in wet, wind, night; rises near fire, shelter, dry layers |
| Wetness | Rises in rain and river; worsens warmth |
| Stamina | Limits hurry and climb of the short steep path |
| Hunger-lite | Slow drain; one food item can help; not a full cooking sim |
| Water-lite | Slow drain; the spring refills it cleanly, the river refills it and makes the player ill for a while |
| Orientation | Compass/map help in clear weather; fog forces river, landmarks, keeper advice |

HUD shows these only as much as needed. When the player is stable, HUD can fade.

### 8.3 Pack and items

- Limited carry
- Inspect an item in hand or in world
- Use, drop, store in car
- Every prototype item has journal data: name, look, use, do-not, place found

### 8.4 Fire

- Needs tinder or dry starter, dry wood, and some shelter from wind
- Wet wood fails or smokes poorly
- Fire raises warmth and marks a camp
- Fire is the first real exam

### 8.5 Water

- Spring: safer drink
- River: possible, with a journal warning; boiling can be a later upgrade if time allows
- Prototype minimum: spring is the taught source

### 8.6 Weather and time

- Session clock moves from afternoon/rain toward night
- Weather changes footing, visibility, wetness, and fire difficulty
- Player can wait or rest to advance time at shelter

### 8.7 Journal and learning

Learning is a verb chain:

**See → Inspect → Ask or watch → Try → Keep → Need later**

Journal tabs:

1. **Items**
2. **Practices**
3. **Places**

Unknown entries appear as sketches or “?” until earned. No quiz popup in a storm. The night is the test.

### 8.8 People

- One keeper NPC
- Short lines, local and practical
- Can demonstrate one action
- Attitude improves if the player arrives carefully

### 8.9 Save and rest

- Save at car or cave when resting
- Continue restores place, body, pack, journal, time of day
- New game resets the slice

### 8.10 Audio

Prototype-grade but spatial:

- rain, river, footsteps, fire, wind, radio, keeper voice or simple presence
- silence is allowed

---

## 9. Prototype content counts

| Content | Count | Notes |
| --- | --- | --- |
| Places | 8 | Listed above |
| Journal items | 14 | Listed below |
| Practices | 6 | Listed below |
| NPCs | 1 | Keeper |
| Weather states | 3 | Rain, fog, clearing cold |
| Shelters / saves | 2 | Car, cave |
| End vistas | 1 | Trail end |
| Playable routes | 1 main + small recovery loops | Getting lost must be recoverable |

### 9.1 Items

| ID | Item | Player should learn |
| --- | --- | --- |
| `dead_cedar` | Dead cedar wood | Good fire fuel if dry enough |
| `wet_wood` | Wet wood | Smokes, poor heat, dry it or leave it |
| `tinder` | Resin or dry tinder | Fire needs a dry start |
| `spring_water` | High spring water | Preferred drink |
| `river_water` | River water | Easy to reach, not the first choice |
| `wool_layer` | Wool layer | Warmth, better when not soaked through |
| `rain_shell` | Rain shell | Keeps wetness down |
| `boots` | Trail boots | Wet boots chill the body |
| `walking_stick` | Walking stick | Steep wet path is safer |
| `cord` | Cord | Simple bind / kit fantasy |
| `blade` | Simple blade | Cut cord, prepare tinder; not a weapon loop |
| `berry_edible` | Edible berry | Food, only after inspect or teaching |
| `berry_lookalike` | Lookalike berry | Do not eat |
| `car_compass` | Car compass or phone map | Works until fog and dead signal |

The count is 14. `cord` and `blade` stay separate because each does a different job: cord lets the player carry more wood, and the blade shaves tinder. The lookalike berry must stay.

The jeep also holds two heavy extras, a tool kit and a crate of bottles. They exist so that `leave_weight` is a real choice, and they have no journal entry.

### 9.2 Practices

| ID | Practice | How it is learned | How night tests it |
| --- | --- | --- | --- |
| `leave_weight` | Leave the heavy car kit | Breakdown + pack weight | Slow, cold arrival |
| `drink_spring` | Prefer the spring | Inspect water + keeper or journal | Thirst / bad water hint |
| `dead_wood` | Take dead wood, leave living trees | Inspect + keeper | Fire fails or world note |
| `windbreak_fire` | Build fire in shelter from wind | Try + keeper demo | Storm kills exposed fire |
| `fog_river` | In fog, stop, listen, and follow river sound | Fog beat, path fade, listen | Getting lost |
| `arrive_well` | Greet, do not trample the camp edge | Keeper reaction | Help withheld or delayed |

### 9.3 Places journal

Each required place gets a short entry when first reached: what it is, why it matters, one practical note.

---

## 10. UX

### First-hour teaching

- Start in the car so controls appear in a safe cabin
- Breakdown creates the need to walk
- River sound guides before a quest arrow does
- One human shows; text stays short
- Journal records discovery automatically

### Screens

- Title
- Pause
- Pack
- Journal
- Rest / save
- Minimal HUD: warmth, wet, stamina, time, interact prompt

### Diegetic preference

- Paper note or car phone for early direction
- Compass as an object
- Fire, wet clothes, and shivering as state, not only bars

### Readability

A tester should know, at a glance: I am wet, I am cold, I am lost, it is getting dark.

### Accessibility for Prototype 1

Must have:

- remappable basic controls if cheap in Godot
- subtitle lines for keeper speech
- HUD on/off or always-on option
- hold vs toggle for sprint if sprint exists

Can wait:

- full colorblind suite
- motion-sickness camera lab
- screen reader completeness

---

## 11. Look, sound, and tone

### Tone

Quiet, physical, respectful. Wonder first. Danger comes from weather, night, and poor choices.

### Art for Prototype 1

- Believable, not final photoreal
- Wet bark, mud, jeep paint, dusk, firelight
- One memorable vista
- Placeholder assets allowed if scale and mood hold

### Audio for Prototype 1

Half of immersion. River and rain must locate the player in space.

### Culture and learning honesty

- Anira is fictional
- Practices should still be plausible mountain practices: fire, water, clothing, trail manners, take little
- Do not invent miracle herbs
- Do not use sacred objects as loot
- Journal “do not” notes are part of learning

---

## 12. Tech stack for Prototype 1

| Layer | Choice |
| --- | --- |
| Engine | Godot 4.x |
| Language | GDScript |
| Renderer | Godot 4 3D, fog, rain particles, simple wetness |
| Content | Data files for items, practices, places, dialogue |
| Save | Local |
| Input | Keyboard/mouse, plus a default controller layout |
| Build | Desktop |
| Tools | Git, Godot editor |

### Suggested project shape

```text
game/
  core/          walk, look, interact, pack, body, save
  systems/       weather, time, fire, water, journal
  packs/
    anira/       map slice, items, practices, audio, keeper lines
  ui/            HUD, pack, journal, rest
docs/
  PROTOTYPE.md
  MOUNTAIN_PACK_FORMAT.md
  packs/anira.md
```

### Engineering rules

- Core code must not hardcode Anira names, item lists, or keeper lines
- Pack data owns names, text, weather tuning, and content counts
- A missing pack field must stop the game and name the file and field
- Prototype can use placeholder meshes; it cannot use placeholder learning data

### Explicitly later tech

Unreal Engine 5, dedicated servers, accounts, mobile, creator tools, photogrammetry pipeline.

---

## 13. In scope and out of scope

### In Prototype 1

- Jeep arrival and breakdown
- Leave the car with a limited pack
- Forest, river, spring, cave, keeper, viewpoint
- Warmth, wet, stamina, fire, water, night, fog
- 14 items, 6 practices, journal
- Recoverable failure
- Local save
- Data-driven Anira pack

### Out of Prototype 1

- Co-op and social hubs
- Full Anira and high pass
- Seasons and live events
- Hunting and combat
- Crafting trees and building
- Altitude sickness and climbing gear
- Large village simulation
- Second famous mountain, except as a paper improvisation using the template
- Photo network, cosmetics, monetization
- Final cinematic art
- Backend and accounts

---

## 14. Success bar

Prototype 1 is done when a new player can:

1. Understand the car-to-trail shift without a long tutorial
2. Feel cold, wet, tired, and relieved by fire
3. Learn at least three items and two practices from play
4. Get a little lost in fog and recover using the land
5. Finish the slice and want to keep walking
6. Open the journal and explain one “do not” rule in their own words

### Playtest script

1. Watch a new player with no explanation beyond “play.”
2. Note where they get stuck, cold, or bored.
3. Ask what the spring, dead wood, and fog taught them.
4. Ask whether they remember the car as a place.
5. Ask which other mountain they would want next. If they can imagine it in the same game, the format is working.

### Fail conditions

- Player never leaves the car fantasy and the trail feels like a walking corridor
- Survival meters exist but weather and fire do not change decisions
- Journal is a lore book that play never needs
- Anira content is hardcoded so a second mountain would require a rewrite
- Testers finish and cannot say what they learned

---

## 15. Build order

Build in this order. Do not start later art polish before the walk loop works.

1. Godot project, first-person walk, interact
2. Greybox slice: road, path, river, spring, cave, viewpoint
3. Jeep interior and breakdown beat
4. Pack weight and item pickup
5. Body: wet, warmth, stamina
6. Time, rain, fog, night
7. Fire and water
8. Journal data and inspect
9. Keeper and six practices
10. Save / rest / recovery
11. Audio pass and one vista
12. Playtest against the success bar

---

## 16. After Prototype 1

| Next | What it adds |
| --- | --- |
| Prototype 2 | Cave to Kel edge, more plants, paper map, one restricted grove |
| Vertical slice | Full first day and night in Lower Anira, stronger look and sound |
| Co-op | Shared pack, shared fire, simple signals |
| Pack 2 paper test | Fill the template for a second famous-style range, even before art |
| Live layer | Only after people want to return to the mountain |

---

## 17. Open decisions that do not block Prototype 1

These can stay recommended defaults:

| Decision | Default for now |
| --- | --- |
| Who the player is | Outsider whose jeep dies on the Broken Road |
| Why they came | A letter, a relative, or a seasonal gathering in Kel |
| Camera toggle to third-person | Later, useful for co-op |
| Hard “Mountain” difficulty | After story survival works |
| Real famous mountain vs fictional | Fiction first; famous ranges later with research and advisors |

If any of these defaults change, update Section 3 and the Anira pack file together.

---

## 18. Document map

| File | Use |
| --- | --- |
| [PROTOTYPE.md](./PROTOTYPE.md) | What Prototype 1 is and how to judge it |
| [MOUNTAIN_PACK_FORMAT.md](./MOUNTAIN_PACK_FORMAT.md) | Blank reusable format for any mountain |
| [packs/anira.md](./packs/anira.md) | Filled Pack 1 content for improvisation and build |

When improvising, copy the format, fill a new pack file, and keep Prototype 1 systems stable.
