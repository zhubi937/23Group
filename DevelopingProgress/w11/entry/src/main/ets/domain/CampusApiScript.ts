// Original adapter. Requests stay inside the school's WebView session; no Cookie/password export.
export const CAMPUS_JOB_POLL: string="JSON.stringify(window.__jtCampus11 || {pending:true})";
export const CAMPUS_BROWSER_CLIENT: string=String.raw`function(args){
  var site=args[0],requestId=args[1],selected=args[2],job={pending:true,requestId:requestId};window.__jtCampus11=job;
  var origin=location.origin,host=location.hostname;
  var result={requestId:requestId,site:site,term:selected,currentTerm:'',currentWeek:0,calendarDate:'',termStart:'',person:{studentId:'',name:'',className:'',gender:'',department:''},terms:[],courses:[],assignments:[],exams:[],parts:[],diagnostics:[],authRequired:false,error:''};
  function txt(v){return v===undefined||v===null?'':String(v).trim().slice(0,12000);}
  function get(o,keys){for(var k of keys){if(o&&o[k]!==undefined&&o[k]!==null&&txt(o[k])!==''){return o[k];}}return '';}
  function clean(v){return txt(v).replace(/<[^>]*>/g,' ').replace(/\s+/g,' ').trim();}
  function date(v){var s=txt(v),m=s.match(/(\d{4})[./年-](\d{1,2})[./月-](\d{1,2})/);if(m)return m[1]+'-'+m[2].padStart(2,'0')+'-'+m[3].padStart(2,'0');return '';}
  function times(v){return (txt(v).match(/(?:[01]?\d|2[0-3]):[0-5]\d/g)||[]).map(s=>s.padStart(5,'0'));}
  function stamp(v){if(!v)return '';var s=txt(v);if(/^\d{10,13}$/.test(s)){var d=new Date(Number(s)*(s.length===10?1000:1));return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0')+' '+String(d.getHours()).padStart(2,'0')+':'+String(d.getMinutes()).padStart(2,'0');}var dt=date(s),ts=times(s);if(/Z$|[+-]\d\d:\d\d$/.test(s)){var d=new Date(s);if(!isNaN(d.getTime()))return stamp(String(d.getTime()));}return dt+(dt&&ts.length?' '+ts[0]:'');}
  function weeks(v){if(Array.isArray(v))return v.map(Number).filter(n=>n>=1&&n<=60);var s=txt(v);if(/^[01]{8,60}$/.test(s))return s.split('').map((x,i)=>x==='1'?i+1:0).filter(Boolean);var out=[],odd=/单/.test(s),even=/双/.test(s);s.replace(/[周()（）单双]/g,'').split(/[,，、;；\s]+/).forEach(p=>{var m=p.match(/^(\d{1,2})(?:[-~至—–](\d{1,2}))?$/);if(!m)return;var a=+m[1],b=+(m[2]||m[1]);if(a<1||b>60||a>b)return;for(var i=a;i<=b;i++)if((!odd||i%2===1)&&(!even||i%2===0)&&!out.includes(i))out.push(i);});return out.sort((a,b)=>a-b);}
  function rows(body,names){
    if(Array.isArray(body))return {rows:body,total:body.length};
    var roots=[body,body&&body.datas,body&&body.data];
    for(var root of roots){if(!root)continue;for(var name of names){var node=root[name];if(Array.isArray(node))return {rows:node,total:node.length};if(node&&Array.isArray(node.rows))return {rows:node.rows,total:Number(node.totalSize??node.total??node.rows.length)};if(node&&Array.isArray(node.items))return {rows:node.items,total:Number(node.total??node.items.length)};}
      if(Array.isArray(root.rows))return {rows:root.rows,total:Number(root.totalSize??root.total??root.rows.length)};
      if(Array.isArray(root.items))return {rows:root.items,total:Number(root.total??root.items.length)};
    }throw new Error('数据结构尚未匹配，原缓存已保留');
  }
  async function request(path,form){
    var allowed=['/jwapp/sys/homeapp/api/home/currentUser.do','/jwapp/sys/wdkb/modules/jshkcb/xnxqcx.do','/jwapp/sys/wdkb/modules/xskcb/xskcb.do','/jwapp/sys/studentWdksapApp/modules/wdksap/wdksap.do','/api/todos'];
    if(!allowed.includes(path)||!((site==='jw'&&host==='jwxt.xjtu.edu.cn')||(site==='lms'&&host==='lms.xjtu.edu.cn')))throw new Error('数据来源不在已核对范围');
    var controller=new AbortController(),timer=setTimeout(()=>controller.abort(),18000);
    var options={credentials:'same-origin',signal:controller.signal,headers:{'Accept':'application/json','X-Requested-With':'XMLHttpRequest'}};
    var url=origin+path;
    if(form){options.method='POST';options.headers['Content-Type']='application/x-www-form-urlencoded; charset=UTF-8';options.body=new URLSearchParams(form).toString();}
    try{var response=await fetch(url,options);var raw=await response.text();if(response.status===401||/\/(?:cas\/)?login(?:[/?#]|$)/.test(response.url)||/^\s*</.test(raw)&&/password|统一身份|统一认证/.test(raw)){result.authRequired=true;throw new Error('登录已失效，请重新认证');}if(!response.ok)throw new Error('校方返回HTTP '+response.status);if(raw.length>4000000)throw new Error('返回数据过大，已停止处理');var body=JSON.parse(raw);if(body&&body.code!==undefined&&![0,200,'0','200','SUCCESS'].includes(body.code))throw new Error(clean(body.message||body.msg||'校方暂未返回有效数据'));return body;}finally{clearTimeout(timer);}
  }
  async function pages(path,names,extra){
    var all=[],seen=new Set();for(var page=1;page<=50;page++){
      var form=Object.assign({},extra,{pageNumber:String(page),pageSize:'100'}),data=rows(await request(path,form),names);
      if(!Number.isFinite(data.total)||data.total<0)throw new Error('分页总数无效');
      var fingerprint=JSON.stringify(data.rows);if(data.rows.length&&seen.has(fingerprint))throw new Error('服务端重复返回同一页，已保留原缓存');seen.add(fingerprint);all.push(...data.rows);
      if(all.length>=data.total){return all;}if(!data.rows.length)throw new Error('分页提前结束，已保留原缓存');
    }throw new Error('数据超过50页，未将不完整结果覆盖缓存');
  }
  async function part(key,work){try{var count=await work();result.parts.push({key:key,complete:true,error:'',count:count});}catch(e){result.parts.push({key:key,complete:false,error:e.name==='AbortError'?'请求超时，仍可查看上次缓存':clean(e.message),count:0});}}
  (async()=>{
    try{
      if(site==='jw'){
        await part('profile',async()=>{var b=await request('/jwapp/sys/homeapp/api/home/currentUser.do');var d=b.datas||b.data||b;var welcome=d.welcomeInfo||{};result.currentTerm=txt(welcome.xnxqdm);result.currentWeek=Number(welcome.classWeek)||0;result.calendarDate=date(welcome.date);if(!result.calendarDate){var md=txt(welcome.date).match(/(\d{1,2})月(\d{1,2})日/),academic=result.currentTerm.match(/^(\d{4})-(\d{4})-[12]$/);if(md&&academic){var y=Number(md[1])>=8?academic[1]:academic[2],candidate=y+'-'+md[1].padStart(2,'0')+'-'+md[2].padStart(2,'0'),check=new Date(candidate+'T12:00:00');if(check.getMonth()+1===Number(md[1])&&check.getDate()===Number(md[2]))result.calendarDate=candidate;}}d=d.userInfo||d.user||d;var id=txt(get(d,['XH','xh','userNumber','userId','loginName','username','account','id']));if(!/^[A-Za-z0-9_-]{6,30}$/.test(id))throw new Error('未取得可核对的学号，请完成校方登录');result.person={studentId:id,name:clean(get(d,['XM','xm','userName','name','displayName'])),className:clean(get(d,['BJMC','className','bjmc'])),gender:clean(get(d,['XB_DISPLAY','gender','XB'])),department:clean(get(d,['YXMC','department','departmentName']))};return 1;});
        if(!result.person.studentId){throw new Error('账号身份未确认，未请求课程或考试数据');}
        await part('terms',async()=>{var list=rows(await request('/jwapp/sys/wdkb/modules/jshkcb/xnxqcx.do',{}),['xnxqcx','terms','semesters']).rows;result.terms=list.map(r=>({id:txt(get(r,['XNXQDM','DM','id','termCode','value'])),name:clean(get(r,['XNXQDM_DISPLAY','MC','name','text','label','XNXQMC'])),current:['1','true'].includes(txt(get(r,['isCurrent','current','DQXQ'])))})).filter(t=>t.id);if(!result.terms.length)throw new Error('未找到学期数据');if(!selected){
            var official=result.currentTerm;
            var d=new Date(),month=d.getMonth()+1,year=month>=8?d.getFullYear():d.getFullYear()-1,guess=year+'-'+(year+1)+'-'+(month>=2&&month<8?2:1);
            selected=official&&result.terms.some(t=>t.id===official)?official:(result.terms.find(t=>t.current)||result.terms.find(t=>t.id===guess)||result.terms.slice().sort((a,b)=>b.id.localeCompare(a.id))[0]).id;
          }result.term=selected;
          var selectedRow=list.find(r=>txt(get(r,['XNXQDM','DM','id','termCode','value']))===selected);
          result.termStart=date(get(selectedRow,['QSSYRQ','startDate']));
          if(result.currentTerm===selected&&result.currentWeek>=1&&result.currentWeek<=60&&result.calendarDate){var firstMonday=new Date(result.calendarDate+'T12:00:00');firstMonday.setDate(firstMonday.getDate()-(firstMonday.getDay()+6)%7-(result.currentWeek-1)*7);result.termStart=firstMonday.getFullYear()+'-'+String(firstMonday.getMonth()+1).padStart(2,'0')+'-'+String(firstMonday.getDate()).padStart(2,'0');}
          return result.terms.length;});
        if(!selected)throw new Error('请先选择学期');
        await part('courses',async()=>{var list=await pages('/jwapp/sys/wdkb/modules/xskcb/xskcb.do',['xskcb'],{XNXQDM:selected});var mapped=list.map(r=>{var name=clean(get(r,['KCM','KCMC','courseName','name'])),weekday=Number(get(r,['SKXQ','weekday','dayOfWeek'])),first=Number(get(r,['KSJC','startSection','first'])),last=Number(get(r,['JSJC','endSection','last']))||first;var w=weeks(get(r,['SKZC','weeks','weekText']));var dt=date(get(r,['SKRQ','date'])),ts=times(get(r,['SKSJ','time']));var id=txt(get(r,['JXBID','WID','id','courseId']))||name;id=selected+':'+id+':'+weekday+':'+first+':'+last+':'+txt(get(r,['SKZC','weekText']));return {id:id,term:selected,name:name,teacher:clean(get(r,['SKJS','JSXM','teacher','teacherName'])),location:clean(get(r,['JASMC','SKDD','location','classroom'])),campus:clean(get(r,['XXXQDM_DISPLAY','campus'])),weekday:weekday,first:first,last:last,weeks:w,date:dt,start:ts[0]||'',end:ts[1]||''};});if(mapped.some(r=>!r.name||r.weekday<1||r.weekday>7||r.first<1||r.last>20||r.last<r.first||!r.weeks.length&&!r.date))throw new Error('课表包含尚未识别的周次或节次，请核对适配');result.courses=mapped;return mapped.length;});
        await part('exams',async()=>{var list=await pages('/jwapp/sys/studentWdksapApp/modules/wdksap/wdksap.do',['wdksap'],{XNXQDM:selected});var mapped=list.map(r=>{var name=clean(get(r,['KCM','KCMC','courseName','name'])),dt=date(get(r,['KSRQ','date','examDate'])),ts=times(get(r,['KSSJMS','KSSJ','time','examTime']));var id=txt(get(r,['KSRWID','WID','id']))||name+':'+dt+':'+ts.join('-');return {id:selected+':'+id,term:selected,name:name,date:dt,start:ts[0]||'',end:ts[1]||'',location:clean(get(r,['JASMC','KSDD','location'])),seat:clean(get(r,['ZWH','KSZWH','seat'])),type:clean(get(r,['KSLXDM_DISPLAY','KSMC','type']))};});if(mapped.some(r=>!r.name||!r.date))throw new Error('考试返回记录缺少课程或日期，原缓存已保留');result.exams=mapped;return mapped.length;});
      }else{
        var visible=(document.body&&document.body.innerText||'').replace(/(学号|人员编号|用户名|账号|姓名|真实姓名)\s*\n\s*/g,'$1：');
        var sid=visible.match(/(?:学号|人员编号|用户名|账号)[：:\s]*([A-Za-z0-9_-]{6,30})/),who=visible.match(/(?:姓名|真实姓名)[：:\s]*([^\s：:]{2,12})/);
        if(!sid){var link=Array.from(document.querySelectorAll('a[href]')).find(a=>/个人设置|个人信息|我的资料/.test(a.textContent)||/\/(?:profile|settings)(?:[/?#]|$)/.test(a.getAttribute('href')||''));if(link){var target=new URL(link.getAttribute('href'),origin);if(target.origin===origin)result.profileUrl=target.href;}result.authRequired=true;throw new Error('请在学堂个人设置核对账号，完成后会自动同步');}
        var classLabel=visible.match(/(?:班级|系级)[：:\s]+([^\r\n]{1,40})/),genderLabel=visible.match(/性别[：:\s]+(男|女)/);result.person={studentId:sid[1],name:who?who[1]:'',className:classLabel?classLabel[1].trim():'',gender:genderLabel?genderLabel[1]:'',department:''};
        await part('assignments',async()=>{var b=await request('/api/todos'),list=rows(b,['todos','todo_list','todo_items','results','activities']).rows;var mapped=list.map(r=>{var item=r.activity||r.todo||r,course=r.course||item.course||{};var title=clean(get(item,['title','name','activity_name','todo_name']));var href=txt(get(item,['url','html_url','link']));if(href){try{var u=new URL(href,origin);href=u.origin===origin?u.href:'';}catch(_){href='';}}var id=txt(get(item,['id','activity_id','todo_id']));return {id:'lms:'+id,term:'',title:title,course:clean(get(course,['name','title'])||get(item,['course_name','courseName'])),deadline:stamp(get(item,['due_at','deadline','end_time','due_time','endTime'])),description:clean(get(item,['description','content','summary'])),url:href,submitted:['1','true'].includes(txt(get(item,['submitted','completed','is_submitted'])))};});if(mapped.some(r=>!r.title||r.id==='lms:'))throw new Error('作业数据结构尚未匹配，原缓存已保留');result.assignments=mapped;return mapped.length;});
      }
    }catch(e){result.error=clean(e.message);}finally{if(window.__jtCampus11===job){job.result=result;job.pending=false;}}
  })();return 'started';
}`;
export function campusApiScript(site: string,requestId: number,term: string): string {if(site!=='jw'&&site!=='lms'){throw new Error('未知校园数据源');}return '('+CAMPUS_BROWSER_CLIENT+')('+JSON.stringify([site,requestId,term])+')';}

