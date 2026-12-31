local colors = require("themes.mocha")
------------------
---- MONITORS ----
------------------
hl.monitor({
	output = "DP-1",
	mode = "1920x1080@165",
	position = "auto",
	scale = "auto",
})

hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = "auto",
})

---------------------
---- MY PROGRAMS ----
---------------------
local terminal = "ghostty"
local fileManager = "yazi"
local menu = "hyprlauncher"
local browser = "/home/user/.tarball-installations/zen/zen"

-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function()
	hl.exec_cmd("gnome-keyring-daemon --start --components=pkcs11,secrets,ssh")
	hl.exec_cmd("systemctl --user start hyprpolkitagent")

	hl.exec_cmd("ironbar")
	hl.exec_cmd("swaync")
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("fcitx5 -d -r")
	hl.exec_cmd("clipse -listen")
	hl.exec_cmd([[gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"]])

	hl.exec_cmd(browser)
	hl.exec_cmd("legcord")
	hl.exec_cmd("steam -silent")
	hl.exec_cmd("/usr/bin/kdeconnectd")
	hl.exec_cmd("blueman-applet")
	hl.exec_cmd("keepassxc")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("__GL_SHADER_DISK_CACHE_SIZE", "10737418240")
hl.env("__GL_SHADER_DISK_CACHE_SKIP_CLEANUP", "1")
hl.env("HYPRCURSOR_THEME", "catppuccin-mocha-pink-cursors")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "catppuccin-mocha-pink-cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_IM_MODULE", "fcitx")
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("ANDROID_HOME", "/home/user/Android/Sdk")
hl.env("ANDROID_SDK_ROOT", "/home/user/Android/Sdk")

-----------------------
---- LOOK AND FEEL ----
-----------------------
hl.config({
	general = {
		gaps_in = 5,
		gaps_out = 5,
		border_size = 2,

		col = {
			active_border = colors.pink,
			inactive_border = colors.surface1,
		},

		resize_on_border = false,
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		rounding = 10,
		rounding_power = 2,

		active_opacity = 1.0,
		inactive_opacity = 1.0,

		shadow = {
			enabled = true,
			range = 4,
			render_power = 3,
			color = colors.base,
		},

		blur = {
			enabled = true,
			size = 3,
			passes = 1,
			vibrancy = 0.1696,
		},
	},

	animations = {
		enabled = true,
	},

	dwindle = {
		preserve_split = true,
	},

	master = {
		new_status = "master",
	},

	misc = {
		force_default_wallpaper = 1,
		disable_hyprland_logo = true,
		focus_on_activate = true,
		render_unfocused_fps = 60,
		vrr = 2,
	},

	render = {
		direct_scanout = 2,
	},

	layers = {
		allow_new_top_layers_over_existing_fullscreen = true,
		layers_hog_keyboard_focus = true,
	},

	input = {
		kb_layout = "us",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",

		follow_mouse = 1,
		sensitivity = 0,
	},
})

-- Default curves and animations
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })
hl.curve("easy", { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, spring = "easy", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 7, bezier = "quick" })

---------------------
---- KEYBINDINGS ----
---------------------
local mainMod = "ALT"

hl.bind("SUPER + return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + W", hl.dsp.window.close())
hl.bind("SUPER + Q", hl.dsp.exit())
hl.bind("SUPER + E", hl.dsp.exec_cmd(terminal .. " -e " .. fileManager))
hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + space", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + T", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("killall -q ironbar; sleep 0.3; ironbar"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(terminal .. " --class=com.clipse -e 'clipse'"))
hl.bind("SUPER + O", hl.dsp.exec_cmd("handy --toggle-transcription"))

-- Screenshots
hl.bind("PRINT", hl.dsp.exec_cmd("hyprshot -m output"))
hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd("hyprshot -m window"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("hyprshot -m region"))

-- Move focus (Vim keys)
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))

-- Switch workspaces and Move windows
for i = 1, 10 do
	local key = i % 10 -- Maps 10 to key 0
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Move/resize windows with mouse dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia keys
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, repeating = true }
)

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

------------------
--- APP SUBMAP ---
------------------
hl.bind("SUPER + D", hl.dsp.submap("apps"))

hl.define_submap("apps", "reset", function()
	hl.bind("B", hl.dsp.exec_cmd(browser))
	hl.bind("D", hl.dsp.exec_cmd("discord"))
	hl.bind("T", hl.dsp.exec_cmd(terminal))
	hl.bind("F", hl.dsp.exec_cmd("firefox-developer-edition"))
	hl.bind("O", hl.dsp.exec_cmd("obsidian"))
	hl.bind("P", hl.dsp.exec_cmd("prismlauncher"))
	hl.bind("H", hl.dsp.exec_cmd(terminal .. " -e htop"))
	hl.bind("C", hl.dsp.exec_cmd("google-chrome-stable"))

	hl.bind("escape", hl.dsp.submap("reset"))
	hl.bind("catchall", hl.dsp.submap("reset"))
end)

-------------------
--- GAME SUBMAP ---
-------------------
hl.bind("SUPER + F11", hl.dsp.submap("clean"))

hl.define_submap("clean", function()
	hl.bind("F1", hl.dsp.focus({ workspace = 1 }))
	hl.bind("F2", hl.dsp.focus({ workspace = 2 }))
	hl.bind("F3", hl.dsp.focus({ workspace = 3 }))
	hl.bind("F4", hl.dsp.focus({ workspace = 4 }))
	hl.bind("F5", hl.dsp.focus({ workspace = 5 }))
	hl.bind("F6", hl.dsp.focus({ workspace = 6 }))

	hl.bind("F11", hl.dsp.submap("reset"))
end)

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
	name = "float-clipse",
	match = { class = "com.clipse" },
	float = true,
	size = { 622, 652 },
})

hl.window_rule({
	name = "float-fcitx",
	match = { title = "^(fcitx)$" },
	float = true,
})

hl.window_rule({
	name = "suppress-maximize-requests",
	match = { class = ".*" },
	suppress_event = "maximize",
})

hl.window_rule({
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},
	no_focus = true,
})

hl.window_rule({
	name = "pip",
	match = { title = "^(Picture-in-Picture)$" },
	float = true,
	pin = true,
})

hl.window_rule({
	name = "keep-xwayland-games-rendering",
	render_unfocused = true,
	match = {
		xwayland = true,
	},
})

hl.window_rule({
	name = "keep-engine-games-rendering",
	render_unfocused = true,
	match = {
		initial_title = "^(Godot|Unity|Unreal.*)$",
	},
})

hl.window_rule({
	name = "echoflow-overlay-pill",
	float = true,
	border_size = 0,
	no_shadow = true,
	no_blur = true,
	no_focus = true,
	pin = true,
	match = {
		title = "^(EchoFlow Overlay Pill)$",
	},
})
