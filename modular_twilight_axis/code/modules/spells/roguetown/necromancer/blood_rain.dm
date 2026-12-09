// Blood rain spell - AOE ability that forces wounds on anyone in range. Also creates blood tiles, that can be used in future spell
/datum/action/cooldown/spell/blood_rain
	name = "Blood Rain"
	desc = "Summon a rain of blood on the battlefield, making each of your enemies bleed."

	charge_required = TRUE
	charge_time = 2 SECONDS
	cooldown_time = 2 MINUTES
	var/spell_duration = 12 SECONDS
	var/spell_damage = 9
	var/spell_radius = 3

/datum/action/cooldown/spell/blood_rain/cast(atom/cast_on)
	. = ..()
	var/turf/target_turf
	if(isturf(cast_on))
		target_turf = cast_on
	else if(isliving(cast_on))
		target_turf = cast_on.loc

	new /obj/effect/blood_rain(target_turf, owner)

/obj/effect/blood_rain
	name = "frozen mist"
	desc = "A cloud of freezing mist that chills to the bone."
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_MOB_LAYER
	light_outer_range = 3
	light_color = GLOW_COLOR_ICE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/mob/living/caster
	var/datum/action/cooldown/spell/source_spell
	var/ticks_remaining
	var/rain_damage = 10
	var/rain_radius = 4
	var/list/mist_visuals = list()

/obj/effect/blood_rain/Initialize(mapload, mob/living/summoner, datum/action/cooldown/spell/blood_rain/spell_ref)
	. = ..()
	caster = summoner
	source_spell = spell_ref

	var/rain_duration = 10 SECONDS
	if(istype(spell_ref))
		rain_duration = spell_ref.spell_duration
		rain_damage = spell_ref.spell_damage
		rain_radius = spell_ref.spell_radius

	ticks_remaining = rain_duration / (1 SECONDS)

	var/turf/center = get_turf(src)
	for(var/turf/T in ta_oneway_magic_range(rain_radius, center)) // TA EDIT
		var/obj/effect/temp_visual/blood_rain_tile/V = new(T, rain_duration + 2 SECONDS)
		mist_visuals += V

	playsound(src, 'sound/weather/rain/weather_rain.ogg', 80, TRUE)
	initial_wounds(center)
	START_PROCESSING(SSprocessing, src)
	QDEL_IN(src, rain_duration + 1 SECONDS)

/obj/effect/blood_rain/proc/initial_wounds(turf/center)
	for(var/turf/T in ta_oneway_magic_range(rain_radius, center)) // TA EDIT
		for(var/mob/living/L in T.contents)
			if(L == caster)
				continue
			if(L.anti_magic_check())
				continue
			apply_wounds(L)
		var/obj/effect/decal/cleanable/blood/puddle/PUD = locate() in T
		if(!PUD)
			PUD = new(T)
			PUD.blood_vol = 600

/obj/effect/blood_rain/proc/apply_wounds(mob/living/carbon/human/H)
	var/obj/item/bodypart/BP = null
	BP = H.get_bodypart(check_zone(pick(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)))
	if(!BP)
		BP = H.get_bodypart(BODY_ZONE_CHEST)
	BP.receive_damage(rain_damage, 0)
	H.update_damage_overlays()
	if(prob(50))
		H.visible_message(span_danger("[H]'s wounds bleed profusely!"))
		BP.add_wound(/datum/wound/bite/small)

/obj/effect/blood_rain/process(delta_time)
	if(ticks_remaining <= 0)
		qdel(src)
		return

	ticks_remaining--

	var/turf/center = get_turf(src)
	for(var/turf/T in ta_oneway_magic_range(rain_radius, center)) // TA EDIT
		// Extinguish burning objects and hotspots in the mist
		for(var/obj/O in T.contents)
			O.extinguish()
		for(var/mob/living/L in T.contents)
			if(L == caster)
				continue
			if(L.anti_magic_check())
				continue
			apply_wounds(L)

/obj/effect/temp_visual/blood_rain_tile
	icon = 'icons/effects/weather_effects.dmi'
	icon_state = "rainold"
	color = "#dd2020"
	name = "Blood rain"
	desc = "Blood rain that covers you in the blood of your enemies."
	randomdir = FALSE
	layer = ABOVE_MOB_LAYER
	light_outer_range = 1
	light_color = GLOW_COLOR_VAMPIRIC
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/temp_visual/blood_rain_tile/Initialize(mapload, custom_duration)
	if(custom_duration)
		duration = custom_duration
	. = ..()

// Corruption spell - Targeted ability that blocks any healing
/datum/action/cooldown/spell/corruption
	name = "Corruption"
	desc = "Curse the target, preventing any healing."
	charge_required = TRUE
	charge_time = 2 SECONDS
	cooldown_time = 1.5 MINUTES
	var/corruption_duration

/datum/action/cooldown/spell/corruption/cast(atom/cast_on)
	. = ..()
	if(ishuman(cast_on))
		var/mob/living/carbon/human/H = cast_on
		if(H.anti_magic_check(TRUE, TRUE))
			visible_message(span_warning("[src] fizzles on contact with [H]!"))
			playsound(get_turf(H), 'sound/magic/magic_nulled.ogg', 100)
			return FALSE
		if(spell_guard_check(H))
			H.visible_message(span_warning("[H] resists the corruption!"))
			return FALSE
		H.apply_status_effect(/datum/status_effect/debuff/corruption)
		return TRUE
	return FALSE

/datum/status_effect/debuff/corruption
	id = "corruption"
	duration = 30 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/debuff/corruption

/datum/status_effect/debuff/corruption/on_apply()
	ADD_TRAIT(owner, TRAIT_NOHEAL, TRAIT_MIRACLE)
	ADD_TRAIT(owner, TRAIT_NOREGEN, TRAIT_MIRACLE)
	return ..()

/datum/status_effect/debuff/corruption/on_remove()
	REMOVE_TRAIT(owner, TRAIT_NOHEAL, TRAIT_MIRACLE)
	REMOVE_TRAIT(owner, TRAIT_NOREGEN, TRAIT_MIRACLE)
	return ..()

/atom/movable/screen/alert/status_effect/debuff/corruption
	name = "Corruption"
	desc = "Your lux and body is corrupted, preventing any healing from miracles and potions!"
