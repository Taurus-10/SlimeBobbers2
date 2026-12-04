extends Control

const BODY := """[center][color=aaddff][b]SLIME BOBBERS[/b][/color][/center]

You are a Reaper's apprentice, bound to the Slime Realm. Every slime carries a sliver of a lost soul, and you harvest them with a single cursed round — fire it, then get it back before you can fire again.

Chain souls together and your combo grows; it only breaks when you mistime. But the curse bites back: on the fifth strike the round turns and comes for [i]you[/i]. And every ten seconds the whole swarm speeds up, so keep moving.

[center][color=aaddff][b]CONTROLS[/b][/color][/center]
[b]WASD[/b] move   •   [b]Mouse / Arrow keys[/b] look   •   [b]Shift[/b] sprint   •   [b]Space[/b] jump
[b]Left click[/b] shoot / strike the timing bar   •   [b]Right click[/b] ability   •   [b]F[/b] Mage fire ring   •   [b]Esc[/b] pause

[center][color=aaddff][b]THE ROUND[/b][/color][/center]
Fire into a slime and it [b]dies on impact[/b]; time slows and a [b]timing bar[/b] appears. Click while the needle is in the green to [b]chain[/b] to the next slime. Mistime it and the round [b]turns back on you[/b] — strafe and sprint to dodge. When it stops, walk over it to pick it up.

[center][color=aaddff][b]STAMINA[/b][/color][/center]
Hold Shift to sprint; the bar drains in real time, even during slow motion. Save it for the dodge.

[center][color=aaddff][b]BULLETS[/b][/color][/center]
[color=66ccff]Chainer[/color] — first 3 chains are automatic; time only the last 2.
[color=ff8c33]Overload[/color] — all manual; charge an ability over 8 kills, then right-click for [b]5 instant-chain shots[/b].
[color=bb73ff]Parry[/color] — a steel bat. When a mistimed round flies back, click to [b]swing[/b] and knock it into a chain.
[color=f2b81e]THE WORLD[/color] — charge over 10 kills, then right-click to [b]stop time[/b] and roll a road roller through everything ahead.
[color=d94dd9]Mage[/color] — right-click (10 kills) to [b]revive[/b] the slimes you've killed; press [b]F[/b] for a fire ring that burns nearby slimes.

[center][color=aaddff][b]CHALLENGES, LOOT & SHOP[/b][/color][/center]
Take on challenges from the menu (kill counts, survival, big combos, no-hit runs). Win and you open [b]loot boxes[/b] on the results screen — XP, with a chance at a new bullet. Reach a [b]x40 combo[/b] in the Ascension challenge to unlock the [color=d94dd9]Mage[/color].

Every level earns [b]coins[/b] — spend them in the [b]Locker[/b] on weapon skins. Slimes drop [b]slime balls[/b]; spend those in the [b]Shop[/b] on a [b]slime wall[/b] (saves you once from the void) and on [b]duel weapons[/b].

[center][color=aaddff][b]THE DUEL[/b][/color][/center]
Fall in the Realm and you are dragged to Hell for a [b]1v1 with Satan[/b] — left-click to fire, R to reload. Win and your run continues; lose and your soul is his. Satan's health [b]doubles every time you die[/b], so buy a stronger duel weapon (SMG, Sniper) when you can.

[center]Good luck, apprentice.[/center]"""


func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var margin := MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_right", 80)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var title := Label.new()
	title.text = "HOW TO PLAY"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_theme_font_size_override("normal_font_size", 19)
	rt.add_theme_font_size_override("bold_font_size", 19)
	rt.text = BODY
	scroll.add_child(rt)

	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 26)
	back.custom_minimum_size = Vector2(240, 50)
	back.pressed.connect(_on_back)
	vb.add_child(back)


func _on_back() -> void:
	Progress.mark_tutorial_seen()
	get_tree().change_scene_to_file("res://main_menu.tscn")
