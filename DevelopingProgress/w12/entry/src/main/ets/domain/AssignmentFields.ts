import { TaskRecord, cloneTask } from './Models';
import { parseDate, times, parsingText } from './Rules';
// The model only assigns roles to text that exists in the source. It never invents dates.
export function assignmentFields(task: TaskRecord, raw: string, now: number=Date.now(), predict: (line:string)=>string=()=> ''): TaskRecord {
  const t=cloneTask(task);if(t.type!=='作业'){return t;}
  const text=parsingText(raw).replace(/\r/g,'').replace(/\s*(发布日期|发布时间|发布于|公布日期|开始日期|开始时间|开放日期|开放时间|活动时间|提交截止日期|提交截止时间|提交截止|截止日期|截止时间|作业内容|作业说明|作业要求|任务要求|任务说明|提交内容)[：:]/g,'\n$1：');
  const lines=text.split('\n').map(v=>v.trim()).filter(v=>!!v);let content: string[]=[];let collecting=false;
  for(const line of lines){
    const matches=line.match(/20\d{2}[年.\/-]\d{1,2}[月.\/-]\d{1,2}日?|(?:今天|明天|后天|下周[一二三四五六日天]|本周[一二三四五六日天])/g)||[];
    const d=matches.length?parseDate(matches[0],now):'';
    const last=matches.length?parseDate(matches[matches.length-1],now):'';
    const clocks=times(line);
    let role=/发布|公布|布置|下发/.test(line)?'发布':/截止|最晚|交齐|之前.*(?:提交|交)|前提交|停止(?:收取|接收)/.test(line)?'截止':/开始|开放|开启|最早可|起可提交/.test(line)?'开始':'';
    if(!role&&d){role=predict(line);}
    if(/活动时间|提交时间|提交窗口/.test(line)&&matches.length>=2){
      if(d.length===10){t.startDate=d;}
      if(last.length===10){t.deadline=last+(clocks.length?' '+clocks[clocks.length-1]:'');}
    }else if(d.length===10){
      if(role==='发布'){t.publishedAt=d;}
      else if(role==='开始'){t.startDate=d;}
      else if(role==='截止'){t.deadline=d+(clocks.length?' '+clocks[clocks.length-1]:'');}
    }
    if(/^(作业内容|作业说明|作业要求|任务要求|任务说明|提交内容)[：:]/.test(line)){
      collecting=true;const body=line.replace(/^[^：:]+[：:]\s*/,'');if(body){content.push(body);}continue;
    }
    if(collecting){if(role||/^(日期|时间|地点|发布|开始|截止|占成绩|计分|附件名|活动时间)/.test(line)){collecting=false;}else{content.push(line);}}
  }
  if(content.length){t.notes=content.join('\n');}else if(!t.notes){t.notes=raw.trim();}
  t.location='';t.destination='';return t;
}
