class_name UIKit
extends RefCounted
## Small widget builders shared by every menu, so they all look like one game.

const CREAM := Color("f2e8cf")
const MUTED := Color("a9a294")
const HEATHER := Color("9b6fb0")
const SLATE := Color("1d2230")
const GOLD := Color("e8c872")
const MIN_TEXT := 18  # the smallest text on any menu at 1280x720: below this it is a squint (tools/dev/text_audit.gd checks)
const STATUS_COLOURS := {
	"soaked": Color("4a90d9"), "chilled": Color("86d4e0"), "muddled": Color("c9a33c"),
	"hexed": Color("8e6fbf"), "stung": Color("c24a3e"), "asleep": Color("7d7f8a"),
}

static func box(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 6, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.anti_aliasing = true  # boxes scale with the window: smooth rounded corners (#166)
	return s

static func label(text: String, size := 28, colour := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sized(size))
	l.add_theme_color_override("font_color", colour)
	return l

## A label for dark ink on paper (a light card): no drop shadow, which smears dark letters on a pale ground.
static func ink_label(text: String, size := 28, colour := SLATE) -> Label:
	var l := label(text, size, colour)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return l

## The size UIKit.label(text, size) draws at: the player's Text size, never below MIN_TEXT.
static func sized(size: int) -> int:
	return Access.scaled(maxi(size, MIN_TEXT), Settings.text_size)

## True with the Large or Largest Text size: for layouts that trade a little picture or bar for the bigger words.
static func big_text() -> bool:
	return Access.scale_of(Settings.text_size) > 1.0

## True only at the Largest Text size (see TextSqueeze).
static func largest() -> bool:
	return Settings.text_size == "largest"

## The font menus draw with: the Readable font when that setting is on (ui/theme.tres), else the UI font (Source Sans 3).
## Measure with this, never ThemeDB.fallback_font, or the Readable font's wider letters overrun the sums.
static func font() -> Font:
	var t: Theme = load("res://ui/theme.tres")
	return t.default_font if t != null and t.default_font != null else ThemeDB.fallback_font

## How tall a line of UIKit.label(text, size) is at the player's Text size: for rows whose height is set by hand.
static func line_height(size: int) -> int:
	return ceili(font().get_height(sized(size)))

## The largest font size from `big` down to `small` at which `text` fits in `width` px on one line
## (`small` if nothing does). For names and hint bars that must never widen a panel. Sizes are drawn sizes:
## for a UIKit.label's nominal size use fit_scaled, which allows for Large text.
static func fit_size(text: String, width: float, big: int, small: int) -> int:
	var f: Font = font()
	small = maxi(small, MIN_TEXT)
	big = maxi(big, small)
	for s in range(big, small - 1, -1):
		if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x <= width:
			return s
	return small

## fit_size for nominal UIKit.label sizes: starts from `big` at the player's Text size and may shrink as far as
## `small` (unscaled), so with Large text a long name shrinks to fit before it is ever trimmed. Returns a drawn size.
static func fit_scaled(text: String, width: float, big: int, small: int) -> int:
	return fit_size(text, width, sized(big), maxi(small, MIN_TEXT))

## A label that shrinks its font (down to `small`) so `text` fits `width` on one line.
static func fit_label(text: String, width: float, big := 28, small := 18, colour := CREAM) -> Label:
	var l := label(text, big, colour)
	l.add_theme_font_size_override("font_size", fit_scaled(text, width, big, small))
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

## Keeps a one-line label's text inside its own width as layout settles: its size steps down (to `small`) whenever
## it is resized or its words change, before any trimming. Changing the font never changes a clipped label's width,
## so this can't loop.
static func fit_width(l: Label, small := MIN_TEXT) -> void:
	var big := l.get_theme_font_size("font_size")
	var ref: WeakRef = weakref(l)  # a lambda must not hold a label that may be freed before it runs
	l.resized.connect(func(): _refit(ref, big, small))
	l.draw.connect(func(): _refit.call_deferred(ref, big, small))  # new words redraw it

static func _refit(ref: WeakRef, big: int, small: int) -> void:
	var l := ref.get_ref() as Label
	if l != null and l.size.x > 0:
		var fs := fit_size(l.text, l.size.x, big, small)
		if fs != l.get_theme_font_size("font_size"):
			l.add_theme_font_size_override("font_size", fs)

## A one-line label for a row's name: it takes the room the row's other parts leave, and a long one shrinks (to
## `small`) before it trims. Use it in place of a label followed by UIKit.fill().
static func row_label(text: String, size := 28, colour := CREAM, small := MIN_TEXT) -> Label:
	var l := label(text, size, colour)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fit_width(l, small)
	return l

## A block of wrapped labels that must fit `box` (a ScrollContainer, as a fallback for the very longest): sets the
## biggest body size from `sizes` (biggest first) at which they all fit. `words` holds [label, size offset, optional]
## entries, e.g. a heading one size up from the body; optional ones (a "Did you know?") are left out before the
## text gets any smaller than the last size. `sep` is the box's separation. Sizes are nominal (Large text scales
## them, as UIKit.label does). No line goes below MIN_TEXT: past that the box scrolls instead.
static func fit_block(words: Array, box: Control, sizes: Array, sep := 8) -> void:
	if not is_instance_valid(box) or box.size.y <= 0 or words.is_empty():
		return
	var w := box.size.x - 16  # room for a scroll bar, so measuring never promises a fit that then wraps once more
	var body: int = sizes[sizes.size() - 1]
	var top := 0
	for e in words:
		top = maxi(top, _tier(e))
	var cut := top + 1  # lines of this tier or higher are left out: first none, then the most optional, and so on
	var fitted := false
	while not fitted and cut > 1:
		for size in sizes:
			if _block_height(words, w, size, sep, cut) <= box.size.y:
				body = size
				fitted = true
				break
		if not fitted:
			cut -= 1
	if not fitted:
		for size in sizes:
			body = size
			if _block_height(words, w, size, sep, cut) <= box.size.y:
				break
	var k := 1.0  # at Largest the nominal sizes stop at 27 px: past them the words scale down together, to 18 px
	if largest() and _block_height(words, w, body, sep, cut) > box.size.y:
		for kk in [0.88, 0.78, 0.7, 0.62, 0.55]:
			k = kk
			if _block_height(words, w, body, sep, cut, k) <= box.size.y:
				break
	for e in words:
		if is_instance_valid(e[0]):
			e[0].add_theme_font_size_override("font_size", maxi(MIN_TEXT, roundi(sized(body + e[1]) * k)))
			e[0].visible = _tier(e) < cut or _tier(e) == 0
	if box is ScrollContainer:
		_recheck_bar.call_deferred(weakref(box))

## A ScrollContainer only rechecks its scroll bar when it is laid out after its minimum size was asked for: words that
## no longer need the bar (smaller, or a line left out) can leave it showing otherwise.
static func _recheck_bar(ref: WeakRef) -> void:
	var sc := ref.get_ref() as ScrollContainer
	if sc == null:
		return
	sc.update_minimum_size()
	sc.get_combined_minimum_size()
	sc.queue_sort()

## How optional a words_box line is: 0 never left out; higher tiers go first (`optional` true is tier 1).
static func _tier(e: Array) -> int:
	if e.size() < 3:
		return 0
	return int(e[2]) if e[2] is int else (1 if e[2] else 0)

static func _block_height(words: Array, w: float, size: int, sep: int, cut: int, k := 1.0) -> float:
	var f: Font = font()
	var h := -float(sep)
	for e in words:
		if _tier(e) >= cut and _tier(e) > 0:
			continue
		var fs: int = maxi(MIN_TEXT, roundi(sized(size + e[1]) * k))
		var tall := f.get_multiline_string_size(e[0].text, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
		var lines := maxi(1, roundi(tall / f.get_height(fs)))
		h += tall + (lines - 1) * 3 + sep + 2  # the theme's line spacing, and a shadow pixel or two
	return h

## Steps a column's labels down together (never below MIN_TEXT) until the column fits `room` px high: for a detail
## pane whose words come from data, so the longest entry shrinks a little instead of running off the panel. Each
## label's own size is remembered, so refilling the column and fitting again starts from the full sizes. If even the
## smallest text is too tall, the gaps between lines close up as a last resort.
static func fit_column(col: VBoxContainer, room: float) -> void:
	if not is_instance_valid(col) or room <= 0 or col.size.x <= 0:
		return
	var labels: Array = col.find_children("*", "Label", true, false)
	for l in labels:
		if not l.has_meta("want"):
			l.set_meta("want", l.get_theme_font_size("font_size"))
	if not col.has_meta("sep"):
		col.set_meta("sep", col.get_theme_constant("separation"))
	col.add_theme_constant_override("separation", int(col.get_meta("sep")))
	for k in [1.0, 0.92, 0.85, 0.78, 0.72, 0.64, 0.56, 0.5, 0.45, 0.4]:  # the last few are for Largest text
		for l in labels:
			l.add_theme_font_size_override("font_size", maxi(MIN_TEXT, roundi(int(l.get_meta("want")) * k)))
		if _column_height(col) <= room:
			return
	col.add_theme_constant_override("separation", mini(int(col.get_meta("sep")), 3))  # at the smallest, close up the gaps too

## A detail column inside a ScrollContainer that refits (fit_column) to the box's height whenever it is refilled, once
## per refill, and when the box changes size: long words step down before the keyboard-less scroll bar is needed.
static func keep_fitted(col: VBoxContainer) -> void:
	var ref: WeakRef = weakref(col)
	col.child_entered_tree.connect(func(_n: Node): _queue_fit(ref))
	if col.get_parent() is Control:
		(col.get_parent() as Control).resized.connect(func(): _queue_fit(ref))

static func _queue_fit(ref: WeakRef) -> void:
	var col := ref.get_ref() as VBoxContainer
	if col == null or col.has_meta("fit_queued"):
		return
	col.set_meta("fit_queued", true)
	(func():
		var c := ref.get_ref() as VBoxContainer
		if c == null:
			return
		c.remove_meta("fit_queued")
		if c.get_parent() is Control:
			fit_column(c, (c.get_parent() as Control).size.y)).call_deferred()

static func _column_height(col: VBoxContainer) -> float:
	var h := 0.0
	var n := 0
	for c in col.get_children():
		if not (c is Control) or not c.visible:
			continue
		n += 1
		h += _part_height(c, col.size.x)
	return h + maxi(0, n - 1) * col.get_theme_constant("separation")

## How tall one part of a fit_column column is with its labels' new sizes (a container's own minimum size still
## has the old ones until the next layout, so rows and stacks are measured from their labels).
static func _part_height(c: Control, w: float) -> float:
	if c is Label:
		return _label_height(c, w)
	if c is VBoxContainer:
		return _column_height(c)
	if c is HBoxContainer:
		var tall := 0.0
		for k in c.get_children():
			if k is Control and k.visible:
				tall = maxf(tall, _part_height(k, k.size.x))
		return tall
	if c is GridContainer:
		var shown: Array = c.get_children().filter(func(k): return k is Control and k.visible)
		var cols: int = maxi(1, c.columns)
		var total := 0.0
		for r in ceili(shown.size() / float(cols)):
			var tall := 0.0
			for k in shown.slice(r * cols, (r + 1) * cols):
				tall = maxf(tall, _part_height(k, k.size.x))
			total += tall
		return total + maxi(0, ceili(shown.size() / float(cols)) - 1) * c.get_theme_constant("v_separation")
	if c is PanelContainer and c.get_child_count() == 1 and c.get_child(0) is Control:
		var sb: StyleBox = c.get_theme_stylebox("panel")
		return _part_height(c.get_child(0), c.get_child(0).size.x) + (sb.get_minimum_size().y if sb != null else 0.0)
	if c is Container:
		var tall: float = c.get_combined_minimum_size().y
		for l in c.find_children("*", "Label", true, false):
			tall = maxf(tall, _label_height(l, c.size.x))
		return tall
	return c.get_combined_minimum_size().y

static func _label_height(l: Label, w: float) -> float:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return f.get_height(fs)
	var tall := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
	var lines := maxi(1, roundi(tall / f.get_height(fs)))
	return tall + (lines - 1) * l.get_theme_constant("line_spacing") + 2

## A ScrollContainer of wrapped words that shrink to fit it (see fit_block): returns [scroll, column].
## Add labels with add_words(); the fit runs once laid out and again whenever the box resizes.
static func words_box(sizes: Array, sep := 8) -> Array:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", sep)
	sc.add_child(col)
	var words: Array = []
	col.set_meta("words", words)
	var fit := func(): fit_block(words, sc, sizes, sep)
	sc.resized.connect(fit)
	sc.ready.connect(func(): fit.call_deferred())
	col.set_meta("sizes", sizes)
	return [sc, col]

## A wrapped line in a words_box column, `offset` sizes from the body text; `optional` lines go first if space is
## short (true, or a tier: tier 2 lines go before tier 1).
static func add_words(col: VBoxContainer, text: String, offset := 0, colour := CREAM, optional: Variant = false) -> Label:
	var sizes: Array = col.get_meta("sizes")
	var l := label(text, sizes[0] + offset, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	col.get_meta("words").append([l, offset, optional])
	return l

## A column that scrolls once it is taller than the room it is given, following the focused row: returns
## [scroll, column]. For any list whose length depends on the save (pages, places, lots), so it never runs off the panel.
static func scroll_list(sep := 4) -> Array:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", sep)
	sc.add_child(col)
	return [sc, col]

static func spacer(h := 0, w := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	return c

static func fill() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

static func panel(bg := Color("1d2230f0"), margin := 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, CREAM, 2, 8, margin))
	return p

## A rounded coloured tag: types, statuses, kinds.
static func chip(text: String, bg: Color, fg := Color("f8f1dc"), size := 20, glyph_type := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, bg.darkened(0.35), 2, 10, 5))
	var l := label(text.to_upper(), size, fg)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if glyph_type != "":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		h.add_child(TypeGlyph.make(glyph_type, fg, maxi(12, mini(16, size - 4))))
		h.add_child(l)
		p.add_child(h)
	else:
		p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p

## The male or female sign for a creature (see ui/sex_mark.gd); an invisible nothing for a kindred without sexes.
static func sex_mark(c: Creature, size := 22) -> SexMark:
	return SexMark.make(c.sex if c != null else "", size)

## "Male" / "Female" / "" for a creature, for words beside the sign.
static func sex_word(c: Creature) -> String:
	return Sexes.word_of(c) if c != null else ""

static func type_chip(t: String, size := 20) -> PanelContainer:
	return chip(t, TypeColours.colour(t), TypeColours.text_colour(t), size, t)

static func status_chip(status: String, size := 18) -> Control:
	if status == "":
		return null
	return chip(status, STATUS_COLOURS.get(status, MUTED), Color("f8f1dc"), size)

static func types_row(types: Array, size := 20) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for t in types:
		h.add_child(type_chip(str(t), size))
	return h

static func hp_bar(hp: int, max_hp: int, width := 200, height := 14) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.min_value = 0
	b.max_value = maxi(1, max_hp)
	b.value = clampi(hp, 0, max_hp)
	b.custom_minimum_size = Vector2(width, height)
	b.add_theme_stylebox_override("background", box(Color("0d0f15"), CREAM, 2, 3, 0))
	b.add_theme_stylebox_override("fill", box(TypeColours.hp_colour(MenuLogic.hp_band(hp, max_hp)), Color(0, 0, 0, 0), 0, 3, 0))
	return b

## Trims a button's padding so long lists fit: transparent at rest, a soft fill and heather outline when focused.
static func compact(b: Button, margin := 4) -> void:
	b.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, margin))
	var on := box(Color("2f3548"), HEATHER, 2, 4, margin)
	for state in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, on)

static func button(text: String, min_w := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(min_w, 52)
	return b

## A small framed button for the mouse beside other content (the Fieldbook's Cry): framed at rest, so it reads as a
## button, and lit the same heather as every focused button when hovered or pressed.
static func pill_button(text: String, size := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", Access.scaled(size, Settings.text_size))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rest := box(Color("2c3446"), Color("5a5f6e"), 2, 12, 4)
	rest.content_margin_left = 14
	rest.content_margin_right = 14
	var on := box(Color("2f3548"), HEATHER, 2, 12, 4)
	on.content_margin_left = 14
	on.content_margin_right = 14
	b.add_theme_stylebox_override("normal", rest)
	b.add_theme_stylebox_override("disabled", rest)
	for state in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, on)
	return b

## Lets the keyboard scroll a box of words that has nothing in it to focus: it takes the focus itself and up/down
## (whatever they are bound to) move it a few lines. With `back`, Cancel hands the focus back there instead of
## leaving the menu (MenuBase reads the "back_to" meta).
static func key_scroll(sc: ScrollContainer, back: Control = null, step := 48) -> void:
	sc.focus_mode = Control.FOCUS_ALL
	if back != null:
		sc.set_meta("back_to", weakref(back))
	sc.gui_input.connect(func(ev: InputEvent):
		var d := 0
		if ev.is_action_pressed("move_down", true):
			d = 1
		elif ev.is_action_pressed("move_up", true):
			d = -1
		if d != 0:
			sc.scroll_vertical += d * step
			sc.accept_event())

## True if a box of words runs on past what it shows and isn't at its end yet.
static func reads_on(sc: ScrollContainer) -> bool:
	if not is_instance_valid(sc) or sc.get_child_count() == 0:
		return false
	var inner := sc.get_child(0) as Control
	return inner.size.y > sc.size.y + 2 and sc.scroll_vertical + sc.size.y < inner.size.y - 2

## "Read on": scrolls a long box of words down most of a page. Returns false (and does nothing) once the end shows,
## so Confirm can read on first and then do its usual job.
static func read_on(sc: ScrollContainer) -> bool:
	if not reads_on(sc):
		return false
	sc.scroll_vertical += int(sc.size.y * 0.8)
	return true

## Makes the first and last of a vertical run of controls loop round on up/down.
static func wrap_focus(items: Array) -> void:
	if items.size() < 2:
		return
	var first: Control = items[0]
	var last: Control = items[items.size() - 1]
	first.focus_neighbor_top = first.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(first)

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

static func kind_name(kind: String) -> String:
	return {"heal": "Healing", "meal": "Dishes", "cure": "Remedies", "revive": "Revivals", "pp": "Pudding", "snare": "Snares",
		"repel": "Sachets", "evo": "Curios", "curio": "Bric-a-brac", "charm": "Charms", "key": "Key Items", "material": "Materials", "fish": "Fish", "produce": "Produce", "wear": "Clothes", "chapbook": "Chapbooks"}.get(kind, kind.capitalize())

## "£1,234", or in euros with cur "eur" (see Wallet).
static func money_text(n: int, cur := "gbp") -> String:
	return Wallet.fmt(absi(n), cur)

## Focuses a control next frame, if it is still around by then.
## (A weak reference, because a lambda capturing a freed node is itself an engine error.)
static func focus_later(c: Control) -> void:
	var ref: WeakRef = weakref(c)
	(func():
		var n = ref.get_ref()
		if n != null and n.is_inside_tree() and n.is_visible_in_tree():
			n.grab_focus()).call_deferred()

## Prompt text for the current device and bindings, e.g. hint([["confirm", "Choose"], ["cancel", "Back"]]).
## Also: "menu", "run", "updown", "leftright", "shoulders"; see InputSetup.hint_text.
static func hint(entries: Array) -> String:
	return InputSetup.hint_text(Settings.bindings, InputDevice.pad, entries)

## The current name of one action's button ("Z", or "A" on a pad), for sentences like "Press Z again".
static func key_for(action: String) -> String:
	return InputSetup.hint_name(Settings.bindings, action, InputDevice.pad)

## Keeps `l.text` in step with `entries` as the device or the bindings change. Returns `l`.
static func bind_hint(l: Label, entries: Array) -> Label:
	var upd := func(): l.text = hint(entries)
	upd.call()
	InputDevice.changed.connect(upd)
	Bus.settings_changed.connect(upd)
	l.tree_exiting.connect(func():
		InputDevice.changed.disconnect(upd)
		Bus.settings_changed.disconnect(upd))
	return l
