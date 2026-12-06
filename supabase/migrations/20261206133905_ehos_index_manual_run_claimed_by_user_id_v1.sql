
create index if not exists ehos_agent_runs_claimed_by_user_id_idx
on public.ehos_agent_runs(claimed_by_user_id)
where claimed_by_user_id is not null;
