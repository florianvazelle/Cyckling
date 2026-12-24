## ADDED Requirements

### Requirement: Parallel, reproducible builds
The builder SHALL spread its work over the machine's available cores. The pack it writes SHALL NOT depend on the number of cores or on the order in which parallel work finishes: from the same inputs it SHALL hold the same entries, in the same order, with the same bytes.

#### Scenario: Same pack on many cores
- **WHEN** a pack is built from the same extract and the same height tiles on an 8-core machine, and again by the earlier single-core builder
- **THEN** both packs list the same entries in the same order, and every entry has the same bytes

#### Scenario: Cores used
- **WHEN** a France pack is built on a machine with several cores
- **THEN** reading the extract, preparing the height tiles and compressing the entries each keep more than one core busy
