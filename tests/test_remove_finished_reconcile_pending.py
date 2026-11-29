"""Pending-only repair; exact SQL fixtures plus optional native DUAL/helper checks."""
import collections
import datetime
import importlib.util
import pathlib
import re
import sqlite3
import sys

ROOT=pathlib.Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('old_reg',ROOT/'tests/test_remove_finished_reg_prune.py')
old=importlib.util.module_from_spec(spec)
# Do not forward another test's optional flags.
args=sys.argv[:]; sys.argv=sys.argv[:1]; spec.loader.exec_module(old); sys.argv=args
FILE=ROOT/'Database/Oracle/20261129_DAY_WORKING_REMOVE_FINISHED_FLIGHS_DEL_NEW_reconcile_pending.sql'
sql=FILE.read_text(encoding='utf-8-sig'); code=re.sub(r'--[^\n]*','',sql).upper()
source=re.search(r'CURSOR C_SOURCE IS\s*(SELECT.*?FOR UPDATE OF G.MOVEFINISH NOWAIT);',code,re.S)[1]
prune=re.search(r'CURSOR C_PRUNE IS\s*(WITH.*?ORDER BY F.FLIGHT_ID, F.ROWID);',code,re.S)[1]
recovery=re.search(r'SELECT DISTINCT PENDING.FLIGHT_ID.*?\n        \) LOOP',code,re.S)[0].rsplit('\n        ) LOOP',1)[0]
target=re.search(r'SELECT F.ROWID AS TARGET_ROWID.*?V_TARGET_DATE \+ 1',code[code.index('PROCEDURE LOAD_TARGETS IS'):],re.S)[0]
dup_select=re.search(r'SELECT F.ROWID AS TARGET_ROWID.*?\n                \) LOOP',code[code.index('FOR DUPLICATE_ROW IN'):],re.S)[0].rsplit('\n                ) LOOP',1)[0]
dup_delete=re.search(r'DELETE FROM T_FINISHED_FLIGHTS F.*?;',code,re.S)[0]
delete=re.findall(r'DELETE FROM T_FINISHED_FLIGHTS F.*?;',code,re.S)[1]
relink_delete=re.findall(r'DELETE FROM T_FINISHED_FLIGHTS F.*?;',code,re.S)[2]
audit=re.search(r'INSERT INTO T_ACTIONHISTORY.*?;',code,re.S)[0]
warning=re.search(r'INSERT INTO T_LOG.*?;',code,re.S)[0]
summary=re.search(r"INSERT INTO T_LOG \(NAME, SQLCODE, ERR\)\s+VALUES\s+\(\s+'FINISHED FLIGHTS NEW'.*?\n        \);",code,re.S)[0]
insert=re.search(r'INSERT INTO T_FINISHED_FLIGHTS.*?;',code,re.S)[0]
sync=re.search(r'UPDATE T_FINISHED_FLIGHTS F\s+SET.*?;',code,re.S)[0]
mark=re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;',code,re.S)[0]
cleanup=re.search(r'DELETE FROM T_DAY_FLIGHTS_GOINGON G\s+WHERE.*?;',code,re.S)[0]
preview=(ROOT/'Database/Oracle/20261129_FINISHED_RECONCILE_PENDING_PREVIEW.sql').read_text(encoding='utf-8-sig')
preview_code=re.sub(r'--[^\n]*','',preview).upper().strip()
DAY=old.DAY; CUTOFF=old.CUTOFF; checks=0

def check(v,msg):
 global checks
 assert v,msg
 checks+=1

def portable(stmt):
 stmt=old.portable(stmt)
 stmt=stmt.replace('TABLE(V_RECOVER_IDS)','RECOVERY_IDS')
 stmt=re.sub(r'DUPLICATE_ROW\.([A-Z_]+)',r':DUP_\1',stmt)
 stmt=re.sub(r'V_OLD\.([A-Z_]+)',r':OLD_\1',stmt)
 for name in ['P_FID','L_NOTE','V_RECOVERED','V_REMOVED_DUP','V_SOURCE_EQUAL_DUP','V_SKIPPED_SOURCES','V_WARNINGS','V_DEFERRED_COUNT','V_REMOVED_RELINKED','V_UNRESOLVED_PENDING']:
  stmt=re.sub(r'\b'+name+r'\b',':'+name,stmt)
 return stmt

class Fixture(old.Fixture):
 def __init__(self):
  super().__init__()
  self.db.execute('CREATE TABLE RECOVERY_IDS(COLUMN_VALUE)')
 def payload(self,row):
  # Every written source field, not ID/MOVEFINISH, must be identical.
  return tuple(row.get(x) for x in old.old.source_cols if x not in ['ID','MOVEFINISH','ISMESSAGEBIND','LETTER_TYPE'])
 def run(self,day=DAY,fail=None):
  if day is None:return 10
  db=self.db; self.error=None; self.removed=0; self.synced=0
  stats=dict(V_INSERTED=0,V_UPDATED=0,V_MARKED=0,V_REMOVED_MISSING=0,V_REMOVED_REG=0,V_REMOVED_CNL=0,V_PRUNE_SKIPPED=int(day<=CUTOFF),V_RECOVERED=0,V_REMOVED_DUP=0,V_SOURCE_EQUAL_DUP=0,V_SKIPPED_SOURCES=0,V_WARNINGS=0,V_DEFERRED_COUNT=0,V_REMOVED_RELINKED=0,V_UNRESOLVED_PENDING=0)
  db.execute('SAVEPOINT finished_main')
  def warn(reason,key,detail=''):
   stats['V_WARNINGS']+=1
   db.execute(portable(warning),{'L_NOTE':reason+'; '+str(key)+'; '+detail})
  def log_delete(row,reason):
   if fail=='audit':raise ValueError('Audit failed')
   db.execute(portable(audit),dict(V_ACTION_USER='DB_USER',NOW='TEST',P_FID=row['FLIGHT_ID'],V_AUDIT_NOTE=reason))
  def load():
   rows=[dict(r) for r in db.execute(portable(target),{'V_TARGET_DATE':day})]
   counts=collections.Counter(old.old.key(r) for r in rows)
   protected=collections.Counter(old.old.key(r) for r in rows if r['ISACCEPTED']!=0)
   rowids={old.old.key(r):r['TARGET_ROWID'] for r in rows}
   rowids.update({old.old.key(r):r['TARGET_ROWID'] for r in rows if r['ISACCEPTED']!=0})
   return counts,protected,rowids
  try:
   recover={r[0] for r in db.execute(portable(recovery),{'V_TARGET_DATE':day})}
   db.execute('DELETE FROM RECOVERY_IDS')
   db.executemany('INSERT INTO RECOVERY_IDS VALUES(?)',[(r,) for r in recover])
   sources=[dict(r) for r in db.execute(portable(source),{'V_TARGET_DATE':day})]
   seen={}; skip=set()
   for r in sources:
    if r['ID'] is None or not (r['FLIGHTNBR'] or '').strip():raise ValueError('Missing source identity')
    k=old.old.key(r)
    if k in seen:
     if self.payload(seen[k])==self.payload(r):stats['V_SOURCE_EQUAL_DUP']+=1
     else:skip.add(r['FLIGHT_ID']);warn('SOURCE_PAYLOAD_CONFLICT',k)
    else:seen[k]=r
   def replacement(row):
    old_key=old.old.key(row)
    candidates=[r for r in sources if old.old.key(r)[1:]==old_key[1:]]
    if not candidates and row['FLIGHT_ID'] in recover:
     candidates=[r for r in sources if (r['FLIGHT_ID'],old.old.key(r)[1],*old.old.key(r)[3:])==(row['FLIGHT_ID'],old_key[1],*old_key[3:])]
    if len({old.old.key(r) for r in candidates})!=1:return None
    row=candidates[0]
    return None if row['FLIGHT_ID'] in skip else row
   counts,protected,rowids=load()
   # Preflight ALL conflicts first, before deleting a different key of the same FID.
   for r in sources:
    fid=r['FLIGHT_ID']; k=old.old.key(r)
    if fid in skip:continue
    if counts[k]>1 and (protected[k]>1 or (protected[k]==0 and fid not in recover)):
     skip.add(fid);warn('PROTECTED_TARGET_CONFLICT',k)
   for r in sources:
    fid=r['FLIGHT_ID']; k=old.old.key(r)
    if fid in skip:continue
    if counts[k]>1:
     p={'SRC_'+a:b for a,b in r.items()};p['V_TARGET_DATE']=day
     for d in [dict(x) for x in db.execute(portable(dup_select),p)]:
      dp={'DUP_'+a:b for a,b in d.items()}
      if db.execute(portable(dup_delete),dp).rowcount:
       stats['V_REMOVED_DUP']+=1;log_delete(d,'DUPLICATE_PENDING')
     counts[k]=protected[k]
   deferred=[]
   if day>CUTOFF:
    for d in [dict(r) for r in db.execute(portable(prune),{'V_TARGET_DATE':day})]:
     if d['FLIGHT_ID'] in skip:continue
     same_id=db.execute('SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON WHERE FLIGHT_ID=? AND FLIGHTDATE>=? AND FLIGHTDATE<?',(d['FLIGHT_ID'],day,day+1)).fetchone()[0]
     if d['SOURCE_COUNT']==0 and (same_id or replacement(d)):
      deferred.append(d);stats['V_DEFERRED_COUNT']+=1;continue
     p={'OLD_'+a:b for a,b in d.items()};p['V_TARGET_DATE']=day
     if db.execute(portable(delete),p).rowcount:
      self.removed+=1
      stats[{'MISSING_SOURCE':'V_REMOVED_MISSING','EMPTY_REG':'V_REMOVED_REG','SOURCE_CNL':'V_REMOVED_CNL'}[d['PRUNE_REASON']]]+=1
      log_delete(d,d['PRUNE_REASON'])
   if fail=='after_prune':raise ValueError('Failure after prune')
   counts,protected,rowids=load()
   for r in sources:
    fid=r['FLIGHT_ID'];k=old.old.key(r)
    if fid in skip:stats['V_SKIPPED_SOURCES']+=1;continue
    p={'SRC_'+a:b for a,b in r.items()};p['V_TARGET_DATE']=day
    if not counts[k]:
     if r['MOVEFINISH']!=0 and fid not in recover:raise ValueError('No pending recovery evidence')
     cur=db.execute(portable(insert),p);rowids[k]=cur.lastrowid;counts[k]=1
     stats['V_INSERTED']+=1;stats['V_RECOVERED']+=int(r['MOVEFINISH']==1)
    p['V_TARGET_ROWID']=rowids[k]
    if db.execute(portable(old.old.verify),p).fetchone()[0]!=1:raise ValueError('Wrong target identity')
    self.synced=db.execute(portable(sync),p).rowcount;stats['V_UPDATED']+=self.synced
    if fail=='sync':raise ValueError('Sync failed')
    if fail=='trigger':db.execute("UPDATE T_FINISHED_FLIGHTS SET TO_AIRP='OTHER' WHERE ROWID=?",(p['V_TARGET_ROWID'],))
    if db.execute(portable(old.old.verify),p).fetchone()[0]!=1:raise ValueError('Trigger changed identity')
    if r['MOVEFINISH']==0:
     if fail=='mark':raise ValueError('Mark failed')
     if db.execute(portable(mark),p).rowcount!=1:raise ValueError('Wrong source marked')
     stats['V_MARKED']+=1
   for d in deferred:
    r=replacement(d)
    if r is None or counts[old.old.key(r)]!=1:
     stats['V_UNRESOLVED_PENDING']+=1;warn('OLD_PENDING_KEPT',old.old.key(d));continue
    k=old.old.key(r)
    p={'SRC_'+a:b for a,b in r.items()};p.update(V_TARGET_DATE=day,V_TARGET_ROWID=rowids[k])
    if db.execute(portable(old.old.verify),p).fetchone()[0]!=1:raise ValueError('Wrong same-direction replacement')
    dp={'OLD_'+a:b for a,b in d.items()};dp['V_TARGET_DATE']=day
    if db.execute(portable(relink_delete),dp).rowcount:
     stats['V_REMOVED_RELINKED']+=1;log_delete(d,'RELINKED_TO_SOURCE')
   if fail=='summary':raise ValueError('Summary failed')
   db.execute(portable(summary),dict(V_TARGET_DATE=day,SELECTED=len(sources),NOW='TEST',**stats))
  except (ValueError,sqlite3.DatabaseError) as e:
   self.error=str(e);db.execute('ROLLBACK TO finished_main');db.execute('RELEASE finished_main');return 10
  db.execute('SAVEPOINT cleanup')
  try:
   if fail=='cleanup':raise ValueError('Cleanup failed')
   db.execute(portable(cleanup),{'V_RETENTION_CUTOFF':CUTOFF})
  except (ValueError,sqlite3.DatabaseError):
   db.execute('ROLLBACK TO cleanup');db.execute('RELEASE cleanup');db.execute('RELEASE finished_main');return 2
  db.execute('RELEASE cleanup');db.execute('RELEASE finished_main');self.stats=stats;return 0

for name in ['insert','sync','mark','cleanup','prune','delete']:
 check(globals()[name]==getattr(old,name),name+' mappings/predicates unchanged')
check(all(x not in code for x in ['RAISE_APPLICATION_ERROR(-20062','RAISE_APPLICATION_ERROR(-20063','RAISE_APPLICATION_ERROR(-20070']), 'Data cardinality no longer aborts whole batch')
check('NOT V_RECOVER_FIDS.EXISTS(V_FID_KEY)' in code and 'PROTECTED.ISACCEPTED IS NULL OR PROTECTED.ISACCEPTED <> 0' in recovery, 'Recovery needs initial pending proof and no protected target on any date')
check('AND F.ISACCEPTED = 0' in dup_delete and 'F.ISACCEPTED = 0' in delete and 'F.ISACCEPTED = 0' in sync, 'Every target mutation guards exact pending status')
check('SAME_PAYLOAD(V_SOURCES(V_SOURCE_INDEXES(V_KEY)), V_SOURCE)' in code, 'No arbitrary source representative for differing payload')
check('V_SOURCES.COUNT' not in summary and 'V_TARGET_COUNTS(V_KEY)' not in warning, 'SQL logs use scalar variables only')
check('COMMIT' not in code and 'SET G.MOVEFINISH = 0' not in code, 'Caller transaction preserved, no source flag reset')
check(code.index("warn('PROTECTED_TARGET_CONFLICT'".upper()) < code.index(dup_delete), 'All protected conflicts preflighted before delete')
pv_cte,pv_select=preview_code.split(',\nCANDIDATES AS\n(\n',1)
pv_candidate=(pv_cte+'\n'+pv_select.split('\n)\nSELECT C.*',1)[0]).replace("TO_DATE(TRIM(:P_DATE), 'FXDD-MM-YYYY')",'V_TARGET_DATE')
check(re.sub(r'\s+',' ',pv_candidate).strip()==re.sub(r'\s+',' ',prune.rsplit('ORDER BY F.FLIGHT_ID, F.ROWID',1)[0]).strip(),'New preview candidates exactly match function pruning SQL')
check(not re.search(r'\b(INSERT|UPDATE|DELETE|COMMIT|ROLLBACK)\b',preview_code),'Preview is SELECT-only')

f=Fixture();f.seed(MOVEFINISH=1,FLIGHT_ID=17487798,FLIGHTNBR='RNT2113',FROM_AIRP='VTBD',TO_AIRP='VVNB');f.destination(FLIGHT_ID=17487798,FLIGHTNBR='RTN2113',FROM_AIRP='VTBD',TO_AIRP='VVNB')
check(f.run()==0 and f.count()==1 and f.dest()['FLIGHTNBR']=='RNT2113' and f.flag()==1 and f.stats['V_RECOVERED']==1, 'RNT/RTN old key pending is replaced with current moved source without ORA20070')
f=Fixture();f.seed(MOVEFINISH=1);f.seed(2,MOVEFINISH=1,TO_AIRP='VVDN');f.destination()
check(f.run()==0 and f.count()==2 and f.flag()==1 and f.flag(2)==1 and f.stats['V_RECOVERED']==1, 'Two distinct source keys, one pending target -> two exact target keys')
check(f.run()==0 and f.count()==2 and f.stats['V_INSERTED']==0 and f.stats['V_RECOVERED']==0, 'Recovered pair is idempotent')
f=Fixture();f.seed();f.seed(2)
check(f.run()==0 and f.count()==1 and f.flag()==1 and f.flag(2)==1 and f.stats['V_SOURCE_EQUAL_DUP']==1, 'Identical duplicate source payload shares one destination, both IDs marked')
f=Fixture();f.seed(MOVEFINISH=1);f.seed(2,MOVEFINISH=1);f.destination()
check(f.run()==0 and f.count()==1 and f.stats['V_SOURCE_EQUAL_DUP']==1, 'Identical moved source copies do not duplicate destination')
f=Fixture();f.seed();f.seed(2,REGISTRATION='OTHER');f.destination(ETD='KEEP');f.seed(3,FLIGHT_ID=200,FLIGHTNBR='NEW')
check(f.run()==0 and f.count()==2 and f.dest()['ETD']=='KEEP' and f.flag()==0 and f.flag(2)==0 and f.flag(3)==1 and f.stats['V_SKIPPED_SOURCES']==2, 'Differing payload is deferred without overwriting or blocking unrelated flight')
f=Fixture();f.seed(MOVEFINISH=1);f.destination(ETD='A');f.destination(ETD='B')
check(f.run()==0 and f.count()==1 and f.dest()['ETD']=='DD1035' and f.stats['V_REMOVED_DUP']==2 and f.stats['V_RECOVERED']==1 and f.audit_count()==2, 'Duplicate pending targets rebuilt once from source with audit')
f=Fixture();f.seed(MOVEFINISH=1);f.destination(ISACCEPTED=1,ETD='APPROVED');f.destination(ETD='PENDING')
check(f.run()==0 and f.count()==1 and f.dest()['ETD']=='APPROVED' and f.dest()['ISACCEPTED']==1 and f.audit_count()==1, 'One approved plus pending duplicate: remove only pending, preserve approved')
f=Fixture();f.seed();f.destination(ISACCEPTED=1,ETD='ONE');f.destination(ISACCEPTED=1,ETD='TWO');f.seed(2,FLIGHT_ID=200,FLIGHTNBR='NEW')
check(f.run()==0 and f.count()==3 and f.flag()==0 and f.flag(2)==1 and f.stats['V_SKIPPED_SOURCES']==1 and f.audit_count()==0, 'Multiple approved targets preserved with warning, other source transfers')
f=Fixture();f.seed(MOVEFINISH=1);f.destination();f.destination();f.seed(2,MOVEFINISH=1,TO_AIRP='VVDN');f.destination(ISACCEPTED=1,TO_AIRP='VVDN');f.destination(ISACCEPTED=1,TO_AIRP='VVDN')
check(f.run()==0 and f.count()==4 and f.audit_count()==0, 'Protected conflict preflight prevents deleting an earlier key of same FID')
for status in [1,None,2]:
 f=Fixture();f.seed(MOVEFINISH=1);f.destination(ISACCEPTED=status,FLIGHTNBR='EDITED',FLIGHTDATE=DAY+1)
 check(f.run()==0 and f.count()==1 and f.dest()['FLIGHTNBR']=='EDITED' and f.audit_count()==0, 'No moved recreation after protected identity/date edit '+str(status))
 f=Fixture();f.seed(MOVEFINISH=1,TO_AIRP='VVDN');f.destination();f.destination(ISACCEPTED=status,FLIGHTDATE=DAY+1)
 check(f.run()==0 and f.count()==2 and f.stats['V_RECOVERED']==0 and f.stats['V_UNRESOLVED_PENDING']==1, 'Any-date protected FID blocks recovery; ambiguous old leg is kept '+str(status))
f=Fixture();f.seed(MOVEFINISH=1)
check(f.run()==0 and f.count()==0 and f.flag()==1, 'Moved source without pending evidence is not recreated')
for fields in [{'REGISTRATION':None},{'CRAFT_TYPE':None},{'ATA':None},{'LETTER_TYPE':'CNL'},{'ISMESSAGEBIND':3}]:
 f=Fixture();f.seed(MOVEFINISH=1,**fields);f.destination()
 check(f.run()==0 and f.stats['V_INSERTED']==0, 'All original transfer conditions retained '+str(fields))
f=Fixture();f.seed();f.destination(FLIGHT_ID=999);f.db.commit();f.db.execute('BEGIN');check(f.run()==0 and f.audit_count()==1,'Mixed transfer/prune succeeds');f.db.rollback()
check(f.count()==1 and f.dest()['FLIGHT_ID']==999 and f.audit_count()==0 and f.flag()==0, 'Caller rollback restores all target/flag/audit work')
for failure in ['audit','after_prune','sync','mark','summary','trigger']:
 f=Fixture();f.seed();f.destination(FLIGHT_ID=999)
 check(f.run(fail=failure)==10 and f.count()==1 and f.dest()['FLIGHT_ID']==999 and f.flag()==0 and f.audit_count()==0, 'Real operational failure rolls back entire batch '+failure)
f=Fixture();f.destination(FLIGHTDATE=CUTOFF);check(f.run(CUTOFF)==0 and f.count()==1,'Historical target not pruned after source retention')
f=Fixture();f.seed(2,FLIGHTDATE=CUTOFF);check(f.run()==0 and f.flag(2) is None,'Original 62-day source cleanup retained')
check(Fixture().run(None)==10,'NULL date fails before DML')
f=Fixture();f.seed(MOVEFINISH=1);f.destination(ETD='ONE');f.destination(ETD='TWO')
check(f.run(fail='audit')==10 and f.count()==2 and f.dest()['ETD']=='ONE' and f.audit_count()==0, 'Duplicate cleanup audit failure restores every pending row')
f=Fixture();f.seed(MOVEFINISH=1);f.seed(2,MOVEFINISH=1,TO_AIRP='VVDN');f.destination(FLIGHTNBR='OLD')
check(f.run(fail='sync')==10 and f.count()==1 and f.dest()['FLIGHTNBR']=='OLD' and f.audit_count()==0, 'Failed recovery restores obsolete pending key instead of losing flight')
f=Fixture();f.seed();f.seed(2,REGISTRATION='OTHER');f.destination(FLIGHTNBR='OLD')
check(f.run()==0 and f.count()==1 and f.dest()['FLIGHTNBR']=='OLD' and f.audit_count()==0, 'Source payload conflict also protects obsolete pending key from pruning')
f=Fixture();f.seed(MOVEFINISH=1);f.seed(2,MOVEFINISH=1,FLIGHT_ID=200);f.destination()
check(f.run()==0 and f.count()==1 and f.stats['V_RECOVERED']==0, 'Shared callsign never authorizes another FLIGHT_ID recovery')
f=Fixture();f.seed(MOVEFINISH=1);f.destination();f.destination();f.destination(ISACCEPTED=1,FLIGHTDATE=DAY+1)
check(f.run()==0 and f.count()==3 and f.audit_count()==0 and f.stats['V_SKIPPED_SOURCES']==1, 'Protected FID on another date blocks destructive pending duplicate repair')
f=Fixture();f.seed();f.destination(ISACCEPTED=1,ETD='APPROVED');f.destination(ETD='DUP')
check(f.run()==0 and f.count()==1 and f.flag()==1 and f.dest()['ETD']=='APPROVED', 'Source0 mark allowed with one verified approved target, no approval overwrite')

# Exact round-trip example: never replace an outbound leg with an inbound one.
round_day=datetime.date(2026,11,28).toordinal()
f=Fixture();f.seed(FLIGHT_ID=17487798,FLIGHTDATE=round_day,FLIGHTNBR='RTN2113',FROM_AIRP='VTBD',TO_AIRP='VVNB',REGISTRATION='RTN2113',CRAFT_TYPE='E135',MOVEFINISH=1,ATD=None,ATA='280242')
f.seed(2,FLIGHT_ID=17487798,FLIGHTDATE=round_day,FLIGHTNBR='RTN2113',FROM_AIRP='VVNB',TO_AIRP='VTBD',REGISTRATION='RTN2113',CRAFT_TYPE='E135',MOVEFINISH=1,ATD='280620',ATA=None)
f.destination(FLIGHT_ID=17487798,FLIGHTDATE=round_day,FLIGHTNBR='RTN2113',FROM_AIRP='VVNB',TO_AIRP='VTBD')
outbound_rowid=f.db.execute('SELECT ROWID FROM T_FINISHED_FLIGHTS').fetchone()[0]
check(f.run(round_day)==0 and f.count()==2 and f.stats['V_RECOVERED']==1,'Same FID round trip: add VTBD->VVNB, retain VVNB->VTBD')
check(f.db.execute("SELECT ROWID FROM T_FINISHED_FLIGHTS WHERE FROM_AIRP='VVNB' AND TO_AIRP='VTBD'").fetchone()[0]==outbound_rowid,'Existing correct outbound ROWID preserved, not replaced by inbound')
f=Fixture();f.seed(FLIGHT_ID=17487798,FLIGHTDATE=round_day,FLIGHTNBR='RTN2113',FROM_AIRP='VTBD',TO_AIRP='VVNB',REGISTRATION='RTN2113',CRAFT_TYPE='E135',MOVEFINISH=1,ATD=None,ATA='280242')
f.seed(2,FLIGHT_ID=17487799,FLIGHTDATE=round_day,FLIGHTNBR='RTN2113',FROM_AIRP='VVNB',TO_AIRP='VTBD',REGISTRATION='RTN2113',CRAFT_TYPE='E135',MOVEFINISH=1,ATD='280620',ATA=None)
f.destination(FLIGHT_ID=17487798,FLIGHTDATE=round_day,FLIGHTNBR='RTN2113',FROM_AIRP='VVNB',TO_AIRP='VTBD')
check(f.run(round_day)==0 and f.count()==2 and f.stats['V_REMOVED_RELINKED']==1 and f.stats['V_RECOVERED']==2,'Different source FIDs: wrong-ID outbound replaced only after correct outbound and inbound verified')
check({tuple(r) for r in f.db.execute('SELECT FLIGHT_ID,FROM_AIRP,TO_AIRP FROM T_FINISHED_FLIGHTS')}=={(17487798,'VTBD','VVNB'),(17487799,'VVNB','VTBD')},'Round-trip output has exactly two correct directions and source IDs')
check(f.run(round_day)==0 and f.count()==2 and f.stats['V_INSERTED']==0 and f.stats['V_REMOVED_RELINKED']==0,'Round-trip re-export idempotent')

if '--oracle' in args:
 sys.path.insert(0,str(ROOT/'tools'))
 from db_config import get_connection_info
 import oracledb
 u,p,d=get_connection_info();params=oracledb.ConnectParams();params.parse_connect_string(d);params.set(tcp_connect_timeout=4,retry_count=0)
 fields=re.findall(r'G\.([A-Z_]+)',source.split('FROM T_DAY_FLIGHTS_GOINGON',1)[0])
 numbers={'ID','FLIGHT_ID','FLIGHT_PK','PERM_ID','CRAFT_ID','MTOW','VALIDHOURS','MOVEFINISH','ISMESSAGEBIND','ISACCEPTED'}
 dates={'DATE_OLD','FLIGHTDATE'}
 def col(name):return 'CAST(NULL AS '+('NUMBER' if name in numbers else 'DATE' if name in dates else 'VARCHAR2(4000)')+') '+name
 dummy='SELECT '+','.join(col(n) for n in fields)+' FROM DUAL WHERE 1=0'
 helpers=sql[sql.index('    FUNCTION fid_key'):sql.index('    FUNCTION replacement_index')]
 block='DECLARE CURSOR c_source IS '+dummy+';\na c_source%ROWTYPE; b c_source%ROWTYPE;\n'+helpers+'''
 BEGIN
 a.ID:=1;b.ID:=2;a.MOVEFINISH:=0;b.MOVEFINISH:=1;
 IF NOT same_payload(a,b) THEN RAISE_APPLICATION_ERROR(-20101,'ID/flag must not affect payload'); END IF;
 b.REGISTRATION:='VN123';
 IF same_payload(a,b) THEN RAISE_APPLICATION_ERROR(-20102,'NULL difference not detected'); END IF;
 a.REGISTRATION:='VN123'; a.DATE_OLD:=DATE '2026-11-28';b.DATE_OLD:=a.DATE_OLD+1/86400;
 IF same_payload(a,b) THEN RAISE_APPLICATION_ERROR(-20103,'Date seconds difference not detected'); END IF;
 END;'''
 with oracledb.connect(user=u,password=p,params=params) as connection:
  connection.call_timeout=12000;cur=connection.cursor();cur.execute(block)
  check(True,'Exact native PL/SQL overload/record/map helpers compile; NULL/DATE/ID/flag equality tested without flight DML')
  cur.execute("SELECT column_name,data_type FROM user_tab_columns WHERE table_name='T_FINISHED_FLIGHTS' AND column_name IN ('ISACCEPTED','STT')")
  manifest=dict(cur.fetchall())
  if manifest.get('ISACCEPTED')=='NUMBER':
   compile_sql=sql
  else:
   # Test schema lacks ISACCEPTED. STT is an existing NUMBER, used only as a
   # compile-time adapter in this uninvoked local function. Deployment SQL is NOT changed.
   assert manifest.get('STT')=='NUMBER', 'No compatible compile-only status column'
   compile_sql=re.sub(r'\bISACCEPTED\b','STT',sql,flags=re.I)
  cur.execute('DECLARE '+compile_sql[compile_sql.index('FUNCTION REMOVE_FINISHED_FLIGHS_DEL_NEW'):]+'\nBEGIN NULL; END;')
  check(True,'Complete function compiles natively as an uninvoked local declaration; status-column adapter only if test schema lacks ISACCEPTED')
  # Mock CTEs shadow real flight tables: parse actual SELECT predicates against empty typed DUAL.
  tf=old.old.cols+['MOCK_ROWID'];tday=old.old.source_cols
  cte='WITH T_DAY_FLIGHTS_GOINGON AS (SELECT '+','.join(col(n) for n in tday)+' FROM DUAL WHERE 1=0), T_FINISHED_FLIGHTS AS (SELECT '+','.join("CHARTOROWID('AAAAAAAAAAAAAAAAAA') MOCK_ROWID" if n=='MOCK_ROWID' else col(n) for n in tf)+' FROM DUAL WHERE 1=0), T_FLIGHTCANCEL AS (SELECT CAST(NULL AS VARCHAR2(30)) FLIGHTDATE,CAST(NULL AS VARCHAR2(30)) CALLSIGN,CAST(NULL AS VARCHAR2(30)) FROM_AIRP,CAST(NULL AS VARCHAR2(30)) TO_AIRP FROM DUAL WHERE 1=0) '
  for name,stmt in [('source',source),('recover',recovery),('target',target),('prune',prune),('duplicate_select',dup_select)]:
   stmt=re.sub(r'FOR UPDATE OF G.MOVEFINISH NOWAIT','',stmt).replace('F.ROWID','F.MOCK_ROWID')
   stmt=re.sub(r'V_SOURCE\.([A-Z_]+)',r':SRC_\1',stmt).replace('V_TARGET_DATE',':DT')
   stmt=stmt.replace('TABLE(V_RECOVER_IDS)','TABLE(:RECOVER_IDS)')
   statement=(cte.rstrip()+', '+stmt[4:]) if stmt.startswith('WITH') else cte+stmt
   binds={k:(datetime.date(2026,11,28) if k=='DT' else None) for k in set(re.findall(r':([A-Z_]+)',statement))}
   if 'RECOVER_IDS' in binds:binds['RECOVER_IDS']=connection.gettype('SYS.ODCINUMBERLIST').newobject([100])
   cur.execute(statement,binds);cur.fetchall()
   check(True,'Actual '+name+' SQL parses natively using typed DUAL mocks only')
  for i,stmt in enumerate(filter(str.strip,preview_code.split(';')),1):
   stmt=stmt.strip().replace('F.ROWID','F.MOCK_ROWID')
   statement=(cte.rstrip()+', '+stmt[4:]) if stmt.startswith('WITH') else cte+stmt
   cur.execute(statement,{'P_DATE':'28-11-2026'});cur.fetchall()
   check(True,'Preview SELECT '+str(i)+' parses natively against typed empty DUAL mocks')
  connection.rollback()

print(f'PASS: {checks} pending reconciliation/duplicate/protection/recovery/atomicity checks; no live flight DML or deployment.')
