"""Isolated SQL fixtures only. Never execute/compile packages or live flight DML."""
import collections
import datetime
import importlib.util
import pathlib
import re
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('baseline_finished', ROOT / 'tests/test_remove_finished_sync_unaccepted.py')
old = importlib.util.module_from_spec(spec)
spec.loader.exec_module(old)  # Also runs the old 117 regression checks, in-memory only.
FILE = ROOT / 'Database/Oracle/20261128_DAY_WORKING_REMOVE_FINISHED_FLIGHS_DEL_NEW_reg_prune.sql'
sql = FILE.read_text(encoding='utf-8-sig')
code = re.sub(r'--[^\n]*', '', sql).upper()
source = re.search(r'CURSOR C_SOURCE IS\s*(SELECT.*?FOR UPDATE OF G.MOVEFINISH NOWAIT);', code, re.S)[1]
prune = re.search(r'CURSOR C_PRUNE IS\s*(WITH.*?ORDER BY F.FLIGHT_ID, F.ROWID);', code, re.S)[1]
delete = re.search(r'DELETE FROM T_FINISHED_FLIGHTS F\s+WHERE.*?;', code, re.S)[0]
audit = re.search(r'INSERT INTO T_ACTIONHISTORY\b.*?;', code, re.S)[0]
summary = re.search(r'INSERT INTO T_LOG\b.*?\n        \);', code, re.S)[0]
insert = re.search(r'INSERT INTO T_FINISHED_FLIGHTS\b.*?;', code, re.S)[0]
sync = re.search(r'UPDATE T_FINISHED_FLIGHTS F\s+SET.*?;', code, re.S)[0]
mark = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;', code, re.S)[0]
cleanup = re.search(r'DELETE FROM T_DAY_FLIGHTS_GOINGON G\s+WHERE.*?;', code, re.S)[0]
DAY = old.DAY
CUTOFF = datetime.date(2026, 11, 28).toordinal() - 62
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


def portable(stmt):
    stmt = old.portable(stmt).replace('DELETE FROM T_FINISHED_FLIGHTS F', 'DELETE FROM T_FINISHED_FLIGHTS AS F')
    stmt = re.sub(r'OBSOLETE\.([A-Z_]+)', r':OLD_\1', stmt)
    stmt = stmt.replace('SYS_EXTRACT_UTC(SYSTIMESTAMP)', ':NOW')
    stmt = stmt.replace("TO_CHAR(SYSDATE, 'DD-MM-YYYY HH24:MI:SS')", ':NOW')
    stmt = stmt.replace('V_SELECTED', ':SELECTED')
    return re.sub(r'\b(V_ACTION_USER|V_AUDIT_NOTE|V_INSERTED|V_UPDATED|V_MARKED|V_REMOVED_MISSING|V_REMOVED_REG|V_REMOVED_CNL|V_PRUNE_SKIPPED)\b', r':\1', stmt)


class Fixture(old.Fixture):
    def __init__(self):
        super().__init__()
        self.db.execute('CREATE TABLE T_ACTIONHISTORY(USERID,FULLNAME,HOSTIP,DATEMODIFY,ACTIONSCODE,NEWS_ID,NOTES,MENU_ID)')
        self.db.execute('CREATE TABLE T_LOG(NAME,SQLCODE,ERR)')
        self.removed = 0
        self.error = None

    def seed(self, row_id=1, **extra):
        # Oracle treats empty VARCHAR2 as NULL; SQLite does not do this itself.
        if extra.get('CRAFT_TYPE') == '':
            extra['CRAFT_TYPE'] = None
        super().seed(row_id, **{'REGISTRATION': 'VN123', **extra})

    def audit_count(self):
        return self.db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0]

    def run(self, day=DAY, fail=None):
        if day is None:
            return 10
        db = self.db
        self.removed = self.synced = 0
        stats = dict(V_INSERTED=0, V_UPDATED=0, V_MARKED=0, V_REMOVED_MISSING=0,
                     V_REMOVED_REG=0, V_REMOVED_CNL=0, V_PRUNE_SKIPPED=int(day <= CUTOFF))
        db.execute('SAVEPOINT finished_main')
        try:
            sources = [dict(r) for r in db.execute(portable(source), {'V_TARGET_DATE': day})]
            keys = set()
            for r in sources:
                if r['ID'] is None or not (r['FLIGHTNBR'] or '').strip() or old.key(r) in keys:
                    raise ValueError('Duplicate/invalid source')
                keys.add(old.key(r))
            if day > CUTOFF:
                obsolete = [dict(r) for r in db.execute(portable(prune), {'V_TARGET_DATE': day})]
                for r in obsolete:
                    same_id = db.execute('SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON WHERE FLIGHT_ID=? AND FLIGHTDATE>=? AND FLIGHTDATE<?', (r['FLIGHT_ID'], day, day+1)).fetchone()[0]
                    if r['SOURCE_COUNT'] == 0 and same_id:
                        raise ValueError('Source key changed/ambiguous')
                    if fail == 'approve_before_delete':
                        db.execute('UPDATE T_FINISHED_FLIGHTS SET ISACCEPTED=1 WHERE ROWID=?', (r['TARGET_ROWID'],))
                    if fail == 'reg_before_delete':
                        db.execute("UPDATE T_DAY_FLIGHTS_GOINGON SET REGISTRATION='RESTORED' WHERE FLIGHT_ID=?", (r['FLIGHT_ID'],))
                    p = {'OLD_' + field: value for field, value in r.items()}
                    p.update(V_TARGET_DATE=day)
                    deleted = db.execute(portable(delete), p).rowcount
                    assert deleted in (0, 1)
                    if deleted:
                        self.removed += 1
                        stat = {'MISSING_SOURCE': 'V_REMOVED_MISSING', 'EMPTY_REG': 'V_REMOVED_REG', 'SOURCE_CNL': 'V_REMOVED_CNL'}[r['PRUNE_REASON']]
                        stats[stat] += 1
                        if fail == 'audit':
                            raise ValueError('Audit unavailable')
                        p.update(NOW='TEST', V_ACTION_USER='DB_USER', V_AUDIT_NOTE=r['PRUNE_REASON'])
                        db.execute(portable(audit), p)
            if fail == 'after_prune':
                raise ValueError('Later failure')
            targets = [dict(r) for r in db.execute(portable(old.target), {'V_TARGET_DATE': day})]
            counts = collections.Counter(old.key(r) for r in targets)
            rowids = {old.key(r): r['TARGET_ROWID'] for r in targets}
            if any(counts[k] > 1 for k in keys):
                raise ValueError('Duplicate target')
            for r in sources:
                p = {'SRC_' + field: value for field, value in r.items()}
                p.update(V_TARGET_DATE=day)
                if not counts[old.key(r)]:
                    if r['MOVEFINISH'] != 0:
                        raise ValueError('Moved source missing target')
                    cur = db.execute(portable(insert), p)
                    assert cur.rowcount == 1
                    rowids[old.key(r)] = cur.lastrowid
                    counts[old.key(r)] = 1
                    stats['V_INSERTED'] += 1
                p['V_TARGET_ROWID'] = rowids[old.key(r)]
                if db.execute(portable(old.verify), p).fetchone()[0] != 1:
                    raise ValueError('Target changed before update')
                self.synced = db.execute(portable(sync), p).rowcount
                stats['V_UPDATED'] += self.synced
                if fail == 'sync':
                    raise ValueError('Target update failed')
                if fail == 'trigger':
                    db.execute("UPDATE T_FINISHED_FLIGHTS SET TO_AIRP='OTHER' WHERE ROWID=?", (p['V_TARGET_ROWID'],))
                if db.execute(portable(old.verify), p).fetchone()[0] != 1:
                    raise ValueError('Target changed after update')
                if r['MOVEFINISH'] == 0:
                    if fail == 'mark':
                        raise ValueError('Source update failed')
                    if db.execute(portable(mark), p).rowcount != 1:
                        raise ValueError('Source not marked')
                    stats['V_MARKED'] += 1
            if fail == 'summary':
                raise ValueError('Log unavailable')
            db.execute(portable(summary), dict(V_TARGET_DATE=day, NOW='TEST', SELECTED=len(sources), **stats))
        except (sqlite3.DatabaseError, ValueError) as e:
            self.error = str(e)
            db.execute('ROLLBACK TO finished_main')
            db.execute('RELEASE finished_main')
            return 10
        db.execute('SAVEPOINT cleanup')
        try:
            if fail == 'cleanup':
                raise ValueError('Cleanup failed')
            db.execute(portable(cleanup), {'V_RETENTION_CUTOFF': CUTOFF})
        except (sqlite3.DatabaseError, ValueError):
            db.execute('ROLLBACK TO cleanup')
            db.execute('RELEASE cleanup')
            db.execute('RELEASE finished_main')
            return 2
        db.execute('RELEASE cleanup')
        db.execute('RELEASE finished_main')
        return 0


check(source.replace('          AND TRIM(G.REGISTRATION) IS NOT NULL\n', '').replace('          AND G.CRAFT_TYPE IS NOT NULL\n', '') == old.source, 'Only source changes are nonblank REG and non-NULL CRAFT_TYPE filters')
for name in ['insert', 'sync', 'mark', 'cleanup']:
    check(globals()[name] == getattr(old, name), name + ' SQL mapping/guards unchanged')
check(code.count('DELETE FROM T_FINISHED_FLIGHTS') == 1 and 'F.ISACCEPTED = 0' in delete, 'Single physical delete, exact zero only')
check('F.ROWID = OBSOLETE.TARGET_ROWID' in delete and 'NOT EXISTS' in delete, 'Delete rechecks status and current usable source by ROWID')
for field in ['FLIGHT_ID','FLIGHTDATE','FLIGHTNBR','FROM_AIRP','TO_AIRP']:
    check('G.' + field in delete and 'F.' + field in delete, 'Full identity in DELETE: ' + field)
for unused in ['MOVEFINISH', 'ISMESSAGEBIND', 'T_FLIGHTCANCEL', 'G.ATD', 'G.ATA', 'CRAFT_TYPE']:
    check(unused not in prune and unused not in delete, 'Does not widen pruning using ' + unused)
check(not re.search(r'\bCOMMIT\b', code) and 'SET G.MOVEFINISH = 0' not in code, 'No commit, no flag reset')
check('V_TARGET_DATE <= V_RETENTION_CUTOFF' in code, 'Retention boundary protects historical target')
check('RAISE_APPLICATION_ERROR(-20070' in code and 'OBSOLETE.SOURCE_COUNT = 0 AND V_SAME_ID_COUNT > 0' in code, 'Ambiguous changed identity fails closed')
check(code.index('FOR OBSOLETE IN C_PRUNE') < code.index("V_STEP := 'READ FINISHED TARGET'"), 'Prune before building ROWID map')
check(code.index("V_STEP := 'PRUNE UNACCEPTED FINISHED'") < code.index('FOR UPDATE OF G.MOVEFINISH NOWAIT', code.index('FOR SOURCE_LOCK IN')) < code.index(delete), 'Lock ineligible source rows before deletion')
check("REPLACE(REPLACE(V_AUDIT_NOTE, '&', '&AMP;'), '<', '&LT;')" in code, 'Audit text escaped for HTML history')
check(code.index(audit) < code.index('ROLLBACK TO FINISHED_NEW_MAIN_BEGIN'), 'Delete audit is transactional')
check(all(x in summary for x in ['SELECTED=', 'INSERTED=', 'UPDATED=', 'MARKED=', 'REMOVED_MISSING=', 'REMOVED_NO_REG=', 'REMOVED_CNL=', 'PRUNE_SKIPPED_OLD=']), 'All diagnostic counters in T_LOG')
check('V_SOURCES.COUNT' not in summary and "'; SELECTED=' || V_SELECTED" in summary, 'Static SQL binds a scalar, never a PL/SQL collection method')
check('V_SELECTED         PLS_INTEGER := 0;' in code and 'CLOSE C_SOURCE;\n        V_SELECTED := V_SOURCES.COUNT;' in code, 'Scalar count assigned in PL/SQL immediately after bulk fetch')

# Compare actual preview candidate query with actual cursor (no hand-maintained rules).
preview = (ROOT/'Database/Oracle/20261128_FINISHED_REG_PRUNE_PREVIEW.sql').read_text(encoding='utf-8-sig')
expected = prune.rsplit('ORDER BY F.FLIGHT_ID, F.ROWID', 1)[0].strip()
preview_code = re.sub(r'--[^\n]*', '', preview).upper().strip()
source_cte, candidate_part = preview_code.split(',\nCANDIDATES AS\n(\n', 1)
candidate_select = candidate_part.split('\n)\nSELECT C.*', 1)[0]
actual = (source_cte + '\n' + candidate_select).replace("TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY')", 'V_TARGET_DATE')
check(re.sub(r'\s+', ' ', actual).strip() == re.sub(r'\s+', ' ', expected).strip(), 'Preview has flat Oracle WITH and identical function candidates')

for reg in [None, '', ' ', '     ']:
    f = Fixture(); f.seed(REGISTRATION=reg)
    check(f.run()==0 and f.count()==0 and f.flag()==0, 'No blank REG insert/mark: '+repr(reg))
    f.destination(REGISTRATION='OLD')
    check(f.run()==0 and f.count()==0 and f.audit_count()==1 and f.flag()==0, 'Remove pending target for blank REG: '+repr(reg))
    for moved in [0, 1]:
        for status in [1, None, 2]:
            f = Fixture(); f.seed(MOVEFINISH=moved, REGISTRATION=reg); f.destination(ISACCEPTED=status, REGISTRATION='APPROVED')
            before = tuple(f.dest())
            check(f.run()==0 and tuple(f.dest())==before and f.audit_count()==0, 'Protected status with blank REG '+str((reg,moved,status)))

for changes in [{'LETTER_TYPE':'CNL'}, {'LETTER_TYPE':' cnl '}, {'REMARK':'NEW CNL STATUS'}, {'LETTER_TYPE':'CNL','REGISTRATION':None}]:
    f = Fixture(); f.seed(MOVEFINISH=1, **changes); f.destination()
    check(f.run()==0 and f.count()==0 and f.audit_count()==1 and f.flag()==1, 'Prune cancellation/blank REG without resetting flag: '+str(changes))
    check(f.run()==0 and f.audit_count()==1, 'Prune idempotent: '+str(changes))
    f = Fixture(); f.seed(MOVEFINISH=1, **changes); f.destination(ISACCEPTED=1, REMARK='LOCKED')
    check(f.run()==0 and f.count()==1 and f.dest()['REMARK']=='LOCKED', 'CNL never deletes approved')

for status in [0, 1, None, 2]:
    f = Fixture(); f.destination(ISACCEPTED=status)
    check(f.run()==0 and f.count()==int(status != 0) and f.audit_count()==int(status == 0), 'Missing source exact approval '+str(status))

f = Fixture(); f.destination(FLIGHT_ID=17487915); f.destination(FLIGHT_ID=17487916)
f.seed(FLIGHT_ID=17487919, REGISTRATION=None, MOVEFINISH=1)
check(f.run()==0 and f.count()==0 and f.audit_count()==2 and f.flag()==1, '8903 pattern: old IDs removed, new no-REG source not imported')
f = Fixture(); f.seed(FLIGHT_ID=17479209, LETTER_TYPE='CNL', MOVEFINISH=1); f.destination(FLIGHT_ID=17479209)
check(f.run()==0 and f.count()==0, 'HVN930 pattern: pending Finished removed after source becomes CNL')

for state in [{'ATA':None}, {'ISMESSAGEBIND':3}, {'MOVEFINISH':2}, {'MOVEFINISH':None}, {'PERMTYPE':'O/F','FROM_AIRP':'VTBS'}]:
    f = Fixture(); f.seed(**state); f.destination(FROM_AIRP=state.get('FROM_AIRP','VVNB'), ETD='KEEP')
    check(f.run()==0 and f.count()==1 and f.dest()['ETD']=='KEEP', 'Ineligible but non-CNL source with REG is not orphan: '+str(state))
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ETD='KEEP')
f.db.execute("INSERT INTO T_FLIGHTCANCEL VALUES('20-Nov-26','HVN10','VVNB','VVTS')")
check(f.run()==0 and f.count()==1 and f.dest()['ETD']=='KEEP', 'External cancel not silently added as pruning reason')

for change in [{'FLIGHTNBR':'OTHER'}, {'FROM_AIRP':'VVCR'}, {'TO_AIRP':'VVDN'}]:
    f = Fixture(); f.seed(MOVEFINISH=1); f.destination(**change)
    check(f.run()==10 and f.count()==1 and f.audit_count()==0, 'Same FLIGHT_ID changed key must reconcile: '+str(change))
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(FLIGHTDATE=DAY-1)
check(f.run()==0 and f.count()==1, 'Another target date untouched')
f = Fixture(); f.destination(FLIGHT_ID=None)
check(f.run()==0 and f.count()==1, 'Unidentifiable NULL FLIGHT_ID retained')

f = Fixture(); f.seed(); f.seed(2,LETTER_TYPE='CNL',REGISTRATION=None,MOVEFINISH=1); f.destination()
check(f.run()==0 and f.count()==1 and f.audit_count()==0 and f.dest()['REGISTRATION']=='VN123', 'Mixed duplicate keeps matching good source, not first bad row')
f = Fixture(); f.seed(); f.seed(2); f.destination(FLIGHT_ID=200)
check(f.run()==10 and f.count()==1 and f.audit_count()==0, 'Duplicate eligible source preflight prevents deletion')
f = Fixture(); f.seed(); f.destination(); f.destination(); f.destination(FLIGHT_ID=200)
check(f.run()==10 and f.count()==3 and f.audit_count()==0, 'Duplicate target failure rolls back earlier prune and audit')
f = Fixture(); f.destination(); f.destination(); f.destination(ISACCEPTED=1)
check(f.run()==0 and f.count()==1 and f.audit_count()==2 and f.dest()['ISACCEPTED']==1, 'Duplicate orphan rows deleted separately by ROWID, approved duplicate untouched')

for failure in ['audit','after_prune','summary','sync','mark','trigger']:
    f = Fixture(); f.destination(FLIGHT_ID=999); f.seed()
    check(f.run(fail=failure)==10 and f.count()==1 and f.dest()['FLIGHT_ID']==999 and f.audit_count()==0 and f.flag()==0, 'Atomic delete/insert/flags/audit rollback: '+failure)
f = Fixture(); f.destination()
check(f.run(fail='approve_before_delete')==0 and f.count()==1 and f.dest()['ISACCEPTED']==1 and f.audit_count()==0, 'Status rechecked in actual DELETE')
f = Fixture(); f.seed(REGISTRATION=None,MOVEFINISH=1); f.destination()
check(f.run(fail='reg_before_delete')==0 and f.count()==1 and f.audit_count()==0, 'Good source rechecked in actual DELETE')

f = Fixture(); f.seed(); f.destination(FLIGHT_ID=999); f.db.commit(); f.db.execute('BEGIN')
check(f.run()==0 and f.count()==1 and f.audit_count()==1 and f.flag()==1, 'Mixed prune plus new insert succeeds')
f.db.rollback()
check(f.count()==1 and f.dest()['FLIGHT_ID']==999 and f.audit_count()==0 and f.flag()==0, 'Caller rollback restores prune, flags and log')
f = Fixture(); f.seed(); check(f.run()==0 and f.count()==1 and f.flag()==1, 'Valid REG archive')
f.edit_source(REGISTRATION='VN456',REMARK='EDIT')
check(f.run()==0 and f.count()==1 and f.dest()['REGISTRATION']=='VN456' and f.synced==1, 'Moved pending target still synchronizes nonblank REG')
check(f.run()==0 and f.synced==0 and f.audit_count()==0, 'No-op re-export no update/delete churn')
f.db.execute("UPDATE T_FINISHED_FLIGHTS SET ISACCEPTED=1,REMARK='APPROVED'")
f.edit_source(REGISTRATION='DIFFERENT',REMARK='SOURCE')
check(f.run()==0 and f.dest()['REMARK']=='APPROVED' and f.dest()['REGISTRATION']=='VN456', 'Approved target never updated')

for day in [CUTOFF-1, CUTOFF]:
    f = Fixture(); f.destination(FLIGHTDATE=day)
    check(f.run(day)==0 and f.count()==1 and f.audit_count()==0, 'Retention protects old source absence '+str(day))
f = Fixture(); f.destination(FLIGHTDATE=CUTOFF+1)
check(f.run(CUTOFF+1)==0 and f.count()==0, 'Prune starts after retention cutoff')
f = Fixture(); f.seed(2,FLIGHTDATE=CUTOFF,REGISTRATION=None); f.destination(FLIGHT_ID=999)
check(f.run()==0 and f.flag(2) is None and f.count()==0, '62-day source cleanup unchanged alongside prune')
f = Fixture(); f.seed(2,FLIGHTDATE=CUTOFF,REGISTRATION=None); f.destination(FLIGHT_ID=999)
check(f.run(fail='cleanup')==2 and f.flag(2)==0 and f.count()==0 and f.audit_count()==1, 'Cleanup failure code2 preserves main work for caller decision')
f = Fixture(); f.destination()
check(f.run(None)==10 and f.count()==1, 'NULL date fails without changes')

# Explicitly document unchanged no-recreation policy after a REG fix.
f = Fixture(); f.seed(REGISTRATION=None,MOVEFINISH=1); f.destination()
check(f.run()==0 and f.count()==0 and f.flag()==1, 'Bad REG target pruned without changing source statistic flag')
f.edit_source(REGISTRATION='VNNEW')
check(f.run()==0 and f.count()==0, 'No automatic unsafe recreation of missing target for MOVEFINISH1')

for reg in ['VN123', ' vn123 ', '-', '------']:
    f = Fixture(); f.seed(REGISTRATION=reg)
    check(f.run()==0 and f.count()==1 and f.dest()['REGISTRATION']==reg, 'Only blank REG rejected; no invented validation/normalization '+reg)
f = Fixture(); f.seed(MOVEFINISH=1, REGISTRATION=None); f.destination(FLIGHTNBR=' hvn10 ',FROM_AIRP=' vvnb ',TO_AIRP=' vvts ')
check(f.run()==0 and f.count()==0 and f.audit_count()==1, 'Normalized full key for pruning matches sync identity')
f = Fixture(); f.seed(REGISTRATION=None,PERMTYPE='O/F'); f.destination(PERMTYPE='O/F')
check(f.run()==0 and f.count()==0, 'No unintended LD-only pruning restriction')
f = Fixture(); f.seed(MOVEFINISH=1,REGISTRATION=None); f.seed(2,FLIGHT_ID=200,LETTER_TYPE='CNL'); f.destination(); f.destination(FLIGHT_ID=200); f.destination(FLIGHT_ID=300)
check(f.run()==0 and f.count()==0 and f.audit_count()==3, 'Three removal reasons can coexist')
check({r[0] for r in f.db.execute('SELECT NOTES FROM T_ACTIONHISTORY')} == {'MISSING_SOURCE','EMPTY_REG','SOURCE_CNL'}, 'Actual audit insert records every reason')
log = f.db.execute('SELECT ERR FROM T_LOG').fetchone()[0]
check(all(s in log for s in ['REMOVED_MISSING=1','REMOVED_NO_REG=1','REMOVED_CNL=1','PRUNE_SKIPPED_OLD=0']), 'Actual summary insert counts each removal separately')
f = Fixture(); f.destination(FLIGHTDATE=CUTOFF)
check(f.run(CUTOFF)==0 and 'PRUNE_SKIPPED_OLD=1' in f.db.execute('SELECT ERR FROM T_LOG').fetchone()[0], 'Actual summary explains retention skip')
f = Fixture(); f.seed(); f.destination(FLIGHT_ID=999); check(f.run()==0, 'Initial mixed sync fixture')
before = (f.count(), f.audit_count(), f.db.execute('SELECT COUNT(*) FROM SYNC_AUDIT').fetchone()[0])
check(f.run()==0 and before==(f.count(), f.audit_count(), f.db.execute('SELECT COUNT(*) FROM SYNC_AUDIT').fetchone()[0]), 'Entire mixed batch idempotent without source changes')

for craft in [None, '']:
    f = Fixture(); f.seed(CRAFT_TYPE=craft,CRAFT_ID=123)
    check(f.run()==0 and f.count()==0 and f.flag()==0, 'No insert/mark for missing CRAFT_TYPE even if CRAFT_ID exists: '+repr(craft))
    f.destination(CRAFT_TYPE='KEEP',REAL_CRAFT_TYPE='KEEP',ETD='KEEP')
    check(f.run()==0 and f.count()==1 and f.dest()['CRAFT_TYPE']=='KEEP' and f.dest()['ETD']=='KEEP' and f.flag()==0 and f.audit_count()==0, 'Missing craft does not sync/prune existing pending or mark source0: '+repr(craft))
    f.edit_source(MOVEFINISH=1)
    check(f.run()==0 and f.count()==1 and f.dest()['CRAFT_TYPE']=='KEEP' and f.flag()==1 and f.audit_count()==0, 'Missing craft skips moved pending without resetting flag: '+repr(craft))
    for status in [1,None,2]:
        f = Fixture(); f.seed(MOVEFINISH=1,CRAFT_TYPE=craft); f.destination(ISACCEPTED=status,CRAFT_TYPE='APPROVED')
        check(f.run()==0 and f.count()==1 and f.dest()['CRAFT_TYPE']=='APPROVED' and f.audit_count()==0, 'Missing craft protects approval '+str((craft,status)))
f = Fixture(); f.seed(CRAFT_TYPE=None)
check(f.run()==0 and f.flag()==0 and f.count()==0, 'Source without craft stays available for correction')
f.edit_source(CRAFT_TYPE='A321')
check(f.run()==0 and f.count()==1 and f.flag()==1 and f.dest()['CRAFT_TYPE']=='A321', 'Correcting craft permits initial transfer for source0')
f = Fixture(); f.seed(MOVEFINISH=1,CRAFT_TYPE=None); f.destination(CRAFT_TYPE='OLD')
check(f.run()==0 and f.dest()['CRAFT_TYPE']=='OLD', 'Missing craft preserves existing moved target')
f.edit_source(CRAFT_TYPE='B789')
check(f.run()==0 and f.count()==1 and f.dest()['CRAFT_TYPE']=='B789' and f.dest()['REAL_CRAFT_TYPE']=='B789' and f.flag()==1, 'Craft correction resumes pending sync, mapping unchanged')
f = Fixture(); f.seed(CRAFT_TYPE='   ')
check(f.run()==0 and f.count()==1 and f.dest()['CRAFT_TYPE']=='   ', 'Literal IS NOT NULL does not silently become TRIM validation')
f = Fixture(); f.seed(CRAFT_TYPE=None); f.seed(2,CRAFT_TYPE='A350')
check(f.run()==0 and f.count()==1 and f.flag()==0 and f.flag(2)==1, 'Only source with craft transfers when same-key row lacks craft')

if '--oracle-summary' in sys.argv:
    sys.path.insert(0, str(ROOT/'tools'))
    from db_config import get_connection_info
    import oracledb
    user, password, dsn = get_connection_info()
    params = oracledb.ConnectParams()
    params.parse_connect_string(dsn)
    params.set(tcp_connect_timeout=4, retry_count=0)
    # Only compile the real INSERT inside an uncalled local procedure.
    # The executable section reads DUAL and checks the scalar; no T_LOG INSERT executes.
    declarations = '''
        TYPE t_values IS TABLE OF NUMBER;
        v_sources t_values := t_values(1, 2);
        v_selected PLS_INTEGER := 0;
        v_target_date DATE := DATE '2026-11-27';
        v_inserted PLS_INTEGER := 0;
        v_updated PLS_INTEGER := 0;
        v_marked PLS_INTEGER := 0;
        v_removed_missing PLS_INTEGER := 0;
        v_removed_reg PLS_INTEGER := 0;
        v_removed_cnl PLS_INTEGER := 0;
        v_prune_skipped PLS_INTEGER := 0;
        v_result VARCHAR2(100);
    '''
    fixed_block = 'DECLARE ' + declarations + '\nPROCEDURE compile_only IS BEGIN\n' + summary + '''
        END compile_only;
        BEGIN
            v_selected := v_sources.COUNT;
            SELECT 'SELECTED=' || v_selected INTO v_result FROM DUAL;
            IF v_result <> 'SELECTED=2' THEN
                RAISE_APPLICATION_ERROR(-20101, 'Scalar count did not bind');
            END IF;
            v_sources.DELETE;
            v_selected := v_sources.COUNT;
            SELECT 'SELECTED=' || v_selected INTO v_result FROM DUAL;
            IF v_result <> 'SELECTED=0' THEN
                RAISE_APPLICATION_ERROR(-20102, 'Empty collection count did not bind');
            END IF;
        END;'''
    broken_block = fixed_block.replace("'; SELECTED=' || V_SELECTED", "'; SELECTED=' || V_SOURCES.COUNT")
    check(broken_block != fixed_block, 'Native regression block restores the exact old defect')
    with oracledb.connect(user=user, password=password, params=params) as connection:
        connection.call_timeout = 12000
        cursor = connection.cursor()
        try:
            cursor.execute(broken_block)
        except oracledb.DatabaseError as e:
            error = str(e)
            position = re.search(r'ORA-06550: line (\d+), column (\d+):', error)
            error_line = broken_block.splitlines()[int(position[1])-1] if position else ''
            check('V_SOURCES.COUNT' in error_line and any(c in error for c in ['ORA-00984','ORA-00904','PLS-']), 'Oracle reproduces the original compile error on the collection COUNT line')
            print('Original summary compile error (no INSERT executed): ' + error)
        else:
            raise AssertionError('Expected old collection COUNT expression to fail on this Oracle')
        cursor.execute(fixed_block)
        check(True, 'Exact corrected T_LOG INSERT compiles; scalar counts2/0 verified via DUAL; local procedure never invoked')
        craft_predicate = re.search(r'AND TRIM\(G.REGISTRATION\) IS NOT NULL\s+AND G.CRAFT_TYPE IS NOT NULL', source)[0][4:]
        cursor.execute('''WITH sample AS (
            SELECT 1 AS SAMPLE_ID, CAST('VN123' AS VARCHAR2(20)) AS REGISTRATION, CAST('A350' AS VARCHAR2(20)) AS CRAFT_TYPE FROM DUAL
            UNION ALL SELECT 2, 'VN123', NULL FROM DUAL
            UNION ALL SELECT 3, 'VN123', '' FROM DUAL
            UNION ALL SELECT 4, 'VN123', '   ' FROM DUAL
            UNION ALL SELECT 5, NULL, 'A350' FROM DUAL
            UNION ALL SELECT 6, '   ', 'A350' FROM DUAL
            UNION ALL SELECT 7, 'VN456', 'B789' FROM DUAL
        ) SELECT g.SAMPLE_ID FROM sample g WHERE ''' + craft_predicate + ' ORDER BY g.SAMPLE_ID')
        check([r[0] for r in cursor.fetchall()]==[1,4,7], 'Actual REG/CRAFT_TYPE predicate verified natively with NULL/empty/spaces on DUAL only')
        connection.rollback()

print(f'PASS: {checks} REG/prune/approval/identity/audit/rollback/retention checks; fixtures/optional compile-only, no live DML.')
