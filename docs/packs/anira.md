# Pack: Anira

Filled mountain pack for Prototype 1.  
Format: [MOUNTAIN_PACK_FORMAT.md](../MOUNTAIN_PACK_FORMAT.md)  
Prototype rules: [PROTOTYPE.md](../PROTOTYPE.md)

---

## 0. Pack identity

| Field | Fill |
| --- | --- |
| Pack ID | `anira` |
| Display name | Anira |
| Real-world inspiration | Fictional valley inspired by Himalayan forest and high-mountain life |
| Fantasy line | The jeep dies on the Broken Road; the older path to Kel still holds. |
| Player role | Outsider visitor |
| Why the player is here | Traveling toward Kel with a letter, a relative, or a seasonal gathering |
| Prototype or full pack | Prototype 1 slice of Lower Anira |

### Ethics and research

- Advisors needed: later, for language tone, dress, and mountain manners; Prototype 1 stays fictional and modest
- Restricted or sacred places: none playable in Prototype 1; a grove can appear in Prototype 2
- Practices a visitor may learn: fire, water, clothing, dead wood, fog walking, greeting
- Things the player must not take or perform: living trees for casual fuel; food from an unidentified lookalike
- Safety truths of this range: rain, fog, night cold, wet slopes, rising river sound

---

## 1. Format slots

| Slot | Pack fill |
| --- | --- |
| Arrival threshold | Jeep on the Broken Road, rain |
| Break / modern failure | Road blocked, engine dies, phone loses signal |
| Walk and first compass | Follow the path to the cedars, then listen and keep the river on the left |
| Elevation or landscape bands | Road cut, cedar forest, river, spring rise, cave shelf |
| Body needs that matter here | Warmth, wetness, stamina, hunger-lite, orientation |
| Items | 14 journal items |
| Practices | 6 listed below |
| People | One trail keeper |
| Journal places | 8 prototype places |
| Hub and save points | Jeep, Rest Cave |
| High landmark or trail end | Kel’s edge viewpoint |
| Day / night character | Wet afternoon into cold dusk and night |
| Weather states | Rain, fog, clearing cold |
| Wildlife or animal signs | Bird quiet in fog; optional distant langur or pheasant call |
| Ending | Reach the viewpoint, read the journal, rest |

---

## 2. Arrival and break

- Vehicle or threshold: older jeep, wet glass, weak radio
- What still works at the start: look, lights for a moment, glovebox, cabin as dry space
- What fails: road ahead, engine, reliable phone map
- What remains in the world afterward: jeep as shelter, storage, landmark
- What the player may carry: limited pack; extra bottles and car kit become weight
- First emotion to hit: the cabin is no longer enough

---

## 3. Landscape bands

Prototype 1 uses a slice of Lower Anira.

| Band | Look | Footing | Sound | Danger | Gift |
| --- | --- | --- | --- | --- | --- |
| Broken Road | Cut slope, mud, stalled jeep | Wet packed earth, rock | Rain, ticking metal, radio | Exposure once outside | Shelter and kit |
| Cedar Path | Tall wet forest, low light | Needles, roots, mud | Drips, muffled wind | Getting turned around | Dead wood, stick |
| River Anira | Fast brown-clear water | Wet stone | Constant river voice | Cold water, false drinking ease | Direction |
| Spring and cave shelf | Moss, rock, darker hollow | Slick stone | Spring trickle, then quiet | Night cold | Safe water, sleep, fire |

Full-pack bands for later: rhododendron slope, meadow shelf, Kel village, high pass.

---

## 4. Places

| Place ID | Name | Band | Role in play | Save? | Journal note |
| --- | --- | --- | --- | --- | --- |
| `broken_road` | Broken Road | Road | Arrival and return landmark | No, save is the jeep | The modern route ends here. |
| `jeep` | The jeep | Road | Threshold, storage, shelter | Yes | A cabin can keep rain off. It cannot walk the valley. |
| `cedar_path` | Cedar Path | Forest | First trek, wood, disorientation | No | Stay with the used path. Living trees hold the slope. |
| `river_anira` | River Anira | River | Compass in fog | No | Follow the sound. Do not trust the water as first drink. |
| `high_spring` | High Spring | Spring | Safe water | No | Clear and high is the better source. |
| `rest_cave` | Rest Cave | Cave | Night shelter | Yes | Wind dies here. Fire still needs a dry start. |
| `keeper_camp` | Keeper’s edge | Cave / trail | Teaching beat | No | Arrive quietly. Ask, then watch. |
| `trail_end` | Kel’s edge | Viewpoint | Prototype ending | No | The village is close. The mountain is larger than the road. |

---

## 5. Climate

| State | When | Play effect | Sound / look |
| --- | --- | --- | --- |
| Rain | Opening, and the storm beat with full wind from 20:15 | Wetness up, fire harder, mud slower | Rain on leaves, jeep roof, hood |
| Fog | On reaching the cedars, or 17:10 | Compass weak, path short, river becomes guide | Soft world, close trees |
| Clearing cold | From 18:20 until the storm, then from 01:30 | Temperature drop, breath visible, fire precious | Wind, dripping, far quiet |

- Day length feel: one short mountain afternoon into night
- Night danger: cold, poor sight, bad camp
- Season of this pack build: wet shoulder season
- What weather should teach: dry layers, shelter, river sound, do not rush the dark

---

## 6. Body needs

| Need | Active? | Local causes | Local relief |
| --- | --- | --- | --- |
| Warmth | Yes | Night, wind, wet clothes | Fire, cave, wool, jeep at start |
| Wetness | Yes | Rain, river edge, soaked boots | Shell, shelter, time by fire |
| Water | Yes, light | Walk and cold | Spring |
| Food | Hunger-lite | Time on trail | Edible berry if identified |
| Stamina | Yes | Slope, hurry, heavy pack | Rest, lighter pack |
| Orientation | Yes | Fog, forest sameness | River sound, landmarks, keeper |
| Injury | No, unless a slip flavor | Optional wet rock | Not a system yet |
| Altitude | No | Prototype stays in lower forest | Later Upper Anira |

---

## 7. Items

| Item ID | Category | Local name | Where found | Season | Use | Do not | Journal unlock |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `dead_cedar` | Fire | Dead cedar | Forest floor, fallen | Wet season if kept dry | Fuel | Burn living cedar | Inspect or gather |
| `wet_wood` | Fire | Wet wood | Anywhere in rain | Always in this slice | Poor fuel, can dry near fire | Expect it to heat a storm camp | Pickup in rain |
| `tinder` | Fire | Dry tinder / resin | Under bark, jeep kit, cave dry spot | Always | Start fire | Waste it on wet wood with no shelter | Inspect |
| `spring_water` | Water | High spring | High Spring | Always | Drink | Fouling the spring | Drink or inspect |
| `river_water` | Water | River water | River Anira | Always | Last resort | First choice when spring is known | Inspect river |
| `wool_layer` | Clothing | Wool layer | Jeep or player start | Always | Warmth | Wear soaked as if dry | Wear / inspect |
| `rain_shell` | Clothing | Rain shell | Jeep | Always | Keep wetness down | Rely on it for warmth alone | Inspect |
| `boots` | Clothing | Trail boots | Start | Always | Footing | Ignore soaked boots at night | Start |
| `walking_stick` | Trail craft | Walking stick | Cedar Path | Always | Steep wet path | Treat as a weapon | Pickup |
| `cord` | Carry | Cord | Jeep kit or keeper | Always | Bind, mark, simple repair | Leave it behind if fire bundle needs tying | Pickup |
| `blade` | Carry | Simple blade | Jeep kit | Always | Cut tinder, cord | Use as combat loop | Pickup |
| `berry_edible` | Food | Trail berry | Forest edge | This season | Small food | Eat before looking | Inspect or keeper |
| `berry_lookalike` | Danger | Lookalike berry | Same edges | This season | None as food | Eat it | Inspect |
| `car_compass` | Carry | Car compass / phone map | Jeep | Start | Direction in clear | Trust it in fog | Use in fog |

---

## 8. Practices

| Practice ID | Name | Watch | Try | Later test | Local manner or limit |
| --- | --- | --- | --- | --- | --- |
| `leave_weight` | Leave the heavy kit | Breakdown, slow walk | Choose pack at jeep | Night comes before shelter if overloaded | Take what the trail needs |
| `drink_spring` | Prefer the spring | Spring vs river | Drink at spring | Thirst or journal warning | Do not dirty the spring |
| `dead_wood` | Take dead wood | Forest floor vs standing trees | Gather fallen wood | Fire fails or keeper remarks | Living trees hold the wet slope |
| `windbreak_fire` | Fire in shelter | Keeper demo or cave mouth | Build fire out of wind | Storm kills open fire | Cover the fire on leaving |
| `fog_river` | Follow river sound | Fog closes in and the path fades | Stop and listen, then walk by hearing | Lost among cedars | Do not climb in fog |
| `arrive_well` | Arrive well | Keeper camp edge | Greet, keep off bedding and fire ring | Keeper delays help | Hospitality is a practice |

---

## 9. People

| Person ID | Role | Where | What they show | What they refuse | Greeting / manner |
| --- | --- | --- | --- | --- | --- |
| `keeper` | Trail keeper | Keeper’s edge, near cave | Windbreak fire or fog/river rule, and dead wood | Long lore, gifts for trampling the camp | Short greeting; wait to be shown |

Keeper lines stay practical:

- “River first, then spring.”
- “Dead wood. The standing trees keep the path.”
- “Fire wants a wall from the wind.”
- “In cloud, listen. Do not climb.”

---

## 10. Wildlife and signs

| Sign or animal | Where | What it tells the player | Player response |
| --- | --- | --- | --- |
| Bird quiet | Cedar Path in fog | Weather and visibility are closing | Slow down, listen for river |
| Distant pheasant or langur call | Forest | The valley is alive, not empty | Observe, do not chase |
| Wet tracks on mud | Path | Someone or something used the trail | Stay on the used path |

No hunting in Prototype 1.

---

## 11. Story spine

- Now: the Broken Road has failed
- Need: water, fire, shelter, and a way toward Kel
- Deeper older route or knowledge: the valley is walked by sound, springs, and manners, not by the jeep map
- Ending choices: rest at the cave, look toward Kel, or return to the jeep
- What the threshold object means at the end: the jeep is still there; the player is already traveling differently

Prototype 1 does not resolve Kel. It only lets the player see that the road was never the whole way.

---

## 12. Learning outcomes

After this pack, a player should be able to say:

1. The jeep got me to the valley; it could not finish the journey.
2. Wet clothes and night cold matter more than a full car kit.
3. Dead wood and a windbreak make fire; wet wood and open wind do not.
4. In fog I follow the river, not the phone.
5. Some berries are not food, and living trees are not casual fuel.

---

## 13. Audio and look keys

- Signature skyline: cedars over a cut road, river below, cave shelf, first glimpse toward Kel
- Signature light: grey rain, then blue dusk, then fire
- Signature sounds: rain on metal, river, wet footsteps, first fire, keeper’s short speech
- Music rule: little or none; use weather and human sound
- One vista that sells the pack: trail-end view of forest falling toward a hidden village light or valley fold

---

## 14. Data files expected in engine

```text
game/packs/anira/
  pack.json
  places.json
  items.json
  practices.json
  people.json
  weather.json
  layout.json
  dialogue/keeper.json
```

The valley is built from `layout.json` when the game starts, so there is no scene file to keep in step.

---

## 15. Ready checklist

- [x] Arrival and break
- [x] Walkable slice
- [x] Day/night and weather that change decisions
- [x] Body needs that match the climate
- [x] Items with use and do-not
- [x] Practices shown, tried, and tested
- [x] Keeper present
- [x] Journal places
- [x] Jeep and cave saves
- [x] Trail-end vista
- [x] Learning outcomes
- [x] No sacred loot
- [x] Same controls and journal as the core game

A box is ticked when it exists in `game/` and the automated playthrough reaches it. None of this has been tested with real players yet.

---

## 16. Improvisation notes for Anira later

Keep these for Prototype 2 and the full pack, without stuffing them into Prototype 1:

- Rhododendron slope and meadow shelf
- Kel village hub
- Restricted grove
- Paper map and cairns
- Herders and hospitality meals
- Monsoon river rise
- Return to the jeep as a changed person
- High pass as earned Upper Anira
