import { Course } from './Timeline';
export const CAMPUS_LMS: string='https://lms.xjtu.edu.cn/';
export const CAMPUS_JW: string='https://jwxt.xjtu.edu.cn/';
export function campusUrlAllowed(url: string): boolean {
  const m=/^https:\/\/([^/:?#]+)(?::443)?(?:[/?#]|$)/i.exec(url);
  return !!m && (m[1].toLowerCase()==='xjtu.edu.cn' || m[1].toLowerCase().endsWith('.xjtu.edu.cn'));
}
export function loginPage(url: string): boolean { return /\/auth\/|\/login(?:[/?#]|$)|\/oauth\/authorize/i.test(url) || /^https:\/\/(identity\d*|org)\.xjtu\.edu\.cn(?:[/:?#]|$)/i.test(url); }
export class CampusPage { text: string=''; studentId: string=''; name: string=''; authenticated: boolean=false; }
export function inspectCampusPage(text: string, url: string): CampusPage {
  const p=new CampusPage();
  if(!campusUrlAllowed(url) || loginPage(url)) { throw new Error('请先在校方页面完成登录，再打开个人课表或作业页面'); }
  p.text=text.slice(0,100000);
  text=text.replace(/(学号|人员编号|用户名|账号|姓名|真实姓名|班级|系级|性别)\s*\n\s*/g,'$1：');
  const student=/(?:学号|人员编号|用户名|账号)[：:\s]*([A-Za-z0-9_-]{6,30})/.exec(text);
  const name=/(?:姓名|真实姓名)[：:\s]*([^\s：:]{2,12})/.exec(text);
  p.studentId=student?student[1]:''; p.name=name?name[1]:'';
  p.authenticated=!!p.studentId && /退出|注销|个人信息|我的课表|个人设置|账户管理/.test(text);
  return p;
}

export class CampusTable { rows: string[][] = []; }
export class CampusSnapshot {
  url: string = '';
  title: string = '';
  text: string = '';
  tables: CampusTable[] = [];
  passwordForm: boolean = false;
  truncated: boolean = false;
}
export class CampusReadResult {
  page: CampusPage = new CampusPage();
  courses: Course[] = [];
  warnings: string[] = [];
  className: string = '';
  gender: string = '';
}
export function decodeCampusSnapshot(raw: string): CampusSnapshot {
  const decoded = JSON.parse(raw) as CampusSnapshot | string;
  // ArkWeb serializes a string result again on some system releases.
  return typeof decoded === 'string' ? JSON.parse(decoded) as CampusSnapshot : decoded;
}
export function campusTaskText(text: string): string {
  const instruction = text.indexOf('作业说明');
  let content = instruction >= 0 ? text.slice(instruction + '作业说明'.length) : text;
  if (instruction >= 0) {
    const attachment = content.search(/(?:^|\n)\s*(?:附件名|版权许可)\s*(?:\n|$)/);
    if (attachment >= 0) { content = content.slice(0, attachment); }
    // Some assignments state the deadline only in the activity metadata.
    const activity = /活动时间[^\r\n]*/.exec(text.slice(0, instruction));
    if (activity && !/截止|提交时间|提交日期/.test(content)) { content += '\n' + activity[0]; }
  }
  return content.split(/\r?\n/).map((line: string) => line.trim()).filter((line: string) => !!line).join('\n');
}
export function campusTaskHeading(text: string): string {
  if (!text.includes('作业说明')) { return ''; }
  const heading = campusTaskText(text).split('\n')[0] || '';
  if (/^\d+[、.．]/.test(heading) || heading.length > 120) { return ''; }
  return /^《|作业|实验|报告|提交|任务/.test(heading) ? heading : '';
}
function campusDate(value: string): string {
  const m = /(\d{4})[年./-](\d{1,2})[月./-](\d{1,2})日?/.exec(value);
  if (!m) { return ''; }
  const y = Number(m[1]), month = Number(m[2]), day = Number(m[3]);
  const date = new Date(y, month - 1, day);
  if (date.getFullYear() !== y || date.getMonth() !== month - 1 || date.getDate() !== day) { return ''; }
  return m[1] + '-' + String(month).padStart(2, '0') + '-' + String(day).padStart(2, '0');
}
function campusTime(value: string): string {
  const m = /(?:^|\D)([01]?\d|2[0-3])[:：]([0-5]\d)(?:\D|$)/.exec(value);
  return m ? m[1].padStart(2, '0') + ':' + m[2] : '';
}
function courseKey(course: Course): string {
  return JSON.stringify([course.name, course.date, course.start, course.end, course.location]);
}
export function mergeCampusCourses(existing: Course[], incoming: Course[]): Course[] {
  const result = existing.slice();
  const keys = new Set<string>(existing.map((course: Course) => courseKey(course)));
  for (const course of incoming) {
    const key = courseKey(course);
    if (!keys.has(key)) { result.push(course); keys.add(key); }
  }
  return result;
}
export function readCampusSnapshot(snapshot: CampusSnapshot): CampusReadResult {
  if (!snapshot || typeof snapshot.url !== 'string' || typeof snapshot.text !== 'string' ||
      !Array.isArray(snapshot.tables) || snapshot.passwordForm) {
    throw new Error('请完成登录后读取个人信息、课表或作业页面');
  }
  const result = new CampusReadResult();
  result.page = inspectCampusPage(snapshot.text, snapshot.url);
  const className = /(?:班级|系级)[：:\s]+([^\r\n]{1,40})/.exec(snapshot.text);
  const gender = /性别[：:\s]+(男|女)/.exec(snapshot.text);
  result.className = className ? className[1].trim() : '';
  result.gender = gender ? gender[1] : '';
  if (snapshot.truncated) { result.warnings.push('页面正文较长，当前只读取前十万字'); }
  let skipped = 0;
  for (const table of snapshot.tables.slice(0, 20)) {
    if (!table || !Array.isArray(table.rows)) { continue; }
    const headerIndex = table.rows.slice(0, 5).findIndex((row: string[]) =>
      Array.isArray(row) && row.some((cell: string) => /课程名称|课程名|课程$/.test(cell)) &&
      row.some((cell: string) => /日期|上课时间|开始时间/.test(cell)));
    if (headerIndex < 0) { continue; }
    const headers = table.rows[headerIndex];
    const nameIndex = headers.findIndex((cell: string) => /课程名称|课程名|课程$/.test(cell));
    const dateIndex = headers.findIndex((cell: string) => /日期/.test(cell));
    const startIndex = headers.findIndex((cell: string) => /开始时间|上课时间|^时间$/.test(cell));
    const endIndex = headers.findIndex((cell: string) => /结束时间|下课时间/.test(cell));
    const locationIndex = headers.findIndex((cell: string) => /地点|教室/.test(cell));
    const teacherIndex = headers.findIndex((cell: string) => /教师|老师/.test(cell));
    for (const row of table.rows.slice(headerIndex + 1, 401)) {
      if (!Array.isArray(row) || row.some((cell: string) => typeof cell !== 'string')) { continue; }
      const course = new Course();
      course.name = (row[nameIndex] || '').trim().slice(0, 120);
      course.date = campusDate(row[dateIndex] || row[startIndex] || '');
      course.start = campusTime(row[startIndex] || '');
      const endValue = endIndex >= 0 ? row[endIndex] || '' : (row[startIndex] || '').split(/[-–—~至]/).slice(1).join(' ');
      course.end = campusTime(endValue);
      course.location = (row[locationIndex] || '').trim().slice(0, 120);
      course.teacher = (row[teacherIndex] || '').trim().slice(0, 80);
      if (!course.name || !course.date || !course.start || !course.end || course.end <= course.start) {
        skipped++; continue;
      }
      course.id = 'campus:' + courseKey(course);
      result.courses.push(course);
    }
  }
  result.courses = mergeCampusCourses([], result.courses);
  if (skipped) { result.warnings.push(String(skipped) + ' 行缺少明确日期或有效起止时间，保留在原文中核对'); }
  if (!result.courses.length && /周次|星期|周一|节次/.test(snapshot.text)) {
    result.warnings.push('周课表需要学期起始日和节次时间，请先导出含具体日期的课表 ICS');
  }
  return result;
}
export function parseIcs(text: string): Course[] {
  const out: Course[]=[]; const blocks=text.replace(/\r?\n[ \t]/g,'').split('BEGIN:VEVENT').slice(1);
  const get=(block:string,key:string):string=>{ const m=new RegExp('(?:^|\\n)'+key+'(?:;[^:]*)?:([^\\r\\n]*)').exec(block); return m?m[1].replace(/\\n/g,' ').replace(/\\,/g,',').replace(/\\;/g,';'):''; };
  const dt=(v:string):string=>{ const m=/^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})?(Z)?$/.exec(v); if(!m) { return ''; } const d=new Date(m[1]+'-'+m[2]+'-'+m[3]+'T'+m[4]+':'+m[5]+':'+(m[6]||'00')+(m[7]||'')); if(!Number.isFinite(d.getTime())) { return ''; } return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0')+' '+String(d.getHours()).padStart(2,'0')+':'+String(d.getMinutes()).padStart(2,'0'); };
  blocks.slice(0,1000).forEach((block:string)=>{ const t=new Course(); t.id=get(block,'UID'); t.name=get(block,'SUMMARY'); t.location=get(block,'LOCATION'); const start=dt(get(block,'DTSTART')),end=dt(get(block,'DTEND')); t.date=start.slice(0,10); t.start=start.slice(11,16); t.end=end.slice(11,16); if(t.name && t.date) { out.push(t); } });
  return out;
}
