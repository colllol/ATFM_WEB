(function(root,factory){
    'use strict';var api=factory(root);
    if(typeof module==='object'&&module.exports)module.exports=api;
    else{root.CancelFlightList=api;if(root.document.readyState==='loading')root.document.addEventListener('DOMContentLoaded',api.start);else api.start();}
}(typeof window!=='undefined'?window:globalThis,function(root){
    'use strict';
    var MONTHS=['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'],SIZE=100;
    function text(v){return String(v==null?'':v).trim();}
    function code(v){return text(v).toUpperCase().replace(/\s/g,'');}
    function callsign(v){return code(v).replace(/-/g,'');}
    function esc(v){return text(v).replace(/[&<>"']/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c];});}
    function pad(n){return String(n).padStart(2,'0');}
    function date(value){
        var s=text(value),m,d,mo,y;
        if((m=/^(\d{1,2})[\/-](\d{1,2})[\/-](\d{4})$/.exec(s))){d=+m[1];mo=+m[2];y=+m[3];}
        else if((m=/^(\d{1,2})-([A-Za-z]{3})-(\d{2}|\d{4})$/.exec(s))){d=+m[1];mo=MONTHS.indexOf(m[2].toUpperCase())+1;y=+m[3];if(m[3].length===2)y+=y<50?2000:1900;}
        else throw new Error('Ngày cần dạng DD/MM/YYYY, ví dụ 02/11/2026.');
        var dt=new Date(Date.UTC(y,mo-1,d));
        if(y<1950||y>2049||dt.getUTCFullYear()!==y||dt.getUTCMonth()!==mo-1||dt.getUTCDate()!==d)throw new Error('Ngày không hợp lệ (1950–2049).');
        return {iso:y+'-'+pad(mo)+'-'+pad(d),display:pad(d)+'/'+pad(mo)+'/'+y};
    }
    function query(values){
        var day=date(values.day),oper=code(values.oper),call=callsign(values.callsign);
        if(!/^[A-Z0-9]{0,20}$/.test(oper))throw new Error('OPER chỉ gồm chữ/số, tối đa 20 ký tự.');
        if(!/^[A-Z0-9]{0,20}$/.test(call))throw new Error('CALLSIGN chỉ gồm chữ/số, tối đa 20 ký tự.');
        return {day:day.display,iso:day.iso,oper:oper,callsign:call};
    }
    function id(value){
        if(typeof value==='number'&&!Number.isSafeInteger(value))return '';
        var s=text(value);return /^[1-9]\d{0,37}$/.test(s)?s:'';
    }
    function read(response,q){
        if(!response||['00','0'].indexOf(String(response.Code))<0||!Array.isArray(response.ListValue))throw new Error(response&&response.Message||'API không trả danh sách chuyến bay hủy.');
        return response.ListValue.map(function(r){
            if(!r||date(r.FLIGHTDATE).iso!==q.iso||code(r.OPER_ID).indexOf(q.oper)<0)throw new Error('API trả danh sách khác ngày/OPER đã chọn.');
            return {ID:id(r.ID),OPER_ID:text(r.OPER_ID),FLIGHTDATE:text(r.FLIGHTDATE),CALLSIGN:text(r.CALLSIGN),
                FROM_AIRP:text(r.FROM_AIRP),TO_AIRP:text(r.TO_AIRP),ETD:text(r.ETD)};
        });
    }
    function filter(rows,value){var v=callsign(value);return rows.filter(function(r){return callsign(r.CALLSIGN).indexOf(v)>=0;});}
    function signature(q){return [q.iso,q.oper,q.callsign].join('|');}
    function mount(host){
        var doc=host.ownerDocument,oper=doc.getElementById(host.getAttribute('data-oper')),day=doc.getElementById(host.getAttribute('data-date')),
            button=doc.getElementById(host.getAttribute('data-search')),call=doc.getElementById('txtCancelCallsign'),
            message=doc.getElementById('cancelListMessage'),results=doc.getElementById('cancelListResults'),pager=doc.getElementById('cancelListPager');
        if(!oper||!day||!button||!call)throw new Error('Thiếu ô tìm kiếm ListCancel.');
        var rows=[],matched=[],page=0,snapshot=null,generation=0,pending=null,reading=false,deleting=false,flash='',flashKind='';
        var css=doc.createElement('style');css.textContent='#cancelListApp #cancelListLegacy{display:none!important}#cancelListMessage{padding:10px 0;white-space:pre-wrap}#cancelListMessage.error{color:#b52f2f}#cancelListMessage.success{color:#16815e}#cancelListResults{overflow:auto;max-height:65vh}#cancelListResults table{border-collapse:collapse;width:100%;min-width:720px}#cancelListResults th{position:sticky;top:0;background:#e8f3fb;padding:9px;z-index:1}#cancelListResults td{border:1px solid #ddd;padding:8px}#cancelListResults tr:nth-child(even){background:#f6fbff}#cancelListResults td:first-child,#cancelListResults td:last-child{text-align:center}#cancelListResults td:last-child{width:50px}#cancelListPager{display:flex;align-items:center;gap:8px;margin:10px 0}';doc.head.appendChild(css);
        function current(){return query({day:day.value,oper:oper.value,callsign:call.value});}
        function say(s,kind){message.className=kind||'';message.textContent=s;}
        function lock(){oper.disabled=day.disabled=call.disabled=deleting;button.setAttribute('aria-disabled',String(deleting||reading));button.style.pointerEvents=deleting||reading?'none':'';}
        function abort(){generation++;if(pending&&pending.abort)pending.abort();pending=null;reading=false;lock();}
        function ajax(action,payload){
            var $=root.jQuery,base=root.reportApiBase;
            if(!$||!$.ajax||!base)throw new Error('Thiếu địa chỉ API hoặc thư viện kết nối.');
            var path=action==='READ'?'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=SP_VIEWFLIGHTCANCEL':
                'api/ApiExtension/ExcutePostReturnInt?packageName=A_TEST_SEARCH&storeName=DELETE_FLIGHTCANCEL';
            return $.ajax({method:action==='READ'?'PUT':'POST',url:base.replace(/\/?$/,'/')+path,
                contentType:'application/json; charset=utf-8',dataType:'json',timeout:30000,data:JSON.stringify(payload)});
        }
        function render(){
            var pages=Math.max(1,Math.ceil(matched.length/SIZE));page=Math.max(0,Math.min(page,pages-1));
            var shown=matched.slice(page*SIZE,(page+1)*SIZE);
            results.innerHTML='<table class="Grid"><thead><tr><th>STT</th><th>OPER</th><th>FLIGHTDATE</th><th>CALLSIGN</th><th>FROM_AIRP</th><th>TO_AIRP</th><th>ETD</th><th>Xóa</th></tr></thead><tbody>'+shown.map(function(r,i){
                return '<tr><td>'+(page*SIZE+i+1)+'</td><td>'+esc(r.OPER_ID)+'</td><td>'+esc(r.FLIGHTDATE)+'</td><td>'+esc(r.CALLSIGN)+'</td><td>'+esc(r.FROM_AIRP)+'</td><td>'+esc(r.TO_AIRP)+'</td><td>'+esc(r.ETD)+'</td><td>'+
                    (r.ID?'<button type="button" class="btn btn-xs btn-danger" data-delete="'+(page*SIZE+i)+'" aria-label="Xóa chuyến bay" title="Xóa chuyến bay" style="padding:1px 5px"><span class="glyphicon glyphicon-trash" aria-hidden="true"></span></button>':'<span title="ID không hợp lệ, không thể xóa">—</span>')+'</td></tr>';
            }).join('')+'</tbody></table>';
            pager.innerHTML=snapshot?'<button type="button" id="cancelPrev"'+(!page?' disabled':'')+'>Trước</button><span>Trang '+(page+1)+'/'+pages+'</span><button type="button" id="cancelNext"'+(page>=pages-1?' disabled':'')+'>Sau</button>':'';
            if(snapshot){doc.getElementById('cancelPrev').onclick=function(){if(deleting)return;page--;render();};doc.getElementById('cancelNext').onclick=function(){if(deleting)return;page++;render();};}
            Array.prototype.forEach.call(results.querySelectorAll('[data-delete]'),function(b){b.disabled=deleting;b.onclick=function(){remove(matched[Number(this.getAttribute('data-delete'))]);};});
        }
        function dirty(){if(deleting)return;abort();snapshot=null;rows=[];matched=[];page=0;flash='';flashKind='';render();say('Bộ lọc đã thay đổi. Bấm Search để tìm lại.');}
        function search(){
            if(deleting)return false;
            var q;try{q=current();}catch(e){abort();rows=[];matched=[];snapshot=null;render();say(e.message,'error');return false;}
            if(reading&&snapshot&&signature(snapshot)===signature(q))return false;
            abort();var token=generation;snapshot=q;rows=[];matched=[];page=0;render();reading=true;lock();say('Đang tải danh sách hủy ngày '+q.day+'...');
            try{
                // Ten tham so cu P_CALLSIGN thuc te loc OPER_ID. CALLSIGN moi loc tren TOAN BO ket qua, truoc phan trang.
                pending=ajax('READ',{P_CALLSIGN:q.oper,P_DATE:q.day});
                pending.done(function(response){if(token!==generation)return;
                    try{rows=read(response,q);matched=filter(rows,q.callsign);render();say((flash?flash+'\n':'')+'Ngày '+q.day+' · OPER '+(q.oper||'Tất cả')+' · CALLSIGN '+(q.callsign||'Tất cả')+' · Kết quả '+matched.length+'/'+rows.length+' chuyến'+(!matched.length?' · Không có dữ liệu phù hợp.':''),flashKind);flash='';flashKind='';}
                    catch(e){snapshot=null;rows=[];matched=[];render();say((flash?flash+'\n':'')+e.message,'error');}
                }).fail(function(_,status){if(token===generation&&status!=='abort'){snapshot=null;render();say((flash?flash+'\n':'')+'Không tải được danh sách hủy: '+(status==='timeout'?'API quá thời gian chờ.':'Kiểm tra kết nối/API SP_VIEWFLIGHTCANCEL.'),'error');}})
                    .always(function(){if(token===generation){pending=null;reading=false;lock();}});
            }catch(e){reading=false;lock();snapshot=null;render();say(e.message,'error');}
            return false;
        }
        function remove(row){
            if(deleting||reading||!row||!row.ID||matched.indexOf(row)<0||!snapshot)return;
            try{if(signature(current())!==signature(snapshot)){dirty();return;}}catch(e){dirty();return;}
            if(!root.confirm('Xóa chuyến '+row.CALLSIGN+' ngày '+row.FLIGHTDATE+' '+row.FROM_AIRP+' → '+row.TO_AIRP+' (ID='+row.ID+')?'))return;
            deleting=true;lock();render();say('Đang xóa '+row.CALLSIGN+'...');
            function finish(notice,kind){deleting=false;lock();render();flash=notice;flashKind=kind;search();}
            try{
                ajax('DELETE',{P_ID:row.ID}).done(function(r){
                    if(r&&['00','0'].indexOf(String(r.Code))>=0&&['0','1'].indexOf(String(r.ListValue))>=0)finish(String(r.ListValue)==='1'?'Đã xóa chuyến '+row.CALLSIGN+'.':'Chuyến bay không còn tồn tại.','success');
                    else finish('Chưa xác định kết quả xóa. '+text(r&&r.Message)+' Kiểm tra danh sách đã tải lại; không tự gửi lại lệnh xóa.','error');
                }).fail(function(){finish('Mất phản hồi khi xóa; chưa xác định đã xóa hay chưa. Đã yêu cầu tải lại danh sách, không tự gửi lại lệnh xóa.','error');});
            }catch(e){deleting=false;lock();render();say(e.message,'error');}
        }
        [oper,day,call].forEach(function(n){n.addEventListener('input',dirty);n.addEventListener('change',dirty);n.addEventListener('keydown',function(e){if(e.key==='Enter'){e.preventDefault();search();}});});
        button.addEventListener('click',function(e){e.preventDefault();search();});
        render();return {search:search,getRows:function(){return matched.slice();}};
    }
    function start(){var host=root.document.getElementById('cancelListApp');if(host){var app=mount(host);root.cancelListSearch=function(){app.search();return false;};}}
    return {date:date,query:query,id:id,read:read,filter:filter,mount:mount,start:start};
}));
