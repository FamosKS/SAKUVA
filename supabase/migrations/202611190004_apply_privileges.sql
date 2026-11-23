revoke all on table public.quiz_questions from anon, authenticated, public;
revoke all on table public.admin_audit_logs from anon, authenticated, public;

grant select on table public.quiz_questions_public to anon, authenticated;
grant select on table public.admin_audit_logs to authenticated;
grant execute on function public.submit_quiz_lesson(uuid, jsonb) to authenticated;

revoke execute on function public.submit_quiz_lesson(uuid, jsonb) from anon, public;
revoke insert, update, delete on table public.admin_audit_logs
from anon, authenticated, public;
