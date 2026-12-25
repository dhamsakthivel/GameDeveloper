# Mountain Pack Format

Use this template to reuse the game on a new mountain and to improvise without breaking Prototype 1.

Copy this file to `docs/packs/<pack_id>.md`, fill every slot, then author matching data under `game/packs/<pack_id>/`.

The core game stays the same. The pack changes place, items, practices, people, weather, and story.

---

## 0. Pack identity

| Field | Fill |
| --- | --- |
| Pack ID | |
| Display name | |
| Real-world inspiration | Fictional / inspired by / researched real range |
| Fantasy line | One sentence |
| Player role | |
| Why the player is here | |
| Prototype or full pack | |

### Ethics and research

- Advisors needed:
- Restricted or sacred places:
- Practices a visitor may learn:
- Things the player must not take or perform:
- Safety truths of this range:

---

## 1. Format slots

Every pack fills these slots. Do not invent a new core loop unless the prototype document is revised.

| Slot | Pack fill |
| --- | --- |
| Arrival threshold | |
| Break / modern failure | |
| Walk and first compass | |
| Elevation or landscape bands | |
| Body needs that matter here | |
| Items | |
| Practices | |
| People | |
| Journal places | |
| Hub and save points | |
| High landmark or trail end | |
| Day / night character | |
| Weather states | |
| Wildlife or animal signs | |
| Ending | |

---

## 2. Arrival and break

- Vehicle or threshold:
- What still works at the start:
- What fails:
- What remains in the world afterward:
- What the player may carry:
- First emotion to hit:

---

## 3. Landscape bands

List 3–5 bands for a full pack. Prototype packs may use a smaller slice of these bands.

| Band | Look | Footing | Sound | Danger | Gift |
| --- | --- | --- | --- | --- | --- |
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |

---

## 4. Places

| Place ID | Name | Band | Role in play | Save? | Journal note |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

Prototype minimum: arrival, path, water, shelter, teacher, trail end.

---

## 5. Climate

| State | When | Play effect | Sound / look |
| --- | --- | --- | --- |
| | | | |

- Day length feel:
- Night danger:
- Season of this pack build:
- What weather should teach:

---

## 6. Body needs

Mark which needs are active and what locally causes them.

| Need | Active? | Local causes | Local relief |
| --- | --- | --- | --- |
| Warmth | | | |
| Wetness | | | |
| Water | | | |
| Food | | | |
| Stamina | | | |
| Orientation | | | |
| Injury | | | |
| Altitude | | | |
| Other | | | |

---

## 7. Items

Use the shared categories. Fill local names and truths.

Categories: clothing, carry, fire/heat, water, plants/food, materials, shelter, trail craft, danger.

| Item ID | Category | Local name | Where found | Season | Use | Do not | Journal unlock |
| --- | --- | --- | --- | --- | --- | --- | --- |
| | | | | | | | |

Prototype target: about 12 items, including at least one lookalike or danger item.

---

## 8. Practices

| Practice ID | Name | Watch | Try | Later test | Local manner or limit |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

Prototype target: about 6 practices. Full pack target: 15–25.

Shared practice families to draw from:

1. Reading weather
2. Reading trail
3. Camp craft
4. Fire or local heat craft
5. Water craft
6. Food craft
7. Plant knowledge
8. Animal manners
9. Care of forest, terrace, or pasture
10. Building with the land
11. Travel in company
12. Hospitality
13. Seasonal calendar
14. Restricted places
15. Repair
16. Rescue and self-rescue

---

## 9. People

| Person ID | Role | Where | What they show | What they refuse | Greeting / manner |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

---

## 10. Wildlife and signs

| Sign or animal | Where | What it tells the player | Player response |
| --- | --- | --- | --- |
| | | | |

---

## 11. Story spine

- Now:
- Need:
- Deeper older route or knowledge:
- Ending choices:
- What the threshold object means at the end:

---

## 12. Learning outcomes

After this pack, a player should be able to say:

1.
2.
3.
4.
5.

---

## 13. Audio and look keys

- Signature skyline:
- Signature light:
- Signature sounds:
- Music rule:
- One vista that sells the pack:

---

## 14. Data files expected in engine

```text
game/packs/<pack_id>/
  pack.json
  places.json
  items.json
  practices.json
  people.json
  weather.json
  layout.json
  dialogue/<name>.json
  audio/            optional
```

Core systems read these files. Pack authors do not fork movement, journal, HUD, or save.
Copy `game/packs/anira/` as a starting point, then run `godot --path game -- --pack=<pack_id>`.
If something is missing or misspelled, the game stops and lists each file and field.

| File | What it holds |
| --- | --- |
| `pack.json` | Title, starting clock and pack, shelter storage, carry limits, arrival text, body and fire tuning, recovery, guidance, ending |
| `places.json` | `id`, `name`, `save`, `note`, `practical` (one useful line), `thought` (said on first arrival) |
| `items.json` | `id`, `name`, `category`, `look`, `use`, `do_not`, `kg`. Optional: `effects` when used, `worn` effects while carried, `fire` (`tinder`, `dry`, `wet`), `carve_into`, `dries_into`, `source` for things that cannot be picked up |
| `practices.json` | `id`, `name`, `text`, `limit`, and three lists of events: `watch`, `try`, `test` |
| `people.json` | `id`, `name`, `place`, `dialogue` |
| `dialogue/*.json` | Lines in priority order. The first entry whose `needs` are met and `without` are absent is spoken. `emits` records an event |
| `weather.json` | Sunrise, sunset, clock speed, weather states, schedule, air temperature by clock |
| `layout.json` | Paths and water as `[x, height, z]` points in metres, levelled `pads`, `places`, `structures`, `props`. North is negative z |

### Events a practice can wait for

`inspect:<item>`, `gather:<item>`, `use:<item>`, `reached:<place>`, `reached_in_fog:<place>`,
`reached_before_dark:<place>`, `trampled:<person>`, `read_note`, `breakdown`, `left_light`, `fire_lit`,
`fire_lit_sheltered`, `fire_failed`, `compass_in_fog`, `followed_water_in_fog`, `cut_living`, `rested_night`,
`rested_by_fire`, `rested_watered`, and anything a dialogue entry emits.

### Structure types

`vehicle`, `landslide`, `cave`, `camp`, `spring`, `vista`, `marker`. A new mountain that needs something else,
such as a bridge, adds one builder in `game/world/world_builder.gd`.
Known limit: this version supports one vehicle, one cave and one camp per pack.

---

## 15. Ready checklist

A pack is ready for play when it has:

- [ ] Arrival and break
- [ ] Walkable slice or route
- [ ] Day/night and weather that change decisions
- [ ] Body needs that match the climate
- [ ] Items with use and do-not
- [ ] Practices that are shown, tried, and tested later
- [ ] At least one teacher or local witness
- [ ] Journal places
- [ ] Save / shelter
- [ ] Trail end or high landmark
- [ ] Learning outcomes
- [ ] No sacred loot
- [ ] Same controls and journal as every other pack

---

## 16. Improvisation prompts

Use these when inventing, not when randomly adding features:

- What fails first here: road, weather, altitude, water, crowd, wind?
- What does a local person know that a visitor does not?
- Which modern item becomes useless, and which older practice replaces it?
- What should the player leave untouched?
- What sound tells the player they are lost?
- What does one night here demand?
- If this pack were removed, which core system would still work? If none, the pack has leaked into the core.
