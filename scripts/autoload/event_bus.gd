extends Node
## Global signal bus. Systems communicate through events instead of direct references.

# --- Player ---
signal player_spawned(player: Node2D)
signal player_died(player: Node2D)
signal player_leveled_up(new_level: int)

# --- Combat ---
signal enemy_killed(enemy: Node, xp_reward: int)
signal damage_dealt(source: Node, target: Node, amount: int)

# --- Run (survivor mode) ---
signal run_started
signal run_ended(victory: bool)
signal wave_started(wave_number: int)
signal wave_completed(wave_number: int)

# --- Meta / RPG ---
signal perk_selected(perk_id: String)
signal quest_completed(quest_id: String)
signal gold_changed(new_amount: int)
signal difficulty_tier_changed(tier: int, kill_count: int)
signal xp_orb_collected(orb: Node, amount: int)
signal xp_changed(current_xp: int, xp_needed: int, level: int)
signal player_stats_changed

# --- Settings ---
signal settings_changed

# --- Boss ---
signal boss_spawned(boss: Node, max_hp: int)
signal boss_defeated(boss: Node)

# --- Game flow ---
signal game_state_changed(old_state: GameManager.GameState, new_state: GameManager.GameState)
