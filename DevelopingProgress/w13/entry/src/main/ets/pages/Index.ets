import { taskPresentation,coreTitle,upcomingExam } from '../domain/TaskPresentation';
import { resetLocalData } from '../domain/PrivacyReset';
import { fileIo, fileUri } from '@kit.CoreFileKit';
import { LifestylePanel } from '../ui/LifestylePanel';
import { CampusPanel } from '../ui/CampusPanel';
import { CampusSession } from '../ui/CampusSession';
import { acceptsDemoLogin, DEMO_OWNER, DEMO_USER, refreshDemoCache } from '../domain/CampusDemo';
import { GardenState,garden,rewardTask,gardenReminderTimes,recordWater } from '../domain/Lifestyle';
import { CampusCache,CampusBatch,CampusAssignment,CampusExam,TermConfig,reconcileCampusAssignment,cloneCampusCache,mergeCampusBatch,acceptCampusChange,shouldSync,expandCourse } from '../domain/CampusSync';
import { CampusWeb } from '../ui/CampusWeb';
import {
  KeyboardAvoidMode, window
}
from '@kit.ArkUI';
import {
  common, ConfigurationConstant
}
from '@kit.AbilityKit';
import {
  BusinessError, deviceInfo
}
from '@kit.BasicServicesKit';
import {
  webview
}
from '@kit.ArkWeb';
import {
  PlannerDock
}
from '../ui/PlannerDock';
import {
  PdfHost
}
from '../ui/PdfHost';
import {
  CameraCapture
}
from '../ui/CameraCapture';
import {
  TaskListData
}
from '../ui/ListData';
import {
  canCommitText
}
from '../domain/TextEntry';
import {
  ThemePalette, ThemeSurface, THEMES, themeById, themeSurface
}
from '../ui/Appearance';
import { AgendaSummary, tasksForDay, agendaSummary, monthCells, shiftMonth, scheduleDay } from '../domain/Agenda';
import { iconTint } from '../ui/IconTint';
import {
  Repository
}
from '../data/Repository';
import {
  Images
}
from '../platform/Images';
import {
  AppearanceStore
}
from '../platform/AppearanceStore';
import {
  Documents
}
from '../platform/Documents';
import {
  Recognition
}
from '../platform/Recognition';
import {
  Reminders
}
from '../platform/Reminders';
import {
  Permissions, PermissionState
}
from '../platform/Permissions';
import {
  loadModels
}
from '../platform/ModelLoader';
import {
  analyzeAsync
}
from '../platform/Semantics';
import {
  TaskRecord, SourceRecord, OcrLine, HistoryRecord, cloneTask, setField, fieldValue, FIELD_KEYS, FIELD_LABELS, uid
}
from '../domain/Models';
import {
  validateTask
}
from '../domain/Rules';
import {
  rankMatches
}
from '../domain/Association';
import {
  Profile, Preferences, CompanionState, Drink, Fortune, fortune, dayKey, waterTotal, addDrink, completionReward, waterTimes
}
from '../domain/Companion';
import {
  TASK_TYPES, eventAt, timeConflicts, mergeUpdate, updateIntent, Course
}
from '../domain/Timeline';
import {
  SemanticEngine
}
from '../domain/Neural';
import {
  CAMPUS_JW, CAMPUS_LMS, loginPage, CampusSnapshot, CampusReadResult, readCampusSnapshot, mergeCampusCourses, campusTaskText, campusTaskHeading, parseIcs
}
from '../domain/Campus';
@Entry
@Component
struct Index {
  @State ready: boolean=false;
  @State busy: boolean=false;
  @State launch: boolean=true;
  @State launchOpacity: number=1;
  @State launchCover: number=1;
  @State currentTab: number=0;
  @State dockProgress: number=0;
  @State screen: string='home';
  @State @Watch('refreshAgenda') selectedDay: string=dayKey();
  @State calendarMonth: string=dayKey().slice(0,7);
  @State @Watch('refreshAgenda') category: string='全部';
  @State @Watch('refreshAgenda') showUndated: boolean=false;
  @State recordReturn: string='detail';
  @State overview: AgendaSummary=new AgendaSummary();
  @State undatedCount: number=0;
  @State markedDays: string[]=[];
  @State query: string='';
  @State @Watch('refreshAgenda') tasks: TaskRecord[]=[];
  @State deleted: TaskRecord[]=[];
  @State courses: Course[]=[];
  @State preferences: Preferences=new Preferences();
  @State profile: Profile=new Profile();
  @State failedAvatarPath: string='';
  @State companion: GardenState=new GardenState();
  @State campusCache: CampusCache=new CampusCache();
  @State campusSyncing: boolean=false;
  private campusInteractive: boolean=false;
  @State campusPage: string='课表';
  @State campusAuth: boolean=false;
  @State campusLoginChoice: string='school';
  @State demoUsername: string='';
  @State demoPassword: string='';
  @State demoLoginError: string='';
  @State campusRequest: number=0;
  @State campusSyncHint: string='下拉同步课表、作业和考试';
  private campusSequence: number=0;
  private funWrites: Promise<void>=Promise.resolve();
  @State palette: ThemePalette=themeById('cream-brown');
  @State permission: PermissionState=new PermissionState();
  @State daily: Fortune=fortune('guest');
  @State revealed: boolean=false;
  @State petScale: number=1;
  @State message: string='';
  @State sheetOpen: boolean=false;
  @State sheetMode: string='import';
  @State sheetHeight: number=420;
  @State baseHeight: number=800;
  @State draft: TaskRecord=new TaskRecord();
  @State active: SourceRecord=new SourceRecord();
  @State original: TaskRecord=new TaskRecord();
  @State transcript: string='';
  @State pending: TaskRecord[]=[];
  @State pendingIndex: number=0;
  @State warnings: string[]=[];
  @State history: HistoryRecord[]=[];
  @State selectedKeys: string[]=[];
  @State matched: TaskRecord[]=[];
  @State campusUrl: string=CAMPUS_JW;
  @State campusStatus: string='在校方页面登录，打开个人信息、课表或作业页';
  @State campusText: string='';
  @State campusStudent: string='';
  @State campusName: string='';
  @State campusCourses: Course[]=[];
  @State campusSelected: string[]=[];
  @State campusWarnings: string[]=[];
  private campusResult: CampusReadResult=new CampusReadResult();
  private campusSessionOwner: string='';
  private campusReadOwner: string='';
  @State customWater: string='250';
  @StorageLink('systemDark') @Watch('applyChrome') systemDark: boolean=false;
  @StorageLink('foregroundTick') @Watch('resumeServices') foregroundTick: number=0;
  private context: common.UIAbilityContext|null=null;
  private repo: Repository=new Repository();
  private recognition: Recognition=new Recognition();
  private reminders: Reminders=new Reminders();
  private permissions: Permissions=new Permissions();
  private engine: SemanticEngine=new SemanticEngine();
  private images: Images|null=null;
  private documents: Documents|null=null;
  private taskData: TaskListData=new TaskListData();
  private queryTimer: number=-1;
  private swiper: SwiperController=new SwiperController();
  private dirty: boolean=false;
  private confirmOpen: boolean=false;
  private dateTimer: number=-1;
  private fortuneDay: string=dayKey();
  private owner: string='guest';
  aboutToAppear(): void {
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
    this.initialize();
  }
  aboutToDisappear(): void {
    clearInterval(this.dateTimer);
    clearTimeout(this.queryTimer);
  }
  onPageShow(): void {
    if(this.ready) {
      this.refreshPermissions();
      this.autoCampus();
      this.autoWaterReminders();
    }
  }
  private resumeServices(): void {
    if(this.ready){this.refreshPermissions();this.autoCampus();this.autoWaterReminders();}
  }
  onBackPress(): boolean {
    if(this.campusAuth){this.cancelCampusSync();return true;}
    if(this.sheetOpen){
      this.closeSheet();
      return true;
    }
    if(this.screen!=='home'){
      this.screen='home';
      return true;
    }
    return false;
  }
  private dark(): boolean {
    return this.preferences.mode==='night'||(this.preferences.mode==='system'&&this.systemDark);
  }
  private ink(): string {
    return this.colors().ink;
  }
  private secondary(): string {
    return this.colors().muted;
  }
  private card(): string {
    return this.colors().paper;
  }
  private lineColor(): string {
    return this.colors().line;
  }
  private accent(): string {
    return this.colors().accent;
  }
  private colors(): ThemeSurface {
    return themeSurface(this.palette,this.dark());
  }
  private applyChrome(): void {
    if(!this.context){return;}
    window.getLastWindow(this.context).then((current:window.Window)=>{
      const colors=this.colors();
      current.setWindowBackgroundColor(colors.background);
      return current.setWindowSystemBarProperties({statusBarColor:colors.background,statusBarContentColor:colors.ink,
        navigationBarColor:colors.background,navigationBarContentColor:colors.ink});
    }).catch(()=>{});
  }
  private motif(): Resource {
    if(this.palette.id==='rose-gold'){return $r('app.media.motif_rose');}
    if(this.palette.id==='morandi-blue'){return $r('app.media.motif_blue');}
    if(this.palette.id==='matcha'){return $r('app.media.motif_matcha');}
    if(this.palette.id==='mist-purple'){return $r('app.media.motif_purple');}
    if(this.palette.id==='moon-silver'){return $r('app.media.motif_silver');}
    if(this.palette.id==='apricot'){return $r('app.media.motif_apricot');}
    return $r('app.media.motif_cream');
  }
  private selectedLabel(): string {
    if(this.category==='已提交'){return '已提交作业';}
    if(this.showUndated){return '时间待定';}
    if(this.selectedDay===dayKey()){return '未提交作业与今天安排';}
    return '未提交作业与'+Number(this.selectedDay.slice(5,7))+'月'+Number(this.selectedDay.slice(8))+'日安排';
  }
  private openCalendar(): void {
    this.calendarMonth=this.selectedDay.slice(0,7);
    this.showUndated=false;
    this.screen='schedule';
  }
  private toast(value: string): void {
    this.message=value;
    this.getUIContext().getPromptAction().showToast({
      message:value,duration:3000
    });
  }
  private fail(e: Object): void {
    this.toast((e as BusinessError).message||String(e));
  }
  private async initialize(): Promise<void> {
    try {
      this.context=this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.images=new Images(this.context);
      this.documents=new Documents(this.context);
      this.recognition.setContext(this.context);
      this.reminders.setContext(this.context);
      await this.repo.open(this.context);
      const remembered=await this.repo.deviceValue('activeOwner');
      if(remembered){
        this.owner=remembered;
        this.repo.setOwner(remembered);
      }
      await this.loadAccount();
      try{
        this.engine=await loadModels(this.context);
      }
      catch(e){
        this.fail(e);
      }
      await this.refreshPermissions();
      await this.reload();
      this.ready=true;
      this.autoCampus();
      this.autoWaterReminders();
      this.getUIContext().animateTo({
        duration:this.preferences.reduceMotion?0:350,curve:Curve.EaseOut
      },()=>{
        this.launchOpacity=1;
      });
      setTimeout(()=>{
        this.getUIContext().animateTo({
          duration:this.preferences.reduceMotion?0:400
        },()=>{
          this.launchCover=0;
        });
        setTimeout(()=>{
          this.launch=false;
        },425);
      },3000);
      this.dateTimer=setInterval(()=>{
        this.autoWaterReminders();
        const today=dayKey();
        if(today!==this.fortuneDay){
          this.fortuneDay=today;
          this.daily=fortune(this.owner);
          this.revealed=false;
        }
      },60000);
    }
    catch(e){
      this.launch=false;
      this.fail(e);
    }
  }
  private async loadAccount(): Promise<void> {
    const p=await this.repo.readValue('profile'),s=await this.repo.readValue('settings'),f=await this.repo.readValue('fun'),c=await this.repo.readValue('courses');
    this.profile=p?JSON.parse(p) as Profile:new Profile();
    this.profile.ownerId=this.owner;
    this.preferences=s?JSON.parse(s) as Preferences:new Preferences();
    this.companion=garden(f?JSON.parse(f) as CompanionState:new CompanionState());
    const campus=await this.repo.readValue('campus11');
    this.campusCache=campus?cloneCampusCache(JSON.parse(campus) as CampusCache):new CampusCache();
    this.campusSyncHint=this.owner===DEMO_OWNER?'本地演示 · 虚构数据':'下拉同步课表、作业和考试';
    this.courses=c?JSON.parse(c) as Course[]:[];
    if(!s && this.owner==='guest' && this.context){
      const legacy=await new AppearanceStore().open(this.context);
      this.preferences.themeId=legacy.themeId;
      this.preferences.clearGlass=legacy.clearGlass;
      this.preferences.reduceMotion=legacy.reduceMotion;
    }
    this.palette=themeById(this.preferences.themeId);
    this.daily=fortune(this.owner);
    this.revealed=(await this.repo.readValue('fortune'))===dayKey();
    this.applyMode();
    this.applyChrome();
  }
  private async reload(): Promise<void> {
    const all=await this.repo.tasks(true);
    this.tasks=all.filter((t:TaskRecord)=>t.status!=='已删除');
    this.deleted=all.filter((t:TaskRecord)=>t.status==='已删除');
  }
  private async refreshPermissions(): Promise<void> {
    try{
      this.permission=await this.permissions.read();
    }
    catch(e){
      this.fail(e);
    }
  }
  private applyMode(): void {
    if(this.context){
      this.context.getApplicationContext().setColorMode(this.preferences.mode==='system'?ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET:this.preferences.mode==='night'?ConfigurationConstant.ColorMode.COLOR_MODE_DARK:ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    }
  }
  private async saveSettings(): Promise<void> {
    this.getUIContext().animateTo({duration:this.preferences.reduceMotion?0:650,curve:Curve.EaseInOut},()=>{this.palette=themeById(this.preferences.themeId);});
    this.applyChrome();
    try{
      await this.repo.writeValue('settings',JSON.stringify(this.preferences));
    }
    catch(e){
      this.fail(e);
    }
  }
  private changeMode(mode: string): void {
    const p=JSON.parse(JSON.stringify(this.preferences)) as Preferences;
    p.mode=mode;
    this.getUIContext().animateTo({duration:this.preferences.reduceMotion?0:650,curve:Curve.EaseInOut},()=>{this.preferences=p;});
    this.applyMode();
    this.saveSettings();
  }
  private async saveFun(): Promise<void> {
    const owner=this.owner,value=JSON.stringify(this.companion);
    this.funWrites=this.funWrites.catch(()=>{}).then(async()=>{if(owner!==this.owner){throw new Error('账号已切换，本次操作未写入其他账号');}await this.repo.writeValue('fun',value);});
    await this.funWrites;
  }
  private async commitGarden(next: GardenState): Promise<void> {
    if(this.busy){return;}const before=this.companion,owner=this.owner;
    this.companion=next;
    try{await this.saveFun();}catch(e){if(owner===this.owner&&this.companion===next){this.companion=before;}this.fail(e);}
  }
  private selectTab(index: number): void {
    this.swiper.changeIndex(index,!this.preferences.reduceMotion);
  }
  private days(): string[] {
    const d=new Date(this.selectedDay+'T12:00:00');
    d.setDate(d.getDate()-(d.getDay()+6)%7);
    const out:string[]=[];
    for(let i=0;
    i<7;
    i++){
      out.push(dayKey(d.getTime()));
      d.setDate(d.getDate()+1);
    }
    return out;
  }
  private pickDate(): void {
    DatePickerDialog.show({
      selected:new Date(this.selectedDay+'T12:00:00'),onDateAccept:(date:Date)=>{
        this.selectedDay=dayKey(date.getTime());
      }
    });
  }
  private moveWeek(delta: number): void {
    const d=new Date(this.selectedDay+'T12:00:00');
    d.setDate(d.getDate()+delta*7);
    this.selectedDay=dayKey(d.getTime());
  }
  private refreshAgenda(): void {
    this.taskData.replace(this.dayTasks());
    this.overview=agendaSummary(this.tasks,this.selectedDay,this.showUndated);
    this.undatedCount=tasksForDay(this.tasks,this.selectedDay,'','全部',true).length;
    this.markedDays=Array.from(new Set(this.tasks.filter((task:TaskRecord)=>task.status!=='已取消'&&task.status!=='已删除')
      .map((task:TaskRecord)=>scheduleDay(task)).filter((date:string)=>!!date)));
  }
  private search(value:string): void {
    this.query=value;
    clearTimeout(this.queryTimer);
    this.queryTimer=setTimeout(()=>{
      this.refreshAgenda();
    },150);
  }
  private dayTasks(): TaskRecord[] {
    if(this.category==='已提交'){return this.tasks.filter((t:TaskRecord)=>t.type==='作业'&&t.status==='已完成'&&(!this.query||[t.title,t.notes].join(' ').includes(this.query))).slice().sort((a:TaskRecord,b:TaskRecord)=>b.updatedAt-a.updatedAt);}
    return tasksForDay(this.tasks,this.selectedDay,this.query,this.category,this.showUndated);
  }
  private openSheet(mode: string,full: boolean=false): void {
    this.sheetMode=mode;
    this.sheetHeight=Math.round(this.baseHeight*(mode==='import'?0.62:full?0.92:0.56));
    this.sheetOpen=true;
  }
  private closeSheet(): void {
    if(this.busy){
      this.toast('正在处理，请稍候');
      return;
    }
    if(!this.dirty){
      this.sheetOpen=false;
      return;
    }
    if(this.confirmOpen){
      return;
    }
    this.confirmOpen=true;
    this.getUIContext().getPromptAction().showDialog({
      title:'放弃未保存的修改？',message:'已保存的日程不受影响。',buttons:[{
        text:'继续编辑',color:this.accent()
      },{
        text:'放弃',color:'#A74F47'
      }]
    }).then((r)=>{
      if(r.index===1){
        this.discardSheet();
      }
    }).finally(()=>{
      this.confirmOpen=false;
    });
  }
  private async discardSheet(): Promise<void> {
    if(this.sheetMode==='profile'||this.sheetMode==='water'){
      await this.loadAccount();
    }
    this.dirty=false;
    this.sheetOpen=false;
  }
  private edit(t: TaskRecord): void {
    this.draft=cloneTask(t);
    this.active=new SourceRecord();
    this.original=new TaskRecord();
    this.warnings=[];
    this.pending=[];
    this.history=[];
    this.transcript='';
    this.dirty=false;
    this.recordReturn='edit';
    this.openSheet('edit',true);
  }
  private viewTask(t: TaskRecord): void {
    this.draft=cloneTask(t);
    this.active=new SourceRecord();
    this.original=new TaskRecord();
    this.transcript='';
    this.pending=[];
    this.history=[];
    this.warnings=[];
    this.dirty=false;
    this.recordReturn='detail';
    this.openSheet('detail',true);
  }
  private requestDelete(t: TaskRecord): void {
    if(this.busy){return;}
    this.getUIContext().getPromptAction().showDialog({
      title:'将日程移入回收站？',message:t.title,buttons:[{text:'保留',color:this.accent()},{text:'移入回收站',color:this.dark()?'#EEAB9A':'#A34B40'}]
    }).then((result)=>{if(result.index===1){this.status(t,'已删除');}}).catch((e:Error)=>this.fail(e));
  }
  private newSchedule(): void {
    this.edit(new TaskRecord());
    this.draft.date=this.selectedDay;
    this.draft.reminderMinutes=this.preferences.reminderMinutes;
  }
  private update(key: string,value: string): void {
    if(fieldValue(this.draft,key)===value){return;}
    const t=cloneTask(this.draft);
    setField(t,key,value);
    this.draft=t;
    this.dirty=true;
  }
  private async importFrom(kind: string): Promise<void> {
    if(this.busy||!this.images||!this.documents){
      return;
    }
    if(kind==='camera'){
      if(!this.context){
        return;
      }
      try{
        await this.permissions.camera(this.context);
        this.sheetOpen=false;
        this.screen='camera';
      }
      catch(e){
        this.fail(e);
      }
      return;
    }
    this.busy=true;
    try{
      const uri=kind==='album'?await this.images.choose():await this.documents.choose();
      if(uri){
        await this.consume(uri,kind);
      }
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
      await this.refreshPermissions();
    }
  }
  private async consume(uri: string, kind: string='camera'): Promise<void> {
    if(!this.images||!this.documents){
      return;
    }
    this.busy=true;
    this.sheetOpen=false;
    this.screen='home';
    this.message='正在读取文件';
    try{
      let source=kind==='file'?await this.documents.read(uri):await this.images.importUri(uri);
      const old=await this.repo.byHash(source.hash);
      if(old){
        this.images.remove(source);
        source=old;
        const linked=this.tasks.filter((t:TaskRecord)=>t.sourceIds.includes(old.id));
        if(linked.length){
          this.matched=linked;
          this.dirty=false;
          this.openSheet('duplicates',true);
          this.toast('这份文件已经录入，请打开已有日程');
          return;
        }
        if(this.deleted.some((t:TaskRecord)=>t.sourceIds.includes(old.id))){
          this.screen='recycle';
          this.toast('这份文件对应的日程在回收站');
          return;
        }
      }
      if(source.ocrState!=='recognized'){
        await this.recognition.run(source,(stage:string)=>{
          this.message=stage;
        });
      }
      await this.repo.putSource(source);
      this.active=source;
      this.transcript=source.lines.map((l:OcrLine)=>l.text).join('\n');
      if(this.transcript.includes('BEGIN:VCALENDAR')){
        this.courses=parseIcs(this.transcript);
        await this.repo.writeValue('courses',JSON.stringify(this.courses));
        this.screen='courses';
        this.toast('已导入 '+this.courses.length+' 节课');
      }
      else{
        await this.analyze();
        if(source.error){
          this.warnings=[source.error,...this.warnings];
        }
      }
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async analyze(campusHeading: string=''): Promise<void> {
    this.busy=true;
    try{
      if(!this.active.id && this.documents && this.transcript.trim()){
        const source=await this.documents.fromText(this.transcript);
        const old=await this.repo.byHash(source.hash);
        if(old && this.images){
          this.images.remove(source);
          this.active=old;
          const linked=this.tasks.filter((t:TaskRecord)=>t.sourceIds.includes(old.id));
          if(linked.length){
            this.matched=linked;
            this.dirty=false;
            this.openSheet('duplicates',true);
            return;
          }
        }
        else{
          this.active=source;
          await this.repo.putSource(source);
        }
      }
      const r=await analyzeAsync(this.engine,this.transcript);
      if(campusHeading && r.tasks.length===1){r.tasks[0].title=campusHeading;}
      this.pending=r.tasks.map((t:TaskRecord)=>taskPresentation(t,r.tasks.length===1?this.transcript:t.notes||t.title));
      this.pendingIndex=0;
      this.warnings=r.warnings;
      this.original=new TaskRecord();
      this.draft=cloneTask(this.pending[0]);
      this.draft.reminderMinutes=this.preferences.reminderMinutes;
      const evidence=new SourceRecord();
      evidence.id=this.active.id;
      evidence.lines=this.transcript.split('\n').map((v:string,i:number)=>new OcrLine('input_'+i,v));
      this.matched=rankMatches(this.draft,this.tasks,evidence).filter((m)=>!m.alreadyLinked).slice(0,3).map((m)=>m.task);
      this.dirty=true;
      this.openSheet('edit',true);
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private chooseUpdate(t: TaskRecord): void {
    this.original=cloneTask(t);
    this.selectedKeys=FIELD_KEYS.filter((k:string)=>!!fieldValue(this.draft,k)&&fieldValue(this.draft,k)!==fieldValue(t,k)&&k!=='context'&&k!=='status');
    if(updateIntent(this.transcript)==='取消'){
      this.draft.status='已取消';
      this.selectedKeys.push('status');
    }
    this.openSheet('merge',true);
  }
  private async saveDraft(confirmed: boolean=false): Promise<void> {
    if(this.busy||!this.context){
      return;
    }
    let t=this.original.id?mergeUpdate(this.original,this.draft,this.selectedKeys):cloneTask(this.draft);
    t.title=coreTitle(t.title);
    if(t.type==='作业'){t.location='';t.destination='';}
    const errors=validateTask(t);
    if(errors.length){
      this.warnings=errors;
      return;
    }
    const conflicts=timeConflicts(t,this.tasks);
    if(conflicts.length&&!confirmed){
      const r=await this.getUIContext().getPromptAction().showDialog({
        title:'时间重叠',message:conflicts.map((v:TaskRecord)=>v.title+' '+v.startTime+'–'+v.endTime).join('\n'),buttons:[{
          text:'继续编辑',color:this.accent()
        },{
          text:'仍然保存',color:this.accent()
        }]
      });
      if(r.index===1){
        this.saveDraft(true);
      }
      return;
    }
    this.busy=true;
    try{
      t=await this.repo.saveTask(t,this.original.id?'按通知'+updateIntent(this.transcript):t.id?'编辑日程':'新建日程',this.active.id?this.active:null);
      t=await this.syncReminder(t);
      const date=t.deadline.slice(0,10)||t.date;
      if(date.length===10){this.selectedDay=date;}
      this.companion=rewardTask(this.companion,t);
      await this.saveFun();
      await this.reload();
      if(this.pendingIndex+1<this.pending.length){
        this.pendingIndex++;
        this.draft=cloneTask(this.pending[this.pendingIndex]);
        this.original=new TaskRecord();
        this.matched=[];
        this.warnings=[];
        this.toast('已保存，继续下一条');
      }
      else{
        this.dirty=false;
        this.sheetOpen=false;
        this.toast('已保存');
      }
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async syncReminder(t: TaskRecord): Promise<TaskRecord> {
    if(!this.context){
      return t;
    }
    const old=t.reminderId,at=eventAt(t)-(t.reminderMinutes===undefined?this.preferences.reminderMinutes:t.reminderMinutes)*60000;
    let next=cloneTask(t);
    next.reminderId=-1;
    next.reminderAt=0;
    if(!this.preferences.notifications||t.status!=='待办'||!eventAt(t)||at<Date.now()+10000){
      try{
        await this.reminders.cancel(old);
        next.reminderState=this.preferences.notifications&&t.status==='待办'&&eventAt(t)?'提前时间已过，未登记':'未设置';
      }
      catch(e){
        next.reminderId=old;
        next.reminderAt=t.reminderAt;
        next.reminderState='取消失败：'+(e as Error).message;
      }
      return await this.repo.saveTask(next,'更新系统提醒状态');
    }
    let id=-1;
    try{
      id=await this.reminders.publish(t,at,this.context);
      next.reminderId=id;
      next.reminderAt=at;
      next.reminderState=id<=-2?'已登记至系统日历':'已登记';
      next=await this.repo.saveTask(next,'登记系统提醒');
    }
    catch(e){
      if(id!==-1){
        try{
          await this.reminders.cancel(id);
        }
        catch(_){
        }
      }
      next=cloneTask(t);
      next.reminderState='登记失败：'+(e as Error).message;
      next=await this.repo.saveTask(next,'提醒登记失败');
      this.toast(next.reminderState);
      return next;
    }
    if(old!==-1&&old!==id){
      try{
        await this.reminders.cancel(old);
      }
      catch(e){
        next.reminderState='新提醒已登记，旧提醒取消失败：'+old;
        next=await this.repo.saveTask(next,'旧提醒取消失败');
        this.toast('请检查系统旧提醒 '+old);
      }
    }
    return next;
  }
  private async status(t: TaskRecord,value: string): Promise<void> {
    if(this.busy){
      return;
    }
    this.busy=true;
    try{
      const n=cloneTask(t);
      n.status=value;
      if(n.type==='作业'){n.submissionState=value==='已完成'?'local-submitted':'local-pending';}
      const saved=await this.syncReminder(await this.repo.saveTask(n,value));
      this.companion=rewardTask(this.companion,saved);
      await this.saveFun();
      await this.reload();
      this.dirty=false;
      this.sheetOpen=false;
      this.toast(value==='已删除'?'已移入回收站':'已更新');
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async showHistory(): Promise<void> {
    try{
      this.recordReturn=this.sheetMode==='detail'?'detail':'edit';
      this.history=(await this.repo.history(this.draft.id)).filter((h:HistoryRecord)=>!['更新系统提醒状态','登记系统提醒','提醒登记失败','旧提醒取消失败'].includes(h.action));
      this.sheetHeight=Math.round(this.baseHeight*0.92);
      this.sheetMode='history';
    }
    catch(e){
      this.fail(e);
    }
  }
  private async restore(h: HistoryRecord): Promise<void> {
    if(this.busy){
      return;
    }
    this.busy=true;
    try{
      const t=this.tasks.find((v:TaskRecord)=>v.id===h.taskId)||this.deleted.find((v:TaskRecord)=>v.id===h.taskId);
      if(!t){
        return;
      }
      const saved=await this.repo.restore(t,h.id);
      this.draft=await this.syncReminder(saved);
      await this.reload();
      this.sheetMode='edit';
      this.dirty=false;
      this.toast('已恢复，恢复操作也保留在历史中');
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async recover(t: TaskRecord): Promise<void> {
    if(this.busy){
      return;
    }
    this.busy=true;
    try{
      await this.syncReminder(await this.repo.recover(t));
      await this.reload();
      this.toast('已恢复');
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async draw(): Promise<void> {
    if(this.revealed){
      return;
    }
    this.getUIContext().animateTo({
      duration:this.preferences.reduceMotion?0:180,curve:Curve.EaseOut
    },()=>{
      this.revealed=true;
    });
    await this.repo.writeValue('fortune',dayKey());
  }
  private async drink(ml: number): Promise<void> {
    if(this.busy){
      return;
    }
    this.busy=true;
    try{
      this.companion=recordWater(this.companion,ml,Date.now());
      await this.saveFun();
      this.toast('已记录 '+ml+' mL');
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async removeDrink(id: string): Promise<void> {
    this.companion.drinks=this.companion.drinks.filter((d:Drink)=>d.id!==id);
    this.companion=JSON.parse(JSON.stringify(this.companion)) as GardenState;
    await this.saveFun();
  }
  private async stroke(): Promise<void> {
    const key=dayKey();
    if(!this.companion.strokes.includes(key)){
      this.companion.strokes.push(key);
      await this.saveFun();
    }
    this.getUIContext().animateTo({
      duration:130
    },()=>{
      this.petScale=1.06;
    });
    setTimeout(()=>{
      this.getUIContext().animateTo({
        duration:220,curve:Curve.EaseOut
      },()=>{
        this.petScale=1;
      });
    },150);
  }
  private pastDay(days: number): string {
    const d=new Date();
    d.setDate(d.getDate()-days);
    return dayKey(d.getTime());
  }
  private autoWaterReminders(): void {
    if(!this.ready||this.busy||this.campusSyncing||!this.context||!this.companion.waterReminder||!this.permission.notifications){return;}
    const now=Date.now();if(this.companion.waterScheduledUntil>now+4*3600000||now-this.companion.waterRenewAttempt<3600000){return;}
    this.waterReminders(true);
  }
  private async waterReminders(silent: boolean=false): Promise<void> {
    if(!this.context||this.busy){
      return;
    }
    this.busy=true;
    try{
      await this.funWrites;this.companion.waterRenewAttempt=Date.now();
      const times=gardenReminderTimes(this.companion,Date.now());
      for(const id of this.companion.waterReminderIds){
        await this.reminders.cancel(id);
      }
      this.companion.waterReminderIds=[];this.companion.waterScheduledUntil=0;
      for(const at of times){
        const t=new TaskRecord();
        t.title='喝点水，休息一下';
        t.location='记录今天的饮水量';
        this.companion.waterReminderIds.push(await this.reminders.publish(t,at,this.context));this.companion.waterScheduledUntil=at;
      }
      await this.saveFun();
      if(!silent){this.toast('已登记 '+this.companion.waterReminderIds.length+' 条喝水提醒，打开应用会自动续订');}
    }
    catch(e){
      await this.saveFun();
      this.fail(e);
    }
    finally{
      this.busy=false;
      await this.refreshPermissions();
    }
  }
  private async notificationToggle(value: boolean): Promise<void> {
    if(!this.context||this.busy){
      return;
    }
    this.busy=true;
    try{
      if(value&&!await this.permissions.notifications(this.context)){
        throw new Error('系统通知尚未允许');
      }
      this.preferences.notifications=value;
      this.preferences=JSON.parse(JSON.stringify(this.preferences)) as Preferences;
      await this.saveSettings();
      for(const t of this.tasks.filter((v:TaskRecord)=>v.status==='待办')){
        await this.syncReminder(t);
      }
      await this.reload();
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
      await this.refreshPermissions();
    }
  }
  private async logout(): Promise<void> {
    if(this.busy){
      return;
    }
    this.busy=true;
    try{
      for(const t of this.tasks){
        await this.reminders.cancel(t.reminderId);
      }
      for(const id of this.companion.waterReminderIds){
        await this.reminders.cancel(id);
      }
      const test=await this.repo.readValue('testReminder');
      if(test){
        await this.reminders.cancel(Number(test));
        await this.repo.writeValue('testReminder','');
      }
      await this.funWrites;
      this.cancelCampusSync();
      if(this.owner!==DEMO_OWNER){webview.WebCookieManager.clearAllCookiesSync();}
      this.campusSessionOwner='';
      this.campusStudent='';
      this.campusText='';
      this.campusCourses=[];
      this.owner='guest';
      this.repo.setOwner('guest');
      await this.repo.setDeviceValue('activeOwner','guest');
      await this.loadAccount();
      await this.reload();
      this.screen='home';
      this.toast('已退出，原账号数据保留并隔离');
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async clearLocalData(): Promise<void> {
    if(this.busy||this.confirmOpen) {return;}
    this.confirmOpen=true;
    try {
      const answer=await this.getUIContext().getPromptAction().showDialog({
        title:'清除全部本机个人数据？',
        message:'不可撤销。将清除本应用所有本机账号的日程、回收站、导入副本、校园缓存、登录状态、个人资料、饮水与养成记录，并清理本应用登记的提醒。不会删除学校服务器记录、相册原图或导出副本。完成后应用将关闭，重新打开为全新状态。',
        buttons:[{text:'保留数据',color:this.accent()},{text:'清除并退出',color:'#A34B40'}]
      });
      if(answer.index!==1||this.busy||!this.context) {return;}
      this.busy=true;
      clearTimeout(this.queryTimer);
      await resetLocalData({
        stopWork:async()=>{this.cancelCampusSync();this.sheetOpen=false;await this.funWrites;},
        clearReminders:async()=>{await this.reminders.clearForReset(await this.repo.hasCalendarReminders());},
        clearWeb:async()=>{webview.WebCookieManager.clearAllCookiesSync();webview.WebStorage.deleteAllData();},
        clearApplication:async()=>{if(!this.context){throw new Error('应用尚未初始化');}await this.context.getApplicationContext().clearUpApplicationData();}
      });
    } catch(e) {this.fail(new Error('清理未完成：'+(e as Error).message+'。部分提醒可能已取消，请重试；不会提示清理成功。'));}
    finally {this.busy=false;this.confirmOpen=false;}
  }
  private async reparseOriginal(): Promise<void> {
    const previous=cloneTask(this.draft);await this.analyze();
    if(previous.id){this.original=previous;this.selectedKeys=FIELD_KEYS.filter((k:string)=>k!=='status'&&k!=='context'&&fieldValue(this.draft,k)!==fieldValue(previous,k)&&!!fieldValue(this.draft,k));if(this.warnings.some((w:string)=>w.includes('候选截止'))){this.selectedKeys.push('startTime','endTime');}this.sheetMode='merge';}
  }
  private async showOriginal(): Promise<void> {
    try{
      this.recordReturn=this.sheetMode==='detail'?'detail':'edit';
      this.sheetHeight=Math.round(this.baseHeight*0.92);
      if(!this.active.id&&this.draft.sourceIds.length){
        const source=(await this.repo.sources()).find((s:SourceRecord)=>s.id===this.draft.sourceIds[0]);
        if(source){
          this.active=source;
          this.transcript=source.lines.map((l:OcrLine)=>l.text).join('\n');
        }
      }
      this.sheetMode='original';
    }
    catch(e){
      this.fail(e);
    }
  }
  private async testReminder(): Promise<void> {
    if(!this.context||this.busy){
      return;
    }
    this.busy=true;
    try{
      const task=new TaskRecord();
      task.title='后台提醒测试';
      task.notes='这是一条你手动发送的测试提醒';
      const at=Math.ceil((Date.now()+65000)/60000)*60000;
      const id=await this.reminders.publish(task,at,this.context);
      await this.repo.writeValue('testReminder',String(id));
      this.toast('已登记 '+new Date(at).toLocaleTimeString()+' 的测试提醒，可回桌面等待');
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private async chooseAvatar(): Promise<void> {
    if(!this.images||this.busy){
      return;
    }
    this.busy=true;
    try{
      const uri=await this.images.choose();
      if(uri){
        let source=await this.images.importUri(uri);
        const old=await this.repo.byHash(source.hash);
        if(old&&fileIo.accessSync(old.path)){
          this.images.remove(source);
          source=old;
        }
        else{
          try {
            if(old) {
              old.path=source.path;
              await this.repo.putSource(old);
              source=old;
            } else {
              await this.repo.putSource(source);
            }
          } catch(e) {
            this.images.remove(source);
            throw new Error((e as Error).message);
          }
        }
        const next=JSON.parse(JSON.stringify(this.profile)) as Profile;
        next.avatarPath=source.path;
        this.profile=next;
        this.failedAvatarPath='';
        this.dirty=true;
      }
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private openCampus(_url: string): void {this.screen='courses';}
  private autoCampus(): void {if(this.owner.startsWith('xjtu:')&&this.ready&&!this.busy&&!this.dirty&&!this.campusSyncing&&this.preferences.campusConsent&&shouldSync(this.campusCache,this.owner)){this.startCampusSync(false);}}
  private openCampusLogin(): void {
    if(this.busy||this.campusSyncing||this.dirty){return;}
    this.campusLoginChoice=this.owner===DEMO_OWNER?'demo':'school';
    this.demoUsername='';
    this.demoPassword='';
    this.demoLoginError='';
    this.openSheet('campus-login',true);
  }
  private refreshCampus(): void {
    if(this.owner===DEMO_OWNER){
      this.loadDemoCampus();
    }else if(this.owner==='guest'){
      this.openCampusLogin();
    }else{
      this.startCampusSync();
    }
  }
  private async loginDemoCampus(): Promise<void> {
    if(this.busy||this.campusSyncing){return;}
    if(!acceptsDemoLogin(this.demoUsername,this.demoPassword)){
      this.demoLoginError='演示账号或密码有误';
      return;
    }
    this.demoUsername='';
    this.demoPassword='';
    this.demoLoginError='';
    await this.loadDemoCampus();
    if(this.owner===DEMO_OWNER&&this.campusCache.owner===DEMO_OWNER){this.sheetOpen=false;}
  }
  private async loadDemoCampus(): Promise<void> {
    if(this.busy||this.campusSyncing){return;}
    this.busy=true;
    this.campusSyncing=true;
    try{
      if(this.owner!==DEMO_OWNER){
        for(const id of this.companion.waterReminderIds){await this.reminders.cancel(id);}
        for(const task of this.tasks){await this.reminders.cancel(task.reminderId);}
        await this.funWrites;
        this.repo.setOwner(DEMO_OWNER);
        this.owner=DEMO_OWNER;
        await this.repo.setDeviceValue('activeOwner',DEMO_OWNER);
        await this.loadAccount();
        await this.reload();
      }
      const next=refreshDemoCache(this.campusCache);
      this.profile.name='演示用户';
      this.profile.school='演示学校';
      this.profile.studentId=DEMO_USER;
      await this.repo.writeValue('profile',JSON.stringify(this.profile));
      await this.repo.writeValue('campus11',JSON.stringify(next));
      this.campusCache=next;
      this.campusSyncHint='演示资料已就绪 · 虚构数据';
    }catch(error){
      this.campusSyncHint='演示资料载入失败，请重试';
      this.fail(error);
    }finally{
      this.campusSyncing=false;
      this.busy=false;
    }
  }
  private async startCampusSync(interactive: boolean=true): Promise<void> {
    if(this.busy||this.campusSyncing||this.dirty){return;}
    this.campusInteractive=interactive;
    if(!this.preferences.campusConsent||this.owner===DEMO_OWNER){
      const consent=await this.getUIContext().getPromptAction().showDialog({title:'连接校园账号',message:'截图成事由个人开发者独立提供。校园认证由西安交通大学提供。经你授权后，本应用读取本人课表、作业、考试和资料并保存在本机。',buttons:[{text:'暂不连接',color:this.accent()},{text:'同意并连接',color:this.accent()}]});
      if(consent.index!==1){return;}
      this.preferences.campusConsent=true;
      if(this.owner!==DEMO_OWNER){await this.saveSettings();}
    }
    this.campusSyncing=true;this.campusSyncHint='正在连接校园数据';this.campusAuth=interactive;this.campusRequest=++this.campusSequence;
  }
  private cancelCampusSync(): void {this.campusSequence++;this.campusRequest=0;this.campusAuth=false;this.campusSyncing=false;this.campusSyncHint='已停止同步，上次缓存仍可查看';}
  private async finishCampusSync(hint: string): Promise<void> {
    console.info('JT_CAMPUS_FINISH '+hint);
    this.campusRequest=0;this.campusAuth=false;this.campusSyncing=false;this.campusSyncHint=this.campusCache.parts.some(p=>!p.complete)&&hint==='本次同步完成'?'同步结束，部分数据未更新；上次缓存保留':hint;
    if(this.owner!=='guest'){this.campusCache.lastAttempt=Date.now();await this.repo.writeValue('campus11',JSON.stringify(this.campusCache));}
  }
  private async receiveCampusBatch(batch: CampusBatch): Promise<boolean> {
    console.info('JT_CAMPUS_BATCH '+batch.site+' '+JSON.stringify(batch.parts)+' '+JSON.stringify(batch.diagnostics));
    if(batch.site==='lms'){console.info('JT_CAMPUS_FIELDS '+JSON.stringify({count:batch.assignments.length,start:batch.assignments.filter(a=>!!a.startDate).length,published:batch.assignments.filter(a=>!!a.publishedAt).length,body:batch.assignments.filter(a=>!!a.description).length,known:batch.assignments.filter(a=>a.submissionKnown).length,submitted:batch.assignments.filter(a=>a.submissionKnown&&a.submitted).length}));}
    const request=this.campusRequest;if(batch.requestId!==request||!this.preferences.campusConsent){return false;}
    try{
      if(!batch.person.studentId){this.campusSyncHint=batch.error||'未取得可核对的账号资料';await this.finishCampusSync(this.campusSyncHint);return false;}
      const nextOwner='xjtu:'+batch.person.studentId;
      if(this.owner!==nextOwner){
        if(batch.site!=='jw'||this.busy||this.dirty){throw new Error('校园会话账号与当前空间不一致，请重新连接');}
        this.busy=true;
        try{
          for(const id of this.companion.waterReminderIds){await this.reminders.cancel(id);}
          for(const task of this.tasks){await this.reminders.cancel(task.reminderId);}
          await this.funWrites;
          this.repo.setOwner(nextOwner);this.owner=nextOwner;await this.repo.setDeviceValue('activeOwner',nextOwner);await this.loadAccount();await this.reload();
          this.preferences.campusConsent=true;await this.saveSettings();
        }finally{this.busy=false;}
      }
      if(this.campusRequest!==request){return false;}
      this.profile.ownerId=this.owner;this.profile.studentId=batch.person.studentId;
      if(batch.person.name){this.profile.name=batch.person.name;}if(batch.person.className){this.profile.className=batch.person.className;}if(batch.person.gender){this.profile.gender=batch.person.gender;}
      await this.repo.writeValue('profile',JSON.stringify(this.profile));
      this.campusCache=mergeCampusBatch(this.campusCache,batch,this.owner);
      await this.repo.writeValue('campus11',JSON.stringify(this.campusCache));
      for(const a of batch.assignments){
        const src=await this.repo.byHash('campus11:assignment:'+a.id);
        const old=src?this.tasks.find(t=>t.sourceIds.includes(src.id)):undefined;
        if(!old||old.status==='已删除'||old.status==='已取消'){continue;}
        const next=reconcileCampusAssignment(old,a);
        if(JSON.stringify(next)!==JSON.stringify(old)){
          const action=next.status===old.status?'补充校方作业字段':next.status==='已完成'?'校方确认已提交':'校方提交已撤回';
          await this.syncReminder(await this.repo.saveTask(next,action));
        }
      }
      await this.reload();
      const failed=batch.parts.filter(p=>!p.complete);
      this.campusSyncHint=failed.length?failed.map(p=>p.error).join('；'):'已取得'+(batch.site==='jw'?'课表、考试和资料':'学习平台作业');
      return true;
    }catch(e){await this.finishCampusSync((e as Error).message);return false;}
  }
  private async acceptCampus(id: string): Promise<void> {if(this.busy){return;}try{const next=acceptCampusChange(this.campusCache,id);await this.repo.writeValue('campus11',JSON.stringify(next));this.campusCache=next;}catch(e){this.fail(e);}}
  private async configureCampus(config: TermConfig): Promise<void> {if(this.busy){return;}const next=cloneCampusCache(this.campusCache);next.configs=next.configs.filter(c=>c.term!==config.term).concat([config]);await this.repo.writeValue('campus11',JSON.stringify(next));this.campusCache=next;}
  private async selectCampusTerm(term: string): Promise<void> {if(this.campusSyncing){this.toast('请等待本次同步完成');return;}this.campusCache=cloneCampusCache(this.campusCache);this.campusCache.term=term;await this.repo.writeValue('campus11',JSON.stringify(this.campusCache));this.refreshCampus();}
  private async importCampusRecord(kind: string,id: string): Promise<void> {
    if(this.busy||this.owner==='guest'){return;}
    try{
      if(kind==='course'){
        const row=this.campusCache.courses.find(c=>c.id===id);if(!row){throw new Error('课程已不存在');}
        const config=this.campusCache.configs.find(c=>c.term===row.term);if(!config){throw new Error('请先在学期设置中核对第一周日期与节次时刻');}
        const expanded=expandCourse(row,config);
        const different=expanded.filter(c=>{const old=this.courses.find(v=>v.id===c.id);return !!old&&(old.name!==c.name||old.date!==c.date||old.start!==c.start||old.end!==c.end||old.location!==c.location||old.teacher!==c.teacher);});
        let update=false;
        if(different.length){const answer=await this.getUIContext().getPromptAction().showDialog({title:'核对已导入课程',message:different.length+'条已保存课程与本次安排不同。是否采用校方最新值？',buttons:[{text:'保留本地修改',color:this.accent()},{text:'更新这些课程',color:this.accent()}]});update=answer.index===1;}
        const base=update?this.courses.filter(c=>!different.some(v=>v.id===c.id)):this.courses;
        const incoming=expanded.filter(c=>!base.some(v=>v.id===c.id));const merged=mergeCampusCourses(base,incoming);
        const added=Math.max(0,merged.length-this.courses.length);await this.repo.writeValue('courses',JSON.stringify(merged));this.courses=merged;this.toast('新增'+added+'次课程'+(update?'，更新'+different.length+'次':'，重复记录已跳过'));return;
      }
      const t=new TaskRecord();t.reminderMinutes=this.preferences.reminderMinutes;
      if(kind==='assignment'){const a=this.campusCache.assignments.find(v=>v.id===id);if(!a){return;}t.title=coreTitle(a.title);t.type='作业';t.context=a.course;t.deadline=a.deadline;t.notes=a.description;t.publishedAt=a.publishedAt||'';t.startDate=a.startDate||'';}
      else{const e=this.campusCache.exams.find(v=>v.id===id);if(!e){return;}if(!upcomingExam(e.date,e.start,e.end)){throw new Error('这场考试已结束，不再导入');}t.title=e.name;t.type='考试';t.date=e.date;t.startTime=e.start;t.endTime=e.end;t.location=e.location;t.notes=(e.type||'考试')+(e.seat?' · 座位号 '+e.seat:'');}
      const hash='campus11:'+kind+':'+id;const previous=await this.repo.byHash(hash);
      const source=previous?JSON.parse(JSON.stringify(previous)) as SourceRecord:new SourceRecord();source.id=source.id||uid('campus');source.hash=hash;source.name=(this.owner===DEMO_OWNER?'演示数据 · ':'校园同步 · ')+t.title;source.mode='campus';source.ocrState='done';source.createdAt=source.createdAt||Date.now();source.lines=[new OcrLine('campus-text',[t.title,t.context,t.date,t.startTime,t.endTime,t.deadline,t.location,t.notes].filter(v=>!!v).join('\n'))];
      this.active=source;this.transcript=source.lines[0].text;this.draft=t;this.original=new TaskRecord();this.pending=[];this.pendingIndex=0;this.warnings=[];this.matched=[];
      const existing=this.tasks.find(v=>v.sourceIds.includes(source.id));if(existing){this.chooseUpdate(existing);}else{this.openSheet('edit',true);}
    }catch(e){this.fail(e);}
  }
  @Builder
  campusHub() {
    CampusPanel({page:this.campusPage,cache:this.campusCache,palette:this.palette,dark:this.dark(),syncing:this.campusSyncing,status:this.campusSyncHint,
      demo:this.owner===DEMO_OWNER,onSync:()=>{this.refreshCampus();},onBack:()=>{this.screen='home';},onTerm:(term:string)=>{this.selectCampusTerm(term);},
      onAccept:(id:string)=>{this.acceptCampus(id);},onImport:(kind:string,id:string)=>{this.importCampusRecord(kind,id);},onConfig:(config:TermConfig)=>{this.configureCampus(config);},onLocal:()=>{this.screen='local-courses';}})
  }
  private receiveCampus(snapshot: CampusSnapshot): void {
    try {
      if (!this.preferences.campusConsent) { throw new Error('请先允许读取校园页面'); }
      const result=readCampusSnapshot(snapshot);
      this.campusResult=result;
      this.campusText=result.page.text;
      this.campusStudent=result.page.authenticated?result.page.studentId:'';
      this.campusName=result.page.name;
      this.campusCourses=result.courses;
      this.campusSelected=result.courses.map((course:Course)=>course.id);
      this.campusWarnings=result.warnings;
      this.campusReadOwner=this.owner;
      this.campusStatus=result.page.authenticated?'已读取账号资料，请核对后确认':'已读取当前页。首次使用请先打开显示学号的个人信息页确认账号';
      this.openSheet('campus',true);
    } catch(e) { this.fail(e); }
  }
  private async importCampusCourses(): Promise<void> {
    if(this.busy){return;}
    this.busy=true;
    try {
      if(!this.preferences.campusConsent || this.owner==='guest' || this.owner!==this.campusSessionOwner || this.owner!==this.campusReadOwner){
        throw new Error('请先读取个人信息页并确认当前校园账号，再读取课表');
      }
      if(this.campusStudent && this.owner!=='xjtu:'+this.campusStudent){throw new Error('当前网页账号与本地空间不同，请先确认切换账号');}
      const selected=this.campusCourses.filter((course:Course)=>this.campusSelected.includes(course.id));
      if(!selected.length){throw new Error('请至少选择一条课程');}
      const merged=mergeCampusCourses(this.courses,selected);
      const added=merged.length-this.courses.length;
      await this.repo.writeValue('courses',JSON.stringify(merged));
      this.courses=merged;
      this.sheetOpen=false;
      this.screen='courses';
      this.selectedDay=selected[0].date;
      this.toast('已添加 '+added+' 节课，跳过 '+(selected.length-added)+' 条重复记录');
    } catch(e){this.fail(e);}
    finally{this.busy=false;}
  }
  private async confirmCampus(): Promise<void> {
    if(!this.campusStudent||this.busy){
      return;
    }
    this.busy=true;
    try{
      for(const t of this.tasks){
        await this.reminders.cancel(t.reminderId);
      }
      for(const id of this.companion.waterReminderIds){
        await this.reminders.cancel(id);
      }
      const test=await this.repo.readValue('testReminder');
      if(test){
        await this.reminders.cancel(Number(test));
        await this.repo.writeValue('testReminder','');
      }
      this.owner='xjtu:'+this.campusStudent;
      this.repo.setOwner(this.owner);
      await this.repo.setDeviceValue('activeOwner',this.owner);
      await this.loadAccount();
      this.profile.studentId=this.campusStudent;
      this.profile.name=this.campusName||this.profile.name;
      this.profile.className=this.campusResult.className||this.profile.className;
      this.profile.gender=this.campusResult.gender||this.profile.gender;
      this.campusSessionOwner=this.owner;
      this.campusReadOwner=this.owner;
      this.profile.ownerId=this.owner;
      this.preferences.campusConsent=true;
      await this.repo.writeValue('profile',JSON.stringify(this.profile));
      await this.saveSettings();
      await this.reload();
      this.sheetOpen=false;
      this.toast('已切换到账号对应的本地空间');
    }
    catch(e){
      this.fail(e);
    }
    finally{
      this.busy=false;
    }
  }
  private campusImport(): void {
    if(!this.preferences.campusConsent){this.toast('请先允许读取校园页面');return;}
    if(this.campusReadOwner!==this.owner){this.toast('账号已切换，请重新读取网页');return;}
    this.transcript=campusTaskText(this.campusText);
    this.active=new SourceRecord();
    this.screen='home';
    this.analyze(campusTaskHeading(this.campusText));
  }
  @Styles surface() {
    .width('100%').padding(16).borderRadius(18).backgroundColor(this.card()).border({
      width:0.7,color:this.lineColor()
    })
  }
  @Builder
  smallButton(label: string,action: ()=>void) {
    Button(label).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.ink()).backgroundColor(this.colors().soft).borderRadius(14).constraintSize({minHeight:44}).padding({left:14,right:14,top:10,bottom:10}).onClick(action)
  }
  @Builder
  liveButton(label: ()=>string,action: ()=>void) {
    Button(label()).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.ink()).backgroundColor(this.colors().soft).borderRadius(14)
      .constraintSize({minHeight:44}).padding({left:14,right:14,top:10,bottom:10}).onClick(action)
  }
  @Builder
  pageTitle(title: string) {
    Row(){
      Button('‹ 返回').fontColor(this.accent()).backgroundColor(Color.Transparent).padding(0).onClick(()=>{
        this.screen='home';
      });
      Blank();
      Text(title).fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.ink());
      Blank();
    }.height(48).width('100%')
  }
  @Builder
  dateStrip() {
    Row({space:2}) {
      Button('‹').width(24).height(52).padding(0).backgroundColor(Color.Transparent).fontColor(this.accent()).fontSize(24)
        .onClick(()=>{this.moveWeek(-1);this.showUndated=false;}).accessibilityText('上一周');
      ForEach(this.days(),(date:string,index:number)=>{
        Column({space:6}) {
          Text(['一','二','三','四','五','六','日'][index]).fontSize(11)
            .fontColor(date===this.selectedDay&&!this.showUndated?this.colors().onAccent:this.secondary());
          Text(String(Number(date.slice(8)))).fontSize(16).fontWeight(FontWeight.Medium)
            .fontColor(date===this.selectedDay&&!this.showUndated?this.colors().onAccent:this.ink());
          Row().width(3).height(3).borderRadius(2)
            .backgroundColor(date===dayKey()?(date===this.selectedDay&&!this.showUndated?this.colors().onAccent:this.accent()):Color.Transparent);
        }.layoutWeight(1).height(64).justifyContent(FlexAlign.Center).borderRadius(18)
          .backgroundColor(date===this.selectedDay&&!this.showUndated?this.accent():Color.Transparent)
          .onClick(()=>{this.showUndated=false;this.selectedDay=date;}).id('day-'+index).accessibilityText(date);
      },(date:string)=>date);
      Button('›').width(24).height(52).padding(0).backgroundColor(Color.Transparent).fontColor(this.accent()).fontSize(24)
        .onClick(()=>{this.moveWeek(1);this.showUndated=false;}).accessibilityText('下一周');
    }.width('100%')
  }
  @Builder
  taskRow(t: TaskRecord) {
    Row({space:8}) {
      Button() {
        Text(t.status==='已完成'?'✓':'').fontColor(t.status==='已完成'?this.colors().onAccent:this.accent()).fontSize(13)
          .width(23).height(23).textAlign(TextAlign.Center).borderRadius(12)
          .backgroundColor(t.status==='已完成'?this.accent():Color.Transparent).border({width:1,color:this.secondary()});
      }.width(40).height(48).padding(0).backgroundColor(Color.Transparent)
        .enabled(!this.busy&&t.status!=='已取消').onClick(()=>{this.status(t,t.status==='已完成'?'待办':'已完成');})
        .accessibilityText((t.type==='作业'?(t.status==='已完成'?'标记未提交 ':'标记已提交 '):(t.status==='已完成'?'标记未完成 ':'标记完成 '))+t.title);
      Column({space:6}) {
        Text(coreTitle(t.title)).fontSize(15).fontWeight(FontWeight.Medium).fontColor(t.status==='已完成'||t.status==='已取消'?this.secondary():this.ink())
          .decoration({type:t.status==='已完成'?TextDecorationType.LineThrough:TextDecorationType.None}).maxLines(2).width('100%');
        Text([t.deadline&&t.type==='作业'?t.deadline+(new Date(t.deadline.replace(' ','T')+':00').getTime()<Date.now()?' · 已逾期':' 截止'):(t.startTime?t.startTime+(t.endTime?'–'+t.endTime:''):'时间待定'),t.location]
          .filter((value:string)=>!!value).join(' · ')).fontSize(12).fontColor(this.secondary()).maxLines(2).width('100%');
        if(t.status==='已取消'){Text('已取消').fontSize(11).fontColor(this.secondary());}
      }.layoutWeight(1).alignItems(HorizontalAlign.Start).padding({top:14,bottom:14}).onClick(()=>{this.viewTask(t);});
      Text(t.type||'其他').fontSize(11).fontColor(this.ink()).backgroundColor(this.colors().soft).borderRadius(12)
        .padding({left:8,right:8,top:5,bottom:5}).onClick(()=>{this.viewTask(t);});
    }.width('100%').constraintSize({minHeight:80}).border({width:{bottom:0.5},color:this.lineColor()}).id('task-'+t.id)
  }
  @Builder
  fortuneCard() {
    Column({space:16}) {
      Row() {
        Text('今日签').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.ink());
        Blank();
        Text('仅供娱乐').fontSize(12).fontColor(this.secondary());
      }.width('100%');
      if(!this.revealed){
        Text('给今天一点小灵感').fontSize(15).fontColor(this.secondary()).width('100%');
        this.smallButton('抽一枚签',()=>{this.draw();});
      }else{
        Text(this.daily.mood).fontSize(17).fontColor(this.secondary()).width('100%');
        Text(this.daily.level).fontSize(34).fontWeight(FontWeight.Medium).fontColor(this.accent()).width('100%');
        Text('宜  '+this.daily.good.join('、')).fontSize(14).lineHeight(24).fontColor(this.ink()).width('100%');
        Text('忌  '+this.daily.avoid.join('、')).fontSize(14).lineHeight(24).fontColor(this.secondary()).width('100%');
        Text('今日配色  '+this.daily.color).fontSize(13).fontColor(this.accent()).width('100%');
        Text(this.daily.hour).fontSize(13).fontColor(this.secondary()).width('100%');
        Text(this.daily.message).fontSize(15).lineHeight(25).fontColor(this.ink()).width('100%');
        Text('校园趣签 · 每日更新，内容仅供娱乐，不代表传统黄历查询。').fontSize(11).fontColor(this.secondary());
      }
    }.surface()
  }
  @Builder
  shortcut(label: string,icon: Resource,action: ()=>void) {
    Row({space:6}) {
      Image(icon).width(18).height(18).colorFilter(iconTint(this.accent()));
      Text(label).fontSize(13).fontColor(this.ink());
    }.layoutWeight(1).height(48).justifyContent(FlexAlign.Center).borderRadius(14).backgroundColor(this.card())
      .border({width:0.7,color:this.lineColor()}).onClick(action).accessibilityText(label)
  }
  @Builder
  overviewStat(value: ()=>number,label: string) {
    Column({space:5}) {
      Text(String(value())).fontSize(26).fontWeight(FontWeight.Medium).fontColor(this.ink());
      Text(label).fontSize(12).fontColor(this.secondary());
    }.layoutWeight(1)
  }
  @Builder
  overviewCard() {
    Column({space:16}) {
      Row() {
        Text(this.showUndated?'待定日程':this.selectedDay===dayKey()?'待办概览':Number(this.selectedDay.slice(5,7))+'月'+Number(this.selectedDay.slice(8))+'日概览')
          .fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.ink());
        Blank();
        Button(this.revealed?'今日签 · '+this.daily.level:'抽一枚今日签').fontSize(11).height(34).padding({left:10,right:10})
          .fontColor(this.accent()).backgroundColor(this.colors().soft).borderRadius(17).onClick(()=>{this.openSheet('fortune');}).id('open-fortune');
      }.width('100%');
      Row() {
        this.overviewStat(()=>this.overview.total,'日程');
        this.overviewStat(()=>this.overview.done,'已完成');
        this.overviewStat(()=>this.overview.pending,'待完成');
      }.width('100%');
    }.surface()
  }
  @Builder
  categoryFilter() {
    Scroll() {
      Row({space:7}) {
        ForEach(['全部',...TASK_TYPES,'已提交'],(type:string)=>{
          Button(type).height(36).fontSize(12).fontColor(this.category===type?this.colors().onAccent:this.secondary())
            .backgroundColor(this.category===type?this.accent():this.colors().soft).padding({left:13,right:13}).borderRadius(18)
            .onClick(()=>{this.category=type;}).accessibilityText('筛选 '+type);
        });
      }
    }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
  }
  @Builder
  agendaItems() {
    ListItemGroup() {
      if(this.dayTasks().length){
        LazyForEach(this.taskData,(task:TaskRecord)=>{
          ListItem(){this.taskRow(task);}
        },(task:TaskRecord)=>task.id+'-'+task.revision);
      }else{
        ListItem() {
          Column({space:8}) {
            Image(this.motif()).width(64).height(44).colorFilter(iconTint(this.accent())).opacity(0.35);
            Text(this.query||this.category!=='全部'?'没有符合条件的日程':this.showUndated?'暂时没有待定日程':'这一天还没有安排')
              .fontSize(14).fontColor(this.secondary());
          }.width('100%').padding({top:30,bottom:30});
        }
      }
    }.width('100%').padding({left:12,right:12}).borderRadius(18).backgroundColor(this.card()).border({width:0.7,color:this.lineColor()})
  }
  @Builder
  addScheduleButton() {
    Button('+ 添加日程').width('100%').height(48).fontSize(15).fontWeight(FontWeight.Medium)
      .backgroundColor(this.accent()).fontColor(this.colors().onAccent).borderRadius(24).enabled(!this.busy)
      .onClick(()=>{this.newSchedule();}).id('add-schedule')
  }
  @Builder
  importOption(title: string,subtitle: string,run: ()=>void) {
    Row(){Column({space:5}){Text(title).fontSize(17).fontColor(this.ink());Text(subtitle).fontSize(12).fontColor(this.secondary());}.alignItems(HorizontalAlign.Start).layoutWeight(1);Text('›').fontSize(24).fontColor(this.accent());}.width('100%').height(65).border({width:{bottom:0.5},color:this.lineColor()}).onClick(run)
  }
  @Builder
  toolbox() {
    Scroll(){Column({space:20}){
      Text('工具箱').fontSize(28).fontWeight(FontWeight.Bold).fontColor(this.ink()).width('100%');
      Text('本地课表可直接使用。在线同步需本人授权，并在校方页面认证。').fontSize(14).fontColor(this.secondary()).width('100%');
      ForEach(['课表','作业','考试'],(name:string)=>{this.importOption(name,name==='课表'?'按周查看课程与地点':name==='作业'?'思源学堂作业与截止日期':'仅显示尚未结束的考试',()=>{this.campusPage=name;this.screen='courses';});});
      this.importOption('连接 / 同步校园账号',this.owner===DEMO_OWNER?'当前为演示账号 · 虚构数据':'支持校方认证和本地演示登录',()=>{this.openCampusLogin();});
      Text(this.campusSyncHint).fontSize(12).fontColor(this.secondary()).width('100%');
      this.importOption('本地课表','查看已导入的课程',()=>{this.screen='local-courses';});
    }.padding(22).width('100%')}.width('100%').height('100%')
  }
  @Builder
  home() {
    List({space:14}) {
      ListItem() {
        Column({space:14}) {
          Row() {
            Column({space:6}) {
              Text(new Date().toLocaleDateString('zh-CN',{month:'long',day:'numeric',weekday:'long'})).fontSize(12).fontColor(this.secondary());
              Text('我的日程').fontSize(28).fontWeight(FontWeight.Bold).fontColor(this.ink());
            }.alignItems(HorizontalAlign.Start).layoutWeight(1);
            Image(this.motif()).width(76).height(64).colorFilter(iconTint(this.accent())).opacity(0.6).draggable(false).accessibilityLevel('no');
          }.width('100%').padding({top:6,bottom:2});
          this.overviewCard();
          Row({space:8}) {
            this.shortcut('日历',$r('app.media.ui_calendar'),()=>{this.openCalendar();});
            
            this.shortcut('录入',$r('app.media.ui_scan'),()=>{this.dirty=false;this.openSheet('import');});
          }.width('100%');
          this.dateStrip();
          Row() {
            Text(this.selectedLabel()).fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.ink()).layoutWeight(1);
            Button('↩ 回到今天').fontSize(14).height(42).fontColor(this.colors().onAccent).backgroundColor(this.accent()).padding({left:10,right:10})
              .onClick(()=>{this.query='';this.category='全部';this.showUndated=false;this.selectedDay=dayKey();});
            if(this.undatedCount){
              Button('待定 '+this.undatedCount).fontSize(12).height(34).fontColor(this.accent()).backgroundColor(this.showUndated?this.colors().soft:Color.Transparent)
                .padding({left:10,right:10}).onClick(()=>{this.showUndated=!this.showUndated;});
            }
          }.width('100%');
          this.categoryFilter();
        }.width('100%').alignItems(HorizontalAlign.Start);
      }
      this.agendaItems();
      ListItem(){this.addScheduleButton();}
      ListItem(){Text(this.busy?this.message:'').fontSize(12).fontColor(this.secondary()).width('100%').height(20);}
    }.width('100%').height('100%').padding({left:18,right:18,top:16,bottom:8})
      .scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring).id('page-tasks')
  }
  @Builder
  monthCalendar() {
    Column({space:12}) {
      Button('↩ 回到今天').height(42).width('100%').fontColor(this.colors().onAccent).backgroundColor(this.accent()).onClick(()=>{this.selectedDay=dayKey();this.calendarMonth=dayKey().slice(0,7);this.showUndated=false;});
      Row() {
        Button('‹').width(36).height(40).padding(0).fontSize(24).fontColor(this.accent()).backgroundColor(this.colors().soft)
          .onClick(()=>{this.calendarMonth=shiftMonth(this.calendarMonth,-1);}).accessibilityText('上个月');
        Text(this.calendarMonth.slice(0,4)+'年'+Number(this.calendarMonth.slice(5))+'月').fontSize(17).fontWeight(FontWeight.Medium)
          .fontColor(this.ink()).layoutWeight(1).textAlign(TextAlign.Center);
        Button('›').width(36).height(40).padding(0).fontSize(24).fontColor(this.accent()).backgroundColor(this.colors().soft)
          .onClick(()=>{this.calendarMonth=shiftMonth(this.calendarMonth,1);}).accessibilityText('下个月');
      }.width('100%');
      Row() {
        ForEach(['一','二','三','四','五','六','日'],(label:string)=>{
          Text(label).fontSize(12).fontColor(this.secondary()).layoutWeight(1).textAlign(TextAlign.Center);
        });
      }.width('100%');
      Grid() {
        ForEach(monthCells(this.calendarMonth),(date:string,index:number)=>{
          GridItem() {
            if(date){
              Column({space:4}) {
                Text(String(Number(date.slice(8)))).fontSize(14).fontWeight(date===dayKey()?FontWeight.Bold:FontWeight.Normal)
                  .fontColor(date===this.selectedDay?this.colors().onAccent:this.ink());
                Row().width(4).height(4).borderRadius(2).backgroundColor(this.markedDays.includes(date)?(date===this.selectedDay?this.colors().onAccent:this.accent()):Color.Transparent);
              }.width('100%').height(42).borderRadius(16).justifyContent(FlexAlign.Center).backgroundColor(date===this.selectedDay?this.accent():Color.Transparent)
                .onClick(()=>{this.showUndated=false;this.selectedDay=date;}).id('month-day-'+date).accessibilityText(date);
            }
          }
        },(date:string,index:number)=>date||'blank-'+index);
      }.columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr').rowsGap(3).width('100%')
        .height(monthCells(this.calendarMonth).length/7*45).scrollBar(BarState.Off);
    }.surface()
  }
  @Builder
  schedule() {
    List({space:14}) {
      ListItem() {
        Column({space:14}) {
          this.pageTitle('日历');
          this.monthCalendar();
          Search({value:this.query,placeholder:'搜索所选日期的日程'}).enablePreviewText(true)
            .onChange((value:string,preview?:PreviewText)=>{if(canCommitText(preview?.value)){this.search(value);}})
            .fontColor(this.ink()).placeholderColor(this.secondary()).backgroundColor(this.card());
          Row() {
            Text(this.selectedLabel()).fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.ink()).layoutWeight(1);
            Button('今天').fontSize(12).fontColor(this.accent()).backgroundColor(this.colors().soft).height(36)
              .onClick(()=>{this.query='';this.category='全部';this.showUndated=false;this.selectedDay=dayKey();this.calendarMonth=this.selectedDay.slice(0,7);});
          }.width('100%');
          this.categoryFilter();
        }.width('100%');
      }
      this.agendaItems();
      ListItem(){this.addScheduleButton();}
      ListItem(){this.liveButton(()=>'回收站 · '+this.deleted.length,()=>{this.screen='recycle';});}.padding({bottom:24});
    }.width('100%').height('100%').padding({left:18,right:18}).scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring).id('page-calendar')
  }
  @Builder
  coursePage() {
    Scroll(){
      Column({
        space:18
      }){
        this.pageTitle('课表');
        this.dateStrip();
        if(!this.courses.length){
          Text('尚未同步课表').fontSize(23).fontColor(this.ink());
          Text('可在校园服务中读取含具体日期的课表并预览保存，也可导入学校导出的 ICS 文件。周次课表需先展开为具体日期。').fontSize(14).lineHeight(23).fontColor(this.secondary());
        }
        ForEach(this.courses.filter((c:Course)=>c.date===this.selectedDay),(c:Course)=>{
          Column({
            space:8
          }){
            Text(c.name).fontSize(18).fontColor(this.ink());
            Text(c.start+'–'+c.end+'  '+c.location).fontSize(14).fontColor(this.secondary());
            if(c.note){Text(c.note).fontSize(12).fontColor(this.secondary());}
          }.surface();
        });
        this.smallButton('打开校方教务系统',()=>{
          this.openCampus(CAMPUS_JW);
        });
        this.smallButton('导入课表文件',()=>{
          this.importFrom('file');
        });
      }.width('100%').padding({
        left:24,right:24,bottom:40
      }).alignItems(HorizontalAlign.Start)
    }.height('100%').width('100%')
  }
  @Builder
  fun() {
    LifestylePanel({state:this.companion,palette:this.palette,dark:this.dark(),reduceMotion:this.preferences.reduceMotion,
      onChange:(next:GardenState)=>{this.commitGarden(next);},onSettings:()=>{this.dirty=false;this.openSheet('water',true);}})
  }
  @Builder
  settingLabel(title: ()=>string,description: ()=>string) {
    Column({
      space:5
    }){
      Text(title()).fontSize(15).fontColor(this.ink());
      if(description()){
        Text(description()).fontSize(11).fontColor(this.secondary()).lineHeight(17);
      }
    }.alignItems(HorizontalAlign.Start).layoutWeight(1)
  }
  @Builder
  profileAvatar(path: string) {
    if(path&&path.startsWith('/')&&path!==this.failedAvatarPath){
      Image(fileUri.getUriFromPath(path)).width(52).height(52).objectFit(ImageFit.Cover).borderRadius(26)
        .onError(()=>{this.failedAvatarPath=path;});
    } else {
      Text(this.profile.avatar||'叶').fontSize(25).fontColor(this.accent()).width(52).height(52)
        .textAlign(TextAlign.Center).backgroundColor(this.colors().soft).borderRadius(26);
    }
  }
  @Builder
  settings() {
    Scroll(){
      Column({
        space:18
      }){
        Text('设置').fontSize(28).fontWeight(FontWeight.Bold).fontColor(this.ink()).width('100%');
        Column({
          space:16
        }){
          Row({
            space:14
          }){
            this.profileAvatar(this.profile.avatarPath);
            this.settingLabel(()=>{
              return this.profile.name||'访客';
            },()=>{
              return this.owner==='guest'?'本地使用，无需登录':this.profile.studentId;
            });
          }.width('100%');
          this.liveButton(()=>'查看校园课表',()=>{
            this.openCampus(CAMPUS_JW);
          });
          this.smallButton('完善个人资料',()=>{
            this.dirty=false;
            this.openSheet('profile',true);
          });
        }.surface();
        Column({
          space:16
        }){
          Text('外观').fontSize(18).fontColor(this.ink()).width('100%');
          this.themePicker();
          Row(){
            this.settingLabel(()=>{
              return '深浅模式';
            },()=>{
              return (this.preferences.mode==='system'?'跟随系统 · ':this.dark()?'夜间 · ':'白天 · ')+this.palette.name;
            });
            Stack({
              alignContent:Alignment.Start
            }){
              Row().width(32).height(32).borderRadius(16).backgroundColor(this.card()).translate({
                x:this.dark()?37:3
              }).animation({
                duration:this.preferences.reduceMotion?0:220,curve:Curve.EaseInOut
              });
              Row(){
                Image($r('app.media.ui_sun')).width(17).height(17).margin({
                  left:10,right:17
                });
                Image($r('app.media.ui_moon')).width(17).height(17);
              }.width(72).height(38);
            }.width(72).height(38).borderRadius(20).backgroundColor(this.lineColor()).onClick(()=>{
              this.changeMode(this.dark()?'day':'night');
            }).id('mode-toggle');
          }.width('100%');
          this.smallButton('跟随系统',()=>{
            this.changeMode('system');
          });
          Row(){
            this.settingLabel(()=>{
              return '减少动态效果';
            },()=>{
              return '缩短抽签、抽屉与切换动画';
            });
            Toggle({
              type:ToggleType.Switch,isOn:this.preferences.reduceMotion
            }).selectedColor(this.accent()).onChange((v:boolean)=>{
              this.preferences.reduceMotion=v;
              this.saveSettings();
            });
          }.width('100%');
          Row(){
            this.settingLabel(()=>{
              return '降低透明度';
            },()=>{
              return '底部导航使用实色背景';
            });
            Toggle({
              type:ToggleType.Switch,isOn:this.preferences.clearGlass
            }).selectedColor(this.accent()).onChange((v:boolean)=>{
              this.preferences.clearGlass=v;
              this.saveSettings();
            });
          }.width('100%');
        }.surface();
        Column({
          space:16
        }){
          Text('提醒').fontSize(18).fontColor(this.ink()).width('100%');
          Row(){
            this.settingLabel(()=>{
              return '日程通知';
            },()=>{
              return this.permission.notifications?'系统通知已允许':'系统通知尚未允许';
            });
            Toggle({
              type:ToggleType.Switch,isOn:this.preferences.notifications
            }).selectedColor(this.accent()).enabled(!this.busy).onChange((v:boolean)=>{
              this.notificationToggle(v);
            });
          }.width('100%');
          Row(){
            this.settingLabel(()=>{
              return '默认提前时间';
            },()=>{
              return '小时，每条日程也可单独调整';
            });
            TextInput({
              text:String(this.preferences.reminderMinutes/60)
            }).type(InputType.Number).width(78).fontColor(this.ink()).backgroundColor(Color.Transparent).onChange((v:string)=>{
              const n=Number(v);
              if(Number.isFinite(n)&&n>=0&&n<=720){
                this.preferences.reminderMinutes=Math.round(n*60);
              }
            }).onBlur(()=>{
              this.saveSettings();
            });
          }.width('100%');
          Text('已过的提前时间不会补发。系统未接受时会保留失败原因，可重新登记。').fontSize(11).fontColor(this.secondary());
          this.smallButton('重新登记日程提醒',()=>{
            this.notificationToggle(this.preferences.notifications);
          });
          this.smallButton('发送后台测试提醒',()=>{
            this.testReminder();
          });
        }.surface();
        Column({
          space:16
        }){
          Text('权限与校园数据').fontSize(18).fontColor(this.ink()).width('100%');
          Row(){
            this.settingLabel(()=>{
              return '同步本人校园信息';
            },()=>{
              return '点击读取时才访问正文，不保存密码';
            });
            Toggle({
              type:ToggleType.Switch,isOn:this.preferences.campusConsent
            }).selectedColor(this.accent()).onChange((v:boolean)=>{
              this.preferences.campusConsent=v;if(!v){this.cancelCampusSync();}
              this.saveSettings();
            });
          }.width('100%');
          Row(){
            this.settingLabel(()=>{
              return '相机';
            },()=>{
              return this.permission.camera?'系统已允许':'使用时请求系统授权';
            });
            this.smallButton('管理',()=>{
              if(this.context){
                this.permissions.camera(this.context).then(()=>this.refreshPermissions()).catch((e:Error)=>this.fail(e));
              }
            });
          }.width('100%');
          Row(){
            this.settingLabel(()=>{
              return '日历提醒';
            },()=>{
              return this.permission.calendar?'系统已允许':'登记后台提醒时请求系统授权';
            });
          }.width('100%');
          Text('相册和文件由系统选择器逐项授权，无需开放整个存储空间。').fontSize(11).fontColor(this.secondary());
          this.smallButton('清除全部本机个人数据',()=>{this.clearLocalData();});
          this.smallButton('隐私政策',()=>{
            this.context?.startAbility({action:'ohos.want.action.viewData',entities:['entity.system.browsable'],uri:'https://yangbosong-code.github.io/jietuchengshi-privacy/'}).catch((e:Error)=>this.fail(e));
          });
          this.smallButton('打开系统权限设置',()=>{
            if(this.context){
              this.permissions.settings(this.context).catch(()=>{
                this.toast('无法跳转，请打开系统设置 → 应用和元服务 → 截图成事 → 权限');
              });
            }
          });
          this.smallButton('学习平台 · 课表 / 作业',()=>{
            this.openCampus(CAMPUS_LMS);
          });
        }.surface();
        this.liveButton(()=>'回收站 · '+this.deleted.length,()=>{
          this.screen='recycle';
        });
        if(this.owner!=='guest'){
          this.smallButton('退出登录',()=>{
            this.logout();
          });
        }
        Text('截图成事 0.12.8 · 数据保存在本机').fontSize(11).fontColor(this.secondary()).width('100%').lineHeight(19);
      }.padding({
        left:18,right:18,top:22,bottom:28
      }).width('100%')
    }.width('100%').height('100%').scrollBar(BarState.Off).id('page-settings')
  }
  @Builder
  themePicker() {
    Grid() {
      ForEach(THEMES,(theme:ThemePalette)=>{
        GridItem() {
          Column({space:6}) {
            Stack({alignContent:Alignment.Center}) {
              Row().width('100%').height(32).borderRadius(10).backgroundColor(themeSurface(theme,this.dark()).background);
              Row().width(30).height(20).borderRadius(6).backgroundColor(themeSurface(theme,this.dark()).paper)
                .border({width:0.7,color:themeSurface(theme,this.dark()).line});
              if(this.preferences.themeId===theme.id){
                Text('✓').fontSize(13).fontColor(themeSurface(theme,this.dark()).accent);
              }
            }.width('100%');
            Text(theme.name).fontSize(12).fontColor(this.preferences.themeId===theme.id?this.accent():this.secondary()).maxLines(1);
          }.width('100%').padding(6).borderRadius(12).border({width:1,color:this.preferences.themeId===theme.id?this.accent():Color.Transparent})
            .onClick(()=>{this.preferences.themeId=theme.id;this.saveSettings();}).id('theme-'+theme.id).accessibilityText(theme.name);
        }
      },(theme:ThemePalette)=>theme.id);
    }.columnsTemplate('1fr 1fr 1fr').columnsGap(6).rowsGap(6).height(220).width('100%').scrollBar(BarState.Off)
  }
  @Builder
  detailField(label: string,value: ()=>string) {
    Row({space:14}) {
      Text(label).fontSize(13).fontColor(this.secondary()).width(56);
      Text(value()||'未设置').fontSize(14).fontColor(this.ink()).layoutWeight(1).lineHeight(22);
    }.width('100%').alignItems(VerticalAlign.Top).padding({top:8,bottom:8})
  }
  @Builder
  taskDetail() {
    Column({space:16}) {
      Row() {
        Text('日程详情').fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.ink()).layoutWeight(1);
        Button('关闭').height(38).fontSize(13).fontColor(this.secondary()).backgroundColor(Color.Transparent).onClick(()=>{this.closeSheet();});
      }.width('100%');
      Row({space:8}) {
        Text(this.draft.type||'其他').fontSize(12).fontColor(this.ink()).backgroundColor(this.colors().soft).borderRadius(12).padding({left:10,right:10,top:5,bottom:5});
        Text(this.draft.status).fontSize(12).fontColor(this.secondary());
      }.width('100%');
      Text(this.draft.title).fontSize(24).fontWeight(FontWeight.Medium).fontColor(this.ink()).width('100%').lineHeight(32);
      Column() {
        if(this.draft.type==='作业'){
          if(this.draft.publishedAt){this.detailField('发布',()=>this.draft.publishedAt);}
          if(this.draft.startDate){this.detailField('开始',()=>this.draft.startDate);}
        }else{this.detailField('日期',()=>this.draft.date);this.detailField('时间',()=>this.draft.startTime?this.draft.startTime+(this.draft.endTime?'–'+this.draft.endTime:''):'');}
        if(this.draft.deadline){this.detailField('截止',()=>this.draft.deadline);}
        if(this.draft.type!=='作业'){this.detailField(this.draft.type==='出行'?'出发地':'地点',()=>this.draft.location);if(this.draft.type==='出行'){this.detailField('目的地',()=>this.draft.destination);}}
        this.detailField('提醒',()=>this.draft.reminderState==='未设置'?'未开启':this.draft.reminderState);
        if(this.draft.notes){this.detailField(this.draft.type==='作业'?'作业内容':'备注',()=>this.draft.notes);}
      }.surface();
      Button(this.draft.type==='作业'?(this.draft.status==='已完成'?'恢复为未提交':'✓ 标记为已提交'):this.draft.status==='已完成'?'标记为未完成':this.draft.status==='已取消'?'恢复为待办':'✓ 标记为已完成')
        .width('100%').height(48).backgroundColor(this.accent()).fontColor(this.colors().onAccent).fontSize(15).borderRadius(24).enabled(!this.busy)
        .onClick(()=>{this.status(this.draft,this.draft.status==='待办'?'已完成':'待办');}).id('detail-complete');
      Row({space:10}) {
        Button('编辑日程').layoutWeight(1).height(44).fontColor(this.ink()).backgroundColor(this.colors().soft).borderRadius(22)
          .onClick(()=>{this.sheetMode='edit';this.sheetHeight=Math.round(this.baseHeight*0.92);}).id('detail-edit');
        Button('移入回收站').layoutWeight(1).height(44).fontColor(this.secondary()).backgroundColor(this.card()).borderRadius(22)
          .border({width:0.7,color:this.lineColor()}).enabled(!this.busy).onClick(()=>{this.requestDelete(this.draft);}).id('detail-delete');
      }.width('100%');
      Row({space:10}) {
        if(this.draft.sourceIds.length){this.smallButton('导入原文',()=>{this.showOriginal();});}
        this.smallButton('变更记录',()=>{this.showHistory();});
      }.width('100%');
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
  @Builder
  field(label: string,key: string,placeholder: string='') {
    Column({
      space:7
    }){
      Text(label).fontSize(12).fontColor(this.secondary()).width('100%');
      if(key==='notes'){TextArea({text:fieldValue(this.draft,key),placeholder:placeholder}).fontSize(15).fontColor(this.ink()).backgroundColor(this.card()).borderRadius(12).height(145).enablePreviewText(true).onChange((v:string,p?:PreviewText)=>{if(canCommitText(p?.value)){this.update(key,v);}}).id('field-notes');}else{
      TextInput({
        text:fieldValue(this.draft,key),placeholder:placeholder
      }).fontSize(15).fontColor(this.ink()).placeholderColor(this.secondary()).backgroundColor(this.card()).borderRadius(12).height(46).enablePreviewText(true).onChange((v:string,p?:PreviewText)=>{
        if(canCommitText(p?.value)){
          this.update(key,v);
        }
      }).onFocus(()=>{
        this.sheetHeight=Math.round(this.baseHeight*0.92);
      }).id('field-'+key);
      }
    }.width('100%')
  }
  @Builder
  editor() {
    Column({
      space:15
    }){
      Row(){
        Text(this.original.id?'更新日程':this.draft.id?'编辑日程':'新日程'+(this.pending.length>1?' '+(this.pendingIndex+1)+'/'+this.pending.length:'')).fontSize(23).fontWeight(FontWeight.Medium).fontColor(this.ink());
        Blank();
        Button('保存').fontColor(this.colors().onAccent).backgroundColor(this.accent()).borderRadius(20).enabled(!this.busy).onClick(()=>{
          this.saveDraft();
        }).id('save-task');
      }.width('100%');
      ForEach(this.warnings,(w:string)=>{
        Text(w).fontSize(12).fontColor('#AC6A50').width('100%');
      });
      this.field('任务','title','需要做什么');
      Scroll(){
        Row({
          space:7
        }){
          ForEach(TASK_TYPES,(type:string)=>{
            Button(type).height(36).fontSize(12).fontColor(this.draft.type===type?this.ink():this.secondary()).backgroundColor(this.draft.type===type?this.colors().soft:Color.Transparent).onClick(()=>{
              this.update('type',type);
            });
          });
        }
      }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%');
      if(this.draft.type==='作业'){
        this.field('发布日期（可不填）','publishedAt','YYYY-MM-DD');
        this.field('开始日期（可不填）','startDate','YYYY-MM-DD');
        this.field('截止日期与时间','deadline','YYYY-MM-DD HH:mm');
        this.field('作业内容','notes','需要提交哪些内容');
      }else{
        this.field('日期','date','YYYY-MM-DD');
        Row({space:12}){Column(){this.field('开始','startTime','HH:mm');}.layoutWeight(1);Column(){this.field('结束','endTime','HH:mm');}.layoutWeight(1);}.width('100%');
        this.field(this.draft.type==='出行'?'出发地点':'地点','location','在哪里');
        if(this.draft.type==='出行'){this.field('到达地点','destination','目的地或到达站');}
        this.field('备注','notes','补充说明');
      }
      Row(){
        this.settingLabel(()=>{
          return '提前提醒';
        },()=>{
          return '分钟；0 表示到点提醒';
        });
        TextInput({
          text:String(this.draft.reminderMinutes===undefined?this.preferences.reminderMinutes:this.draft.reminderMinutes)
        }).type(InputType.Number).fontColor(this.ink()).backgroundColor(this.card()).width(90).onChange((v:string)=>{
          const n=Number(v);
          if(Number.isFinite(n)&&n>=0&&n<=43200&&Math.round(n)!==this.draft.reminderMinutes){
            this.draft.reminderMinutes=Math.round(n);
            this.dirty=true;
          }
        });
      }.width('100%');
      if(this.draft.reminderState!=='未设置'){
        Text(this.draft.reminderState).fontSize(11).fontColor(this.secondary()).width('100%');
      }
      if(this.transcript&&!this.draft.id){
        this.smallButton('查看 / 修正原文',()=>{
          this.sheetMode='text';
        });
        if(this.matched.length){
          Text('可能与现有日程有关').fontSize(13).fontColor(this.secondary()).width('100%');
          ForEach(this.matched,(t:TaskRecord)=>{
            this.smallButton('更新「'+t.title+'」',()=>{
              this.chooseUpdate(t);
            });
          });
        }
      }
      if(this.active.id||this.draft.sourceIds.length){
        this.smallButton('查看导入原文',()=>{
          this.showOriginal();
        });
      }
      if(this.draft.id){
        Row({
          space:8
        }){
          this.smallButton('变更记录',()=>{
            this.showHistory();
          });
          this.smallButton('取消日程',()=>{
            this.status(this.draft,'已取消');
          });
          this.smallButton('删除',()=>{
            this.requestDelete(this.draft);
          });
        }.width('100%');
      }
    }.width('100%').padding({
      bottom:32
    })
  }
  @Builder
  profileField(label: string,value: string,change: (v:string)=>void) {
    Column({
      space:6
    }){
      Text(label).fontSize(12).fontColor(this.secondary()).width('100%');
      TextInput({
        text:value
      }).fontColor(this.ink()).backgroundColor(this.card()).enablePreviewText(true).onChange((v:string,p?:PreviewText)=>{
        if(canCommitText(p?.value)){
          this.dirty=true;
          change(v);
        }
      });
    }.width('100%')
  }
  @Builder
  sheet() {
    Scroll(){
      Column({
        space:18
      }){
        if(this.sheetMode==='import'){
          Text('录入日程').fontSize(24).fontColor(this.ink()).width('100%');
          this.importOption('拍照','打开相机拍摄',()=>{this.importFrom('camera');});
          this.importOption('从相册选择','一次选择一张图片',()=>{this.importFrom('album');});
          this.importOption('文件读入','图片 / PDF / Word / 文本',()=>{this.importFrom('file');});
          this.importOption('手动添加','自行填写核心任务',()=>{this.newSchedule();});
          this.importOption('从思源学堂导入','查看已同步作业，核对后添加',()=>{this.sheetOpen=false;this.campusPage='作业';this.screen='courses';});
        }
        else if(this.sheetMode==='detail'){
          this.taskDetail();
        }
        else if(this.sheetMode==='fortune'){
          this.fortuneCard();
        }
        else if(this.sheetMode==='edit'){
          this.editor();
        }
        else if(this.sheetMode==='text'){
          Text('通知原文').fontSize(23).fontColor(this.ink()).width('100%');
          TextArea({
            text:this.transcript,placeholder:'粘贴或输入通知文字。多条通知用空行分开。'
          }).height(260).fontColor(this.ink()).backgroundColor(this.card()).enablePreviewText(true).onChange((v:string,p?:PreviewText)=>{
            if(canCommitText(p?.value)){
              this.transcript=v;
              this.dirty=true;
            }
          });
          this.smallButton('整理日程',()=>{
            this.analyze();
          });
          Text('自动整理时间、地点和类型，保存前可以修改。').fontSize(12).fontColor(this.secondary());
        }
        else if(this.sheetMode==='merge'){
          Text('确认变更').fontSize(23).fontColor(this.ink()).width('100%');
          ForEach(this.warnings,(warning:string)=>{Text(warning).fontSize(12).fontColor('#AC6A50').width('100%');});
          Text(this.original.title).fontSize(15).fontColor(this.secondary()).width('100%');
          ForEach(FIELD_KEYS.filter((k:string)=>fieldValue(this.draft,k)!==fieldValue(this.original,k)&&(!!fieldValue(this.draft,k)||this.selectedKeys.includes(k))),(key:string)=>{
            Row({
              space:10
            }){
              Checkbox({
                name:key,group:'merge'
              }).select(this.selectedKeys.includes(key)).selectedColor(this.accent()).onChange((v:boolean)=>{
                this.selectedKeys=v?[...this.selectedKeys,key]:this.selectedKeys.filter((k:string)=>k!==key);
              });
              Column({
                space:6
              }){
                Text(FIELD_LABELS[FIELD_KEYS.indexOf(key)]).fontSize(12).fontColor(this.secondary());
                Text((fieldValue(this.original,key)||'空')+' → '+(fieldValue(this.draft,key)||'空')).fontSize(14).fontColor(this.ink());
              }.layoutWeight(1).alignItems(HorizontalAlign.Start);
            }.width('100%');
          });
          this.smallButton('确认更新',()=>{
            this.saveDraft();
          });
          this.smallButton('返回编辑',()=>{
            this.original=new TaskRecord();
            this.sheetMode='edit';
          });
        }
        else if(this.sheetMode==='duplicates'){
          Text('已经录入的日程').fontSize(23).fontColor(this.ink());
          ForEach(this.matched,(t:TaskRecord)=>{
            this.smallButton(t.title,()=>{
              this.edit(t);
            });
          });
        }
        else if(this.sheetMode==='original'){
          Text('导入原文').fontSize(23).fontColor(this.ink());
          if(this.active.path&&['offline','system'].includes(this.active.mode)){
            Image(this.active.path).width('100%').constraintSize({
              maxHeight:400
            }).objectFit(ImageFit.Contain);
          }
          Text(this.transcript||'没有读取到文字').fontSize(14).lineHeight(23).fontColor(this.ink());
          this.smallButton('重新整理原文',()=>{this.reparseOriginal();});
          this.liveButton(()=>this.recordReturn==='detail'?'返回详情':'返回编辑',()=>{
            this.sheetMode=this.recordReturn;
          });
        }
        else if(this.sheetMode==='history'){
          Text('变更记录').fontSize(23).fontColor(this.ink()).width('100%');
          ForEach(this.history,(h:HistoryRecord)=>{
            Column({
              space:8
            }){
              Text(h.action).fontSize(16).fontColor(this.ink());
              Text(new Date(h.at).toLocaleString()).fontSize(11).fontColor(this.secondary());
              Text(h.changes.join('\n')||'记录保存').fontSize(12).fontColor(this.secondary());
              if(h.before){
                this.smallButton('恢复此操作之前的版本',()=>{
                  this.restore(h);
                });
              }
            }.surface();
          });
          if(!this.history.length){Text('暂无变更记录').fontSize(14).fontColor(this.secondary());}
          this.liveButton(()=>this.recordReturn==='detail'?'返回详情':'返回编辑',()=>{this.sheetMode=this.recordReturn;});
        }
        else if(this.sheetMode==='campus-login'){
          Text('校园登录').fontSize(23).fontColor(this.ink()).width('100%');
          if(this.campusSyncing){
            LoadingProgress().width(32).height(32).color(this.accent());
            Text('正在载入演示资料，完成后自动返回。').fontSize(13).fontColor(this.secondary());
          }else{
            Row({space:10}){
              this.smallButton('校方认证',()=>{this.campusLoginChoice='school';this.demoPassword='';});
              this.smallButton('演示登录',()=>{this.campusLoginChoice='demo';});
            }.width('100%');
            if(this.campusLoginChoice==='demo'){
              Text('本地演示 · 课表、作业和考试均为虚构数据').fontSize(13).fontColor(this.secondary()).width('100%');
              TextInput({text:this.demoUsername,placeholder:'演示账号'})
                .onChange((value:string)=>{this.demoUsername=value;}).id('demo-username');
              TextInput({text:this.demoPassword,placeholder:'演示密码'}).type(InputType.Password)
                .onChange((value:string)=>{this.demoPassword=value;}).id('demo-password');
              if(this.demoLoginError){Text(this.demoLoginError).fontSize(13).fontColor(this.accent()).width('100%');}
              Button('登录演示').onClick(()=>{this.loginDemoCampus();}).id('demo-login-submit');
            }else{
              Text('请在西安交大统一身份认证页面填写本人账号。').fontSize(13).fontColor(this.secondary()).width('100%');
              Button('继续校方认证').onClick(()=>{
                this.sheetOpen=false;
                this.startCampusSync();
              }).id('school-login-submit');
            }
          }
        }
        else if(this.sheetMode==='profile'){
          Text('个人资料').fontSize(23).fontColor(this.ink()).width('100%');
          this.profileField('姓名',this.profile.name,(v:string)=>{
            this.profile.name=v;
            this.dirty=true;
          });
          this.profileField('昵称',this.profile.nickname,(v:string)=>{
            this.profile.nickname=v;
            this.dirty=true;
          });
          this.profileField('学校',this.profile.school,(v:string)=>{
            this.profile.school=v;
            this.dirty=true;
          });
          this.profileField('学号',this.profile.studentId,(v:string)=>{
            this.profile.studentId=v;
            this.dirty=true;
          });
          this.profileField('班级',this.profile.className,(v:string)=>{
            this.profile.className=v;
            this.dirty=true;
          });
          this.profileField('性别',this.profile.gender,(v:string)=>{
            this.profile.gender=v;
            this.dirty=true;
          });
          Row({space:12}){
            this.profileAvatar(this.profile.avatarPath);
            this.smallButton('从相册选择头像',()=>{this.chooseAvatar();});
          }.width('100%');
          this.profileField('头像文字 / Emoji',this.profile.avatar,(v:string)=>{
            this.profile.avatar=v.slice(0,4);
            this.dirty=true;
          });
          if(this.profile.avatarPath){
            this.smallButton('改用文字头像',()=>{
              const next=JSON.parse(JSON.stringify(this.profile)) as Profile;
              next.avatarPath='';
              this.profile=next;
              this.dirty=true;
            });
          }
          Text('编辑资料不会改变登录账号和数据归属。').fontSize(11).fontColor(this.secondary());
          this.smallButton('保存资料',()=>{
            if(this.busy){return;}
            this.busy=true;
            this.repo.writeValue('profile',JSON.stringify(this.profile)).then(()=>{
              this.dirty=false;
              this.sheetOpen=false;
              this.toast('已保存');
            }).catch((e:Error)=>this.fail(e)).finally(()=>{this.busy=false;});
          });
        }
        else if(this.sheetMode==='water'){
          this.waterSheet();
        }
        else if(this.sheetMode==='campus'){
          Text('校园页面').fontSize(23).fontColor(this.ink()).width('100%');
          Text(this.campusStatus).fontSize(13).fontColor(this.secondary());
          if(this.campusStudent){
            Text('学号：'+this.campusStudent+' '+this.campusName).fontSize(15).fontColor(this.ink());
            if(this.campusResult.className){Text('班级：'+this.campusResult.className).fontSize(13).fontColor(this.secondary());}
            if(this.campusResult.gender){Text('性别：'+this.campusResult.gender).fontSize(13).fontColor(this.secondary());}
            this.smallButton('确认账号并切换本地空间',()=>{
              this.confirmCampus();
            });
          }
          ForEach(this.campusWarnings,(warning:string)=>{
            Text(warning).fontSize(12).fontColor(this.secondary()).width('100%');
          });
          if(this.campusCourses.length){
            Text('课表预览 · '+this.campusSelected.length+' / '+this.campusCourses.length).fontSize(17).fontColor(this.ink());
            ForEach(this.campusCourses,(course:Course)=>{
              Row({space:10}){
                Checkbox().select(this.campusSelected.includes(course.id)).onChange((checked:boolean)=>{
                  this.campusSelected=checked?this.campusSelected.concat(course.id):this.campusSelected.filter((id:string)=>id!==course.id);
                });
                Column({space:5}){
                  Text(course.name).fontSize(15).fontColor(this.ink());
                  Text(course.date+' '+course.start+'–'+course.end+' '+course.location).fontSize(12).fontColor(this.secondary());
                }.layoutWeight(1).alignItems(HorizontalAlign.Start);
              }.width('100%');
            },(course:Course)=>course.id);
            this.smallButton('保存所选课程',()=>{this.importCampusCourses();});
          }
          this.smallButton('预览并导入作业 / 日程',()=>{
            this.campusImport();
          });
          Text(this.campusText.slice(0,1500)).fontSize(12).fontColor(this.secondary());
        }
        if(this.sheetMode!=='import'){Button('关闭').fontColor(this.secondary()).backgroundColor(Color.Transparent).onClick(()=>{this.closeSheet();});}
      }.width('100%').alignItems(HorizontalAlign.Start).padding({
        left:24,right:24,top:16,bottom:36
      })
    }.height('100%').width('100%').align(Alignment.TopStart).scrollBar(BarState.Off)
  }
  @Builder
  waterSheet() {
    Text('喝水记录').fontSize(23).fontColor(this.ink()).width('100%');
    Row({
      space:10
    }){
      TextInput({
        text:this.customWater,placeholder:'mL'
      }).type(InputType.Number).fontColor(this.ink()).backgroundColor(this.card()).layoutWeight(1).onChange((v:string)=>{
        this.customWater=v;
      });
      this.smallButton('记录',()=>{
        this.drink(Number(this.customWater));
      });
    }.width('100%');
    this.profileField('每日目标 mL',String(this.companion.goal),(v:string)=>{
      const n=Number(v);
      if(n>=250&&n<=5000){
        this.companion.goal=n;
      }
    });
    this.profileField('常用杯量 mL',String(this.companion.cup),(v:string)=>{
      const n=Number(v);
      if(n>=10&&n<=1000){
        this.companion.cup=n;
      }
    });
    Row(){
      this.settingLabel(()=>{
        return '喝水系统提醒';
      },()=>{
        return '一次登记未来三天内最多12条，打开后可续订';
      });
      Toggle({
        type:ToggleType.Switch,isOn:this.companion.waterReminder
      }).selectedColor(this.accent()).onChange((v:boolean)=>{
        this.companion.waterReminder=v;
        this.dirty=true;
      });
    }.width('100%');
    this.profileField('开始时刻（0–22 点）',String(this.companion.waterStart),(v:string)=>{
      this.companion.waterStart=Number(v);
    });
    this.profileField('结束时刻（1–23 点）',String(this.companion.waterEnd),(v:string)=>{
      this.companion.waterEnd=Number(v);
    });
    this.profileField('间隔（分钟，至少30）',String(this.companion.waterInterval),(v:string)=>{
      this.companion.waterInterval=Number(v);
    });
    this.profileField('免打扰开始（0–23点）',String(this.companion.waterQuietStart),(v:string)=>{this.companion.waterQuietStart=Number(v);});
    this.profileField('免打扰结束（0–23点）',String(this.companion.waterQuietEnd),(v:string)=>{this.companion.waterQuietEnd=Number(v);});
    this.smallButton('保存并更新提醒',()=>{
      if(this.context&&this.companion.waterReminder){this.permissions.notifications(this.context).then((ok:boolean)=>{if(ok){this.waterReminders();}else{this.toast('请在系统设置中允许通知后重试');}});}else{this.waterReminders();}
    });
    Text('今天的记录 · 可撤销').fontSize(14).fontColor(this.secondary());
    ForEach(this.companion.drinks.filter((d:Drink)=>dayKey(d.at)===dayKey()).slice().reverse(),(d:Drink)=>{
      Row(){
        Text(new Date(d.at).toLocaleTimeString()+' '+d.ml+' mL').fontSize(14).fontColor(this.ink());
        Blank();
        Button('撤销').backgroundColor(Color.Transparent).fontColor(this.accent()).onClick(()=>{
          this.removeDrink(d.id);
        });
      }.width('100%');
    },(d:Drink)=>d.id);
  }
  @Builder
  campus() {
    CampusWeb({
      initialUrl:this.campusUrl,dark:this.dark(),palette:this.palette,
      onClose:()=>{this.screen='home';},
      onRead:(snapshot:CampusSnapshot)=>{this.receiveCampus(snapshot);},
      onNavigate:(url:string)=>{
        this.campusStudent='';
        if(loginPage(url)){this.campusSessionOwner='';}
      }
    })
  }
  @Builder
  recycle() {
    Scroll(){
      Column({
        space:16
      }){
        this.pageTitle('回收站');
        if(!this.deleted.length){
          Text('回收站为空').fontSize(20).fontColor(this.secondary());
        }
        ForEach(this.deleted,(t:TaskRecord)=>{
          Row(){
            Text(t.title).fontSize(16).fontColor(this.ink()).layoutWeight(1);
            this.smallButton('恢复',()=>{
              this.recover(t);
            });
          }.surface();
        });
      }.padding(24).width('100%')
    }.height('100%').width('100%')
  }
  build() {
    Stack({
      alignContent:Alignment.Bottom
    }){
      PdfHost();
      if(this.campusRequest>0){
        CampusSession({trigger:this.campusRequest,term:this.campusCache.term,showing:this.campusAuth,
          onAuth:(visible:boolean,hint:string)=>{if(visible&&!this.campusInteractive){this.cancelCampusSync();this.campusSyncHint='校园登录已过期，点击工具箱的连接账号后继续';return;}this.campusAuth=visible;this.campusSyncHint=hint;},
          onBatch:(batch:CampusBatch)=>this.receiveCampusBatch(batch),onFinish:(hint:string)=>{this.finishCampusSync(hint);},onCancel:()=>{this.cancelCampusSync();}})
          .zIndex(this.campusAuth?80:0);
      }
      if(this.ready){
        Stack({alignContent:Alignment.TopStart}){
        if(this.screen==='home'){
          Column(){
            Swiper(this.swiper){
              this.home();
              this.toolbox();
              this.fun();
              this.settings();
            }.index(this.currentTab).cachedCount(2).indicator(false).loop(false).disableSwipe(this.sheetOpen).duration(this.preferences.reduceMotion?0:220).onChange((i:number)=>{
              this.currentTab=i;
              this.dockProgress=i;
            }).onContentDidScroll((_selected:number,index:number,position:number,_length:number)=>{
              this.dockProgress=Math.max(0,Math.min(3,index-position));
            }).width('100%').layoutWeight(1);
            PlannerDock({
              progress:$dockProgress,selected:this.currentTab,palette:this.palette,dark:this.dark(),clearGlass:this.preferences.clearGlass,disabled:this.busy,onSelect:(i:number)=>{
                this.selectTab(i);
              }
            });
          }.width('100%').height('100%');
        }
        else if(this.screen==='schedule'){
          this.schedule();
        }
        else if(this.screen==='courses'){
          this.campusHub();
        }
        else if(this.screen==='local-courses'){this.coursePage();}
        else if(this.screen==='campus'){
          this.campus();
        }
        else if(this.screen==='recycle'){
          this.recycle();
        }
        else if(this.screen==='camera'){
          CameraCapture({
            onCapture:(path:string)=>{
              this.consume(path);
            },onCancel:()=>{
              this.screen='home';
            }
          });
        }
        }.width('100%').height('100%').backgroundColor(this.colors().background).zIndex(1);
      }
      else{
        Column({
          space:18
        }){
          LoadingProgress().width(32).height(32);
          Text(this.message||'正在打开').fontColor(this.secondary());
        }.width('100%').height('100%').justifyContent(FlexAlign.Center);
      }
      if(this.busy&&!this.sheetOpen){
        Row({
          space:12
        }){
          LoadingProgress().width(22).height(22);
          Text(this.message||'正在处理').fontSize(13).fontColor(this.ink());
        }.padding(16).borderRadius(18).backgroundColor(this.card()).margin({
          bottom:110
        }).hitTestBehavior(HitTestMode.Block);
      }
      if(this.launch){
        Stack(){
          Row().width('100%').height('100%').backgroundColor(this.dark()?'#242522':'#FFFFFF');
          Column({
            space:20
          }){
            Image($r('app.media.screen_mark')).width(68).height(68);
            Text('截图成事').fontSize(25).fontWeight(FontWeight.Medium).fontColor(this.ink());
          }.opacity(this.launchOpacity).width('100%').height('100%').justifyContent(FlexAlign.Center);
        }.opacity(this.launchCover).width('100%').height('100%').hitTestBehavior(HitTestMode.Block);
      }
    }.height('100%').width('100%').backgroundColor(this.colors().background).onAreaChange((_old:Area,area:Area)=>{
      if(!this.sheetOpen){
        this.baseHeight=Number(area.height);
      }
    }).bindSheet($$this.sheetOpen,this.sheet(),{
      detents:this.sheetMode==='import'?[Math.round(this.baseHeight*0.62)]:[Math.round(this.baseHeight*0.56),Math.round(this.baseHeight*0.92)],detentSelection:this.sheetHeight,onDetentsDidChange:(height:number)=>{
        const value=this.getUIContext().px2vp(height);
        this.sheetHeight=[0.24,0.56,0.92].map((f:number)=>Math.round(this.baseHeight*f)).sort((a:number,b:number)=>Math.abs(a-value)-Math.abs(b-value))[0];
      },preferType:SheetType.BOTTOM,dragBar:true,showClose:false,backgroundColor:this.colors().background,maskColor:this.dark()?'#881A1514':'#553C2A20',radius:{
        topLeft:28,topRight:28
      },scrollSizeMode:ScrollSizeMode.CONTINUOUS,keyboardAvoidMode:deviceInfo.sdkApiVersion>=13?SheetKeyboardAvoidMode.TRANSLATE_AND_RESIZE:undefined,onWillDismiss:(action:DismissSheetAction)=>{
        if(!this.busy&&!this.dirty){
          action.dismiss();
        }
        else{
          this.closeSheet();
        }
      },onDisappear:()=>{
        this.dirty=false;
      }
    })
  }
}

