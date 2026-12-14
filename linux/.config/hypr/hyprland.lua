-- Hyprland 0.57 config: the mango setup, translated. Every option hl.config()
-- accepts is listed, so anything can be changed in place; values not worth
-- changing sit at the default. Option reference: the wiki at
-- https://wiki.hypr.land/configuring/core/config-options/
--
-- Colours and fonts come from coat (coat-colors.lua beside this file).
-- Check without applying:  Hyprland --verify-config
-- Saving this file reloads it; so does Super+Shift+C.
-- Start from tty1 with `start-hyprland`.

local home = os.getenv("HOME")
-- This file is a symlink into the dotfiles; coat-colors.lua is only beside the link.
package.path = home .. "/.config/hypr/?.lua;" .. package.path
local ok, c = pcall(require, "coat-colors")
if not ok then
	-- No coat fragment yet (fresh box, or `coat apply hyprland` never ran).
	c = {
		base00 = "rgba(1d1f21ff)", base03 = "rgba(707880ff)", base05 = "rgba(c5c8c6ff)",
		base08 = "rgba(cc6666ff)", base09 = "rgba(de935fff)", base0A = "rgba(f0c674ff)",
		base0C = "rgba(8abeb7ff)", base0D = "rgba(81a2beff)", base0E = "rgba(b294bbff)",
		shadow = "rgba(00000099)",
	}
end

local mod = "SUPER"
local terminal = "ghostty"

------------------------------------------------------------------- monitors
-- eDP-1 is the OLED; the HDR numbers are the panel's DisplayID block.
-- Super+F5 flips cm between srgb and hdr.
local edp = {
	output = "eDP-1",
	mode = "2560x1600@240",
	position = "0x0",
	scale = 1,
	transform = 0,
	bitdepth = 10,
	vrr = 0, -- 0 off, 1 on, 2 fullscreen only, 3 fullscreen video/game
	cm = "srgb", -- auto, srgb, wide, edid, hdr, hdredid
	sdr_eotf = "default",
	supports_wide_color = 0, -- -1 off, 0 auto, 1 on
	supports_hdr = 1, -- the EDID under-reports; the connector does HDR
	max_luminance = 616,
	max_avg_luminance = 400,
	min_luminance = 0.0005,
	sdr_max_luminance = 220, -- what SDR white maps to in HDR; 80 looks dim
	sdr_min_luminance = 0.0,
	sdrbrightness = 1.0,
	sdrsaturation = 1.0,
	-- icc = "/path/to/profile.icc",
	-- mirror = "HDMI-A-1",
	-- reserved_area = 0,
	-- disabled = true,
}
hl.monitor(edp)
hl.monitor({ output = "HDMI-A-1", mode = "3840x2160@30", position = "2560x0", scale = 1, vrr = 0 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

------------------------------------------------------------------------ env
-- Only once: every config reload runs this again, and prepending each time
-- grew PATH by two entries per reload.
local path = os.getenv("PATH") or ""
if not path:find(home .. "/.local/bin", 1, true) then
	hl.env("PATH", home .. "/.local/bin:" .. home .. "/.cargo/bin:" .. path)
end
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
-- qt6ct carries coat's Qt palette, fonts and icons (coat module `qt`).
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")
hl.env("XCURSOR_THEME", "WhiteSur-cursors")
hl.env("XCURSOR_SIZE", "24")
-- macOS pointer (apple_hyprcursor). Xcursor-only apps keep WhiteSur, the
-- nearest Xcursor theme installed.
hl.env("HYPRCURSOR_THEME", "macOS-hypr")
hl.env("HYPRCURSOR_SIZE", "24")

------------------------------------------------------------------ autostart
-- conky exits when its output disappears (lid close), so it is supervised.
-- ~/.cache/conky.off (Super+P) parks the loop instead of restarting it.
local conky_loop = "c=" .. home .. "/.cache; while :; do if [ -e $c/conky.off ]; then sleep 0.2; else"
	.. " conky >> $c/conky.log 2>&1 & r=$!;"
	.. " conky -c " .. home .. "/.config/conky/conky-left.conf >> $c/conky-left.log 2>&1 & l=$!;"
	.. " wait -n $r $l; kill $r $l 2>/dev/null; wait; sleep 3; fi; done"

hl.on("hyprland.start", function()
	for _, cmd in ipairs({
		-- Portals and user units need this session's WAYLAND_DISPLAY and XDG_CURRENT_DESKTOP.
		"dbus-update-activation-environment --systemd --all",
		"/usr/lib/hyprpolkitagent/hyprpolkitagent",
		"audio-ensure",
		"udiskie",
		"battery-watch",
		"[ -f ~/.config/sfx-mute ] || pw-play --volume=0.4 /usr/share/sounds/ocean/stereo/desktop-login.oga",
		"rog-control-center --background --autostart",
		"hyprsunset", -- schedule in hyprsunset.conf; osd nightlight nudges it
		"hypridle", -- lock at 5 min, blank at 5:30: hypridle.conf
		conky_loop,
		"vicinae server", -- launcher and clipboard history
		"wl-clip-persist --clipboard regular",
		"/opt/activitywatch/aw-server-rust/aw-server-rust",
		"aw-awatcher",
		"hyprpm reload -n", -- hyprexpo, hyprcapture
	}) do
		hl.exec_cmd(cmd)
	end
end)

-------------------------------------------------------------------- options
hl.config({
	general = {
		border_size = 2,
		gaps_in = 13, -- half of mango's 26: Hyprland adds gaps_in from both neighbours
		gaps_out = 18,
		float_gaps = 0,
		gaps_workspaces = 0,
		col = {
			active_border = c.base05,
			inactive_border = c.base03,
			nogroup_border = c.base03,
			nogroup_border_active = c.base0E,
		},
		layout = "dwindle", -- dwindle, master, scrolling, monocle
		no_focus_fallback = false,
		resize_on_border = true,
		extend_border_grab_area = 10,
		hover_icon_on_border = true,
		allow_tearing = false,
		resize_corner = 0,
		snap = {
			enabled = true,
			window_gap = 30,
			monitor_gap = 30,
			border_overlap = false,
			respect_gaps = false,
		},
		modal_parent_blocking = true,
		locale = "",
	},

	decoration = {
		rounding = 12,
		rounding_power = 2.0, -- 2 circle, 4 squircle
		active_opacity = 1.0,
		-- GTK4 apps declare themselves opaque, and Hyprland then skips the blur
		-- behind them when this fades them: they show the desktop sharp.
		inactive_opacity = 0.9,
		fullscreen_opacity = 1.0,
		-- macOS-style: wide, soft and dropped downward, deeper under the focused
		-- window so it reads as lifted. Black, not coat's base00: that vanishes
		-- against dark windows.
		shadow = {
			enabled = true,
			range = 40,
			render_power = 2,
			sharp = false,
			color = "rgba(00000070)",
			color_inactive = "rgba(00000038)",
			offset = { 0, 12 },
			scale = 1.0,
		},
		glow = {
			enabled = false,
			range = 10,
			render_power = 3,
			color = c.base0D,
			color_inactive = c.base03,
		},
		dim_modal = true,
		dim_inactive = false,
		dim_strength = 0.12,
		dim_special = 0.2,
		dim_around = 0.4,
		screen_shader = "",
		border_part_of_window = true,
		blur = {
			enabled = true,
			-- kawase, acrylic, aurora, drops, fluid_jar, frost, haze,
			-- heat_shimmer, prism, ripple, water
			-- macOS vibrancy: a wide, smooth smear with the colour pushed up rather
			-- than washed grey, a little lift, a hint of grain. 3 wide passes are
			-- smoother than mango's 5 narrow ones and cheaper on the iGPU.
			-- acrylic missed ~1 frame in 4 during workspace switches on the iGPU at 240 Hz;
			-- kawase misses ~1%.
			variant = "kawase",
			size = 12,
			passes = 3,
			ignore_opacity = true,
			new_optimizations = true,
			xray = false,
			proportional = false,
			noise = 0.015,
			contrast = 1.0,
			brightness = 1.05,
			vibrancy = 0.4,
			vibrancy_darkness = 0.2,
			special = false,
			popups = false,
			popups_ignorealpha = 0.2,
			input_methods = false,
			input_methods_ignorealpha = 0.2,
			-- Per-variant settings; each only matters while its variant is picked.
			glass = { refraction = 20.0, size = 40.0, roughness = 1.0 },
			acrylic = { refraction = 24.0, bulb = 48.0, clarity = 0.82, aberration = 0.025, tint = "rgba(eef5ff14)" },
			drops = { speed = 3.0 },
			heat_shimmer = { speed = 1.0 },
			aurora = { speed = 1.0, intensity = 0.35, color1 = "rgba(29f0a0ff)", color2 = "rgba(7a4dffff)" },
			haze = { intensity = 0.35, iridescence = 0.7 },
			ripple = { strength = 30.0, radius = 400.0, width = 32.0, duration = 0.45 },
			water = { strength = 32.0, radius = 20.0, speed = 0.76, damping = 0.95, duration = 12.0 },
			fluid_jar = {
				color = "rgba(cc3399ff)", speed = 3.7, fill_amount = 0.5, mass = 1.4,
				precision = 2.0, turbulence = 1.2, distortion = 8.0,
			},
		},
		motion_blur = {
			enabled = false,
			samples = 7,
		},
		-- Stiff and heavily damped: a quick jelly settle, not a slow wave.
		-- Stock is stiffness 200, damping 12, intensity 0.2.
		wobble = {
			enabled = false,
			mesh = 12,
			stiffness = 700,
			damping = 40,
			mass = 1,
			intensity = 0.1,
			value_epsilon = 0.25,
			velocity_epsilon = 2,
		},
	},

	animations = {
		enabled = true,
		workspace_wraparound = false,
	},

	input = {
		kb_model = "",
		kb_layout = "us",
		kb_variant = "",
		kb_options = "",
		kb_rules = "",
		kb_file = "",
		numlock_by_default = false,
		resolve_binds_by_sym = false,
		repeat_rate = 50,
		repeat_delay = 200,
		sensitivity = 0.0,
		accel_profile = "flat", -- mice; the touchpad gets adaptive via hl.device below
		force_no_accel = false,
		rotation = 0,
		left_handed = false,
		scroll_points = "",
		scroll_method = "2fg", -- 2fg, edge, on_button_down, no_scroll
		scroll_button = 0,
		scroll_button_lock = false,
		scroll_factor = 1.0,
		natural_scroll = false,
		follow_mouse = 1, -- 0 off, 1 focus follows mouse, 2 click focuses keys, 3 detached
		follow_mouse_threshold = 0.0,
		swallow_focus_click = false,
		focus_on_close = 0, -- 0 next in layout, 1 under cursor, 2 most recent
		mouse_refocus = true,
		float_switch_override_focus = 1,
		special_fallthrough = false,
		off_window_axis_events = 1,
		emulate_discrete_scroll = 1,
		follow_mouse_shrink = 0,
		touchpad = {
			disable_while_typing = true,
			natural_scroll = true,
			scroll_factor = 1.0,
			middle_button_emulation = false,
			tap_button_map = "lrm",
			clickfinger_behavior = true, -- 1/2/3 fingers = left/right/middle
			tap_to_click = true,
			drag_lock = 1,
			tap_and_drag = true,
			flip_x = false,
			flip_y = false,
			drag_3fg = 0,
		},
		touchdevice = {
			transform = 0,
			enabled = true,
		},
		virtualkeyboard = {
			share_states = 2,
			release_pressed_on_close = false,
		},
		tablet = {
			enabled = true,
			transform = 0,
			output = "",
			region_position = { 0, 0 },
			absolute_region_position = false,
			-- region_size = { 0, 0 }, -- unset; {0, 0} is rejected
			relative_input = false,
			left_handed = false,
			active_area_size = { 0, 0 },
			active_area_position = { 0, 0 },
		},
		tablettool = {
			eraser_button_mode = 0,
			eraser_button_override = 0,
			pressure_range_min = -1.0,
			pressure_range_max = -1.0,
		},
	},

	gestures = {
		workspace_swipe_distance = 300,
		workspace_swipe_touch = false,
		workspace_swipe_invert = true,
		workspace_swipe_touch_invert = false,
		workspace_swipe_min_speed_to_force = 10,
		workspace_swipe_cancel_ratio = 0.5,
		workspace_swipe_create_new = false, -- mango only swiped between occupied tags
		workspace_swipe_direction_lock = true,
		workspace_swipe_direction_lock_threshold = 10,
		workspace_swipe_forever = false,
		workspace_swipe_use_r = false,
		close_max_timeout = 1000,
		scrolling = {
			move_snap_to_grid = true,
			move_snap_cursor = true,
		},
	},

	group = {
		insert_after_current = true,
		focus_removed_window = true,
		merge_groups_on_drag = true,
		merge_groups_on_groupbar = true,
		col = {
			border_active = c.base0D,
			border_inactive = c.base03,
			border_locked_active = c.base09,
			border_locked_inactive = c.base03,
		},
		auto_group = true,
		drag_into_group = 1, -- 0 off, 1 on, 2 only onto the groupbar
		merge_floated_into_tiled_on_groupbar = false,
		group_on_movetoworkspace = false,
		groupbar = {
			enabled = true,
			disable_when_only = false,
			font_family = "Adwaita Sans",
			font_weight_active = "normal",
			font_weight_inactive = "normal",
			font_size = 10,
			gradients = true,
			height = 28,
			indicator_gap = 0,
			indicator_height = 0,
			stacked = false,
			priority = 3,
			render_titles = true,
			scrolling = true,
			middle_click_close = true,
			rounding = 8,
			rounding_power = 2.0,
			gradient_rounding = 8,
			gradient_rounding_power = 2.0,
			round_only_edges = false,
			gradient_round_only_edges = false,
			text_color = c.base00,
			text_color_inactive = c.base03,
			text_color_locked_active = c.base00,
			text_color_locked_inactive = c.base03,
			col = {
				active = c.base0D,
				inactive = c.base00,
				locked_active = c.base09,
				locked_inactive = c.base00,
			},
			gaps_out = 2,
			gaps_in = 2,
			keep_upper_gap = true,
			text_offset = 0,
			text_padding = 12,
			blur = false,
		},
	},

	misc = {
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		col = { splash = c.base05 },
		font_family = c.font_sans or "Sans",
		splash_font_family = "",
		force_default_wallpaper = 0,
		vrr = 0, -- global fallback; per-monitor vrr wins
		mouse_move_enables_dpms = true,
		key_press_enables_dpms = true,
		name_vk_after_proc = true,
		always_follow_on_dnd = true,
		animate_manual_resizes = false,
		animate_mouse_windowdragging = true,
		disable_autoreload = false,
		enable_swallow = false,
		swallow_regex = "^(com.mitchellh.ghostty)$",
		swallow_exception_regex = "^(wev)$",
		focus_on_activate = true,
		mouse_move_focuses_monitor = true,
		allow_session_lock_restore = true,
		session_lock_xray = false,
		session_lock_blur = false,
		background_color = c.base00,
		close_special_on_empty = true,
		on_focus_under_fullscreen = 2, -- 0 keep fullscreen focused, 1 take over, 2 unfullscreen
		exit_window_retains_fullscreen = 0,
		initial_workspace_tracking = 1,
		initial_workspace_token_timeout = 10,
		middle_click_paste = true,
		render_unfocused_fps = 15,
		disable_xdg_env_checks = false,
		disable_hyprland_guiutils_check = false,
		disable_watchdog_warning = false,
		lockdead_screen_delay = 1000,
		enable_anr_dialog = true,
		anr_missed_pings = 5,
		screencopy_force_8b = true,
		disable_scale_notification = false,
		size_limits_tiled = false,
		bell_sound = "none",
		new_float_force_onscreen = 2,
		float_force_onscreen = 0,
	},

	layers = {
		layers_hog_keyboard_focus = true,
		allow_new_top_layers_over_existing_fullscreen = true,
	},

	binds = {
		pass_mouse_when_bound = false,
		scroll_event_delay = 100,
		workspace_back_and_forth = 0,
		hide_special_on_workspace_change = false,
		allow_workspace_cycles = false,
		workspace_center_on = 1,
		focus_preferred_method = 0,
		ignore_group_lock = false,
		movefocus_cycles_fullscreen = false,
		movefocus_cycles_groupfirst = false,
		disable_keybind_grabbing = false,
		window_direction_monitor_fallback = false, -- mango kept focus on one monitor
		allow_pin_fullscreen = false,
		client_requested_fs_uses_layout_handler = true,
		drag_threshold = 0,
		drag_center_window = true,
	},

	xwayland = {
		enabled = true,
		use_nearest_neighbor = true,
		force_zero_scaling = false,
		create_abstract_socket = false,
	},

	opengl = {
		nvidia_anti_flicker = true,
	},

	render = {
		direct_scanout = 0, -- 0 off, 1 on, 2 games only
		expand_undersized_textures = true,
		xp_mode = false,
		ctm_animation = 2,
		cm_enabled = true,
		send_content_type = true,
		cm_auto_hdr = 1, -- fullscreen HDR content flips the output to HDR on its own
		new_render_scheduling = true, -- triple-buffers when a frame runs late
		async_commit = false,
		non_shader_cm = 2,
		cm_sdr_eotf = "default",
		commit_timing_enabled = true,
		icc_vcgt_enabled = true,
		use_shader_blur_blend = false,
		use_fp16 = 2,
		keep_unmodified_copy = 2,
		non_shader_cm_interop = 2,
		fp16_sdr_tf = 0,
		not_shown_fifo_lock = 0,
	},

	cursor = {
		invisible = false,
		no_hardware_cursors = 2,
		no_break_fs_vrr = 2,
		min_refresh_rate = 24,
		hotspot_padding = 0,
		inactive_timeout = 3,
		no_warps = false,
		persistent_warps = false,
		warp_on_change_workspace = 0,
		warp_on_monitor_change = -1,
		warp_on_toggle_special = 0,
		default_monitor = "",
		zoom_factor = 1.0,
		zoom_rigid = false,
		zoom_disable_aa = false,
		zoom_detached_camera = true,
		enable_hyprcursor = true,
		hide_on_key_press = false,
		hide_on_touch = true,
		hide_on_tablet = false,
		use_cpu_buffer = 2,
		sync_gsettings_theme = true,
		warp_back_after_non_mouse_input = false,
	},

	ecosystem = {
		no_update_news = true,
		no_donation_nag = true,
		enforce_permissions = false,
	},

	debug = {
		overlay = false,
		damage_blink = false,
		gl_debugging = false,
		disable_logs = false, -- logs land in $XDG_RUNTIME_DIR/hypr/
		disable_time = true,
		damage_tracking = 2,
		enable_stdout_logs = false,
		manual_crash = 0,
		suppress_errors = false,
		disable_scale_checks = false,
		error_limit = 5,
		error_position = 0,
		colored_stdout_logs = true,
		log_damage = false,
		pass = false,
		full_cm_proto = false,
		ds_handle_same_buffer = true,
		ds_handle_same_buffer_fifo = true,
		render_solitary_wo_damage = false,
		vfr = true,
		invalidate_buffers = 1,
	},

	layout = {
		single_window_aspect_ratio = { 0, 0 },
		single_window_aspect_ratio_tolerance = 0.1,
	},

	dwindle = {
		force_split = 0, -- 0 follow mouse, 1 left/top, 2 right/bottom
		preserve_split = true, -- needed for Super+\ to toggle a split
		smart_split = false,
		smart_resizing = true,
		permanent_direction_override = false,
		split_width_multiplier = 1.0,
		use_active_for_splits = true,
		default_split_ratio = 1.0,
		split_bias = 0,
		precise_mouse_move = false,
	},

	master = {
		allow_small_split = false,
		mfact = 0.5,
		new_status = "slave", -- master, slave, inherit
		new_on_top = false,
		new_on_active = "none", -- before, after, none
		orientation = "left", -- left, right, top, bottom, center
		slave_count_for_center_master = 2,
		center_master_fallback = "left",
		center_ignores_reserved = false,
		smart_resizing = true,
		drop_at_cursor = true,
		always_keep_position = false,
		focus_master_on_close = false,
	},

	scrolling = {
		fullscreen_on_one_column = true,
		column_width = 0.5,
		focus_fit_method = 1, -- 0 center, 1 fit
		follow_focus = 1,
		follow_min_visible = 0.4,
		explicit_column_widths = "0.333, 0.5, 0.667, 1.0",
		direction = "right",
		wrap_focus = true,
		wrap_swapcol = true,
	},

	experimental = {
		wp_cm_1_2 = false,
	},

	input_capture = {
		capture_modifiers = false,
		enforce_barriers = true,
	},

	quirks = {
		prefer_hdr = 0,
		skip_non_kms_dmabuf_formats = false,
	},
})

----------------------------------------------------------------- animations
-- mango's stock curves and its 250 ms everywhere (speed is in 100 ms units).
hl.curve("mangoOpen", { type = "bezier", points = { { 0.46, 1.0 }, { 0.29, 1.0 } } })
hl.curve("mangoClose", { type = "bezier", points = { { 0.08, 0.92 }, { 0, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
for _, a in ipairs({
	-- leaf, curve, style
	{ "global", "mangoOpen" },
	{ "windows", "mangoOpen" },
	{ "windowsIn", "mangoOpen", "popin 92%" }, -- mango's zoom from 0.92
	{ "windowsOut", "mangoClose", "popin 92%" },
	{ "windowsMove", "mangoOpen" },
	{ "layers", "mangoOpen" },
	{ "layersIn", "mangoOpen", "popin 92%" },
	{ "layersOut", "mangoClose", "popin 92%" },
	{ "fade", "mangoOpen" },
	{ "fadeIn", "mangoOpen" },
	{ "fadeOut", "mangoClose" },
	{ "fadeSwitch", "mangoOpen" },
	{ "fadeShadow", "mangoOpen" },
	{ "fadeGlow", "mangoOpen" },
	{ "fadeDim", "mangoOpen" },
	{ "fadeLayers", "mangoOpen" },
	{ "fadeLayersIn", "mangoOpen" },
	{ "fadeLayersOut", "mangoClose" },
	{ "fadePopups", "mangoOpen" },
	{ "fadePopupsIn", "mangoOpen" },
	{ "fadePopupsOut", "mangoClose" },
	{ "fadeDpms", "mangoOpen" },
	{ "border", "mangoOpen" },
	{ "workspaces", "mangoOpen", "slide" },
	{ "workspacesIn", "mangoOpen", "slide" },
	{ "workspacesOut", "mangoOpen", "slide" },
	{ "specialWorkspace", "mangoOpen", "slidefadevert 20%" },
	{ "specialWorkspaceIn", "mangoOpen", "slidefadevert 20%" },
	{ "specialWorkspaceOut", "mangoOpen", "slidefadevert 20%" },
	{ "zoomFactor", "mangoOpen" },
	{ "monitorAdded", "mangoOpen" },
}) do
	hl.animation({ leaf = a[1], enabled = true, speed = 2.5, bezier = a[2], style = a[3] })
end
hl.animation({ leaf = "borderangle", enabled = false })
hl.animation({ leaf = "shadowangle", enabled = false })
hl.animation({ leaf = "glowangle", enabled = false })

------------------------------------------------------- devices and gestures
hl.device({ name = "asup1207:00-093a:3012-touchpad", accel_profile = "adaptive", sensitivity = 0.0 })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
-- 3-finger up opens hyprexpo; set in its plugin block below.

---------------------------------------------------------------------- rules
-- Smart gaps, as mango's smart_gaps/no_border_when_single/no_radius_when_single:
-- a lone tiled window (w[tv1]) or a maximized one (f[1]) fills the monitor
-- with no gaps, border or rounding. Floating windows keep theirs.
local zero = { top = 0, right = 0, bottom = 0, left = 0 }
for _, ws in ipairs({ "w[tv1]", "f[1]" }) do
	hl.workspace_rule({ workspace = ws, gaps_out = zero, gaps_in = zero })
	hl.window_rule({ name = "smart-" .. ws, match = { float = false, workspace = ws }, border_size = 0, rounding = 0 })
end

-- Special workspaces at mango's scratchpad size: 80% wide, 90% tall.
local fb = io.open("/sys/class/graphics/fb0/virtual_size")
local sw, sh = (fb and fb:read("l") or "2560,1600"):match("(%d+),(%d+)")
if fb then
	fb:close()
end
local sx, sy = sw * 10 // 100, sh * 5 // 100
hl.workspace_rule({ workspace = "s[true]", gaps_out = { top = sy, right = sx, bottom = sy, left = sx } })

hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
	name = "fix-xwayland-drags",
	match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	no_focus = true,
})
hl.window_rule({ name = "pinentry", match = { class = "^(pinentry-.*)$" }, float = true, stay_focused = true })
hl.window_rule({ name = "blueman", match = { class = "^(blueman-manager)$" }, float = true })
hl.window_rule({ name = "pip", match = { title = "^Picture-in-Picture$" }, float = true, pin = true })
hl.window_rule({ name = "steam-toasts", match = { class = "^(steam)$", title = "^(notificationtoasts_.*)$" }, float = true })
-- mango's idle_inhibit_when_fullscreen: video and games hold off hypridle.
hl.window_rule({ name = "fullscreen-awake", match = { class = ".*" }, idle_inhibit = "fullscreen" })
-- aerial (~/Projects/aerial): the idle screensaver gets its own special
-- workspace, fullscreen, so the layout underneath never moves.
hl.window_rule({ name = "aerial", match = { class = "^aerial$" }, workspace = "special:aerial", fullscreen = true, no_anim = true, idle_inhibit = "none" })

-- Lucent, Ghostty and Vicinae ask for their own blur (ext-background-effect),
-- so these rules only pick animations. selection = slurp.
hl.layer_rule({ name = "launcher", match = { namespace = "^vicinae$" }, animation = "popin 92%" })
hl.layer_rule({ name = "notifications", match = { namespace = "^lucent$" }, animation = "slide top" })
hl.layer_rule({ name = "osd", match = { namespace = "^lucent-osd$" }, animation = "fade" })
hl.layer_rule({ name = "selection", match = { namespace = "^selection$" }, no_anim = true })

------------------------------------------------------------------- helpers
local function notify(text)
	hl.exec_cmd("notify-send -a hyprland -h string:x-canonical-private-synchronous:hyprland -t 1500 '" .. text .. "'")
end

local hdr = false
local function toggle_hdr()
	hdr = not hdr
	edp.cm = hdr and "hdr" or "srgb"
	hl.monitor(edp)
	notify(hdr and "HDR on" or "HDR off")
end

local gaps = { inner = 13, outer = 18, on = true }
local function set_gaps(di, do_)
	gaps.inner = math.max(0, gaps.inner + di)
	gaps.outer = math.max(0, gaps.outer + do_)
	local i, o = gaps.on and gaps.inner or 0, gaps.on and gaps.outer or 0
	hl.config({ general = { gaps_in = i, gaps_out = o } })
end

-- mango's toggle_all_floating: every window on the workspace flips together.
local function toggle_all_floating()
	local ws = hl.get_active_workspace()
	if not ws then
		return
	end
	local any_tiled = false
	for _, w in ipairs(hl.get_workspace_windows(ws.id)) do
		if not w.floating then
			any_tiled = true
		end
	end
	for _, w in ipairs(hl.get_workspace_windows(ws.id)) do
		if w.floating ~= any_tiled then
			hl.dispatch(hl.dsp.window.float({ window = "address:" .. w.address, action = "toggle" }))
		end
	end
end

-- mango's restore_minimized: the newest window in special:minimized comes back here.
local function restore_minimized()
	local ws = hl.get_active_workspace()
	local wins = hl.get_workspace_windows("special:minimized")
	if not ws or #wins == 0 then
		return
	end
	local last = wins[#wins]
	hl.dispatch(hl.dsp.window.move({ window = "address:" .. last.address, workspace = ws.id }))
end

-- Screenshots go through HyprCapture once hyprpm has loaded it, grim before that.
local shots = "mkdir -p ~/Pictures/Screenshots; "
local function capture(fn, mode, fallback)
	return function()
		local hc = hl.plugin.hyprcapture
		if hc then
			hc[fn](mode)
		else
			hl.exec_cmd(shots .. fallback)
		end
	end
end

------------------------------------------------------------------- keybinds
-- apps
hl.bind(mod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + SHIFT + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd("helium-browser"))
hl.bind(mod .. " + E", hl.dsp.exec_cmd("strata"))
hl.bind(mod .. " + D", hl.dsp.exec_cmd("vicinae toggle"))
hl.bind(mod .. " + V", hl.dsp.exec_cmd("vicinae vicinae://launch/clipboard/history"))
hl.bind(mod .. " + SHIFT + S", capture("open", "region",
	[[f=~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png; grim -g "$(slurp)" "$f" && wl-copy < "$f"]]))
hl.bind("CTRL + Print", capture("open", "fullscreen",
	[[f=~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png; grim "$f" && wl-copy < "$f"]]))
hl.bind(mod .. " + SHIFT + E", capture("open_editor", "region",
	[[grim -g "$(slurp)" - | satty --filename - --output-filename "$HOME/Pictures/Screenshots/%Y%m%d_%H%M%S.png" --copy-command wl-copy --early-exit]]))
hl.bind(mod .. " + SHIFT + R", function()
	if hl.plugin.hyprcapture then
		hl.plugin.hyprcapture.record_toggle()
	end
end)
hl.bind(mod .. " + SHIFT + P", hl.dsp.exec_cmd("hyprpicker -a -n -r"))
hl.bind(mod .. " + Z", hl.dsp.exec_cmd("pidof woomer || woomer"))

-- theme
hl.bind(mod .. " + T", hl.dsp.exec_cmd([[s=$(coat list --no-preview | awk '/Slug:/{print $2}' | sort -u | vicinae dmenu -p 'theme') && coat set "$s" >/dev/null 2>&1 && notify-send -t 2000 'Theme' "switched to $s"]]))
hl.bind(mod .. " + SHIFT + T", hl.dsp.exec_cmd([[coat random -y >/dev/null 2>&1; notify-send -t 2000 'Theme' "switched to $(awk '$1=="scheme:"{print $2}' ~/.local/state/coat/state.yaml)"]]))
hl.bind(mod .. " + ALT + T", hl.dsp.exec_cmd("coat match"))

-- session
hl.bind(mod .. " + L", hl.dsp.exec_cmd("loginctl lock-session")) -- hypridle's lock_cmd: aerial-lock
hl.bind(mod .. " + P", hl.dsp.exec_cmd(
	"if [ -e ~/.cache/conky.off ]; then rm -f ~/.cache/conky.off; else touch ~/.cache/conky.off; pkill -x conky; fi"))
hl.bind(mod .. " + SHIFT + C", hl.dsp.reload_config())
hl.bind(mod .. " + SHIFT + Q", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- toggles (osd tracks touchpad and night light state itself)
hl.bind(mod .. " + ALT + N", hl.dsp.exec_cmd("osd nightlight"))
hl.bind(mod .. " + ALT + bracketleft", hl.dsp.exec_cmd("osd nightlight warmer"))
hl.bind(mod .. " + ALT + bracketright", hl.dsp.exec_cmd("osd nightlight cooler"))
hl.bind(mod .. " + ALT + V", hl.dsp.exec_cmd("osd touchpad"))
hl.bind("XF86TouchpadToggle", hl.dsp.exec_cmd("osd touchpad"))
hl.bind("XF86Launch1", hl.dsp.exec_cmd("rog-control-center"))
hl.bind(mod .. " + F5", toggle_hdr)

-- window state
hl.bind(mod .. " + C", hl.dsp.window.close())
hl.bind(mod .. " + Return", hl.dsp.layout("movetoroot")) -- mango's zoom
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + M", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
-- Fullscreen as far as the app knows, still tiled as far as the layout knows.
hl.bind(mod .. " + A", hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "toggle" }))
hl.bind(mod .. " + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + SHIFT + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + SHIFT + W", toggle_all_floating)
hl.bind(mod .. " + G", hl.dsp.window.pin()) -- mango's toggleglobal
hl.bind(mod .. " + minus", hl.dsp.window.move({ workspace = "special:minimized", follow = false }))
hl.bind(mod .. " + SHIFT + minus", restore_minimized)
hl.bind(mod .. " + grave", hl.dsp.workspace.toggle_special("minimized")) -- mango's scratchpad

-- groups
hl.bind(mod .. " + SHIFT + G", hl.dsp.group.toggle())
hl.bind(mod .. " + ALT + G", hl.dsp.window.move({ out_of_group = true }))
hl.bind(mod .. " + ALT + Tab", hl.dsp.group.next())

-- overview / jump
hl.bind(mod .. " + O", function()
	if hl.plugin.hyprexpo then
		hl.plugin.hyprexpo.expo("toggle")
	end
end)
hl.bind(mod .. " + S", hl.dsp.exec_cmd("vicinae vicinae://launch/wm/switch-windows"))

-- focus
for _, d in ipairs({ "left", "right", "up", "down" }) do
	hl.bind(mod .. " + " .. d, hl.dsp.focus({ direction = d }))
end
hl.bind(mod .. " + J", hl.dsp.window.cycle_next())
hl.bind(mod .. " + K", hl.dsp.window.cycle_next({ next = false }))
hl.bind("ALT + Tab", hl.dsp.focus({ last = true }))
hl.bind(mod .. " + comma", hl.dsp.focus({ monitor = "l" }))
hl.bind(mod .. " + period", hl.dsp.focus({ monitor = "r" }))

-- swap / move
hl.bind(mod .. " + SHIFT + J", hl.dsp.window.swap({ next = true }))
hl.bind(mod .. " + SHIFT + K", hl.dsp.window.swap({ prev = true }))
hl.bind(mod .. " + SHIFT + H", hl.dsp.window.swap({ direction = "left" }))
hl.bind(mod .. " + SHIFT + L", hl.dsp.window.swap({ direction = "right" }))
for _, d in ipairs({ "left", "right", "up", "down" }) do
	hl.bind(mod .. " + SHIFT + " .. d, hl.dsp.window.swap({ direction = d }))
end
hl.bind(mod .. " + SHIFT + comma", hl.dsp.window.move({ monitor = "l" }))
hl.bind(mod .. " + SHIFT + period", hl.dsp.window.move({ monitor = "r" }))

-- floating move / resize (on SUPER so apps keep Ctrl+Shift+arrows)
for _, d in ipairs({ { "left", -50, 0 }, { "right", 50, 0 }, { "up", 0, -50 }, { "down", 0, 50 } }) do
	hl.bind(mod .. " + CTRL + " .. d[1], hl.dsp.window.move({ x = d[2], y = d[3], relative = true }), { repeating = true })
	hl.bind(mod .. " + CTRL + SHIFT + " .. d[1], hl.dsp.window.resize({ x = d[2], y = d[3], relative = true }), { repeating = true })
end

-- dwindle
hl.bind(mod .. " + backslash", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + ALT + comma", hl.dsp.layout("splitratio -0.05"), { repeating = true })
hl.bind(mod .. " + ALT + period", hl.dsp.layout("splitratio +0.05"), { repeating = true })
hl.bind(mod .. " + ALT + L", function() set_gaps(1, 1) end, { repeating = true })
hl.bind(mod .. " + ALT + H", function() set_gaps(-1, -1) end, { repeating = true })
hl.bind(mod .. " + ALT + 0", function()
	gaps.on = not gaps.on
	set_gaps(0, 0)
end)

-- workspaces: Super+N go, Super+Shift+N send (stay), Super+Ctrl+N send and follow.
-- mango's toggleview/toggletag (several tags at once) have no Hyprland equivalent.
for i = 1, 9 do
	hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
	hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i, follow = false }))
	hl.bind(mod .. " + CTRL + " .. i, hl.dsp.window.move({ workspace = i }))
end
-- m = occupied workspaces on this monitor, like mango's *_have_client.
hl.bind(mod .. " + ALT + left", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mod .. " + ALT + right", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mod .. " + ALT + SHIFT + left", hl.dsp.window.move({ workspace = "r-1" }))
hl.bind(mod .. " + ALT + SHIFT + right", hl.dsp.window.move({ workspace = "r+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "m+1" }))

-- mouse
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(mod .. " + mouse:274", hl.dsp.window.float({ action = "toggle" }))

-- media and hardware keys. A dispatcher object with locked = true never fires,
-- so these are wrapped in functions.
for _, m in ipairs({
	{ "XF86AudioRaiseVolume", "osd volume up", true },
	{ "XF86AudioLowerVolume", "osd volume down", true },
	{ "XF86AudioMute", "osd volume mute" },
	{ "XF86AudioMicMute", "osd mic mute" },
	{ "XF86AudioPlay", "osd playpause" },
	{ "XF86AudioPause", "osd playpause" },
	{ "XF86Launch3", "osd playpause" },
	{ "XF86AudioNext", "osd next" },
	{ "XF86AudioPrev", "osd prev" },
	{ "XF86MonBrightnessUp", "osd brightness up", true },
	{ "XF86MonBrightnessDown", "osd brightness down", true },
	{ "XF86KbdBrightnessUp", "osd kbd up", true },
	{ "XF86KbdBrightnessDown", "osd kbd down", true },
	-- Binding these doesn't swallow them: xkb has already toggled the LED.
	{ "Caps_Lock", "osd capslock", false, true },
	{ "Num_Lock", "osd numlock", false, true },
}) do
	hl.bind(m[1], function()
		hl.exec_cmd(m[2])
	end, { locked = true, repeating = m[3] or false, non_consuming = m[4] or false })
end

-------------------------------------------------------------------- plugins
-- Plugin keys only exist once hyprpm has loaded the plugin, so each block is
-- applied only when its plugin is present. hyprpm reload re-runs this file.
for _, p in ipairs(hl.get_loaded_plugins()) do
	if p.name == "hyprexpo" then
		-- Every option: https://github.com/sandwichfarm/hyprexpo/blob/master/docs/configuration/options.md
		hl.config({
			plugin = {
				hyprexpo = {
					-- grid
					columns = 3,
					rows = 0, -- 0 follows columns
					gaps_in = 13,
					gaps_out = 26,
					bg_col = c.base00,
					workspace_method = "center current", -- or "first 1"
					skip_empty = 1, -- only occupied workspaces, like mango's overview
					max_workspace = 0,
					cross_monitor = 0,
					show_cursor = 1,
					show_pinned_windows = 0,
					cancel_key = "escape",
					-- gesture (mango: 3-finger up = overview)
					gesture_fingers = 3,
					gesture_direction = "up",
					gesture_distance = 200,
					-- tiles
					tile_rounding = 8,
					tile_rounding_power = 2.0,
					tile_rounding_focus = -1,
					tile_rounding_current = -1,
					tile_rounding_hover = -1,
					border_width = 3,
					border_color = c.base03,
					border_color_current = c.base05,
					border_color_focus = c.base0D,
					border_color_hover = c.base0C,
					-- drag and drop
					drag_drop_proxy_color = "rgba(00000033)",
					drag_drop_proxy_active_color = "rgba(00000055)",
					drag_drop_proxy_border_color = "",
					drag_drop_proxy_border_width = -1,
					drag_drop_proxy_rounding = -1,
					drag_drop_source_border_color = "",
					drag_drop_source_border_width = -1,
					-- labels
					label_enable = 1,
					label_text_mode = "token", -- token, index, id
					label_token_map = "",
					label_position = "top-left",
					label_offset_x = 12,
					label_offset_y = 12,
					label_show = "always", -- always, hover, focus, hover+focus, current+focus, never
					label_color_default = c.base05,
					label_color_hover = c.base05,
					label_color_focus = c.base0D,
					label_color_current = c.base05,
					show_workspace_numbers = 1,
					workspace_number_color = c.base05,
					label_scale_hover = 1.0,
					label_scale_focus = 1.0,
					label_font_size = 16,
					label_font_family = c.font_sans or "sans",
					label_font_bold = 1,
					label_font_italic = 0,
					label_text_underline = 0,
					label_text_strikethrough = 0,
					label_pixel_snap = 1,
					label_center_adjust_x = 0,
					label_center_adjust_y = 0,
					label_bg_enable = 1,
					label_bg_color = "rgba(00000088)",
					label_bg_shape = "circle",
					label_bg_rounding = 8,
					label_padding = 8,
					selection_label_enable = 0,
					selection_label_token_map = "a,s,d,f,g,q,w,e,r,t,z,x,c,v,b",
					selection_label_position = "top-right",
					selection_label_offset_x = 6,
					selection_label_offset_y = 6,
					selection_label_color = c.base0A,
					-- keyboard
					keynav_enable = 1,
					number_key_mode = "workspace",
					keynav_wrap_h = 1,
					keynav_wrap_v = 1,
					keynav_reading_order = 0,
				},
			},
		})
	elseif p.name == "hyprbars" then
		-- macOS title bars: traffic lights on the left, glyphs only on hover,
		-- centred title, the bar blurred and tinted like the window under it.
		hl.config({
			plugin = {
				hyprbars = {
					enabled = true,
					bar_height = 32,
					bar_color = c.base00,
					bar_blur = true,
					["col.text"] = c.base05,
					bar_title_enabled = true,
					bar_text_size = 11,
					bar_text_weight = "semibold",
					bar_text_font = "SF Pro Text",
					bar_text_align = "center",
					bar_buttons_alignment = "left",
					bar_part_of_window = true,
					bar_precedence_over_border = true,
					bar_padding = 14,
					bar_button_padding = 8,
					icon_on_hover = true,
					buttons_on_hover = false,
					inactive_button_color = "rgba(80808066)",
					on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized" })']],
				},
			},
		})
		-- These draw their own title bar or tab strip; a bar on top would double it.
		-- The rule key only exists once the plugin is loaded, hence here.
		hl.window_rule({
			name = "own-titlebar",
			match = { class = "^(helium|chromium|code|vesktop|teams-for-linux|outlook-for-linux|Claude|io.github.lgse.Strata|org.prismlauncher.PrismLauncher|Minecraft.*|steam|org.vinegarhq.Sober)$" },
			["hyprbars:no_bar"] = true,
		})
		-- Added right to left, so with left alignment this reads close, minimise, zoom.
		local glyph = "rgba(00000099)"
		for _, b in ipairs({
			{ "rgb(28c840)", "+", [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized" })']] },
			{ "rgb(febc2e)", "−", [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })']] },
			{ "rgb(ff5f57)", "×", [[hyprctl dispatch 'hl.dsp.window.close()']] },
		}) do
			hl.plugin.hyprbars.add_button({ bg_color = b[1], fg_color = glyph, size = 13, icon = b[2], action = b[3] })
		end
	elseif p.name == "hyprcapture" then
		-- Every option: https://github.com/gfhdhytghd/HyprCapture#configuration
		hl.config({
			plugin = {
				hyprcapture = {
					-- capture
					default_mode = "region", -- region, fullscreen, window
					fullscreen_scope = "all", -- all, current, per-monitor
					overlay_scope = "fix", -- fix, focus, all
					window_background = "follow-system", -- follow-system, white, black, real, transparent
					window_border = "keep",
					window_shadow = "keep",
					include_cursor = false,
					fusion_mode = true, -- drag = region, click = window, in one overlay
					selection_guides = true,
					confirm_before_capture = false,
					allow_quick = false,
					capture_fullscreen_clients_as_monitor = false,
					dynamic_window_metadata = true,
					window_wheel_scroll = true,
					window_wheel_scope = "workspace",
					fullscreen_preview_rounding = "auto",
					remember_settings = false,
					language = "auto",
					-- output
					save = true,
					clipboard = true,
					save_dir = "~/Pictures/Screenshots",
					filename_template = "%Y%m%d_%H%M%S.png", -- the old grim/satty names
					screenshot_mode = "sdr", -- sdr, hdr
					show_hdr_control = true,
					hdr_save_sdr = false,
					hdr_drag_format = "heic",
					hdr_clipboard_format = "heic",
					-- notifications go through Lucent
					notification_backend = "system",
					screenshot_notification = true,
					notification_title_template = "Screenshot",
					notification_body_template = "Saved {filename}",
					-- thumbnail
					show_thumbnail = true,
					thumbnail_timeout_ms = 5000,
					thumbnail_monitor = "active",
					thumbnail_max_width = 180,
					thumbnail_max_height = 120,
					thumbnail_position = "bottom_right",
					thumbnail_margin = 24,
					thumbnail_rounding = 8,
					thumbnail_opacity = 100,
					thumbnail_border_size = 0,
					thumbnail_border_color = "",
					thumbnail_animation = true,
					-- recording (Super+Shift+R)
					record_save_dir = "~/Videos/Screenrecords",
					record_filename_template = "%Y%m%d_%H%M%S.mp4",
					record_format = "mp4",
					record_transparent_format = "webm",
					record_fps = 60,
					record_fps_options = "15 24 30 60",
					record_window_fps_limit = 12,
					record_window_real_bg_fps_limit = 8,
					record_audio = "off", -- off, system, microphone, mix
					record_audio_output = "auto",
					record_audio_input = "default",
					record_codec = "auto",
					record_transparent_codec = "auto",
					record_solid_alpha = false,
					record_preset = "veryfast",
					record_gsr_flags = "",
					record_window_backend = "auto",
					record_max_seconds = 0,
					record_countdown_seconds = 0,
					-- OCR in the editor
					ocr_mode = "off", -- off, capture, text_layer, both
					ocr_engine = "tesseract",
					ocr_languages = "eng",
					-- watermark
					watermark = "",
					watermark_position = "central",
					watermark_width = "20%",
					watermark_offset = "0 0",
				},
			},
		})
	end
end
