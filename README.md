# Database Design Project

Team 6, COS20031. A MySQL/MariaDB database for an archery club: archers, rounds and their ranges, competitions, the club championship, and scores recorded end by end and arrow by arrow.

The design work, meeting notes and weekly write-ups are on our Confluence space. This repository holds the SQL.

### Team

| Member | Role | Main SQL work |
|---|---|---|
| Sammy Alabsi | Team leader (from 24 Nov), developer | Schema, triggers, test data, reviewing and merging |
| Ramy AlCheikh Ali | Team leader until 24 Nov | Reporting views and their tests |
| Mohamed Ali Gueydi | Innovator | Use cases and their SQL, index testing |
| Youssef Alrefo | Researcher | Test data, Kinetica analysis |
| Hend Alali | Quality checker | Roles, grants and procedures |

### Files

| File | What it is |
|---|---|
| `archery_db_v3_with_triggers.sql` | Current schema: 10 tables, keys, CHECK constraints and triggers |
| `data_and_checks/archery_data.sql` | Test data |
| `data_and_checks/indexes.sql` | The indexes we kept after testing |
| `archery_views.sql` | Reporting views (results, personal bests, club records, championship) |
| `archery_security.sql` | Roles, grants and stored procedures for recording and approving scores |
| `use_cases.md` | The 14 use cases with their SQL and sample output |
| `data_and_checks/04_archery_view_tests.sql` | 18 checks on the views |
| `data_and_checks/archery_edge_cases.sql` | Inserts that should be refused or accepted, rolled back at the end |
| `data_and_checks/index_testing.sql` | Before and after timings for each index |
| `archery_kinetica_analysis/` | CSV exports, Kinetica SQL and the prompts we used |
| `archery_3nf_modifications_sammy.drawio` | ERD source |
| `old/`, `updated_file/` | Earlier versions, kept for the history |

### Running it

On an empty database, run in this order:

1. `archery_db_v3_with_triggers.sql`
2. `data_and_checks/archery_data.sql`
3. `data_and_checks/indexes.sql`
4. `archery_views.sql`
5. `archery_security.sql`

Then `04_archery_view_tests.sql` and the edge cases (`run_edge_cases.cmd` runs them and saves the output). `index_testing.sql` removes the candidate indexes first and finishes with the same five indexes as `indexes.sql`, so it can be run any time after the data is loaded. Written for XAMPP (MariaDB). The security file needs a user that can create roles.
