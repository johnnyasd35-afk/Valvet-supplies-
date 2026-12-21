-- OPTIONAL: Run only in a disposable/staging copy after the V16 migration.
-- Requires one confirmed enrolled manager and a separate confirmed test customer.
-- Every write below is in one transaction and is rolled back. Never run in production.
BEGIN;
DO $$
DECLARE owner_id uuid; customer_id uuid;
BEGIN
 SELECT u.id INTO owner_id FROM auth.users u JOIN public.owners o ON o.id=u.id
 WHERE lower(u.email)='velvetusa@outlook.com' AND u.email_confirmed_at IS NOT NULL;
 SELECT u.id INTO customer_id FROM auth.users u WHERE u.email_confirmed_at IS NOT NULL
 AND NOT EXISTS(SELECT 1 FROM public.owners o WHERE o.id=u.id) ORDER BY u.created_at LIMIT 1;
 IF owner_id IS NULL OR customer_id IS NULL THEN RAISE EXCEPTION 'Staging requires confirmed owner and test customer'; END IF;
 IF EXISTS(SELECT 1 FROM public.velvet13_products WHERE sku='VT-999999') THEN RAISE EXCEPTION 'Test SKU already exists'; END IF;
 PERFORM set_config('velvet16.test_owner',owner_id::text,true);
 PERFORM set_config('velvet16.test_customer',customer_id::text,true);
END $$;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',current_setting('velvet16.test_owner'),true);
SELECT set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('velvet16.test_owner'),'role','authenticated')::text,true);
DO $$
DECLARE supplier uuid; p jsonb;
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Owner check failed'; END IF;
 supplier:=public.velvet16_save_supplier(NULL,'{"name":"V16 staging supplier"}');
 p:=jsonb_build_object('sku','VT-999999','name_en','Staging forks','name_ar','شوك اختبار','name_es','Tenedores de prueba','category','Disposable Utensils','pack','100 Ct','reorder_level',5,'location','Test shelf','supplier_id',supplier);
 PERFORM public.velvet16_save_item(p,true);
 PERFORM public.velvet16_adjust_stock('VT-999999','count',10,NULL,'Staging initial count');
 PERFORM public.velvet16_adjust_stock('VT-999999','receive',2,10,'Staging receipt');
 PERFORM public.velvet16_adjust_stock('VT-999999','issue',3,12,'Staging issue');
 BEGIN
  PERFORM public.velvet16_adjust_stock('VT-999999','count',100,10,'Stale count');
  RAISE EXCEPTION 'Unexpected successful stale count';
 EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'Stock changed; refresh first' THEN RAISE; END IF; END;
 IF NOT EXISTS(SELECT 1 FROM jsonb_array_elements(public.velvet16_catalog()) r WHERE r->>'sku'='VT-999999' AND r->>'available'='true' AND NOT (r ? 'stock') AND NOT (r ? 'supplier_id')) THEN RAISE EXCEPTION 'Public catalog projection failed'; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub',current_setting('velvet16.test_customer'),true);
SELECT set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('velvet16.test_customer'),'role','authenticated')::text,true);
DO $$
DECLARE order_id uuid;
BEGIN
 IF public.velvet16_is_owner() THEN RAISE EXCEPTION 'Customer incorrectly has owner rights'; END IF;
 BEGIN
  PERFORM public.velvet16_snapshot(); RAISE EXCEPTION 'Customer gained access to snapshot';
 EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'Forbidden' THEN RAISE; END IF; END;
 BEGIN
  PERFORM public.velvet16_adjust_stock('VT-999999','count',100,9,'Unauthorized');
  RAISE EXCEPTION 'Customer changed inventory';
 EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'Forbidden' THEN RAISE; END IF; END;
 IF EXISTS(SELECT 1 FROM public.velvet13_products WHERE sku='VT-999999') THEN RAISE EXCEPTION 'Private stock exposed'; END IF;
 order_id:=public.velvet13_submit_order('{"name":"Staging buyer","company":"Staging test","address":"Test only","phone":"000"}','[{"sku":"VT-999999","qty":5}]');
 PERFORM set_config('velvet16.test_order',order_id::text,true);
END $$;
SELECT set_config('request.jwt.claim.sub',current_setting('velvet16.test_owner'),true);
SELECT set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('velvet16.test_owner'),'role','authenticated')::text,true);
DO $$
DECLARE test_order uuid:=current_setting('velvet16.test_order')::uuid;
BEGIN
 PERFORM public.velvet13_set_status(test_order,'Confirmed');
 IF (SELECT stock FROM public.velvet13_products WHERE sku='VT-999999')<>4 THEN RAISE EXCEPTION 'Confirmation deduction failed'; END IF;
 PERFORM public.velvet13_set_status(test_order,'Cancelled');
 IF (SELECT stock FROM public.velvet13_products WHERE sku='VT-999999')<>9 THEN RAISE EXCEPTION 'Cancellation restoration failed'; END IF;
 PERFORM public.velvet16_item_active('VT-999999',false);
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(public.velvet16_catalog()) r WHERE r->>'sku'='VT-999999') THEN RAISE EXCEPTION 'Archived item publicly visible'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.orders WHERE public.orders.id=current_setting('velvet16.test_order')::uuid) THEN RAISE EXCEPTION 'Order history lost'; END IF;
 PERFORM public.velvet16_item_active('VT-999999',true);
 IF NOT EXISTS(SELECT 1 FROM jsonb_array_elements(public.velvet16_catalog()) r WHERE r->>'sku'='VT-999999') THEN RAISE EXCEPTION 'Restore failed'; END IF;
END $$;
RESET ROLE;
ROLLBACK;
SELECT 'V16 staging assertions passed; changes rolled back' AS result;
