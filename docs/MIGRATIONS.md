# How to apply the EL encashment migration

This rebuild did **not** run any SQL against the live DPPL HRMS database.

## File

`supabase/migrations/20270101_el_encashment.sql`

## What it adds

New tables only:

- `el_encashment_batches`
- `el_encashments`
- `el_encashment_acknowledgements`

New functions only:

- `hr_post_el_encashment_batch(p_encashment_date, p_show_until, p_rows)`
- `my_pending_el_encashment_notice()`
- `ack_el_encashment_notice(p_encashment_id)`

It does not drop, rename, or alter existing tables, columns, or functions.

## Apply later, after review

1. Open the Supabase project **DPPL HRMS**.
2. Open the SQL editor.
3. Paste the contents of `supabase/migrations/20270101_el_encashment.sql`.
4. Review the function that deducts EL. It updates `leave_opening_balances.used` and `leave_opening_balances.balance` for the EL leave type and encashment year.
5. If your live balance formula uses other columns or a ledger table, adjust that function **before** posting real encashments.
6. Run the script. It is idempotent and can be re-run. `profiles.role` is the enum `app_role`, so the script casts role and leave-type code to text before `lower()` / `upper()`.
7. Confirm the three new tables and three new functions exist.
8. Post a test encashment for one employee with a small number of days.

## Runtime behaviour after apply

- Posting deducts encashed days from EL and writes `el_encashments`.
- Rows above available EL are skipped and returned in `skipped`.
- Employees see the popup only when `current_date` is between `encashment_date` and `show_until`.
- Ticking **I have seen this, don't show again** inserts `el_encashment_acknowledgements` for that employee and encashment.
- Closing without the tick leaves the notice eligible on the next login inside the date window.
- No email is sent.
