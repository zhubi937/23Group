import { TaskRecord } from './Models';

export function validDay(value: string): boolean {
  if(!/^\d{4}-\d{2}-\d{2}$/.test(value)){return false;}
  const d=new Date(value+'T12:00:00');
  return Number.isFinite(d.getTime()) && localDay(d)===value;
}
function localDay(d: Date): string {
  return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0');
}
export function scheduleDay(task: TaskRecord): string {
  const deadline=task.deadline.slice(0,10);
  if(task.type==='作业' && validDay(deadline)){return deadline;}
  if(validDay(task.date)){return task.date;}
  return validDay(deadline)?deadline:'';
}
export function tasksForDay(tasks: TaskRecord[], day: string, query: string='', type: string='全部', undated: boolean=false): TaskRecord[] {
  const text=query.trim().toLowerCase();
  return tasks.filter((task: TaskRecord)=>task.status!=='已删除' && (task.type!=='作业'||task.status==='待办') && (undated?!scheduleDay(task):task.type==='作业'||scheduleDay(task)===day)
    && (type==='全部'||task.type===type) && (!text||[task.title,task.location,task.type,task.notes].join(' ').toLowerCase().includes(text)))
    .sort((a: TaskRecord,b: TaskRecord)=>{
      const aTime=a.type==='作业'?(a.deadline||'9999-99-99 99:99'):day+' '+(a.startTime||'99:99');
      const bTime=b.type==='作业'?(b.deadline||'9999-99-99 99:99'):day+' '+(b.startTime||'99:99');
      return (aTime||'99:99').localeCompare(bTime||'99:99') || a.createdAt-b.createdAt;
    });
}
export class AgendaSummary {
  total: number=0; done: number=0; pending: number=0;
}
export function agendaSummary(tasks: TaskRecord[], day: string, undated: boolean=false): AgendaSummary {
  const list=tasksForDay(tasks,day,'','全部',undated).filter((task: TaskRecord)=>task.status!=='已取消');
  const summary=new AgendaSummary(); summary.total=list.length;
  summary.done=list.filter((task: TaskRecord)=>task.status==='已完成').length;
  summary.pending=summary.total-summary.done;
  return summary;
}
export function monthCells(month: string): string[] {
  if(!validDay(month+'-01')){return [];}
  const first=new Date(month+'-01T12:00:00');
  const offset=(first.getDay()+6)%7;
  const count=new Date(first.getFullYear(),first.getMonth()+1,0).getDate();
  const cells: string[]=[];
  for(let index=0;index<Math.ceil((offset+count)/7)*7;index++){
    const day=index-offset+1;
    cells.push(day>=1&&day<=count?month+'-'+String(day).padStart(2,'0'):'');
  }
  return cells;
}
export function shiftMonth(month: string, amount: number): string {
  if(!validDay(month+'-01')||!Number.isInteger(amount)){return month;}
  const date=new Date(month+'-01T12:00:00'); date.setMonth(date.getMonth()+amount);
  return localDay(date).slice(0,7);
}
