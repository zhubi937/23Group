import { CompanionState, Drink, dayKey, waterTotal } from './Companion';
import { TaskRecord } from './Models';
export class Species {
  id: string=''; name: string=''; hint: string='';
  constructor(id: string,name: string,hint: string){this.id=id;this.name=name;this.hint=hint;}
}
export const PETS: Species[]=[new Species('cat','猫','安静地陪你翻书'),new Species('dog','狗','喜欢出门和接球'),new Species('rabbit','兔子','轻轻一碰，耳朵动一动'),new Species('capybara','水豚','不着急，慢慢来'),new Species('fox','狐狸','对新鲜事充满好奇'),new Species('panda','熊猫','休息也是认真生活')];
export const PLANTS: Species[]=[new Species('ginkgo','银杏','把日子养成金色'),new Species('monstera','龟背竹','一片一片舒展新叶'),new Species('cactus','仙人掌','慢慢长，也很好'),new Species('sunflower','向日葵','给今天留一点阳光')];
export class PetLife {id: string='cat';name: string='小墨';bond: number=0;}
export class PlantLife {id: string='ginkgo';name: string='银杏';growth: number=0;}
export class Care {day: string='';kind: string='';target: string='';at: number=0;}
export class EarnedTreat {taskId: string='';day: string='';}
export class GardenState extends CompanionState {
  waterScheduledUntil: number=0;waterRenewAttempt: number=0;
  schema: number=11;petId: string='cat';plantId: string='ginkgo';
  pets: PetLife[]=[];plants: PlantLife[]=[];care: Care[]=[];earned: EarnedTreat[]=[];
  spentTreats: number=0;waterQuietStart: number=22;waterQuietEnd: number=8;
}
export function garden(value: CompanionState): GardenState {
  const n=Object.assign(new GardenState(),JSON.parse(JSON.stringify(value))) as GardenState;
  n.pets=Array.isArray(n.pets)?n.pets:[];n.plants=Array.isArray(n.plants)?n.plants:[];
  n.care=Array.isArray(n.care)?n.care:[];n.earned=Array.isArray(n.earned)?n.earned:[];
  if(!PETS.some(p=>p.id===n.petId)){n.petId='cat';}if(!PLANTS.some(p=>p.id===n.plantId)){n.plantId='ginkgo';}
  if(!n.pets.length){const p=new PetLife();p.name=n.petName||'小墨';n.pets.push(p);}
  if(!n.plants.length){const p=new PlantLife();p.name=n.plantName||'银杏';n.plants.push(p);}
  return n;
}
export function petOf(s: GardenState): PetLife {return s.pets.find(p=>p.id===s.petId)||new PetLife();}
export function plantOf(s: GardenState): PlantLife {return s.plants.find(p=>p.id===s.plantId)||new PlantLife();}
export function selectLife(s: GardenState,id: string,plant: boolean): GardenState {
  const n=garden(s);const list=plant?PLANTS:PETS;if(!list.some(p=>p.id===id)){throw new Error('请选择已提供的种类');}
  if(plant){n.plantId=id;if(!n.plants.some(p=>p.id===id)){const p=new PlantLife();p.id=id;p.name=list.find(p=>p.id===id)!.name;n.plants.push(p);}}
  else{n.petId=id;if(!n.pets.some(p=>p.id===id)){const p=new PetLife();p.id=id;p.name=list.find(p=>p.id===id)!.name;n.pets.push(p);}}
  return n;
}
export function careCount(s: GardenState,kind: string,target: string,now: number=Date.now()): number {return s.care.filter(c=>c.day===dayKey(now)&&c.kind===kind&&c.target===target).length;}
export function dew(s: GardenState,now: number=Date.now()): number {
  const earned=Math.min(8,Math.floor(waterTotal(s,dayKey(now))/150));
  return Math.max(0,earned-s.care.filter(c=>c.day===dayKey(now)&&c.kind==='water').length);
}
export function treats(s: GardenState): number {return Math.max(0,3+s.earned.length-s.spentTreats);}
export function rewardTask(s: GardenState,t: TaskRecord,now: number=Date.now()): GardenState {
  const n=garden(s);if(t.status!=='已完成'||n.completedIds.includes(t.id)){return n;}
  n.completedIds.push(t.id);
  if(n.earned.filter(e=>e.day===dayKey(now)).length<4){const e=new EarnedTreat();e.taskId=t.id;e.day=dayKey(now);n.earned.push(e);}return n;
}
export function careFor(s: GardenState,kind: string,now: number=Date.now()): GardenState {
  const n=garden(s);const isPlant=kind==='water'||kind==='sun';const target=isPlant?n.plantId:n.petId;
  const count=careCount(n,kind,target,now);
  if(kind==='water') {if(count>=3){throw new Error('今天已经浇过三次，明天再来看看它');}if(dew(n,now)<1){throw new Error('今天每记录150 mL可获得一滴露珠，每日最多8滴');}plantOf(n).growth++;}
  else if(kind==='sun'){if(count>=1){throw new Error('今天已经晒过太阳了');}plantOf(n).growth++;}
  else if(kind==='feed'||kind==='play'){if(count>=(kind==='feed'?3:5)){throw new Error('它已经很满足了，换个互动吧');}if(treats(n)<1){throw new Error('完成一条日程可获得一份心意，每日最多四份；抚摸随时可用');}n.spentTreats++;petOf(n).bond+=kind==='feed'?2:3;}
  else if(kind==='stroke'){if(count<5){petOf(n).bond++;}}
  else{throw new Error('未知的互动');}
  if(kind==='stroke'&&count>=5){return n;}
  const c=new Care();c.day=dayKey(now);c.kind=kind;c.target=target;c.at=now;n.care=n.care.filter(v=>v.at>now-31*86400000);n.care.push(c);
  // Older decorative strokes have no spendable value; new care records retain the reward ledger.
  return n;
}
export function renameLife(s: GardenState,name: string,plant: boolean): GardenState {const n=garden(s);name=name.trim().slice(0,16);if(!name){throw new Error('名字不能为空');}if(plant){plantOf(n).name=name;n.plantName=name;}else{petOf(n).name=name;n.petName=name;}return n;}
export function recordWater(s: GardenState,ml: number,at: number,now: number=Date.now()): GardenState {
  if(!Number.isFinite(at)||at>now+60000||at<now-30*86400000){throw new Error('可补记最近30天，不能记录未来时间');}
  if(!Number.isFinite(ml)||ml<10||ml>1000){throw new Error('每次记录10至1000 mL');}
  if(waterTotal(s,dayKey(at))+Math.round(ml)>5000){throw new Error('当天记录最多5000 mL，请核对水量或撤销误记');}
  const n=garden(s);const d=new Drink();d.id=now.toString(36)+'-'+Math.random().toString(36).slice(2,9);d.at=at;d.ml=Math.round(ml);n.drinks.push(d);return n;
}
export function undoWater(s: GardenState,id: string): GardenState {const n=garden(s);n.drinks=n.drinks.filter(d=>d.id!==id);return n;}
export function growthStage(s: GardenState): number {return Math.min(3,Math.floor(plantOf(s).growth/4));}
export function quietHour(hour: number,start: number,end: number): boolean {return start===end?false:start<end?hour>=start&&hour<end:hour>=start||hour<end;}
export function gardenReminderTimes(s: GardenState,now: number): number[] {
  if(!s.waterReminder){return [];}
  if(![s.waterStart,s.waterEnd,s.waterInterval,s.waterQuietStart,s.waterQuietEnd].every(Number.isFinite)||s.waterStart<0||s.waterEnd>23||s.waterStart>=s.waterEnd||s.waterInterval<30||s.waterQuietStart<0||s.waterQuietStart>23||s.waterQuietEnd<0||s.waterQuietEnd>23){throw new Error('请检查提醒时段、免打扰和间隔，间隔至少30分钟');}
  const out: number[]=[];for(let i=0;i<3;i++){const a=new Date(now);a.setDate(a.getDate()+i);a.setHours(s.waterStart,0,0,0);const end=new Date(a);end.setHours(s.waterEnd,0,0,0);for(let at=a.getTime();at<=end.getTime();at+=s.waterInterval*60000){if(at>now+10000&&!quietHour(new Date(at).getHours(),s.waterQuietStart,s.waterQuietEnd)){out.push(at);}}}return out.slice(0,12);
}
