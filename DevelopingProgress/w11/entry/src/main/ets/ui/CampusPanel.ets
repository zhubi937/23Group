import { CampusCache,CampusCourse,CampusExam,CampusAssignment,CampusChange,CampusPart,CampusTerm,TermConfig,parseClocks,semesterDate,weekNow,officialClocks,expandCourse,campusWeekCourses } from '../domain/CampusSync';
import { dayKey } from '../domain/Companion';
import { ThemePalette,themeById,themeSurface,ThemeSurface } from './Appearance';
@Component
export struct CampusPanel {
  @Prop @Watch('cacheChanged') cache: CampusCache=new CampusCache();
  @Prop palette: ThemePalette=themeById('cream-brown');
  @Prop dark: boolean=false;
  @Prop syncing: boolean=false;
  @Prop status: string='';
  onSync: ()=>void=()=>{};
  onBack: ()=>void=()=>{};
  onLocal: ()=>void=()=>{};
  onTerm: (term: string)=>void=()=>{};
  onAccept: (id: string)=>void=()=>{};
  onImport: (kind: string,id: string)=>void=()=>{};
  onConfig: (config: TermConfig)=>void=()=>{};
  @State tab: string='课表';
  @State week: number=1;
  @State termPicker: boolean=false;
  @State weekPicker: boolean=false;
  @State list: boolean=false;
  @State sheetOpen: boolean=false;
  @State sheetMode: string='detail';
  private pendingKind: string='';
  private pendingId: string='';
  @State detailTitle: string='';
  @State detailLines: string[]=[];
  @State detailId: string='';
  @State detailKind: string='';
  @State clockMode: string='custom';
  private viewTerm: string='';
  private weekInitialized: boolean=false;
  @State monday: string='';
  @State clockText: string='';
  @State error: string='';
  aboutToAppear(): void {this.cacheChanged();}
  private cacheChanged(): void {
    if(this.viewTerm!==this.cache.term){this.viewTerm=this.cache.term;this.weekInitialized=false;this.week=1;}
    if(!this.weekInitialized&&this.cache.term===this.cache.currentTerm&&this.cache.currentWeek>0){this.week=this.cache.currentWeek;this.weekInitialized=true;}
    else if(!this.weekInitialized&&this.cache.configs.some(c=>c.term===this.cache.term)){this.week=weekNow(this.cache.configs.find(c=>c.term===this.cache.term));this.weekInitialized=true;}
  }
  private useWeek(w: number): void {this.week=w;this.weekInitialized=true;}
  private useOfficialClocks(): void {try{const campus=this.cache.courses.find(c=>/兴庆|雁塔/.test(c.campus))?.campus||'';this.clockText=officialClocks(dayKey(),campus).map(c=>c.section+' '+c.start+'-'+c.end).join('\n');this.clockMode='xjtu-seasonal-2026';this.error='已采用教务处2026作息，展开时按每次上课日期切换季节。';}catch(e){this.error=(e as Error).message;}}

  private c(): ThemeSurface{return themeSurface(this.palette,this.dark);}
  private courses(): CampusCourse[]{return campusWeekCourses(this.cache,this.week);}
  private inWeek(c: CampusCourse): boolean {try{return c.date>=semesterDate(this.mondayValue(),this.week,1)&&c.date<=semesterDate(this.mondayValue(),this.week,7);}catch(_){return false;}}
  private mondayValue(): string {return this.cache.configs.find(c=>c.term===this.cache.term)?.monday||'';}
  private assignments(): CampusAssignment[]{return this.cache.assignments.filter(a=>!a.term||a.term===this.cache.term).slice().sort((a,b)=>(a.deadline||'9999').localeCompare(b.deadline||'9999'));}
  private exams(): CampusExam[]{return this.cache.exams.filter(e=>e.term===this.cache.term).slice().sort((a,b)=>(a.date+a.start).localeCompare(b.date+b.start));}
  private sections(): number[]{const max=Math.max(12,...this.courses().map(c=>c.last));const out:number[]=[];for(let i=1;i<=max;i++){out.push(i);}return out;}
  private showCourse(c: CampusCourse): void {this.detailTitle=c.name;this.detailLines=[c.teacher?'教师：'+c.teacher:'教师信息待补充','地点：'+(c.location||'待公布'),'星期'+['','一','二','三','四','五','六','日'][c.weekday]+' · 第'+c.first+'—'+c.last+'节','周次：'+c.weeks.join('、'),c.date?'日期：'+c.date:'按学期周次显示'];const config=this.cache.configs.find(v=>v.term===c.term);if(config){try{const local=expandCourse(c,config).find(v=>v.date===semesterDate(config.monday,this.week,c.weekday));if(local){this.detailLines.push(local.date+' '+local.start+'—'+local.end);}}catch(_){this.detailLines.push('可在学期设置中核对节次时刻');}}if(c.note){this.detailLines.push(c.note);}this.detailKind='course';this.detailId=c.originalId||c.id;this.sheetMode='detail';this.sheetOpen=true;}
  private showAssignment(a: CampusAssignment): void {this.detailTitle=a.title;this.detailLines=['课程：'+(a.course||'待核对'),'截止：'+(a.deadline||'尚未公布'),a.submitted?'校方标记：已提交':'校方标记：待处理',a.description||'暂无作业说明'];this.detailKind='assignment';this.detailId=a.id;this.sheetMode='detail';this.sheetOpen=true;}
  private showExam(e: CampusExam): void {this.detailTitle=e.name;this.detailLines=[e.type||'考试安排',e.date+' '+e.start+(e.end?'—'+e.end:''),'地点：'+(e.location||'待公布'),'座位号：'+(e.seat||'待公布')];this.detailKind='exam';this.detailId=e.id;this.sheetMode='detail';this.sheetOpen=true;}
  private showProfile(): void {const p=this.cache.person;this.detailTitle='校园资料';this.detailLines=['姓名：'+(p.name||'尚未同步'),'学号：'+(p.studentId||'尚未连接'),'学校：西安交通大学','学院：'+(p.department||'校方未提供'),'班级：'+(p.className||'校方未提供'),'性别：'+(p.gender||'校方未提供')];this.detailKind='';this.sheetMode='detail';this.sheetOpen=true;}
  private describe(kind: string,value: string): string {if(!value){return '校方已不再返回这条安排';}if(kind==='courses'){const c=JSON.parse(value) as CampusCourse;return c.name+' · 周'+c.weekday+' 第'+c.first+'—'+c.last+'节 · '+c.location+' · 第'+c.weeks.join(',')+'周';}if(kind==='exams'){const e=JSON.parse(value) as CampusExam;return e.name+' · '+e.date+' '+e.start+'—'+e.end+' · '+e.location+' 座位'+e.seat;}const a=JSON.parse(value) as CampusAssignment;return a.title+' · '+a.deadline+' · '+a.description;}
  private openConfig(): void {const config=this.cache.configs.find(c=>c.term===this.cache.term);this.monday=config?.monday||'';this.clockMode=config?.clockMode||'custom';this.clockText=config?.clocks.map(c=>c.section+' '+c.start+'-'+c.end).join('\n')||'';this.error='';if(this.clockMode==='xjtu-seasonal-2026'){this.useOfficialClocks();}this.sheetMode='config';this.sheetOpen=true;}
  private saveConfig(): void {try{semesterDate(this.monday.trim(),1,1);const c=new TermConfig();c.term=this.cache.term;c.monday=this.monday.trim();c.clocks=parseClocks(this.clockText);c.clockMode=this.clockMode;this.onConfig(c);this.sheetOpen=false;this.week=weekNow(c);}catch(e){this.error=(e as Error).message;}}
  @Builder
  button(label: string,run: ()=>void) {Button(label).fontSize(12).height(36).backgroundColor(this.c().soft).fontColor(this.c().ink).onClick(run)}
  @Builder
  liveButton(label: ()=>string,run: ()=>void) {Button(label()).fontSize(12).height(36).backgroundColor(this.c().soft).fontColor(this.c().ink).onClick(run)}
  @Builder
  detailSheet(){Scroll(){Column({space:17}){Text(this.detailTitle).fontSize(24).fontWeight(FontWeight.Medium).fontColor(this.c().ink).width('100%');ForEach(this.detailLines,(line:string)=>{Text(line).fontSize(15).fontColor(this.c().ink).width('100%');});if(this.detailKind){Button(this.detailKind==='course'?'加入本地课表':'核对并加入日程').fontSize(14).width('100%').backgroundColor(this.c().accent).fontColor(this.c().onAccent).onClick(()=>{this.pendingKind=this.detailKind;this.pendingId=this.detailId;this.sheetOpen=false;});Text('再次导入会检查来源，已保存的手工修改不会被同步覆盖。').fontSize(12).fontColor(this.c().muted);}}.padding(24).width('100%')}.width('100%').height('100%')}
  @Builder
  configSheet(){Scroll(){Column({space:14}){Text('学期与节次').fontSize(24).fontColor(this.c().ink);Text('用于周次换算和加入日历。以校方实际日期、时刻为准。').fontSize(12).fontColor(this.c().muted);TextInput({text:this.monday,placeholder:'第一周周一，例如 2026-09-07'}).fontColor(this.c().ink).backgroundColor(this.c().soft).onChange((v:string)=>{this.monday=v;});TextArea({text:this.clockText,placeholder:'每行一节，以校方作息填写\n格式示例：1 08:00-08:50'}).height(240).fontColor(this.c().ink).backgroundColor(this.c().soft).onChange((v:string)=>{this.clockText=v;this.clockMode='custom';});if(this.cache.term==='2026-2027-1'){this.button('采用教务处2026作息',()=>this.useOfficialClocks());Text('适用已核对的兴庆、雁塔校区；创新港请填写实际节次。').fontSize(11).fontColor(this.c().muted);}if(this.error){Text(this.error).fontSize(13).fontColor(this.c().accent);}Button('保存').width('100%').fontColor(this.c().onAccent).backgroundColor(this.c().accent).onClick(()=>this.saveConfig());}.padding(24).width('100%')}.width('100%').height('100%')}
  @Builder
  panelSheet(){if(this.sheetMode==='config'){this.configSheet();}else{this.detailSheet();}}
  @Builder
  grid(){Row({space:3}){
    Column(){Text('节').fontSize(11).height(28).fontColor(this.c().muted);ForEach(this.sections(),(n:number)=>{Text(String(n)).fontSize(11).fontColor(this.c().muted).height(48).width(22).textAlign(TextAlign.Center);});}.width(24);
    ForEach([1,2,3,4,5,6,7],(day:number)=>{Column({space:0}){
      Text(['','一','二','三','四','五','六','日'][day]).fontSize(12).fontColor(this.c().ink).height(28);
      Stack({alignContent:Alignment.TopStart}){
        Column(){ForEach(this.sections(),()=>{Column().width('100%').height(48).border({width:0.4,color:this.c().line});});}.width('100%');
        ForEach(this.courses().filter(c=>c.weekday===day),(c:CampusCourse)=>{Column({space:3}){Text(c.name).fontSize(10).fontWeight(FontWeight.Medium).fontColor(this.c().ink).maxLines(3).textOverflow({overflow:TextOverflow.Ellipsis});Text(c.location||'地点待定').fontSize(9).fontColor(this.c().muted).maxLines(2).textOverflow({overflow:TextOverflow.Ellipsis});}.padding(4).width('96%').height(Math.max(44,(c.last-c.first+1)*48-3)).backgroundColor(this.c().soft).borderRadius(9).position({x:1,y:(c.first-1)*48+1}).onClick(()=>this.showCourse(c));},(c:CampusCourse)=>c.id);
      }.width('100%').height(this.sections().length*48)
    }.layoutWeight(1);},(day:number)=>String(day));
  }.width('100%')}
  build(){Refresh({refreshing:this.syncing}){Scroll(){Column({space:16}){
    Row(){this.button('返回',this.onBack);Text('我的校园').fontSize(26).fontWeight(FontWeight.Bold).fontColor(this.c().ink).layoutWeight(1).margin({left:12});this.button('资料',()=>this.showProfile());this.button('本地',this.onLocal);}.width('100%');
    Row(){Column({space:4}){Text(this.cache.person.studentId?(this.cache.person.name||'校园账号'):'连接西安交通大学').fontSize(16).fontColor(this.c().ink);Text(this.cache.updatedAt?'上次同步 '+new Date(this.cache.updatedAt).toLocaleString():'首次连接后，信息会显示在这里').fontSize(11).fontColor(this.c().muted);}.alignItems(HorizontalAlign.Start).layoutWeight(1);this.liveButton(()=>this.syncing?'同步中':'同步',this.onSync);}.padding(16).width('100%').backgroundColor(this.c().paper).borderRadius(21);
    if(this.status){Text(this.status).fontSize(12).fontColor(this.c().muted).width('100%');}
    ForEach(this.cache.parts.filter((p:CampusPart)=>!p.complete),(p:CampusPart)=>{Text((p.key==='courses'?'课表':p.key==='exams'?'考试':p.key==='assignments'?'作业':'资料')+'：'+p.error).fontSize(12).fontColor(this.c().accent).width('100%');},(p:CampusPart)=>p.key);
    Row({space:8}){ForEach(['课表','作业','考试','变更'],(tab:string)=>{Button(tab+(tab==='变更'&&this.cache.changes.length?' '+this.cache.changes.length:'')).fontSize(13).layoutWeight(1).backgroundColor(this.tab===tab?this.c().accent:this.c().soft).fontColor(this.tab===tab?this.c().onAccent:this.c().ink).onClick(()=>{this.tab=tab;});});}.width('100%');
    Row(){this.liveButton(()=>this.cache.term||'选择学期',()=>{this.termPicker=!this.termPicker;});Blank();this.button('学期设置',()=>this.openConfig());}.width('100%');
    if(this.termPicker){this.button('自动选择当前学期',()=>{this.termPicker=false;this.onTerm('');});ForEach(this.cache.terms.slice().sort((a:CampusTerm,b:CampusTerm)=>b.id.localeCompare(a.id)),(t:CampusTerm)=>{Button(t.name||t.id).width('100%').fontSize(13).backgroundColor(this.c().paper).fontColor(this.c().ink).onClick(()=>{this.termPicker=false;this.onTerm(t.id);this.week=1;});},(t:CampusTerm)=>t.id);}
    if(this.tab==='课表'){
      Row({space:8}){this.button('上一周',()=>{this.useWeek(Math.max(1,this.week-1));});Button('第 '+this.week+' 周 ⌄').fontSize(15).fontColor(this.c().ink).backgroundColor(Color.Transparent).layoutWeight(1).onClick(()=>{this.weekPicker=!this.weekPicker;});this.button('下一周',()=>{this.useWeek(Math.min(60,this.week+1));});}.width('100%');
      if(this.weekPicker){Flex({wrap:FlexWrap.Wrap,justifyContent:FlexAlign.SpaceBetween}){ForEach([1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20],(w:number)=>{Button(String(w)).fontSize(13).width('18%').height(36).margin({bottom:7}).fontColor(this.week===w?this.c().onAccent:this.c().ink).backgroundColor(this.week===w?this.c().accent:this.c().soft).onClick(()=>{this.useWeek(w);this.weekPicker=false;});});}.width('100%');}
      Row(){Text(this.courses().length+' 条安排').fontSize(12).fontColor(this.c().muted);Blank();this.liveButton(()=>this.list?'周课表':'列表',()=>{this.list=!this.list;});}.width('100%');
      if(!this.courses().length){Text('这一周没有已同步课程。可切换周次，或连接账号同步。').fontSize(14).fontColor(this.c().muted).padding({top:40,bottom:40});}
      else if(this.list){ForEach(this.courses(),(c:CampusCourse)=>{Column({space:6}){Text(c.name).fontSize(16).fontColor(this.c().ink);Text('星期'+c.weekday+' 第'+c.first+'—'+c.last+'节 · '+c.location).fontSize(12).fontColor(this.c().muted);}.padding(16).width('100%').backgroundColor(this.c().paper).borderRadius(18).onClick(()=>this.showCourse(c));},(c:CampusCourse)=>c.id);}
      else{this.grid();Text('点击课程查看详情；同一时段有多条安排时，可切到列表查看。').fontSize(11).fontColor(this.c().muted);}
    }else if(this.tab==='作业'){
      if(!this.assignments().length){Text('暂无已同步作业。空白或同步失败不会删除旧记录。').fontSize(14).fontColor(this.c().muted).padding(35);}
      ForEach(this.assignments(),(a:CampusAssignment)=>{Column({space:8}){Text(a.title).fontSize(17).fontColor(this.c().ink).width('100%');Text(a.course||'课程待核对').fontSize(12).fontColor(this.c().muted).width('100%');Text('截止 '+(a.deadline||'未公布')+(a.submitted?' · 已提交':'')).fontSize(13).fontColor(this.c().accent).width('100%');}.padding(18).width('100%').backgroundColor(this.c().paper).borderRadius(21).onClick(()=>this.showAssignment(a));},(a:CampusAssignment)=>a.id);
    }else if(this.tab==='考试'){
      if(!this.exams().length){Text('暂无已同步考试。具体安排以校方发布为准。').fontSize(14).fontColor(this.c().muted).padding(35);}
      ForEach(this.exams(),(e:CampusExam)=>{Column({space:9}){Text(e.name).fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.c().ink).width('100%');Text(e.date+' '+e.start+(e.end?'—'+e.end:'')).fontSize(15).fontColor(this.c().accent).width('100%');Text((e.location||'地点待公布')+(e.seat?' · 座位 '+e.seat:'')).fontSize(13).fontColor(this.c().muted).width('100%');if(e.type){Text(e.type).fontSize(12).fontColor(this.c().muted);}}.padding(18).width('100%').backgroundColor(this.c().paper).borderRadius(21).onClick(()=>this.showExam(e));},(e:CampusExam)=>e.id);
    }else{
      if(!this.cache.changes.length){Text('目前没有待核对的变化。').fontSize(14).fontColor(this.c().muted).padding(40);}
      ForEach(this.cache.changes,(c:CampusChange)=>{Column({space:10}){Text(c.label).fontSize(17).fontColor(this.c().ink).width('100%');Text('原来：'+this.describe(c.kind,c.before)).fontSize(12).fontColor(this.c().muted).width('100%');Text('最新：'+this.describe(c.kind,c.after)).fontSize(12).fontColor(this.c().accent).width('100%');this.button(c.removed?'确认移除校园缓存':'采用校方最新值',()=>this.onAccept(c.id));Text('只更新校园缓存，不直接覆盖已保存日程。').fontSize(11).fontColor(this.c().muted);}.padding(18).width('100%').backgroundColor(this.c().paper).borderRadius(21);},(c:CampusChange)=>c.id);
    }
  }.padding({left:18,right:18,top:16,bottom:32}).width('100%')}.width('100%').height('100%').align(Alignment.TopStart).scrollBar(BarState.Off)}.width('100%').height('100%').onRefreshing(this.onSync)
  .bindSheet($$this.sheetOpen,this.panelSheet(),{height:this.sheetMode==='config'?'90%':'70%',dragBar:true,showClose:true,backgroundColor:this.c().background,onDisappear:()=>{if(this.pendingKind){const kind=this.pendingKind,id=this.pendingId;this.pendingKind='';this.pendingId='';this.onImport(kind,id);}}})
  }
}
