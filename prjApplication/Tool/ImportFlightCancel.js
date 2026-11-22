(function (root, factory) {
    'use strict';
    var api = factory(root);
    if (typeof module === 'object' && module.exports) module.exports = api;
    else {
        root.FlightCancelImport = api;
        if (root.document.readyState === 'loading') root.document.addEventListener('DOMContentLoaded', api.start);
        else api.start();
    }
}(typeof window !== 'undefined' ? window : globalThis, function (root) {
    'use strict';
    var MONTHS = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    var LABELS = { READY:'Hợp lệ', PENDING:'Chờ kiểm tra DB', DUPLICATE:'Bỏ qua trùng', INVALID:'Lỗi dữ liệu',
        SAVING:'Đang lưu', SAVED:'Đã lưu', ERROR:'Lỗi', NOT_SAVED:'Chưa lưu', UNKNOWN:'Chưa xác định', BUSY:'DB đang bận' };
    function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]; }); }
    function pad(n) { return String(n).padStart(2, '0'); }
    function text(v) { return String(v == null ? '' : v).trim(); }
    function code(v) { return text(v).toUpperCase().replace(/\s/g, ''); }
    function bytes(v) { return new TextEncoder().encode(String(v)).length; }
    function parseDate(value, allowIso) {
        var s = text(value).replace(/^'/, '').replace(/[–—]/g, '-'), m, d, mo, y;
        if ((m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(s))) { d=+m[1]; mo=+m[2]; y=+m[3]; }
        else if ((m = /^(\d{1,2})-([A-Za-z]{3})-(\d{2}|\d{4})$/.exec(s))) {
            d=+m[1]; mo=MONTHS.map(function (v) { return v.toUpperCase(); }).indexOf(m[2].toUpperCase())+1;
            y=+m[3]; if (m[3].length===2) y += y<50 ? 2000 : 1900;
        } else if (allowIso && (m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s))) { y=+m[1]; mo=+m[2]; d=+m[3]; }
        else throw new Error('Ngày phải là D/M/YYYY hoặc DD-Mon-YY, ví dụ 11/7/2026, 11-Jul-26.');
        var dt = new Date(Date.UTC(y, mo-1, d));
        if (y<1950 || y>2049 || dt.getUTCFullYear()!==y || dt.getUTCMonth()!==mo-1 || dt.getUTCDate()!==d)
            throw new Error('Ngày không hợp lệ hoặc ngoài 1950–2049 (tránh mơ hồ năm hai chữ số).');
        return { iso:y+'-'+pad(mo)+'-'+pad(d), canonical:pad(d)+'-'+MONTHS[mo-1]+'-'+pad(y%100) };
    }
    function parseTime(value, optional) {
        var s=text(value).replace(/^'/,''), m;
        if (!s && optional) return '';
        if (/^\d{3,4}$/.test(s)) s=s.padStart(4,'0');
        else if ((m=/^(\d{1,2}):(\d{2})(?::00)?$/.exec(s))) s=pad(+m[1])+m[2];
        else throw new Error('Giờ phải là HHMM/H:MM, ví dụ 0800, 800, 08:00; ô tùy chọn được để trống.');
        if (+s.slice(0,2)>23 || +s.slice(2)>59) throw new Error('Giờ phải trong 0000–2359; không dùng 2400.');
        return s;
    }
    // Excel TSV: keep empty cells, escaped quotes and tabs/newlines inside quoted REMARK.
    function parseTsv(input) {
        var s=String(input||'').replace(/^\uFEFF/,''), records=[], cells=[], field='', quoted=false, closed=false, line=1, start=1, error='';
        function finishField() { cells.push(field); field=''; closed=false; }
        function finishRow() { finishField(); if (cells.some(function (v) { return text(v)!==''; }) || error) records.push({line:start,cells:cells,error:error}); cells=[]; error=''; }
        for (var i=0;i<s.length;i++) {
            var c=s[i];
            if (quoted) {
                if (c==='"') { if (s[i+1]==='"') { field+='"'; i++; } else { quoted=false; closed=true; } }
                else if (c==='\r' || c==='\n') { if (c==='\r' && s[i+1]==='\n') i++; field+='\n'; line++; }
                else field+=c;
            } else if (c==='\t') finishField();
            else if (c==='\r' || c==='\n') { if(c==='\r' && s[i+1]==='\n') i++; finishRow(); line++; start=line; }
            else if (c==='"' && field==='' && !closed) quoted=true;
            else { if (closed) error='Có ký tự sau dấu nháy đóng; kiểm tra lại vùng Excel được sao chép.'; field+=c; }
        }
        if (quoted) error='Thiếu dấu nháy đóng trong dữ liệu dán.';
        if (field!=='' || cells.length || error) finishRow();
        return records;
    }
    function headerKey(v) { return code(v).normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/Đ/g,'D').replace(/[^A-Z0-9]/g,''); }
    var HEADER_COLUMNS = [['STT','NO'],['FLIGHTDATE','DATE','NGAYBAY'],['CALLSIGN','FLIGHTNBR','SOHIEUCHUYENBAY'],
        ['FROM','FROMAIRP','SANBAYDI'],['TO','TOAIRP','SANBAYDEN'],['ETD','GIOCATCANH']];
    var REMARK_HEADERS = ['REMARK','GHICHU'];
    function isHeader(cells) {
        var k=cells.map(headerKey);
        return HEADER_COLUMNS[1].indexOf(k[1])>=0 && HEADER_COLUMNS[2].indexOf(k[2])>=0 && HEADER_COLUMNS[3].indexOf(k[3])>=0;
    }
    function key(d) { return [d.FLIGHTDATE,d.CALLSIGN,d.FROM_AIRP,d.TO_AIRP].join('|'); }
    function contentKey(d) { return [d.ETD,d.ETD_PERM,d.REMARK,d.OPER_ID].join('\u0001'); }
    function deduplicate(rows) {
        var seen={};
        rows.forEach(function (r) {
            if (['READY','DUPLICATE'].indexOf(r.status)<0) return;
            var k=key(r.data), previous=seen[k];
            if (!previous) { seen[k]=r; return; }
            if (contentKey(previous.data)!==contentKey(r.data)) {
                r.status='INVALID'; r.message='Cùng chuyến với dòng '+previous.line+' nhưng khác giờ/nội dung/OPER. Chọn bản đúng trước khi lưu.';
            } else { r.status='DUPLICATE'; r.message='Trùng dòng '+previous.line+' trong dữ liệu dán; không lưu lại.'; }
        });
        return rows;
    }
    function parseInput(raw, oper) {
        if (String(raw||'').length>1000000) return {rows:[],errors:['Dữ liệu quá lớn; tối đa 1.000.000 ký tự.']};
        var errors=[], records=parseTsv(raw), rows=[], op=code(oper), headerSeen=false, headerHasEtdPerm=false;
        if (!/^[A-Z0-9]{2,20}$/.test(op)) errors.push('Chọn mã OPER hợp lệ (2–20 ký tự chữ/số).');
        records.forEach(function (r, index) {
            var c=r.cells.slice(), faults=[], data={ROW_NO:r.line,FLIGHTDATE:'',CALLSIGN:'',FROM_AIRP:'',TO_AIRP:'',ETD:'',ETD_PERM:'',REMARK:'',OPER_ID:op}, label='';
            while(c.length>8 && text(c[c.length-1])==='') c.pop();
            if (index===0 && isHeader(c)) {
                headerSeen=true;
                var h=c.map(headerKey);
                headerHasEtdPerm=h[6]==='ETDPERM';
                var validHeader=c.length>=6 && c.length<=8 && HEADER_COLUMNS.every(function(a,i){return a.indexOf(h[i])>=0;})
                    && (c.length===6 || (c.length===7 && (headerHasEtdPerm || REMARK_HEADERS.indexOf(h[6])>=0))
                        || (c.length===8 && headerHasEtdPerm && REMARK_HEADERS.indexOf(h[7])>=0));
                if(r.error || !validHeader) errors.push('Tiêu đề cần đúng thứ tự STT, FLIGHTDATE, CALLSIGN, FROM_AIRP, TO_AIRP, ETD, REMARK (7 cột), hoặc thêm ETD_PERM trước REMARK (8 cột).');
                return;
            }
            if (!/^[A-Z0-9]{2,20}$/.test(op)) faults.push('OPER không hợp lệ.');
            if (r.error) faults.push(r.error);
            if (isHeader(c)) faults.push('Dòng tiêu đề chỉ được đặt đầu danh sách.');
            if (c.length<6 || c.length>8) faults.push('Cần 6–8 cột TAB, kể cả cột STT và các ô trống.');
            if (text(c[0]) && !/^\d+$/.test(text(c[0]))) faults.push('STT phải là số hoặc ô trống.');
            try { var date=parseDate(c[1],false); data.FLIGHTDATE=date.iso; label=date.canonical; } catch(e) { faults.push('FLIGHTDATE: '+e.message); }
            data.CALLSIGN=code(c[2]).replace(/-/g,''); data.FROM_AIRP=code(c[3]); data.TO_AIRP=code(c[4]);
            if (!/^[A-Z0-9]{2,15}$/.test(data.CALLSIGN)) faults.push('CALLSIGN cần 2–15 ký tự chữ/số.');
            if (!/^[A-Z]{3,4}$/.test(data.FROM_AIRP)) faults.push('FROM_AIRP cần IATA 3 ký tự hoặc ICAO 4 ký tự.');
            if (!/^[A-Z]{3,4}$/.test(data.TO_AIRP)) faults.push('TO_AIRP cần IATA 3 ký tự hoặc ICAO 4 ký tự.');
            try { data.ETD=parseTime(c[5],false); } catch(e) { faults.push('ETD: '+e.message); }
            // 7 cột mặc định: cột G là REMARK, không đoán theo nội dung (kể cả "0900").
            // Header có ETD_PERM giữ cách đọc cũ cho dòng thiếu riêng REMARK cuối.
            var remarkOnly=c.length===7 && !headerHasEtdPerm;
            if(!remarkOnly){try { data.ETD_PERM=parseTime(c[6],true); } catch(e) { faults.push('ETD_PERM: '+e.message+' Mẫu 8 cột: cột 7 là ETD_PERM, cột 8 là REMARK.'); }}
            data.REMARK=text(c[remarkOnly?6:7]).normalize('NFC');
            if (bytes(data.REMARK)>500) faults.push('REMARK vượt 500 byte UTF-8.');
            rows.push({line:r.line,data:data,dateLabel:label,rawDate:text(c[1]),status:faults.length?'INVALID':'READY',message:faults.join(' ')});
        });
        if (!rows.length) errors.push(headerSeen?'Chỉ có tiêu đề, chưa có dòng dữ liệu.':'Chưa nhập dữ liệu.');
        if (rows.length>1000) errors.push('Tối đa 1.000 dòng mỗi lần.');
        deduplicate(rows);
        return {rows:rows,errors:errors};
    }
    function chunkRows(rows) {
        var groups=[], current=[];
        rows.forEach(function (r) {
            if (bytes(JSON.stringify([r.data]))>3500) throw new Error('Dòng '+r.line+' vượt kích thước gửi API.');
            if (current.length && (current.length>=10 || bytes(JSON.stringify(current.concat([r]).map(function (v) { return v.data; })))>3500)) { groups.push(current); current=[]; }
            current.push(r);
        });
        if(current.length)groups.push(current);
        return groups;
    }
    function readResults(response, group, mode) {
        if (!response || ['00','0'].indexOf(String(response.Code))<0 || !Array.isArray(response.ListValue)) throw new Error(response&&response.Message||'API không trả kết quả từng dòng.');
        var result=response.ListValue;
        if (result.length===1 && Number(result[0].ROW_NO)===0) throw new Error(result[0].MESSAGE||'Procedure từ chối yêu cầu.');
        if (result.length!==group.length) throw new Error('API thiếu/thừa dòng kết quả. Không tự gửi lại lệnh lưu.');
        var expected={}, seen={}; group.forEach(function (r) { expected[r.line]=r; });
        result.forEach(function (r) {
            var n=Number(r.ROW_NO), row=expected[n], allowed=mode==='IMPORT'?['SAVED','DUPLICATE','ERROR','NOT_SAVED','INVALID','BUSY']:['READY','DUPLICATE','INVALID','ERROR','NOT_SAVED','BUSY'];
            if (!row || seen[n] || allowed.indexOf(r.STATUS)<0) throw new Error('Kết quả API không khớp số dòng/trạng thái.');
            seen[n]=true;
            if (['READY','DUPLICATE','SAVED'].indexOf(r.STATUS)>=0) {
                var d=parseDate(r.FLIGHTDATE_ISO,true);
                if (d.iso!==row.data.FLIGHTDATE || r.FLIGHTDATE!==d.canonical || r.CALLSIGN!==row.data.CALLSIGN || r.OPER_ID!==row.data.OPER_ID || r.ETD!==row.data.ETD || (r.ETD_PERM||'')!==row.data.ETD_PERM || (r.REMARK||'')!==row.data.REMARK || !/^[A-Z]{4}$/.test(r.FROM_AIRP||'') || !/^[A-Z]{4}$/.test(r.TO_AIRP||'')) throw new Error('API trả thông tin chuyến bay khác dữ liệu gửi.');
                if (r.STATUS==='SAVED' && !/^[1-9]\d*$/.test(String(r.ID||''))) throw new Error('Thiếu ID của chuyến đã lưu.');
            }
        });
        return result;
    }
    function mergeResults(group, result) {
        var by={};group.forEach(function(r){by[r.line]=r;});
        result.forEach(function (r) {
            var row=by[Number(r.ROW_NO)]; row.status=r.STATUS;row.message=r.MESSAGE||'';row.id=r.ID;
            if (['READY','DUPLICATE','SAVED'].indexOf(r.STATUS)>=0) { row.dateLabel=r.FLIGHTDATE;row.data.FROM_AIRP=r.FROM_AIRP;row.data.TO_AIRP=r.TO_AIRP; }
        });
    }
    function style(doc) {
        if(doc.getElementById('fciStyles'))return;
        var s=doc.createElement('style');s.id='fciStyles';
        s.textContent='.fci{font-family:Arial,sans-serif;color:#244b6b}.fci *{box-sizing:border-box}.fci h2{font-size:24px}.fci h3{font-size:17px;margin:0 0 12px}.fci-card{border:1px solid #d8e7f3;border-radius:10px;padding:16px;background:#fff;margin:15px 0}.fci label{display:block;font-weight:600;margin:10px 0 5px}.fci input,.fci textarea{border:1px solid #c6d9e8;border-radius:5px;padding:8px;color:#244b6b;background:#fff}.fci #txtOper{display:inline-block;width:220px;max-width:100%;text-transform:uppercase}.fci textarea{display:block;width:100%;min-height:180px;font:13px Consolas,monospace;white-space:pre;overflow:auto;text-transform:none}.fci small{color:#718397;margin-left:10px}.fci-help{font-size:12px;line-height:1.8;color:#60778b;margin:10px 0}.fci-actions{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin:10px 0}.fci-actions label{margin:0}.fci button{cursor:pointer}.fci button:disabled{opacity:.5;cursor:default}.fci-scroll{overflow:auto;max-height:450px}.fci-table{border-collapse:collapse;width:100%;min-width:1000px;font-size:12px}.fci-table th{position:sticky;top:0;background:#eaf3fa;padding:9px 10px;text-align:left;white-space:nowrap;z-index:1}.fci-table td{padding:8px 10px;border-top:1px solid #e3edf4;vertical-align:top}.fci-table td:nth-child(8),.fci-table td:last-child{white-space:pre-wrap;min-width:160px;max-width:350px;overflow-wrap:anywhere}.fci-table tr[data-status=INVALID],.fci-table tr[data-status=ERROR]{background:#fff0f0}.fci-table tr[data-status=DUPLICATE]{background:#fff9e9}.fci-table tr[data-status=SAVED]{background:#eafff6}.fci-table tr[data-status=UNKNOWN],.fci-table tr[data-status=BUSY]{background:#fff1df}.fci-message{padding:12px 15px;border-radius:7px;background:#eaf5ff;line-height:1.7;white-space:pre-wrap}.fci-message.error{background:#fff0f0;color:#a43a3a}.fci-message.success{background:#eafff6;color:#168265}.fci-summary{margin:10px 0;line-height:1.8;font-size:13px}.fci .fci-date-button,.fci .fci-page-button{border:1px solid #c6d9e8;border-radius:4px;background:#f6fbff;padding:5px 10px;color:#244b6b}.fci [hidden]{display:none!important}@media(max-width:600px){.fci-card{padding:12px}.fci #txtOper{width:100%}.fci h2{font-size:21px}}';
        doc.head.appendChild(s);
    }
    function mount(host) {
        var doc=host.ownerDocument;style(doc);
        var rows=[],busy=false,prepared=false,snapshot='',listGeneration=0,listPage=0,priorDisabled=new WeakMap();
        function el(id){return host.querySelector('#'+id);}
        function message(s,type){el('fciMessage').className='fci-message '+(type||'');el('fciMessage').textContent=s;}
        function signature(){return el('txtOper').value+'\u0000'+el('txtViaText').value;}
        function hasErrors(){return rows.some(function(r){return ['INVALID','ERROR','BUSY','UNKNOWN'].indexOf(r.status)>=0;});}
        function setBusy(v){busy=v;Array.prototype.forEach.call(host.querySelectorAll('input,textarea,button'),function(n){if(v){priorDisabled.set(n,n.disabled);n.disabled=true;}else if(priorDisabled.has(n)){n.disabled=priorDisabled.get(n);priorDisabled.delete(n);}});el('btnImport').disabled=v||!prepared||!rows.some(function(r){return r.status==='READY';});}
        function invalidateList(){listGeneration++;el('fciCancelRows').innerHTML='';el('fciListPager').innerHTML='';el('fciListMessage').textContent='Bấm Tải danh sách hủy để xem ngày/OPER đang chọn.';}
        function request(mode,group,day,op,page){
            return new Promise(function(resolve,reject){
                var base=root.reportApiBase,$=root.jQuery;
                if(!base||!$||!$.ajax){reject(new Error('Thiếu địa chỉ API hoặc thư viện kết nối.'));return;}
                var _urlPath='api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ImportFlightCancelSafe';
                $.ajax({method:'PUT',url:base.replace(/\/?$/,'/')+_urlPath,contentType:'application/json; charset=utf-8',dataType:'json',timeout:30000,
                    data:JSON.stringify({P_MODE:mode,P_ROWS_JSON:JSON.stringify((group||[]).map(function(r){return r.data;})),P_OPER:code(op||''),P_DATE:day||'',P_PAGE_INDEX:page||0,P_PAGE_SIZE:100,P_USER:host.getAttribute('data-user')||''})
                }).done(resolve).fail(function(_,status){reject(new Error(status==='timeout'?'API quá thời gian chờ.':'Không kết nối được API ImportFlightCancelSafe.'));});
            });
        }
        function cells(r){var d=r.data;return '<td>'+r.line+'</td><td>'+esc(r.dateLabel||r.rawDate)+'</td><td>'+esc(d.CALLSIGN)+'</td><td>'+esc(d.FROM_AIRP)+'</td><td>'+esc(d.TO_AIRP)+'</td><td>'+esc(d.ETD)+'</td><td>'+esc(d.ETD_PERM)+'</td><td>'+esc(d.REMARK)+'</td><td>'+esc(LABELS[r.status]||r.status)+'</td><td>'+esc(r.message)+(r.id?' · ID '+esc(r.id):'')+'</td>';}
        function renderRows(){el('fciPreviewRows').innerHTML=rows.map(function(r){return '<tr id="fciRow'+r.line+'" data-status="'+r.status+'">'+cells(r)+'</tr>';}).join('');summary();}
        function update(group){group.forEach(function(r){var node=el('fciRow'+r.line);if(node){node.setAttribute('data-status',r.status);node.innerHTML=cells(r);}});summary();}
        function summary(){var counts={};rows.forEach(function(r){counts[r.status]=(counts[r.status]||0)+1;});el('fciSummary').className='fci-summary';el('fciSummary').textContent='Tổng '+rows.length+' dòng · '+Object.keys(counts).map(function(k){return (LABELS[k]||k)+': '+counts[k];}).join(' · ');}
        function batchDates(){var ds={};rows.forEach(function(r){if(r.data.FLIGHTDATE)ds[r.data.FLIGHTDATE]=true;});var dates=Object.keys(ds).sort();el('fciBatchDates').innerHTML=dates.map(function(d){return '<button type="button" class="fci-date-button" data-date="'+d+'">'+esc(parseDate(d,true).canonical)+'</button>';}).join('');Array.prototype.forEach.call(el('fciBatchDates').querySelectorAll('button'),function(b){b.onclick=function(){if(busy)return;el('fciListDate').value=this.getAttribute('data-date');loadList(0);};});return dates;}
        async function preview(){
            if(busy)return;prepared=false;invalidateList();
            var result=parseInput(el('txtViaText').value,el('txtOper').value);rows=result.rows;renderRows();batchDates();snapshot=signature();
            if(result.errors.length||hasErrors()){message(result.errors.concat(['Chưa lưu dòng nào. Sửa các dòng lỗi rồi kiểm tra lại.']).join('\n'),'error');setBusy(false);return;}
            setBusy(true);rows.forEach(function(r){r.status='PENDING';r.message='Chưa gửi lệnh lưu.';});update(rows);
            try{
                var groups=chunkRows(rows);
                for(var i=0;i<groups.length;i++){
                    message('Đang kiểm tra database: nhóm '+(i+1)+'/'+groups.length+'. Chưa lưu dữ liệu.');
                    var response=await request('VALIDATE',groups[i],'',code(el('txtOper').value),0);
                    mergeResults(groups[i],readResults(response,groups[i],'VALIDATE'));update(groups[i]);
                }
                deduplicate(rows);update(rows);
                prepared=!hasErrors()&&signature()===snapshot;
                message(prepared?'Đã kiểm tra toàn bộ. Dòng trùng sẽ bỏ qua; bấm Import để lưu các dòng hợp lệ.':'Chưa lưu dòng nào. Có lỗi kiểm tra; sửa dữ liệu rồi kiểm tra lại.',prepared?'success':'error');
            }catch(e){rows.forEach(function(r){if(r.status==='PENDING'){r.status='ERROR';r.message=e.message;}});update(rows);message('Chưa gửi lệnh lưu. '+e.message,'error');}
            finally{setBusy(false);}
            if(prepared){var dates=batchDates();if(dates.length){el('fciListDate').value=dates[0];loadList(0);}}
        }
        async function save(){
            if(busy||!prepared)return;
            if(signature()!==snapshot){prepared=false;setBusy(false);message('Dữ liệu đã thay đổi; cần kiểm tra lại trước khi lưu.','error');return;}
            var pending=rows.filter(function(r){return r.status==='READY';});if(!pending.length)return;
            var groups;
            try{groups=chunkRows(pending);}catch(e){prepared=false;setBusy(false);message(e.message,'error');return;}
            prepared=false;invalidateList();setBusy(true);
            var stop=false;
            for(var i=0;i<groups.length;i++){
                var group=groups[i];group.forEach(function(r){r.status='SAVING';r.message='Đang chờ xác nhận từ database.';});update(group);
                message('Đang lưu nhóm '+(i+1)+'/'+groups.length+'. Không đóng trang trong lúc xử lý.');
                try{
                    var response=await request('IMPORT',group,'',code(el('txtOper').value),0), results=readResults(response,group,'IMPORT');
                    mergeResults(group,results);update(group);
                    if(group.some(function(r){return ['SAVED','DUPLICATE'].indexOf(r.status)<0;}))stop=true;
                }catch(e){group.forEach(function(r){r.status='UNKNOWN';r.message=e.message+' Chưa xác định đã commit hay chưa; không tự gửi lại. Kiểm tra danh sách DB trước khi thử lại.';});update(group);stop=true;}
                if(stop){pending.forEach(function(r){if(r.status==='READY'){r.status='NOT_SAVED';r.message='Chưa gửi do nhóm trước gặp lỗi.';}});update(pending);break;}
            }
            setBusy(false);message(stop?'Đã dừng import. Kết quả từng dòng ở dưới; nhóm đã lưu trước đó được giữ nguyên. Không coi dòng chưa xác định là thất bại chắc chắn.':'Đã xử lý xong. Chỉ các dòng “Đã lưu” được xác nhận thêm mới; dòng trùng không ghi đè.',stop?'error':'success');
            var dates=batchDates();if(dates.length){el('fciListDate').value=dates[0];loadList(0);}
        }
        async function loadList(page){
            if(busy)return;
            var date,op=code(el('txtOper').value),generation=++listGeneration,requestedPage=Math.max(0,page||0);
            try{date=parseDate(el('fciListDate').value,true);if(!/^[A-Z0-9]{2,20}$/.test(op))throw new Error('Chọn OPER trước khi tải danh sách.');}
            catch(e){el('fciListMessage').textContent=e.message;return;}
            el('fciCancelRows').innerHTML='';el('fciListPager').innerHTML='';el('fciListMessage').textContent='Đang tải T_FLIGHTCANCEL · '+date.canonical+' · '+op;
            try{
                var response=await request('LIST',[],date.iso,op,requestedPage);if(generation!==listGeneration)return;
                if(!response||['00','0'].indexOf(String(response.Code))<0||!Array.isArray(response.ListValue))throw new Error(response&&response.Message||'Không tải được danh sách hủy.');
                var list=response.ListValue,total=list.length?Number(list[0].TOTAL_ROWS):0;
                if(list.length&&Number(list[0].ROW_NO)===0)throw new Error(list[0].MESSAGE||'Không tải được danh sách.');
                if(!list.length && requestedPage>0){loadList(0);return;}
                if(list.length>100||!Number.isSafeInteger(total)||total<requestedPage*100+list.length)throw new Error('Phân trang danh sách không hợp lệ.');
                list.forEach(function(r){if(r.STATUS!=='EXISTING'||r.FLIGHTDATE_ISO!==date.iso||code(r.OPER_ID)!==op||Number(r.TOTAL_ROWS)!==total)throw new Error('Danh sách trả về khác ngày/OPER đã chọn.');});
                listPage=requestedPage;
                el('fciCancelRows').innerHTML=list.map(function(r){return '<tr><td>'+esc(r.ROW_NO)+'</td><td>'+esc(r.ID)+'</td><td title="Ngày lưu gốc: '+esc(r.RAW_FLIGHTDATE)+'">'+esc(r.FLIGHTDATE)+'</td><td>'+esc(r.OPER_ID)+'</td><td>'+esc(r.CALLSIGN)+'</td><td>'+esc(r.FROM_AIRP)+'</td><td>'+esc(r.TO_AIRP)+'</td><td>'+esc(r.ETD)+'</td><td>'+esc(r.ETD_PERM)+'</td><td>'+esc(r.REMARK)+'</td></tr>';}).join('');
                el('fciListMessage').textContent=date.canonical+' · '+op+' · Tổng '+total+' bản ghi'+(!list.length?' · Không có dữ liệu.':'');
                el('fciListPager').innerHTML='<button type="button" class="fci-page-button" id="fciPrev"'+(!listPage?' disabled':'')+'>Trước</button><span>Trang '+(listPage+1)+'</span><button type="button" class="fci-page-button" id="fciNext"'+(listPage*100+list.length>=total?' disabled':'')+'>Sau</button>';
                el('fciPrev').onclick=function(){loadList(listPage-1);};el('fciNext').onclick=function(){loadList(listPage+1);};
            }catch(e){if(generation===listGeneration){el('fciCancelRows').innerHTML='';el('fciListMessage').textContent='Không tải được danh sách hủy: '+e.message;}}
        }
        function dirty(){if(busy)return;prepared=false;el('btnImport').disabled=true;message('Dữ liệu đã thay đổi. Bấm Kiểm tra dữ liệu trước khi lưu.');}
        el('btnPreview').onclick=preview;el('btnImport').onclick=save;el('btnReloadCancel').onclick=function(){loadList(0);};
        el('txtOper').addEventListener('input',dirty);el('txtViaText').addEventListener('input',dirty);
        el('txtOper').addEventListener('input',invalidateList);
        el('fciListDate').addEventListener('change',function(){invalidateList();loadList(0);});
        el('fciListDate').value=new Date().toISOString().slice(0,10);
        host.addEventListener('keydown',function(e){if(e.key==='Enter'&&e.target.tagName==='INPUT'){e.preventDefault();if(e.target.id==='fciListDate')loadList(0);}});
        request('LOOKUPS',[],'','',0).then(function(r){if(!r||String(r.Code)!=='00'||!Array.isArray(r.ListValue))throw new Error('Chưa tải được danh mục OPER.');el('fciOperators').innerHTML=r.ListValue.filter(function(x){return /^[A-Z0-9]{2,20}$/.test(x.OPER_ID||'');}).map(function(x){return '<option value="'+esc(x.OPER_ID)+'"></option>';}).join('');el('fciLookupNote').textContent='OPER được kiểm tra lại tại database trước khi lưu.';}).catch(function(e){el('fciLookupNote').textContent=e.message+' Có thể nhập mã trực tiếp rồi kiểm tra.';});
        renderRows();message('Bước 1: chọn OPER, dán dữ liệu và bấm Kiểm tra dữ liệu. Chưa có lệnh lưu nào được gửi.');
        return {preview:preview,save:save,loadList:loadList,getRows:function(){return rows;}};
    }
    function start(){var host=root.document.getElementById('flightCancelImport');if(host)mount(host);}
    return {parseDate:parseDate,parseTime:parseTime,parseTsv:parseTsv,parseInput:parseInput,deduplicate:deduplicate,chunkRows:chunkRows,readResults:readResults,mergeResults:mergeResults,bytes:bytes,mount:mount,start:start};
}));
