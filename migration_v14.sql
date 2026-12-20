-- Run after schema_v13.sql or against V13. Existing users/orders preserved.
BEGIN;
CREATE OR REPLACE FUNCTION public.velvet14_mail_state(p_order_id uuid)
RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp
AS $$
 SELECT CASE
   WHEN q.sent_at IS NOT NULL THEN 'accepted'
   WHEN q.attempts >= 5 THEN 'action_required'
   ELSE 'queued'
 END
 FROM public.velvet13_mail_queue q
 JOIN public.orders o ON o.id=q.order_id
 WHERE q.order_id=p_order_id AND auth.uid() IS NOT NULL AND
  (o.customer_id=auth.uid() OR EXISTS(SELECT 1 FROM public.owners WHERE id=auth.uid()));
$$;
REVOKE ALL ON FUNCTION public.velvet14_mail_state(uuid) FROM public;
GRANT EXECUTE ON FUNCTION public.velvet14_mail_state(uuid) TO authenticated;
COMMIT;
