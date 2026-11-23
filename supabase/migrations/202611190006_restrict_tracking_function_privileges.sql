revoke execute on function public.tracking_advisory_lock(uuid, date)
from anon, public;

revoke execute on function public.transition_daily_tracking_status(
  uuid, date, public.tracking_status
)
from anon, public;

revoke execute on function public.create_daily_summary(uuid, date, bigint, text)
from anon, public;

grant execute on function public.tracking_advisory_lock(uuid, date)
to authenticated;

grant execute on function public.transition_daily_tracking_status(
  uuid, date, public.tracking_status
)
to authenticated;

grant execute on function public.create_daily_summary(uuid, date, bigint, text)
to authenticated;
