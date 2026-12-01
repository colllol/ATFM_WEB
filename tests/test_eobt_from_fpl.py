"""Offline FPL parsing/SQL scope tests; no live DML."""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261121_HVN10_update_EOBT_from_FPL.sql').read_text(encoding='utf-8')
code = re.sub(r'--[^\n]*', '', sql).upper()
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


def extract(text, callsign='HVN10', dep='LFPG', arr='VVTS', dof='261120'):
    starts = list(re.finditer(r'\(\s*FPL-', text or '', re.I))
    if len(starts) != 1:
        return None
    parts = text[starts[0].start():].split('-')
    if len(parts) < 9 or parts[1].strip().upper() != callsign:
        return None
    date = re.search(r'DOF/(\d{6})([^0-9]|$)', text, re.I)
    if not date or date[1] != dof or not re.match(r'^\s*' + arr + r'[0-9]{2}[0-5][0-9](\s|$)', parts[7], re.I):
        return None
    time = re.fullmatch(r'\s*' + dep + r'(([01][0-9]|2[0-3])[0-5][0-9])\s*', parts[5], re.I)
    return time[1] if time else None


sample = '(FPL-HVN10-IS\n-A359/H-SDE1FGHIJ1J2J3J4J5P1P2RUWXYZ/LB1D1\n-LFPG1035\n-N0485F330 BUBLI7A BUBLI DCT\n-VVTS1114 VVPQ\n-PBN/A1 DOF/261120 REG/VNA892)'
check(extract(sample) == '1035', 'Sample HVN10 departure EOBT, not destination EET=1114')
check('20' + extract(sample) == '201035', 'Displayed EOBTDATE DDHHMM')
check(extract('AFTN HEADER\n' + sample) == '1035', 'Transport envelope does not shift FPL field positions')
check(extract(sample.lower()) == '1035', 'Case-insensitive FPL')
check(extract(sample.replace('\n', '\r\n')) == '1035', 'CRLF newlines accepted')
for value in ['0000', '0005', '0500', '2359']:
    check(extract(sample.replace('LFPG1035', 'LFPG' + value)) == value, 'Leading zeros/time boundaries: ' + value)
for value in ['2400', '1260', '9999', '935', '103500', 'ABCD']:
    check(extract(sample.replace('LFPG1035', 'LFPG' + value)) is None, 'Invalid EOBT rejected: ' + value)
for changed in [sample.replace('HVN10', 'HVN11'), sample.replace('DOF/261120', 'DOF/261119'),
                sample.replace('DOF/261120', ''), sample.replace('LFPG1035', 'VVNB1035'),
                sample.replace('VVTS1114', 'VVDN1114'), sample + sample, '']:
    check(extract(changed) is None, 'Flight/date/format mismatch cannot update')
# When departure and destination airport are identical, a malformed departure
# must not fall through to the arrival field and read its elapsed time as EOBT.
check(extract(sample.replace('LFPG1035', 'LFPGXXXX').replace('VVTS1114', 'LFPG1114'), arr='LFPG') is None,
      'Only FPL field 13 supplies EOBT, never arrival/route time')

check('V_APPLY_UPDATE BOOLEAN := FALSE;' in code, 'Preview is default')
check('V_TARGET_COUNT <> 1' in code, 'Exactly one physical target required for test update')
check(code.index('V_TARGET_COUNT <> 1') < code.index('UPDATE T_DAY_FLIGHTS_GOINGON'), 'No arbitrary target MIN(ID) selection')
check('SELECT DISTINCT M.TEXT' in code and 'M.LETTERNBR_PK = V_LATEST_FPL' in code, 'Latest FPL deduplicated by TEXT')
check('V_EOBT <> V_ONE_EOBT' in code and 'V_ONE_EOBT IS NULL' in code, 'Conflicting/invalid latest messages stop, no older fallback')
check('ISSELECT' not in code, 'FPL remains available after ARR/DEP becomes current')
update = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;', code, re.S)[0]
for field in ['ID = V_ROW_ID', 'FLIGHT_ID = V_FLIGHT_ID', 'FLIGHTDATE >= V_FLIGHT_DAY',
              'FLIGHTDATE <  V_FLIGHT_DAY + 1', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']:
    check(field in update, 'Target predicate retained: ' + field)
check('NVL(G.EOBT, \x27#\x27) = NVL(V_OLD_EOBT, \x27#\x27)' in update, 'Concurrent EOBT updates are not overwritten')
check('ROLLBACK TO EOBT_HVN10_BEGIN;' in code and 'COMMIT;' not in code, 'Savepoint rollback and manual commit')
print(f'PASS: {checks} FPL/EOBT format, identity, preview and update-scope checks; no live DML.')
