-- Rollback for supabase/migrations/20270101_el_encashment.sql
-- Do not run this from an automated agent. Review and apply only if the owner asks.
-- Removes ONLY the functions and tables added by that migration.
-- Does not drop, alter, or delete any pre-existing table, column, function, policy, or row.

drop function if exists public.hr_post_el_encashment_batch(date, date, jsonb);
drop function if exists public.my_pending_el_encashment_notice();
drop function if exists public.ack_el_encashment_notice(uuid);

drop table if exists public.el_encashment_acknowledgements;
drop table if exists public.el_encashments;
drop table if exists public.el_encashment_batches;
