import { Course } from './Timeline';
import { TaskRecord,cloneTask } from './Models';
export class CampusPerson {studentId: string='';name: string='';className: string='';gender: string='';department: string='';}
export class CampusTerm {id: string='';name: string='';current: boolean=false;}
export class CampusCourse {id: string='';originalId: string='';term: string='';name: string='';teacher: string='';location: string='';campus: string='';weekday: number=0;first: number=0;last: number=0;weeks: number[]=[];date: string='';start: string='';end: string='';note: string='';}
export class CampusAssignment {publishedAt: string='';startDate: string='';submissionKnown: boolean=false;detailError: string='';id: string='';term: string='';title: string='';course: string='';deadline: string='';description: string='';url: string='';submitted: boolean=false;}
export function reconcileCampusAssignment(task: TaskRecord,a: CampusAssignment): TaskRecord {
  const next=cloneTask(task);
  if(task.type!=='作业'||task.status==='已删除'||task.status==='已取消'){return next;}
  if(!next.publishedAt&&a.publishedAt){next.publishedAt=a.publishedAt;}
  if(!next.startDate&&a.startDate){next.startDate=a.startDate;}
  if(!next.notes&&a.description){next.notes=a.description;}
  if(!next.deadline&&a.deadline){next.deadline=a.deadline;}
  if(a.submissionKnown&&(a.submitted&&task.status==='待办'||!a.submitted&&task.submissionState==='school-submitted')){
    next.status=a.submitted?'已完成':'待办';next.submissionState=a.submitted?'school-submitted':'school-pending';
  }
  return next;
}
export class CampusExam {id: string='';term: string='';name: string='';date: string='';start: string='';end: string='';location: string='';seat: string='';type: string='';}
export class CampusPart {key: string='';complete: boolean=false;error: string='';count: number=0;}
export class CampusBatch {
  requestId: number=0;site: string='';term: string='';person: CampusPerson=new CampusPerson();
  terms: CampusTerm[]=[];courses: CampusCourse[]=[];assignments: CampusAssignment[]=[];exams: CampusExam[]=[];parts: CampusPart[]=[];
  authRequired: boolean=false;error: string='';profileUrl: string='';diagnostics: string[]=[];
  currentTerm: string='';currentWeek: number=0;calendarDate: string='';termStart: string='';
}
export class CampusChange {id: string='';kind: string='';label: string='';before: string='';after: string='';removed: boolean=false;}
export class LessonClock {section: number=0;start: string='';end: string='';}
export class TermConfig {term: string='';monday: string='';clocks: LessonClock[]=[];clockMode: string='custom';source: string='手动设置';}
export class CampusCache {
  schema: number=11;owner: string='';term: string='';person: CampusPerson=new CampusPerson();terms: CampusTerm[]=[];
  courses: CampusCourse[]=[];assignments: CampusAssignment[]=[];exams: CampusExam[]=[];
  changes: CampusChange[]=[];parts: CampusPart[]=[];updatedAt: number=0;lastAttempt: number=0;configs: TermConfig[]=[];
  currentTerm: string='';currentWeek: number=0;
}
export function cloneCampusCache(value: CampusCache): CampusCache {return Object.assign(new CampusCache(),JSON.parse(JSON.stringify(value))) as CampusCache;}
export function validDate(value: string): boolean {const m=/^(\d{4})-(\d{2})-(\d{2})$/.exec(value);if(!m){return false;}const d=new Date(Number(m[1]),Number(m[2])-1,Number(m[3]));return d.getFullYear()===Number(m[1])&&d.getMonth()+1===Number(m[2])&&d.getDate()===Number(m[3]);}
export function parseWeeks(text: string): number[] {
  const raw=text.trim();if(/^[01]{8,60}$/.test(raw)){return raw.split('').map((v:string,i:number)=>v==='1'?i+1:0).filter((n:number)=>n>0);}
  const odd=/单/.test(raw),even=/双/.test(raw);const result:number[]=[];
  for(const part of raw.replace(/[周()（）单双]/g,'').split(/[,，、;；\s]+/)){
    const m=/^(\d{1,2})(?:[-~至—–](\d{1,2}))?$/.exec(part);if(!m){continue;}const a=Number(m[1]),b=Number(m[2]||m[1]);
    if(a<1||b>60||a>b){continue;}for(let i=a;i<=b;i++){if((!odd||i%2===1)&&(!even||i%2===0)&&!result.includes(i)){result.push(i);}}
  }return result.sort((a:number,b:number)=>a-b);
}
function identity(kind: string,id: string): string {return kind+':'+id;}
function summary(value: CampusCourse|CampusExam|CampusAssignment): string {return JSON.stringify(value);}
function equalRecord(a: CampusCourse|CampusExam|CampusAssignment,b: CampusCourse|CampusExam|CampusAssignment,kind: string): boolean {
  if(kind==='assignments'){const x=a as CampusAssignment,y=b as CampusAssignment;return JSON.stringify([x.title,x.course,x.deadline,x.description,x.url||'',!!x.submitted])===JSON.stringify([y.title,y.course,y.deadline,y.description,y.url||'',!!y.submitted]);}
  if(kind==='exams'){const x=a as CampusExam,y=b as CampusExam;return JSON.stringify([x.term,x.name,x.date,x.start,x.end,x.location,x.seat,x.type])===JSON.stringify([y.term,y.name,y.date,y.start,y.end,y.location,y.seat,y.type]);}
  const x=a as CampusCourse,y=b as CampusCourse;return JSON.stringify([x.term,x.name,x.teacher,x.location,x.weekday,x.first,x.last,x.weeks,x.date,x.start,x.end])===JSON.stringify([y.term,y.name,y.teacher,y.location,y.weekday,y.first,y.last,y.weeks,y.date,y.start,y.end]);
}
export function mergeCampusBatch(old: CampusCache,batch: CampusBatch,owner: string,now: number=Date.now()): CampusCache {
  if(!/^xjtu:[A-Za-z0-9_-]{3,40}$/.test(owner)||old.owner&&old.owner!==owner){throw new Error('校园缓存账号不匹配');}
  if(batch.person.studentId&&owner!=='xjtu:'+batch.person.studentId){throw new Error('校方会话与当前账号不同，请重新确认账号');}
  const next=Object.assign(new CampusCache(),JSON.parse(JSON.stringify(old))) as CampusCache;next.owner=owner;next.lastAttempt=now;
  if(batch.person.studentId){next.person=Object.assign(new CampusPerson(),next.person);for(const key of ['studentId','name','className','gender','department']){if(key==='studentId'){next.person.studentId=batch.person.studentId;}else if(key==='name'&&batch.person.name){next.person.name=batch.person.name;}else if(key==='className'&&batch.person.className){next.person.className=batch.person.className;}else if(key==='gender'&&batch.person.gender){next.person.gender=batch.person.gender;}else if(key==='department'&&batch.person.department){next.person.department=batch.person.department;}}}if(batch.terms.length){next.terms=batch.terms;}if(batch.term){next.term=batch.term;}
  if(batch.currentTerm&&batch.currentWeek>=1&&batch.currentWeek<=60){next.currentTerm=batch.currentTerm;next.currentWeek=batch.currentWeek;}
  if(batch.term&&validDate(batch.termStart)&&new Date(batch.termStart+'T12:00:00').getDay()===1&&!next.configs.some(c=>c.term===batch.term)){
    const config=new TermConfig();config.term=batch.term;config.monday=batch.termStart;config.source='校方学期信息';
    if(batch.term.startsWith('2026-2027')&&batch.courses.length&&batch.courses.every(c=>/兴庆|雁塔/.test(c.campus))){config.clockMode='xjtu-seasonal-2026';}
    next.configs.push(config);
  }
  for(const part of batch.parts){
    next.parts=next.parts.filter(p=>p.key!==part.key);next.parts.push(part);
    if(!part.complete){continue;}
    if(part.key==='profile'||part.key==='terms'){next.updatedAt=now;continue;}
    const kind=part.key;
    const prior: (CampusCourse|CampusExam|CampusAssignment)[]=kind==='courses'?next.courses:kind==='exams'?next.exams:next.assignments;
    const incoming: (CampusCourse|CampusExam|CampusAssignment)[]=kind==='courses'?batch.courses:kind==='exams'?batch.exams:batch.assignments;
    if(incoming.some(v=>!v.id)){throw new Error('校园记录缺少稳定标识，原缓存已保留');}
    for(const row of incoming){
      const before=prior.find(v=>v.id===row.id);const changeId=identity(kind,row.id);
      if(!before){prior.push(row);continue;}
      if(kind==='assignments'){
        const a=before as CampusAssignment,b=row as CampusAssignment;
        a.title=b.title||a.title;a.course=b.course||a.course;a.deadline=b.deadline||a.deadline;
        a.description=b.description||a.description;a.publishedAt=b.publishedAt||a.publishedAt||'';a.startDate=b.startDate||a.startDate||'';
        a.url=b.url||a.url;a.detailError=b.detailError||'';
        if(b.submissionKnown){a.submitted=b.submitted;a.submissionKnown=true;}
        next.changes=next.changes.filter(c=>c.id!==changeId);continue;
      }
      const after=summary(row);
      if(!equalRecord(before,row,kind)){const change=new CampusChange();change.id=changeId;change.kind=kind;change.label=kind==='assignments'?(row as CampusAssignment).title:(row as CampusCourse).name;change.before=summary(before);change.after=after;next.changes=next.changes.filter(c=>c.id!==changeId);next.changes.push(change);}
      else{next.changes=next.changes.filter(c=>c.id!==changeId);if(kind==='assignments'){(before as CampusAssignment).term=row.term;}if(kind==='courses'){(before as CampusCourse).campus=(row as CampusCourse).campus||(before as CampusCourse).campus;}}
    }
    // An omitted assignment can mean completed, filtered, or no longer visible. Never delete it on omission.
    if(kind!=='assignments'){
      for(const before of prior.filter(v=>v.term===batch.term&&!incoming.some(r=>r.id===v.id))){
        const change=new CampusChange();change.id=identity(kind,before.id);change.kind=kind;change.label=(before as CampusCourse).name;change.before=summary(before);change.removed=true;
        next.changes=next.changes.filter(c=>c.id!==change.id);next.changes.push(change);
      }
    }
    if(kind==='courses'){next.courses=prior as CampusCourse[];}else if(kind==='exams'){next.exams=prior as CampusExam[];}else{next.assignments=prior as CampusAssignment[];}
    next.updatedAt=now;
  }return next;
}
export function acceptCampusChange(old: CampusCache,id: string): CampusCache {
  const n=Object.assign(new CampusCache(),JSON.parse(JSON.stringify(old))) as CampusCache;
  const c=n.changes.find(v=>v.id===id);if(!c){throw new Error('这条变化已经处理');}
  const recordId=id.slice(c.kind.length+1);
  if(c.kind==='courses'){n.courses=n.courses.filter(v=>v.id!==recordId);if(!c.removed){n.courses.push(JSON.parse(c.after) as CampusCourse);}}
  else if(c.kind==='exams'){n.exams=n.exams.filter(v=>v.id!==recordId);if(!c.removed){n.exams.push(JSON.parse(c.after) as CampusExam);}}
  else{n.assignments=n.assignments.filter(v=>v.id!==recordId);if(!c.removed){n.assignments.push(JSON.parse(c.after) as CampusAssignment);}}
  n.changes=n.changes.filter(v=>v.id!==id);return n;
}
export function shouldSync(cache: CampusCache,owner: string,now: number=Date.now()): boolean {return owner!=='guest'&&(!cache.lastAttempt||now-cache.lastAttempt>15*60000);}
export function semesterDate(monday: string,week: number,weekday: number): string {
  if(!validDate(monday)||new Date(monday+'T12:00:00').getDay()!==1||week<1||week>60||weekday<1||weekday>7){throw new Error('请设置本学期第一周的周一日期');}
  const d=new Date(monday+'T12:00:00');d.setDate(d.getDate()+(week-1)*7+weekday-1);
  return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0');
}
export function expandCourse(row: CampusCourse,config: TermConfig): Course[] {
  if(row.term!==config.term){throw new Error('课程与学期设置不匹配');}
  const out:Course[]=[];const weeks=row.date?[0]:row.weeks;
  const occurrences:CourseOccurrence[]=[];
  for(const week of weeks){const occurrence=new CourseOccurrence();occurrence.date=row.date||semesterDate(config.monday,week,row.weekday);occurrence.key=String(week);if(row.date||schoolReferenceDay(occurrence.date,row.campus,config.term)===occurrence.date){occurrences.push(occurrence);}}
  if(!row.date&&schoolCalendarApplies(row.campus,config.term)){
    for(const shift of SCHOOL_SHIFTS){const d=new Date(shift.reference+'T12:00:00');const sourceWeek=weekIndex(config.monday,shift.reference);if((d.getDay()+6)%7+1===row.weekday&&row.weeks.includes(sourceWeek)){const o=new CourseOccurrence();o.date=shift.actual;o.key='shift:'+shift.actual;o.note='校方调休：原'+shift.reference+'课程';occurrences.push(o);}}
  }
  for(const occurrence of occurrences){const c=new Course();c.id='campus11:'+row.id+':'+occurrence.key;c.name=row.name;c.teacher=row.teacher;c.location=row.location;c.date=occurrence.date;c.note=occurrence.note;if(!validDate(c.date)){throw new Error('课程日期无效');}
    const clocks=config.clockMode==='xjtu-seasonal-2026'?officialClocks(c.date,row.campus):config.clocks;
    c.start=row.start||clocks.find(v=>v.section===row.first)?.start||'';c.end=row.end||clocks.find(v=>v.section===row.last)?.end||'';
    if(!/^([01]\d|2[0-3]):[0-5]\d$/.test(c.start)||!/^([01]\d|2[0-3]):[0-5]\d$/.test(c.end)||c.end<=c.start){throw new Error('缺少课程起止时刻，请先核对学期设置中的节次时间表');}out.push(c);
  }return out;
}
class CourseOccurrence {date: string='';key: string='';note: string='';}
class SchoolShift {actual: string;reference: string;constructor(actual: string,reference: string){this.actual=actual;this.reference=reference;}}
// XJTU teaching notice of 2026-09-15; scoped to the verified term/campuses.
const SCHOOL_SHIFTS: SchoolShift[]=[new SchoolShift('2026-09-20','2026-10-06'),new SchoolShift('2026-10-10','2026-10-07')];
const SCHOOL_DAYS_OFF: string[]=['2026-09-25','2026-09-26','2026-09-27','2026-10-01','2026-10-02','2026-10-03','2026-10-04','2026-10-05','2026-10-06','2026-10-07'];
function schoolCalendarApplies(campus: string,term: string): boolean {return term==='2026-2027-1'&&/兴庆|雁塔/.test(campus);}
function schoolReferenceDay(date: string,campus: string,term: string): string {if(!schoolCalendarApplies(campus,term)){return date;}const shift=SCHOOL_SHIFTS.find(v=>v.actual===date);return shift?shift.reference:SCHOOL_DAYS_OFF.includes(date)?'':date;}
function weekIndex(monday: string,date: string): number {return Math.floor((new Date(date+'T12:00:00').getTime()-new Date(monday+'T12:00:00').getTime())/(7*86400000))+1;}
export function campusWeekCourses(cache: CampusCache,week: number): CampusCourse[] {
  const all=cache.courses.filter(c=>c.term===cache.term),config=cache.configs.find(c=>c.term===cache.term);
  if(!config||!validDate(config.monday)){return all.filter(c=>c.weeks.includes(week));}
  const out:CampusCourse[]=[];
  for(let day=1;day<=7;day++){
    const actual=semesterDate(config.monday,week,day);
    for(const c of all){const reference=c.date?actual:schoolReferenceDay(actual,c.campus,c.term);if(!reference){continue;}
      const sourceDay=(new Date(reference+'T12:00:00').getDay()+6)%7+1;
      if(c.date?c.date!==actual:sourceDay!==c.weekday||!c.weeks.includes(weekIndex(config.monday,reference))){continue;}
      const view=Object.assign(new CampusCourse(),c);view.originalId=c.id;view.id=c.id+'@'+actual;view.date=actual;view.weekday=day;
      if(reference!==actual){view.note='校方调休：原'+reference+'课程';}out.push(view);
    }
  }return out;
}
export function officialClocks(date: string,campus: string): LessonClock[] {
  if(!/兴庆|雁塔/.test(campus)||date<'2026-05-01'||date>'2027-04-30'){throw new Error('该日期或校区不在已核对的2026作息范围，请在学期设置中填写实际节次');}
  const summer=date.slice(5)>='05-01'&&date.slice(5)<'10-01';
  const common=['08:00-08:50','09:00-09:50','10:10-11:00','11:10-12:00'];
  const extra=summer?['14:30-15:20','15:30-16:20','16:40-17:30','17:40-18:30','19:40-20:30','20:40-21:30','21:40-22:30']:['14:00-14:50','15:00-15:50','16:10-17:00','17:10-18:00','19:10-20:00','20:10-21:00','21:10-22:00'];
  return common.concat(extra).map((value:string,i:number)=>{const c=new LessonClock();c.section=i+1;c.start=value.slice(0,5);c.end=value.slice(6);return c;});
}
export function weekNow(config: TermConfig|undefined,now: number=Date.now()): number {if(!config||!validDate(config.monday)){return 1;}const a=new Date(config.monday+'T12:00:00');const b=new Date(now);b.setHours(12,0,0,0);return Math.max(1,Math.min(60,Math.floor((b.getTime()-a.getTime())/(7*86400000))+1));}
export function parseClocks(text: string): LessonClock[] {
  const out:LessonClock[]=[];
  for(const line of text.split(/\r?\n/).filter(v=>v.trim())){
    const m=/^\s*(\d{1,2})\s+([0-2]\d:[0-5]\d)\s*[-~至]\s*([0-2]\d:[0-5]\d)\s*$/.exec(line);
    if(!m||Number(m[1])<1||Number(m[1])>20||m[2]>='24:00'||m[3]>='24:00'||m[3]<=m[2]||out.some(v=>v.section===Number(m[1]))){throw new Error('节次格式：1 08:00-08:50；请检查重复节次及时间');}
    const c=new LessonClock();c.section=Number(m[1]);c.start=m[2];c.end=m[3];out.push(c);
  }return out;
}
