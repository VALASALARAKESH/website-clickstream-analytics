"""Run original schema with FK ALTERs inlined for SQLite; verify local demo."""
from pathlib import Path
import sqlite3, re, json
ROOT = Path(__file__).resolve().parents[1]

def load_db():
    source = (ROOT/'sql/schema.sql').read_text()
    pattern = r'ALTER TABLE "(\w+)"\s+ADD (FOREIGN KEY.*?);'
    fks = re.findall(pattern, source, re.S)
    ddl = re.sub(pattern, '', source, flags=re.S)
    for table in {t for t,_ in fks}:
        p = rf'(CREATE TABLE "{table}" \(.*?)(\n\);)'
        ddl = re.sub(p, lambda m: m[1]+',\n'+',\n'.join(f for t,f in fks if t==table)+m[2], ddl, flags=re.S)
    db=sqlite3.connect(':memory:')
    db.execute('PRAGMA foreign_keys=ON')
    db.executescript(ddl)
    db.executescript((ROOT/'sql/sample_data.sql').read_text())
    return db

def statements(name):
    # These supplied examples have no semicolons inside strings or comments.
    sql=re.sub(r'^\s*--.*$', '', (ROOT/'sql'/name).read_text(), flags=re.M)
    return [s.strip() for s in sql.split(';') if s.strip()]

def main():
    db=load_db()
    model=json.loads((ROOT/'model/schema.json').read_text())
    ids={t['id']:t for t in model['tables']}
    tables={t['name']:t for t in model['tables']}
    expected_fk=set()
    for rel in model['relationships']:
        a,b=ids[rel['sourceTableId']],ids[rel['targetTableId']]
        af=next(f['name'] for f in a['fields'] if f['id']==rel['sourceFieldId'])
        bf=next(f['name'] for f in b['fields'] if f['id']==rel['targetFieldId'])
        expected_fk.add((a['name'],af,b['name'],bf))
    actual_fk=set()
    for name, t in tables.items():
        info=db.execute(f'PRAGMA table_info("{name}")').fetchall()
        assert [x[1] for x in info]==[f['name'] for f in t['fields']], name
        for x,f in zip(info,t['fields']):
            assert x[2].split('(')[0].replace('INTEGER','INT')==f['type'], (name,f)
            assert bool(x[5])==f['isPrimary'] and bool(x[3])!=f['isNullable'], (name,f)
        for fk in db.execute(f'PRAGMA foreign_key_list("{name}")'):
            actual_fk.add((name,fk[3],fk[2],fk[4]))
    assert actual_fk==expected_fk and len(actual_fk)==10
    assert not db.execute('PRAGMA foreign_key_check').fetchall()
    quality=statements('quality_checks.sql')
    for i,q in enumerate(quality,1):
        assert not db.execute(q).fetchall(), f'Quality check {i} failed'
    queries=statements('analytics_queries.sql')
    results=[]
    for q in queries:
        cursor=db.execute(q)
        results.append([dict(zip([d[0] for d in cursor.description],row)) for row in cursor.fetchall()])
    overall=results[7][0]
    assert overall==dict(sessions=6,pageviews=12,clicks=14,bounced=2,converted=2,bounce_pct=33.33,conversion_pct=33.33,pages_per_session=2.0),overall
    assert sum(x['pageviews'] for x in results[0])==12
    assert sum(x['sessions'] for x in results[1])==6
    assert sum(x['session_cohort_pageviews'] for x in results[8])==12
    assert results[0][-1]['pageviews']==1 # cross-midnight visit
    # Negative test: duplicate business ID is allowed in original schema, but detected by quality check.
    db.execute('UPDATE fact_pageviews SET pageview_id=10001 WHERE pageview_fact_key=2')
    assert db.execute(quality[0]).fetchall()==[(10001,)]
    db.rollback()
    # Negative test: invalid FK rejected by the adapted schema.
    try:
        db.execute('UPDATE fact_pageviews SET page_key=999 WHERE pageview_fact_key=1')
    except sqlite3.IntegrityError:
        db.rollback()
    else:
        raise AssertionError('Foreign key not enforced')
    result={'engine':'SQLite (original PostgreSQL-style DDL adapted by inlining foreign keys)', 'tables':len(tables),'columns':sum(len(t['fields']) for t in tables.values()),'foreign_keys':len(actual_fk),'analytical_queries_passed':len(queries),'quality_checks_passed':len(quality),'negative_checks_passed':2,'overall':overall,'query_results':results}
    print(json.dumps(result,indent=2))

if __name__=='__main__':
    main()
