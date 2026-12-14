import { assignmentFields } from './AssignmentFields';
import { TaskRecord, cloneTask } from './Models';
export function coreTitle(text: string): string {
 let v=text.split('\n').map(l=>l.trim()).find(l=>!!l)||'';
 v=v.replace(/^[\s\d一二三四五六七八九十、.．）)]+/,'').replace(/^(各组|各位同学|同学们)?(需|请|须|需要)(要)?/,'').replace(/[（(]请[^）)]*[）)]/g,'').replace(/[；;。].*$/,'').trim();
 if(/开题/.test(v)&&/提交|材料|报告|答辩/.test(v)){return /PPT|演示/.test(v)?'提交开题答辩PPT':/报告/.test(v)?'提交开题报告':'提交开题资料';}
 v=v.replace(/一[份个张次]$/,'').replace(/【[^】]*】/g,'').trim();
 return v.length>30?v.slice(0,29)+'…':v;
}
export function taskPresentation(task: TaskRecord, raw: string): TaskRecord {
 const t=cloneTask(task);const all=raw||t.title;
 if(/考试安排|考试时间|考场|监考|座位号/.test(all)){t.type='考试';}
 else if(/车次|航班|登机|出发|到达|高铁/.test(all)){t.type='出行';}
 else if(/作业|实验报告|开题.*提交|提交.*(?:报告|资料|PPT)/.test(all)){t.type='作业';}
 else if(/会议|参会|议程|腾讯会议/.test(all)){t.type='会议';}
 else if(/活动|讲座|报名/.test(all)){t.type='活动';}
 t.title=coreTitle(t.title)||t.title;
 if(t.type==='作业'){
  t.notes=t.notes||all;t.location='';t.destination='';
  const published=/(?:发布|公布)(?:日期|时间)?[：:\s]*(20\d{2})[年.\/-](\d{1,2})[月.\/-](\d{1,2})/.exec(all);
  const start=/(?:开始|开放)(?:日期|时间)?[：:\s]*(20\d{2})[年.\/-](\d{1,2})[月.\/-](\d{1,2})/.exec(all);
  if(published){t.publishedAt=published[1]+'-'+published[2].padStart(2,'0')+'-'+published[3].padStart(2,'0');}
  if(start){t.startDate=start[1]+'-'+start[2].padStart(2,'0')+'-'+start[3].padStart(2,'0');}
 }
 return assignmentFields(t,all);
}
export function upcomingExam(date: string,start: string,end: string,now: number=Date.now()): boolean {
 const at=new Date(date+'T'+(end||start||'23:59')+':00').getTime();return !Number.isFinite(at)||at>=now;
}
