-- Same result for the operator and the restricted login. No data rows.
SELECT md5(concat_ws('|', d.oid, d.datacl, r.oid, r.rolconfig, r.rolconnlimit,
  (SELECT string_agg(concat_ws(':', c.oid, c.relname, c.relacl, c.relowner,
    a.attname, a.atttypid, a.attacl), ',' ORDER BY c.oid,a.attnum)
   FROM pg_class c JOIN pg_attribute a ON c.oid=a.attrelid
   WHERE c.relnamespace='public'::regnamespace AND c.relkind IN ('r','v','p','m','f')
     AND a.attnum>0 AND NOT a.attisdropped),
  (SELECT string_agg(concat_ws(':',oid,nspname,nspacl),',' ORDER BY oid)
     FROM pg_namespace WHERE nspname NOT LIKE 'pg_%'),
  (SELECT string_agg(concat_ws(':',oid,proacl,prosecdef),',' ORDER BY oid)
     FROM pg_proc WHERE pronamespace='public'::regnamespace),
  (SELECT string_agg(concat_ws(':',oid,defaclacl),',' ORDER BY oid) FROM pg_default_acl),
  (SELECT string_agg(indexrelid::text,',' ORDER BY indexrelid) FROM pg_index)))
AS signature
FROM pg_database d, pg_roles r
WHERE d.datname=current_database() AND r.rolname='@role@' AND r.rolcanlogin
  AND NOT (r.rolsuper OR r.rolcreatedb OR r.rolcreaterole OR r.rolreplication OR r.rolbypassrls)
  AND NOT has_database_privilege(r.oid,d.oid,'CREATE,TEMP')
  AND NOT EXISTS (SELECT FROM pg_auth_members WHERE member=r.oid OR roleid=r.oid)
  AND NOT EXISTS (SELECT FROM pg_namespace WHERE has_schema_privilege(r.oid,oid,'CREATE'))
  AND NOT EXISTS (SELECT FROM pg_proc WHERE pronamespace='public'::regnamespace
                  AND prosecdef AND has_function_privilege(r.oid,oid,'EXECUTE'))
  AND NOT EXISTS (SELECT FROM pg_default_acl a,aclexplode(a.defaclacl) p
                  WHERE p.grantee=r.oid OR (p.grantee=0 AND a.defaclobjtype IN ('r','S')))
  AND NOT EXISTS (SELECT FROM pg_class c WHERE c.relnamespace='public'::regnamespace
    AND c.relkind IN ('r','p','v','m','f') AND (
      c.relowner<>'postgres'::regrole OR
      (c.relname NOT IN ('geography_columns','geometry_columns','spatial_ref_sys')
      AND EXISTS (SELECT FROM aclexplode(c.relacl) WHERE grantee=0))))
  AND NOT EXISTS (SELECT FROM pg_attribute a JOIN pg_class c ON c.oid=a.attrelid,
    aclexplode(a.attacl) p WHERE c.relnamespace='public'::regnamespace AND p.grantee=0)
