> HISTORIJSKA DOKUMENTACIJA. Za trenutnu kumulativnu instalaciju koristi README_F8.md.

# UnitedBalkan — Core stage 3

Development build based on UI stage 2. Back up database and resources first. Import sql/ub_core_stage3.sql after the existing schema and jobs migration (MariaDB syntax). Restart on a test server with qbx_core, ox_lib, oxmysql and the existing dependencies. Do not reset existing characters. New UB metadata starts at level 0; Qbox still controls actual registration and starter money/items.

Changes: authoritative Qbox identity, fresh SQL metadata, idempotent metadata creation, persisted payday minutes, hourly boundary detection, level-zero respect threshold, validated spawn preference, profile number and approximate playtime, /profil (ox_lib), server export GetCharacterProfile(source), missing vehicle slot columns.

Test: create a character; /profil; reconnect; verify profile number and time; switch characters; verify no cross-character data; try invalid spawn preference; check level 0 and existing character level; check payday and rent on a test hour; verify job and vehicle slot compatibility.

Limitations: no live FXServer or database test. Session time is approximate and may lose up to one interval on shutdown. Existing characters receive a profile number when observed; historical playtime is not reconstructed. No new character creator, spawn teleport, tutorial, starter items, criminal record, document inventory or financial ledger implemented. Payday is not crash-atomic across Qbox and jobs; full financial rewrite is a later stage. Existing legacy scripts and UI are preserved, not fully audited. Profile uses existing ox_lib style, not custom NUI. SQL migration assumes MariaDB and standard Qbox players table.
