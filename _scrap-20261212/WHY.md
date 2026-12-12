# Why these files are archived

Date: 2026-12-12. Branch: claude/test-purge-20261212, from main.

Pat's rule of Dec 9: "all tests must be audited before they are run every time without fail. I want the literal actual bare minimum amount of testing. If there are duplicate tests. If there are redundant tests. If there are tests that are written just to fail to prove something. I want all of those fucking destroyed. They go to the archive with a note as to why they suck."

Pat's Dec 4 rule: test only the step before a deliverable, the "absolute bare minimum to make sure I can launch the game without crashes bugs or failures". No save tests unless Pat asks, except "if you back out of a game and you resume it in the same APK".

Kept (not archived): `scripts/toolchain/test-resume-state.gd` with its helper `game/tests/resume_metrics_main.gd`. It boots the real main scene and starts the first mission (the launch check), then sends the resume and focus notifications Android sends when a player comes back to the app, and fails if the game state changes, the game is not paused, or no resume report arrives (the same-build back-out-and-resume check). It needs no save file. Run it with:

    scripts/toolchain/headless.sh --script "$PWD/scripts/toolchain/test-resume-state.gd"

Every file below keeps its original path under `_scrap-20261212/`. Nothing was deleted. This folder is outside the Godot project root (`game/`), so Godot does not import it.

## Files

game/tests/acoustic_path_affected_tests.gd: unit, feature or rule test
game/tests/acoustic_path_affected_tests.gd.uid: Godot uid sidecar; moves with acoustic_path_affected_tests.gd
game/tests/acoustic_scenarios.gd: scenario suite of feature and rule checks
game/tests/acoustic_scenarios.gd.uid: Godot uid sidecar; moves with acoustic_scenarios.gd
game/tests/acoustic_ui_scenarios.gd: UI matrix or feature UI test
game/tests/acoustic_ui_scenarios.gd.uid: Godot uid sidecar; moves with acoustic_ui_scenarios.gd
game/tests/all_stop_tests.gd: unit, feature or rule test
game/tests/all_stop_tests.gd.uid: Godot uid sidecar; moves with all_stop_tests.gd
game/tests/archive_recap_fixtures.gd: helper used only by archived tests
game/tests/archive_recap_fixtures.gd.uid: Godot uid sidecar; moves with archive_recap_fixtures.gd
game/tests/attention_scenarios.gd: scenario suite of feature and rule checks
game/tests/attention_scenarios.gd.uid: Godot uid sidecar; moves with attention_scenarios.gd
game/tests/audio_scenarios.gd: scenario suite of feature and rule checks
game/tests/audio_scenarios.gd.uid: Godot uid sidecar; moves with audio_scenarios.gd
game/tests/audit_photo_evidence_tests.gd: unit, feature or rule test
game/tests/audit_photo_evidence_tests.gd.uid: Godot uid sidecar; moves with audit_photo_evidence_tests.gd
game/tests/audit_photo_integrity_tests.gd: unit, feature or rule test
game/tests/audit_photo_integrity_tests.gd.uid: Godot uid sidecar; moves with audit_photo_integrity_tests.gd
game/tests/authored_plant_scenarios.gd: scenario suite of feature and rule checks; also carries save checks (save test, Pat ruled no save tests)
game/tests/authored_plant_scenarios.gd.uid: Godot uid sidecar; moves with authored_plant_scenarios.gd
game/tests/back_exit_tests.gd: Back button feature test, not a launch check
game/tests/back_exit_tests.gd.uid: Godot uid sidecar; moves with back_exit_tests.gd
game/tests/bare_contact_tests.gd: unit, feature or rule test
game/tests/bare_contact_tests.gd.uid: Godot uid sidecar; moves with bare_contact_tests.gd
game/tests/beam_emission_tests.gd: unit, feature or rule test
game/tests/beam_emission_tests.gd.uid: Godot uid sidecar; moves with beam_emission_tests.gd
game/tests/blackwater_delivery_ui_tests.gd: UI matrix or feature UI test
game/tests/blackwater_delivery_ui_tests.gd.uid: Godot uid sidecar; moves with blackwater_delivery_ui_tests.gd
game/tests/blackwater_scenarios.gd: scenario suite of feature and rule checks; also carries save checks (save test, Pat ruled no save tests)
game/tests/blackwater_scenarios.gd.uid: Godot uid sidecar; moves with blackwater_scenarios.gd
game/tests/blackwater_ui_scenarios.gd: UI matrix or feature UI test
game/tests/blackwater_ui_scenarios.gd.uid: Godot uid sidecar; moves with blackwater_ui_scenarios.gd
game/tests/blocker_candidates_tests.gd: unit, feature or rule test
game/tests/blocker_candidates_tests.gd.uid: Godot uid sidecar; moves with blocker_candidates_tests.gd
game/tests/calder_fleet_controller.gd: helper used only by archived tests
game/tests/calder_fleet_controller.gd.uid: Godot uid sidecar; moves with calder_fleet_controller.gd
game/tests/calder_silent_journey_tests.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/calder_silent_journey_tests.gd.uid: Godot uid sidecar; moves with calder_silent_journey_tests.gd
game/tests/calder_trench_journey_tests.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/calder_trench_journey_tests.gd.uid: Godot uid sidecar; moves with calder_trench_journey_tests.gd
game/tests/campaign_consequence_tests.gd: unit, feature or rule test
game/tests/campaign_consequence_tests.gd.uid: Godot uid sidecar; moves with campaign_consequence_tests.gd
game/tests/campaign_equipment_save_tests.gd: save test, Pat ruled no save tests
game/tests/campaign_equipment_save_tests.gd.uid: Godot uid sidecar; moves with campaign_equipment_save_tests.gd
game/tests/campaign_scenarios.gd: scenario suite of feature and rule checks
game/tests/campaign_scenarios.gd.uid: Godot uid sidecar; moves with campaign_scenarios.gd
game/tests/campaign_ui_scenarios.gd: UI matrix or feature UI test
game/tests/campaign_ui_scenarios.gd.uid: Godot uid sidecar; moves with campaign_ui_scenarios.gd
game/tests/capture_acoustic.gd: capture or measurement probe, not a launch check
game/tests/capture_acoustic.gd.uid: Godot uid sidecar; moves with capture_acoustic.gd
game/tests/capture_acoustic_context.gd: capture or measurement probe, not a launch check
game/tests/capture_acoustic_context.gd.uid: Godot uid sidecar; moves with capture_acoustic_context.gd
game/tests/capture_audio.gd: capture or measurement probe, not a launch check
game/tests/capture_audio.gd.uid: Godot uid sidecar; moves with capture_audio.gd
game/tests/capture_audio_loops.gd: capture or measurement probe, not a launch check
game/tests/capture_audio_loops.gd.uid: Godot uid sidecar; moves with capture_audio_loops.gd
game/tests/capture_blackwater.gd: capture or measurement probe, not a launch check
game/tests/capture_blackwater.gd.uid: Godot uid sidecar; moves with capture_blackwater.gd
game/tests/capture_blackwater_motion.gd: capture or measurement probe, not a launch check
game/tests/capture_blackwater_motion.gd.uid: Godot uid sidecar; moves with capture_blackwater_motion.gd
game/tests/capture_campaign.gd: capture or measurement probe, not a launch check
game/tests/capture_campaign.gd.uid: Godot uid sidecar; moves with capture_campaign.gd
game/tests/capture_density.gd: capture or measurement probe, not a launch check
game/tests/capture_density.gd.uid: Godot uid sidecar; moves with capture_density.gd
game/tests/capture_density_interaction.gd: capture or measurement probe, not a launch check
game/tests/capture_density_interaction.gd.uid: Godot uid sidecar; moves with capture_density_interaction.gd
game/tests/capture_finale.gd: capture or measurement probe, not a launch check
game/tests/capture_finale.gd.uid: Godot uid sidecar; moves with capture_finale.gd
game/tests/capture_foundry.gd: capture or measurement probe, not a launch check
game/tests/capture_foundry.gd.uid: Godot uid sidecar; moves with capture_foundry.gd
game/tests/capture_observed_contact_lock.gd: capture or measurement probe, not a launch check
game/tests/capture_observed_contact_lock.gd.uid: Godot uid sidecar; moves with capture_observed_contact_lock.gd
game/tests/capture_photo.gd: capture or measurement probe, not a launch check
game/tests/capture_photo.gd.uid: Godot uid sidecar; moves with capture_photo.gd
game/tests/capture_return.gd: capture or measurement probe, not a launch check
game/tests/capture_return.gd.uid: Godot uid sidecar; moves with capture_return.gd
game/tests/capture_siren_roles.gd: capture or measurement probe, not a launch check
game/tests/capture_siren_roles.gd.uid: Godot uid sidecar; moves with capture_siren_roles.gd
game/tests/capture_touch.gd: capture or measurement probe, not a launch check
game/tests/capture_touch.gd.uid: Godot uid sidecar; moves with capture_touch.gd
game/tests/capture_touch_movie.gd: capture or measurement probe, not a launch check
game/tests/capture_touch_movie.gd.uid: Godot uid sidecar; moves with capture_touch_movie.gd
game/tests/career_record_tests.gd: save test, Pat ruled no save tests
game/tests/career_record_tests.gd.uid: Godot uid sidecar; moves with career_record_tests.gd
game/tests/career_tests.gd: save test, Pat ruled no save tests
game/tests/career_tests.gd.uid: Godot uid sidecar; moves with career_tests.gd
game/tests/carry_tests.gd: unit, feature or rule test
game/tests/carry_tests.gd.uid: Godot uid sidecar; moves with carry_tests.gd
game/tests/challenge_routes.gd: helper used only by archived tests
game/tests/challenge_routes.gd.uid: Godot uid sidecar; moves with challenge_routes.gd
game/tests/challenges_completions_iron_tests.gd: unit, feature or rule test
game/tests/challenges_completions_iron_tests.gd.uid: Godot uid sidecar; moves with challenges_completions_iron_tests.gd
game/tests/challenges_completions_opening_tests.gd: unit, feature or rule test
game/tests/challenges_completions_opening_tests.gd.uid: Godot uid sidecar; moves with challenges_completions_opening_tests.gd
game/tests/challenges_completions_reach_tests.gd: unit, feature or rule test
game/tests/challenges_completions_reach_tests.gd.uid: Godot uid sidecar; moves with challenges_completions_reach_tests.gd
game/tests/challenges_journey_tests.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/challenges_journey_tests.gd.uid: Godot uid sidecar; moves with challenges_journey_tests.gd
game/tests/challenges_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/challenges_tests.gd.uid: Godot uid sidecar; moves with challenges_tests.gd
game/tests/challenges_ui_tests.gd: UI matrix or feature UI test; also carries save checks (save test, Pat ruled no save tests)
game/tests/challenges_ui_tests.gd.uid: Godot uid sidecar; moves with challenges_ui_tests.gd
game/tests/chart_stop_card_tests.gd: unit, feature or rule test
game/tests/chart_stop_card_tests.gd.uid: Godot uid sidecar; moves with chart_stop_card_tests.gd
game/tests/choir_fork_tests.gd: unit, feature or rule test
game/tests/choir_fork_tests.gd.uid: Godot uid sidecar; moves with choir_fork_tests.gd
game/tests/collision_boundaries_tests.gd: unit, feature or rule test
game/tests/collision_boundaries_tests.gd.uid: Godot uid sidecar; moves with collision_boundaries_tests.gd
game/tests/combat_rules_tests.gd: unit, feature or rule test
game/tests/combat_rules_tests.gd.uid: Godot uid sidecar; moves with combat_rules_tests.gd
game/tests/concealed_fixture.gd: helper used only by archived tests
game/tests/concealed_fixture.gd.uid: Godot uid sidecar; moves with concealed_fixture.gd
game/tests/concealed_harbour_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/concealed_harbour_tests.gd.uid: Godot uid sidecar; moves with concealed_harbour_tests.gd
game/tests/concealed_harbour_ui_tests.gd: UI matrix or feature UI test; also carries save checks (save test, Pat ruled no save tests)
game/tests/concealed_harbour_ui_tests.gd.uid: Godot uid sidecar; moves with concealed_harbour_ui_tests.gd
game/tests/confluence_command_plan.gd: scripted command plan helper used only by archived journeys and sims
game/tests/confluence_command_plan.gd.uid: Godot uid sidecar; moves with confluence_command_plan.gd
game/tests/consequence_lines_tests.gd: unit, feature or rule test
game/tests/consequence_lines_tests.gd.uid: Godot uid sidecar; moves with consequence_lines_tests.gd
game/tests/contact_reports_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/contact_reports_tests.gd.uid: Godot uid sidecar; moves with contact_reports_tests.gd
game/tests/control_mix_tests.gd: unit, feature or rule test
game/tests/control_mix_tests.gd.uid: Godot uid sidecar; moves with control_mix_tests.gd
game/tests/core_scenarios.gd: scenario suite of feature and rule checks
game/tests/core_scenarios.gd.uid: Godot uid sidecar; moves with core_scenarios.gd
game/tests/craft_upgrades_tests.gd: unit, feature or rule test
game/tests/craft_upgrades_tests.gd.uid: Godot uid sidecar; moves with craft_upgrades_tests.gd
game/tests/crash_possible_tests.gd: rock collision rule canary (rule test), not a launch check
game/tests/crash_possible_tests.gd.uid: Godot uid sidecar; moves with crash_possible_tests.gd
game/tests/death_cause_tests.gd: unit, feature or rule test
game/tests/death_cause_tests.gd.uid: Godot uid sidecar; moves with death_cause_tests.gd
game/tests/debug_console_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/debug_console_tests.gd.uid: Godot uid sidecar; moves with debug_console_tests.gd
game/tests/decoy_deployment_tests.gd: unit, feature or rule test
game/tests/decoy_deployment_tests.gd.uid: Godot uid sidecar; moves with decoy_deployment_tests.gd
game/tests/density_main.gd: helper used only by archived tests
game/tests/density_main.gd.uid: Godot uid sidecar; moves with density_main.gd
game/tests/density_menu_scenarios.gd: scenario suite of feature and rule checks
game/tests/density_menu_scenarios.gd.uid: Godot uid sidecar; moves with density_menu_scenarios.gd
game/tests/density_scenarios.gd: scenario suite of feature and rule checks
game/tests/density_scenarios.gd.uid: Godot uid sidecar; moves with density_scenarios.gd
game/tests/density_scroll_scenarios.gd: scenario suite of feature and rule checks
game/tests/density_scroll_scenarios.gd.uid: Godot uid sidecar; moves with density_scroll_scenarios.gd
game/tests/depth_policy_ui_tests.gd: UI matrix or feature UI test
game/tests/depth_policy_ui_tests.gd.uid: Godot uid sidecar; moves with depth_policy_ui_tests.gd
game/tests/depth_repair_scenarios.gd: scenario suite of feature and rule checks
game/tests/depth_repair_scenarios.gd.uid: Godot uid sidecar; moves with depth_repair_scenarios.gd
game/tests/depth_sonar_scenarios.gd: scenario suite of feature and rule checks
game/tests/depth_sonar_scenarios.gd.uid: Godot uid sidecar; moves with depth_sonar_scenarios.gd
game/tests/depth_sonar_tests.gd: unit, feature or rule test
game/tests/depth_sonar_tests.gd.uid: Godot uid sidecar; moves with depth_sonar_tests.gd
game/tests/depth_sonar_ui_tests.gd: UI matrix or feature UI test
game/tests/depth_sonar_ui_tests.gd.uid: Godot uid sidecar; moves with depth_sonar_ui_tests.gd
game/tests/dive_time_honesty_ui_tests.gd: UI matrix or feature UI test
game/tests/dive_time_honesty_ui_tests.gd.uid: Godot uid sidecar; moves with dive_time_honesty_ui_tests.gd
game/tests/divergence_save_tests.gd: save test, Pat ruled no save tests
game/tests/divergence_save_tests.gd.uid: Godot uid sidecar; moves with divergence_save_tests.gd
game/tests/drone_bay_tests.gd: unit, feature or rule test
game/tests/drone_bay_tests.gd.uid: Godot uid sidecar; moves with drone_bay_tests.gd
game/tests/drone_drive_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/drone_drive_tests.gd.uid: Godot uid sidecar; moves with drone_drive_tests.gd
game/tests/drone_operations_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/drone_operations_tests.gd.uid: Godot uid sidecar; moves with drone_operations_tests.gd
game/tests/economy_campaign_sim.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/economy_campaign_sim.gd.uid: Godot uid sidecar; moves with economy_campaign_sim.gd
game/tests/economy_campaign_sim_tests.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/economy_campaign_sim_tests.gd.uid: Godot uid sidecar; moves with economy_campaign_sim_tests.gd
game/tests/economy_save_tests.gd: save test, Pat ruled no save tests
game/tests/economy_save_tests.gd.uid: Godot uid sidecar; moves with economy_save_tests.gd
game/tests/emp_lock_grace_tests.gd: unit, feature or rule test
game/tests/emp_lock_grace_tests.gd.uid: Godot uid sidecar; moves with emp_lock_grace_tests.gd
game/tests/endings_photo_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/endings_photo_tests.gd.uid: Godot uid sidecar; moves with endings_photo_tests.gd
game/tests/expedition_runs_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/expedition_runs_tests.gd.uid: Godot uid sidecar; moves with expedition_runs_tests.gd
game/tests/expedition_session_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/expedition_session_tests.gd.uid: Godot uid sidecar; moves with expedition_session_tests.gd
game/tests/field_tools_tests.gd: unit, feature or rule test
game/tests/field_tools_tests.gd.uid: Godot uid sidecar; moves with field_tools_tests.gd
game/tests/final_pair_journey_tests.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/final_pair_journey_tests.gd.uid: Godot uid sidecar; moves with final_pair_journey_tests.gd
game/tests/finale_command_plan.gd: scripted command plan helper used only by archived journeys and sims
game/tests/finale_command_plan.gd.uid: Godot uid sidecar; moves with finale_command_plan.gd
game/tests/finale_provisional_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/finale_provisional_tests.gd.uid: Godot uid sidecar; moves with finale_provisional_tests.gd
game/tests/finale_scenarios.gd: scenario suite of feature and rule checks; also carries save checks (save test, Pat ruled no save tests)
game/tests/finale_scenarios.gd.uid: Godot uid sidecar; moves with finale_scenarios.gd
game/tests/finale_ui_scenarios.gd: UI matrix or feature UI test
game/tests/finale_ui_scenarios.gd.uid: Godot uid sidecar; moves with finale_ui_scenarios.gd
game/tests/fit_label_main.gd: helper used only by archived tests
game/tests/fit_label_main.gd.uid: Godot uid sidecar; moves with fit_label_main.gd
game/tests/fix2_menu_ui_tests.gd: UI matrix or feature UI test
game/tests/fix2_menu_ui_tests.gd.uid: Godot uid sidecar; moves with fix2_menu_ui_tests.gd
game/tests/fix2_save_tests.gd: save test, Pat ruled no save tests
game/tests/fix2_save_tests.gd.uid: Godot uid sidecar; moves with fix2_save_tests.gd
game/tests/fixtures/accepted-blackwater.archive: fixture used only by archived tests (save test, Pat ruled no save tests)
game/tests/fixtures/accepted-finale.archive: fixture used only by archived tests (save test, Pat ruled no save tests)
game/tests/fixtures/blackwater_first_extract.gd: fixture used only by archived tests
game/tests/fixtures/blackwater_first_extract.gd.uid: Godot uid sidecar; moves with blackwater_first_extract.gd
game/tests/fixtures/operation_meta_golden.json: fixture used only by archived tests
game/tests/fixtures/player_dive.gd: fixture used only by archived tests
game/tests/fixtures/player_dive.gd.uid: Godot uid sidecar; moves with player_dive.gd
game/tests/fixtures/protected_golden.json: fixture used only by archived tests
game/tests/fixtures/split_channel_legacy.bin: fixture used only by archived tests (save test, Pat ruled no save tests)
game/tests/fixtures/split_channel_legacy.gd: fixture used only by archived tests (save test, Pat ruled no save tests)
game/tests/fixtures/split_channel_legacy.gd.uid: Godot uid sidecar; moves with split_channel_legacy.gd
game/tests/fleet_ring_ui_tests.gd: UI matrix or feature UI test; also carries save checks (save test, Pat ruled no save tests)
game/tests/fleet_ring_ui_tests.gd.uid: Godot uid sidecar; moves with fleet_ring_ui_tests.gd
game/tests/foundry_command_plan.gd: scripted command plan helper used only by archived journeys and sims
game/tests/foundry_command_plan.gd.uid: Godot uid sidecar; moves with foundry_command_plan.gd
game/tests/foundry_scenarios.gd: scenario suite of feature and rule checks
game/tests/foundry_scenarios.gd.uid: Godot uid sidecar; moves with foundry_scenarios.gd
game/tests/frontend_scenarios.gd: scenario suite of feature and rule checks; also carries save checks (save test, Pat ruled no save tests)
game/tests/frontend_scenarios.gd.uid: Godot uid sidecar; moves with frontend_scenarios.gd
game/tests/frontend_stub_host.gd: helper used only by archived tests; also carries save checks (save test, Pat ruled no save tests)
game/tests/frontend_stub_host.gd.uid: Godot uid sidecar; moves with frontend_stub_host.gd
game/tests/glass_fleet_photo_support.gd: helper used only by archived tests
game/tests/glass_fleet_photo_support.gd.uid: Godot uid sidecar; moves with glass_fleet_photo_support.gd
game/tests/glass_fleet_voyage.gd: helper used only by archived tests
game/tests/glass_fleet_voyage.gd.uid: Godot uid sidecar; moves with glass_fleet_voyage.gd
game/tests/glass_network_tests.gd: unit, feature or rule test
game/tests/glass_network_tests.gd.uid: Godot uid sidecar; moves with glass_network_tests.gd
game/tests/glass_reach_journeys.gd: scripted journey or simulation sweep (bot play), not a launch check; also carries save checks (save test, Pat ruled no save tests)
game/tests/glass_reach_journeys.gd.uid: Godot uid sidecar; moves with glass_reach_journeys.gd
game/tests/grade_on_secure_tests.gd: unit, feature or rule test
game/tests/grade_on_secure_tests.gd.uid: Godot uid sidecar; moves with grade_on_secure_tests.gd
game/tests/hand_legs.gd: helper used only by archived tests
game/tests/hand_legs.gd.uid: Godot uid sidecar; moves with hand_legs.gd
game/tests/hand_pilot_journeys.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/hand_pilot_journeys.gd.uid: Godot uid sidecar; moves with hand_pilot_journeys.gd
game/tests/hunt_cap_coverage_tests.gd: unit, feature or rule test
game/tests/hunt_cap_coverage_tests.gd.uid: Godot uid sidecar; moves with hunt_cap_coverage_tests.gd
game/tests/hunt_pressure_integration_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/hunt_pressure_integration_tests.gd.uid: Godot uid sidecar; moves with hunt_pressure_integration_tests.gd
game/tests/hunt_pressure_tests.gd: unit, feature or rule test
game/tests/hunt_pressure_tests.gd.uid: Godot uid sidecar; moves with hunt_pressure_tests.gd
game/tests/industrial_jobs_tests.gd: unit, feature or rule test
game/tests/industrial_jobs_tests.gd.uid: Godot uid sidecar; moves with industrial_jobs_tests.gd
game/tests/industrial_threats_tests.gd: unit, feature or rule test
game/tests/industrial_threats_tests.gd.uid: Godot uid sidecar; moves with industrial_threats_tests.gd
game/tests/interface_scenarios.gd: scenario suite of feature and rule checks
game/tests/interface_scenarios.gd.uid: Godot uid sidecar; moves with interface_scenarios.gd
game/tests/iron_choir_journeys.gd: scripted journey or simulation sweep (bot play), not a launch check; also carries save checks (save test, Pat ruled no save tests)
game/tests/iron_choir_journeys.gd.uid: Godot uid sidecar; moves with iron_choir_journeys.gd
game/tests/iron_choir_pressure_sim.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/iron_choir_pressure_sim.gd.uid: Godot uid sidecar; moves with iron_choir_pressure_sim.gd
game/tests/ironman_integrity_tests.gd: save test, Pat ruled no save tests
game/tests/ironman_integrity_tests.gd.uid: Godot uid sidecar; moves with ironman_integrity_tests.gd
game/tests/ironman_losses_tests.gd: save test, Pat ruled no save tests
game/tests/ironman_losses_tests.gd.uid: Godot uid sidecar; moves with ironman_losses_tests.gd
game/tests/launch_clearance_tests.gd: unit, feature or rule test
game/tests/launch_clearance_tests.gd.uid: Godot uid sidecar; moves with launch_clearance_tests.gd
game/tests/ledger_tests.gd: unit, feature or rule test
game/tests/ledger_tests.gd.uid: Godot uid sidecar; moves with ledger_tests.gd
game/tests/listening_well_command_plan.gd: scripted command plan helper used only by archived journeys and sims
game/tests/listening_well_command_plan.gd.uid: Godot uid sidecar; moves with listening_well_command_plan.gd
game/tests/loadout_ui_tests.gd: UI matrix or feature UI test
game/tests/loadout_ui_tests.gd.uid: Godot uid sidecar; moves with loadout_ui_tests.gd
game/tests/lock_warning_scenarios.gd: scenario suite of feature and rule checks
game/tests/lock_warning_scenarios.gd.uid: Godot uid sidecar; moves with lock_warning_scenarios.gd
game/tests/menu_reach_ui_tests.gd: UI matrix or feature UI test; also carries save checks (save test, Pat ruled no save tests)
game/tests/menu_reach_ui_tests.gd.uid: Godot uid sidecar; moves with menu_reach_ui_tests.gd
game/tests/metrics_transport_tests.gd: unit, feature or rule test
game/tests/metrics_transport_tests.gd.uid: Godot uid sidecar; moves with metrics_transport_tests.gd
game/tests/mode_resume_tests.gd: save test, Pat ruled no save tests
game/tests/mode_resume_tests.gd.uid: Godot uid sidecar; moves with mode_resume_tests.gd
game/tests/module_recovery_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/module_recovery_tests.gd.uid: Godot uid sidecar; moves with module_recovery_tests.gd
game/tests/module_recovery_ui_tests.gd: UI matrix or feature UI test
game/tests/module_recovery_ui_tests.gd.uid: Godot uid sidecar; moves with module_recovery_ui_tests.gd
game/tests/nav_clearance_measure.gd: capture or measurement probe, not a launch check
game/tests/nav_clearance_measure.gd.uid: Godot uid sidecar; moves with nav_clearance_measure.gd
game/tests/nav_clearance_ui_tests.gd: UI matrix or feature UI test
game/tests/nav_clearance_ui_tests.gd.uid: Godot uid sidecar; moves with nav_clearance_ui_tests.gd
game/tests/observed_contact_scenarios.gd: scenario suite of feature and rule checks
game/tests/observed_contact_scenarios.gd.uid: Godot uid sidecar; moves with observed_contact_scenarios.gd
game/tests/observed_contact_ui_scenarios.gd: UI matrix or feature UI test
game/tests/observed_contact_ui_scenarios.gd.uid: Godot uid sidecar; moves with observed_contact_ui_scenarios.gd
game/tests/onboard2_fixture_main.gd: helper used only by archived tests
game/tests/onboard2_fixture_main.gd.uid: Godot uid sidecar; moves with onboard2_fixture_main.gd
game/tests/onboarding_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/onboarding_tests.gd.uid: Godot uid sidecar; moves with onboarding_tests.gd
game/tests/opening_depth_journeys.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/opening_depth_journeys.gd.uid: Godot uid sidecar; moves with opening_depth_journeys.gd
game/tests/opening_depth_policy_ui_tests.gd: UI matrix or feature UI test
game/tests/opening_depth_policy_ui_tests.gd.uid: Godot uid sidecar; moves with opening_depth_policy_ui_tests.gd
game/tests/opening_depth_scenarios.gd: scenario suite of feature and rule checks
game/tests/opening_depth_scenarios.gd.uid: Godot uid sidecar; moves with opening_depth_scenarios.gd
game/tests/opening_depth_tests.gd: unit, feature or rule test
game/tests/opening_depth_tests.gd.uid: Godot uid sidecar; moves with opening_depth_tests.gd
game/tests/operation_catalog_scenarios.gd: scenario suite of feature and rule checks; also carries save checks (save test, Pat ruled no save tests)
game/tests/operation_catalog_scenarios.gd.uid: Godot uid sidecar; moves with operation_catalog_scenarios.gd
game/tests/operation_endurance_tests.gd: unit, feature or rule test
game/tests/operation_endurance_tests.gd.uid: Godot uid sidecar; moves with operation_endurance_tests.gd
game/tests/optional_cache_tests.gd: save test, Pat ruled no save tests
game/tests/optional_cache_tests.gd.uid: Godot uid sidecar; moves with optional_cache_tests.gd
game/tests/optional_thread_journey_tests.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/optional_thread_journey_tests.gd.uid: Godot uid sidecar; moves with optional_thread_journey_tests.gd
game/tests/order_row_main.gd: helper used only by archived tests
game/tests/order_row_main.gd.uid: Godot uid sidecar; moves with order_row_main.gd
game/tests/ordinary_beam_industrial_tests.gd: unit, feature or rule test
game/tests/ordinary_beam_industrial_tests.gd.uid: Godot uid sidecar; moves with ordinary_beam_industrial_tests.gd
game/tests/parity_rules_tests.gd: unit, feature or rule test
game/tests/parity_rules_tests.gd.uid: Godot uid sidecar; moves with parity_rules_tests.gd
game/tests/patient_play.gd: helper used only by archived tests
game/tests/patient_play.gd.uid: Godot uid sidecar; moves with patient_play.gd
game/tests/patrol_scenarios.gd: scenario suite of feature and rule checks
game/tests/patrol_scenarios.gd.uid: Godot uid sidecar; moves with patrol_scenarios.gd
game/tests/persistence_scenarios.gd: save test, Pat ruled no save tests
game/tests/persistence_scenarios.gd.uid: Godot uid sidecar; moves with persistence_scenarios.gd
game/tests/photo_capture_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/photo_capture_tests.gd.uid: Godot uid sidecar; moves with photo_capture_tests.gd
game/tests/photo_capture_ui_tests.gd: UI matrix or feature UI test; also carries save checks (save test, Pat ruled no save tests)
game/tests/photo_capture_ui_tests.gd.uid: Godot uid sidecar; moves with photo_capture_ui_tests.gd
game/tests/photo_depth_tests.gd: unit, feature or rule test
game/tests/photo_depth_tests.gd.uid: Godot uid sidecar; moves with photo_depth_tests.gd
game/tests/photo_pricing_tests.gd: unit, feature or rule test
game/tests/photo_pricing_tests.gd.uid: Godot uid sidecar; moves with photo_pricing_tests.gd
game/tests/photo_row_journey_support.gd: helper used only by archived tests
game/tests/photo_row_journey_support.gd.uid: Godot uid sidecar; moves with photo_row_journey_support.gd
game/tests/photo_rules_tests.gd: unit, feature or rule test
game/tests/photo_rules_tests.gd.uid: Godot uid sidecar; moves with photo_rules_tests.gd
game/tests/photo_shutter_ui_tests.gd: UI matrix or feature UI test
game/tests/photo_shutter_ui_tests.gd.uid: Godot uid sidecar; moves with photo_shutter_ui_tests.gd
game/tests/photo_window_rules_tests.gd: unit, feature or rule test
game/tests/photo_window_rules_tests.gd.uid: Godot uid sidecar; moves with photo_window_rules_tests.gd
game/tests/planning_order_flow_ui_tests.gd: UI matrix or feature UI test
game/tests/planning_order_flow_ui_tests.gd.uid: Godot uid sidecar; moves with planning_order_flow_ui_tests.gd
game/tests/play_api_modes_tests.gd: unit, feature or rule test
game/tests/play_api_modes_tests.gd.uid: Godot uid sidecar; moves with play_api_modes_tests.gd
game/tests/play_api_tests.gd: unit, feature or rule test
game/tests/play_api_tests.gd.uid: Godot uid sidecar; moves with play_api_tests.gd
game/tests/playfield_hud_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/playfield_hud_tests.gd.uid: Godot uid sidecar; moves with playfield_hud_tests.gd
game/tests/presentation_pass_tests.gd: unit, feature or rule test
game/tests/presentation_pass_tests.gd.uid: Godot uid sidecar; moves with presentation_pass_tests.gd
game/tests/probe_foundry.gd: capture or measurement probe, not a launch check
game/tests/probe_foundry.gd.uid: Godot uid sidecar; moves with probe_foundry.gd
game/tests/probe_native_roles.gd: capture or measurement probe, not a launch check
game/tests/probe_native_roles.gd.uid: Godot uid sidecar; moves with probe_native_roles.gd
game/tests/protected_rules_tests.gd: protected rules canary against a golden file (regression snapshot)
game/tests/protected_rules_tests.gd.uid: Godot uid sidecar; moves with protected_rules_tests.gd
game/tests/radial_hud_tests.gd: unit, feature or rule test
game/tests/radial_hud_tests.gd.uid: Godot uid sidecar; moves with radial_hud_tests.gd
game/tests/radio_operation_plan.gd: scripted command plan helper used only by archived journeys and sims
game/tests/radio_operation_plan.gd.uid: Godot uid sidecar; moves with radio_operation_plan.gd
game/tests/recon_consequences_tests.gd: unit, feature or rule test
game/tests/recon_consequences_tests.gd.uid: Godot uid sidecar; moves with recon_consequences_tests.gd
game/tests/release_build_gate_tests.gd: guard that dev shortcuts are stripped (gating test), not a launch check
game/tests/release_build_gate_tests.gd.uid: Godot uid sidecar; moves with release_build_gate_tests.gd
game/tests/release_controls_tests.gd: unit, feature or rule test
game/tests/release_controls_tests.gd.uid: Godot uid sidecar; moves with release_controls_tests.gd
game/tests/rendezvous_transport_tests.gd: save test, Pat ruled no save tests
game/tests/rendezvous_transport_tests.gd.uid: Godot uid sidecar; moves with rendezvous_transport_tests.gd
game/tests/rendezvous_ui_tests.gd: UI matrix or feature UI test
game/tests/rendezvous_ui_tests.gd.uid: Godot uid sidecar; moves with rendezvous_ui_tests.gd
game/tests/required_work_step_tests.gd: unit, feature or rule test
game/tests/required_work_step_tests.gd.uid: Godot uid sidecar; moves with required_work_step_tests.gd
game/tests/retired_suites.txt: suite registry; every suite it lists is archived
game/tests/rider_tests.gd: save test, Pat ruled no save tests
game/tests/rider_tests.gd.uid: Godot uid sidecar; moves with rider_tests.gd
game/tests/rock_warning_tests.gd: unit, feature or rule test
game/tests/rock_warning_tests.gd.uid: Godot uid sidecar; moves with rock_warning_tests.gd
game/tests/role_senses_tests.gd: unit, feature or rule test
game/tests/role_senses_tests.gd.uid: Godot uid sidecar; moves with role_senses_tests.gd
game/tests/route_tap_flow_ui_tests.gd: UI matrix or feature UI test
game/tests/route_tap_flow_ui_tests.gd.uid: Godot uid sidecar; moves with route_tap_flow_ui_tests.gd
game/tests/run_records_tests.gd: save test, Pat ruled no save tests
game/tests/run_records_tests.gd.uid: Godot uid sidecar; moves with run_records_tests.gd
game/tests/run_tests.gd: core aggregator of simulation scenario checks (unit and rule tests), not a launch check
game/tests/run_tests.gd.uid: Godot uid sidecar; moves with run_tests.gd
game/tests/runs_offer_tests.gd: save test, Pat ruled no save tests
game/tests/runs_offer_tests.gd.uid: Godot uid sidecar; moves with runs_offer_tests.gd
game/tests/runtime_tests.gd: large scripted UI walk through every screen (UI matrix), not the smallest launch check
game/tests/runtime_tests.gd.uid: Godot uid sidecar; moves with runtime_tests.gd
game/tests/save2_fork_tests.gd: save test, Pat ruled no save tests
game/tests/save2_fork_tests.gd.uid: Godot uid sidecar; moves with save2_fork_tests.gd
game/tests/save2_storage_tests.gd: save test, Pat ruled no save tests
game/tests/save2_storage_tests.gd.uid: Godot uid sidecar; moves with save2_storage_tests.gd
game/tests/save2_ui_tests.gd: save test, Pat ruled no save tests
game/tests/save2_ui_tests.gd.uid: Godot uid sidecar; moves with save2_ui_tests.gd
game/tests/save_feedback_scenarios.gd: save test, Pat ruled no save tests
game/tests/save_feedback_scenarios.gd.uid: Godot uid sidecar; moves with save_feedback_scenarios.gd
game/tests/save_profiles_tests.gd: save test, Pat ruled no save tests
game/tests/save_profiles_tests.gd.uid: Godot uid sidecar; moves with save_profiles_tests.gd
game/tests/save_profiles_transfer_tests.gd: save test, Pat ruled no save tests
game/tests/save_profiles_transfer_tests.gd.uid: Godot uid sidecar; moves with save_profiles_transfer_tests.gd
game/tests/save_profiles_ui_tests.gd: save test, Pat ruled no save tests
game/tests/save_profiles_ui_tests.gd.uid: Godot uid sidecar; moves with save_profiles_ui_tests.gd
game/tests/seeded_siren_patrol_tests.gd: unit, feature or rule test
game/tests/seeded_siren_patrol_tests.gd.uid: Godot uid sidecar; moves with seeded_siren_patrol_tests.gd
game/tests/shelf_habitat_journey_tests.gd: scripted journey or simulation sweep (bot play), not a launch check
game/tests/shelf_habitat_journey_tests.gd.uid: Godot uid sidecar; moves with shelf_habitat_journey_tests.gd
game/tests/siren_radio_tests.gd: unit, feature or rule test
game/tests/siren_radio_tests.gd.uid: Godot uid sidecar; moves with siren_radio_tests.gd
game/tests/siren_role_scenarios.gd: helper used only by archived tests
game/tests/siren_role_scenarios.gd.uid: Godot uid sidecar; moves with siren_role_scenarios.gd
game/tests/sonar_identity_tests.gd: unit, feature or rule test
game/tests/sonar_identity_tests.gd.uid: Godot uid sidecar; moves with sonar_identity_tests.gd
game/tests/sorley_pilotage_tests.gd: unit, feature or rule test
game/tests/sorley_pilotage_tests.gd.uid: Godot uid sidecar; moves with sorley_pilotage_tests.gd
game/tests/sorley_rescue_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/sorley_rescue_tests.gd.uid: Godot uid sidecar; moves with sorley_rescue_tests.gd
game/tests/split_channel_command_plan.gd: scripted command plan helper used only by archived journeys and sims
game/tests/split_channel_command_plan.gd.uid: Godot uid sidecar; moves with split_channel_command_plan.gd
game/tests/split_channel_scenarios.gd: scenario suite of feature and rule checks
game/tests/split_channel_scenarios.gd.uid: Godot uid sidecar; moves with split_channel_scenarios.gd
game/tests/stable_board_ui_support.gd: helper used only by archived tests; also carries save checks (save test, Pat ruled no save tests)
game/tests/stable_board_ui_support.gd.uid: Godot uid sidecar; moves with stable_board_ui_support.gd
game/tests/stable_board_ui_tests.gd: UI matrix or feature UI test
game/tests/stable_board_ui_tests.gd.uid: Godot uid sidecar; moves with stable_board_ui_tests.gd
game/tests/status_text_ui_tests.gd: helper used only by archived tests
game/tests/status_text_ui_tests.gd.uid: Godot uid sidecar; moves with status_text_ui_tests.gd
game/tests/stuck_craft_tests.gd: unit, feature or rule test
game/tests/stuck_craft_tests.gd.uid: Godot uid sidecar; moves with stuck_craft_tests.gd
game/tests/suite-times.json: CI shard timing data for archived suites
game/tests/suites.txt: suite registry; every suite it lists is archived
game/tests/survivor_ascent_tests.gd: unit, feature or rule test
game/tests/survivor_ascent_tests.gd.uid: Godot uid sidecar; moves with survivor_ascent_tests.gd
game/tests/sweeper_scenarios.gd: scenario suite of feature and rule checks; also carries save checks (save test, Pat ruled no save tests)
game/tests/sweeper_scenarios.gd.uid: Godot uid sidecar; moves with sweeper_scenarios.gd
game/tests/sweeper_tests.gd: unit, feature or rule test
game/tests/sweeper_tests.gd.uid: Godot uid sidecar; moves with sweeper_tests.gd
game/tests/t_pressure_probes.gd: capture or measurement probe, not a launch check
game/tests/t_pressure_probes.gd.uid: Godot uid sidecar; moves with t_pressure_probes.gd
game/tests/tactical_aids_tests.gd: unit, feature or rule test
game/tests/tactical_aids_tests.gd.uid: Godot uid sidecar; moves with tactical_aids_tests.gd
game/tests/tap_ownership_ui_tests.gd: UI matrix or feature UI test
game/tests/tap_ownership_ui_tests.gd.uid: Godot uid sidecar; moves with tap_ownership_ui_tests.gd
game/tests/thermal_band_tests.gd: unit, feature or rule test
game/tests/thermal_band_tests.gd.uid: Godot uid sidecar; moves with thermal_band_tests.gd
game/tests/thermal_lee_tests.gd: unit, feature or rule test
game/tests/thermal_lee_tests.gd.uid: Godot uid sidecar; moves with thermal_lee_tests.gd
game/tests/thermal_operation_plan.gd: scripted command plan helper used only by archived journeys and sims
game/tests/thermal_operation_plan.gd.uid: Godot uid sidecar; moves with thermal_operation_plan.gd
game/tests/thermal_transmission_tests.gd: unit, feature or rule test
game/tests/thermal_transmission_tests.gd.uid: Godot uid sidecar; moves with thermal_transmission_tests.gd
game/tests/time_host.gd: helper used only by archived tests
game/tests/time_host.gd.uid: Godot uid sidecar; moves with time_host.gd
game/tests/time_speed_tests.gd: unit, feature or rule test
game/tests/time_speed_tests.gd.uid: Godot uid sidecar; moves with time_speed_tests.gd
game/tests/told_rock_chart_tests.gd: unit, feature or rule test
game/tests/told_rock_chart_tests.gd.uid: Godot uid sidecar; moves with told_rock_chart_tests.gd
game/tests/torpedo_aim_ui_tests.gd: UI matrix or feature UI test
game/tests/torpedo_aim_ui_tests.gd.uid: Godot uid sidecar; moves with torpedo_aim_ui_tests.gd
game/tests/touch_navigation_scenarios.gd: scenario suite of feature and rule checks
game/tests/touch_navigation_scenarios.gd.uid: Godot uid sidecar; moves with touch_navigation_scenarios.gd
game/tests/trial_rules_tests.gd: unit, feature or rule test
game/tests/trial_rules_tests.gd.uid: Godot uid sidecar; moves with trial_rules_tests.gd
game/tests/truthful_commands_tests.gd: unit, feature or rule test
game/tests/truthful_commands_tests.gd.uid: Godot uid sidecar; moves with truthful_commands_tests.gd
game/tests/voices_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/voices_tests.gd.uid: Godot uid sidecar; moves with voices_tests.gd
game/tests/wake_crossing_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/wake_crossing_tests.gd.uid: Godot uid sidecar; moves with wake_crossing_tests.gd
game/tests/wake_crossing_ui_tests.gd: UI matrix or feature UI test
game/tests/wake_crossing_ui_tests.gd.uid: Godot uid sidecar; moves with wake_crossing_ui_tests.gd
game/tests/warning_chain_tests.gd: unit, feature or rule test; also carries save checks (save test, Pat ruled no save tests)
game/tests/warning_chain_tests.gd.uid: Godot uid sidecar; moves with warning_chain_tests.gd
game/tests/waypoint_scenarios.gd: scenario suite of feature and rule checks
game/tests/waypoint_scenarios.gd.uid: Godot uid sidecar; moves with waypoint_scenarios.gd
game/tests/wheel_water_tap_ui_tests.gd: UI matrix or feature UI test
game/tests/wheel_water_tap_ui_tests.gd.uid: Godot uid sidecar; moves with wheel_water_tap_ui_tests.gd
game/tests/witness_evacuation_journey_tests.gd: scripted journey or simulation sweep (bot play), not a launch check; also carries save checks (save test, Pat ruled no save tests)
game/tests/witness_evacuation_journey_tests.gd.uid: Godot uid sidecar; moves with witness_evacuation_journey_tests.gd
game/tests/x2_pressure_probes.gd: capture or measurement probe, not a launch check
game/tests/x2_pressure_probes.gd.uid: Godot uid sidecar; moves with x2_pressure_probes.gd
game/tests/x2_pressure_report.py: balance sweep report for the archived X2 pressure probes
game/src/campaign/career/career_tests.gd: save test, Pat ruled no save tests; also career feature checks
game/src/campaign/career/career_tests.gd.uid: Godot uid sidecar; moves with career_tests.gd
game/src/persistence/profiles/profile_tests.gd: save test, Pat ruled no save tests
game/src/persistence/profiles/profile_tests.gd.uid: Godot uid sidecar; moves with profile_tests.gd
game/src/persistence/profiles/profile_transfer_tests.gd: save test, Pat ruled no save tests
game/src/persistence/profiles/profile_transfer_tests.gd.uid: Godot uid sidecar; moves with profile_transfer_tests.gd
game/src/persistence/profiles/profile_ui_tests.gd: save test, Pat ruled no save tests
game/src/persistence/profiles/profile_ui_tests.gd.uid: Godot uid sidecar; moves with profile_ui_tests.gd
game/src/presentation/accessibility/cue_tests.gd: accessibility cue unit and feature test
game/src/presentation/accessibility/cue_tests.gd.uid: Godot uid sidecar; moves with cue_tests.gd
game/src/presentation/art/art_tests.gd: art renderer unit test
game/src/presentation/art/art_tests.gd.uid: Godot uid sidecar; moves with art_tests.gd
game/src/presentation/quality/quality_tests.gd: quality governor unit test; also carries a settings save roundtrip (save test, Pat ruled no save tests)
game/src/presentation/quality/quality_tests.gd.uid: Godot uid sidecar; moves with quality_tests.gd
scripts/toolchain/android-blackwater-smoke.sh: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-blackwater.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-capture-smoke.sh: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-capture.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-menu-smoke.sh: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-menu.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-planner-smoke.sh: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-planner.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-radial.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-role-smoke.sh: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-role.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-smoke.sh: Android emulator smoke runner; includes save, kill and archive restore steps (save test, Pat ruled no save tests); the kept check covers launch and resume
scripts/toolchain/android-system-dialog.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-target.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-ui-metrics.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android-view.py: Android emulator smoke helper used only by the archived smoke runner
scripts/toolchain/android_metric_records.py: metric record parser used only by the archived Android smoke checkers
scripts/toolchain/audit-local-density.py: density audit for archived density suites
scripts/toolchain/canaries.txt: canary suite list for archived suite selection
scripts/toolchain/check-nonblank-frame.gd: frame checker used only by the archived Android smoke and its self-test
scripts/toolchain/check-suites.py: suite registry gate; only checks tests
scripts/toolchain/density-checks.sh: runner for archived density suites
scripts/toolchain/fixtures/native-cover-resume-black.png: fixture for archived toolchain self-tests
scripts/toolchain/fixtures/truncated-native-ui-metrics.log: fixture for archived toolchain self-tests
scripts/toolchain/native-blackwater-fixture.gd: save archive fixture for the archived Android smoke (save test, Pat ruled no save tests)
scripts/toolchain/native-role-fixture.gd: save archive fixture for the archived Android smoke (save test, Pat ruled no save tests)
scripts/toolchain/select-suites.py: CI suite selection gate; only chooses tests to run
scripts/toolchain/suite-times.py: suite timing merger for archived CI shards
scripts/toolchain/suites-allowlist.txt: allowlist for the archived suite registry gate
scripts/toolchain/test-android-blackwater.py: toolchain self-test of the archived smoke checkers; includes save archive steps (save test, Pat ruled no save tests)
scripts/toolchain/test-android-capture.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-menu.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-metric-records.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-planner.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-radial.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-resume.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-role.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-ui-metrics.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-android-view.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-capture-state.gd: presentation capture probe with no pass or fail gate
scripts/toolchain/test-check-gauntlet-guidance.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-ci-shards.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-configure-signing.py: toolchain self-test of signing configuration (test of tooling); signing logic itself is untouched
scripts/toolchain/test-decoy-role-contract.sh: role behaviour contract test that runs an archived probe (feature test)
scripts/toolchain/test-gauntlet-boundary.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-native-role-archive.sh: self-test of save archive restore in the smoke harness (save test, Pat ruled no save tests)
scripts/toolchain/test-select-suites.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test-test-sh-failures.py: toolchain self-test (test of the test tooling)
scripts/toolchain/test.sh: test-only runner; its suite registry and self-tests are archived; the kept check runs directly through headless.sh
scripts/toolchain/win/full-sweep.ps1: Windows runner for archived suites
scripts/toolchain/win/sweep-skip.txt: skip list for the archived Windows sweep
scripts/toolchain/win/test-suite.ps1: toolchain self-test (test of the test tooling)
scripts/repo/ledger_status.py: reads CI suite results into the historical capability ledger; only consumes test runs
scripts/repo/ledger_check.py: checks the historical capability ledger against the archived suite registry; test gate
.github/workflows/gauntlet-pr-checks.yml: test-only GitHub workflow; already moved to _scrap-20261210/ by PR 274 before this merge, so it stays there
