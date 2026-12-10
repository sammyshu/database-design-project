# Archery DB - Kinetica analysis (Week 10 AI part)

## What's in here
- data/ - the dummy data as CSV, one file per table (500 archers, competitions, equivalencies and scores; 499 rounds; ~7,000 ends; ~42,000 arrows). Same data as data_and_checks/archery_data.sql in the repo, with the defaults and triggers already applied (122cm stored as 120cm, missing equipment filled from the archer's default).
- kinetica_analysis.sql - analysis queries to run in Kinetica.
- sql_gpt_prompts.txt - plain-English questions for Kinetica's SQL-GPT.

## Steps
1. Make a free Kinetica Cloud account (or run Developer Edition in Docker).
2. Do the Quick Start Guide workbook in Workbench.
3. Import each CSV in data/ as a table with the same name as the file.
4. Run kinetica_analysis.sql one block at a time.
5. Try the SQL-GPT prompts and compare with the hand-written queries.

## The analyses
1. Average arrow value per equipment
2. Average arrow value by distance and equipment
3. Club best per round and class
4. Yearly trend per equipment
5. Championship top 3 per year and category
6. Anomaly detection: staged scores that are 2+ standard deviations above the approved average for their class and equipment get flagged for the recorder before approval

## Notes
- Average arrow value is used instead of total score because rounds have different numbers of arrows.
- The data is generated, so patterns like "compound scores highest" come from how it was generated, not from real archers. The point is that the schema supports these questions; with real scores the same queries give real results.
- If Kinetica complains about the table name Round, put it in double quotes ("Round").
- The queries were first checked against the CSVs in SQLite. The Kinetica Cloud free account never finished provisioning, so we ran Kinetica Developer Edition locally in Docker (WSL). All ten tables imported and every block ran unchanged, with the same results as MariaDB 10.11.16.
- SQL-GPT was asked seven questions. The generated SQL and how it compared with ours are on the Week 10 Confluence page.
