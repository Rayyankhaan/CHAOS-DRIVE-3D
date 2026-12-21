# Dark Velocity Main Menu - HUD Scene Setup
# This scene contains the main menu UI with Dark Velocity premium racing aesthetics.

# HUD Scene: Main Menu
# Contains: Control nodes for main menu presentation

# --- Main Menu Root ---
# Type: Control
# Name: main_menu

# --- Header Section ---
# Type: HBoxContainer
# Name: header
# Custom Font: "Rusky" or large premium sans-serif
# Alignment: center

# --- Label: CHAOS DRIVE ---
# Type: Label
# Text: "CHAOS DRIVE"
# Size: 48 px
# Color: White
# Alignment: center
# Margin Bottom: 4

# --- Label: "03 / RACING" ---
# Type: Label
# Text: "03 / RACING"
# Size: 24 px
# Color: Champagne-gold
# Alignment: center
# Margin Top: 4

# --- Separator ---
# Type: HSeparator
# Layout Margin: 20
# Modulate: Silver

# --- Main Hero Section ---
# Type: VBoxContainer
# Name: hero_section
# Alignment: center
# Pull Expand: true

# --- Cinematic Background ---
# Type: NinePatchRect or ColorRect
# Name: background
# Color: Deep Black (0.05, 0.05, 0.05)
# Optional: Subtle red tint/gradient
# Z-Index: -1 (behind all content)

# --- Main Headline: "RULE THE" ---
# Type: Label
# Name: headline_main
# Text: "RULE THE"
# Size: 72 px
# Color: White
# Alignment: center
# Font Weight: Bold
# Margin Bottom: 4

# --- Headline: "ROAD." (in red) ---
# Type: Label
# Name: headline_road
# Text: "ROAD."
# Size: 72 px
# Color: Racing Red (0.95, 0.2, 0.2)
# Alignment: center
# Font Weight: Bold
# Margin Top: -4 (overlaps slightly)

# --- Subtitle: "NO LIMITS. ONLY VELOCITY." ---
# Type: Label
# Name: subtitle
# Text: "NO LIMITS. ONLY VELOCITY."
# Size: 32 px
# Color: Silver
# Alignment: center
# Margin Top: 20

# --- Performance Statistics ---
# Type: HBoxContainer
# Name: stats
# Alignment: center
# Margin Top: 30
# Spacing: 40

# --- TOP SPEED Stat ---
# Type: VBoxContainer
# Name: stat_top_speed
# Alignment: center

# --- Label: "TOP SPEED" ---
# Type: Label
# Text: "TOP SPEED"
# Size: 20 px
# Color: Silver
# Alignment: center

# --- Value: "248 KM/H" --- (or actual game data)
# Type: Label
# Text: "248 KM/H"
# Size: 36 px
# Color: White
# Alignment: center

# --- DISTANCE Stat ---
# Type: VBoxContainer
# Name: stat_distance
# Alignment: center
# Margin Left: 40

# --- Label: "DISTANCE" ---
# Type: Label
# Text: "DISTANCE"
# Size: 20 px
# Color: Silver
# Alignment: center

# --- Value: actual distance data --- (connect to game)
# Type: Label
# Text: "0 KM"
# Size: 36 px
# Color: White
# Alignment: center

# --- NITRO Stat ---
# Type: VBoxContainer
# Name: stat_nitro
# Alignment: center
# Margin Left: 40

# --- Label: "NITRO" ---
# Type: Label
# Text: "NITRO"
# Size: 20 px
# Color: Silver
# Alignment: center

# --- Value: actual nitro data --- (connect to game)
# Type: Label
# Text: "85%"
# Size: 36 px
# Color: White
# Alignment: center

# --- Primary Action Button ---
# Type: Button
# Name: start_button
# Text: "START YOUR ENGINE"
# Size: 48 px
# Color: White
# Background Modulate: Racing Red (0.95, 0.2, 0.2)
# Custom Font: Premium sans-serif
# Minimum Size: (400, 80)
# Layout Margin Top: 40

# --- Hover/Pressed/Focus Effects (theme overrides) ---
# Button hover: Modulate to (1, 0.3, 0.2)
# Button pressed: Modulate to (0.8, 0.15, 0.1)
# Button focus: Outline with Racing Red

# --- Bottom Navigation ---
# Type: HBoxContainer
# Name: bottom_nav
# Alignment: center
# Margin Top: 60
# Spacing: 40

# --- GARAGE Button ---
# Type: Button
# Name: garage_button
# Text: "GARAGE"
# Size: 36 px
# Color: White
# Margin Bottom: 0

# --- CAREER Button ---
# Type: Button
# Name: career_button
# Text: "CAREER"
# Size: 36 px
# Color: White

# --- SETTINGS Button ---
# Type: Button
# Name: settings_button
# Text: "SETTINGS"
# Size: 36 px
# Color: White

# --- Theme Override (resources/or overrides) ---
# Type: Theme
# Properties:
#   - Button/normal_font_color: White
#   - Button/hover_font_color: (1, 0.3, 0.2)
#   - Button/pressed_font_color: (0.8, 0.15, 0.1)
#   - Label/color: Silver/White based on context
#   - Panel/background_color: Color(0.05, 0.05, 0.05)

# --- Connection Script (GDScript) ---
# Attached to main_menu Control node:

# --- Button Connect Events ---
# func _ready() -> void:
#     # Start button launches gameplay
#     $start_button.pressed.connect(_on_start_pressed)
    
#     # Garage button opens garage
#     $garage_button.pressed.connect(_on_garage_pressed)
    
#     # Career button opens career
#     $career_button.pressed.connect(_on_career_pressed)
    
#     # Settings button opens settings
#     $settings_button.pressed.connect(_on_settings_pressed)
    
# func _on_start_pressed() -> void:
#     # Connect to existing gameplay scene navigation
#     get_tree().change_scene_to_packed(<GAMEPACKED_SCENE_RESOURCE>)
#     # OR signal to main.gd to start game
#     emit_signal("start_game")
    
# func _on_garage_pressed() -> void:
#     # Connect to existing garage scene
#     get_tree().change_scene_to_packed(<GARAGE_SCENE_RESOURCE>)
#     # OR signal main.gd to open garage
#     emit_signal("open_garage")
    
# func _on_career_pressed() -> void:
#     # Connect to career/progression
#     get_tree().change_scene_to_packed(<CAREER_SCENE_RESOURCE>)
#     # OR signal main.gd to open career
#     emit_signal("open_career")
    
# func _on_settings_pressed() -> void:
#     # Connect to settings scene
#     get_tree().change_scene_to_packed(<SETTINGS_SCENE_RESOURCE>)
#     # OR signal main.gd to open settings
#     emit_signal("open_settings")

# --- Dark Velocity Color Palette ---
# Primary: Racing Red = (0.95, 0.2, 0.2)
# Accent: Champagne Gold = (0.95, 0.92, 0.8)
# Background: Deep Black = (0.05, 0.05, 0.05)
# Text: White / Silver/Gold

# --- Implementation Notes ---
# - Use Godot's built-in Control nodes for platform-native feel
# - Theme overrides for consistent styling
# - Responsive anchors for different screen sizes
# - Safe area handling for mobile
# - Focus handling for keyboard navigation
# - Connect to existing game navigation systems