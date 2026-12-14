import { webview } from '@kit.ArkWeb';
import { campusResourceAllowed } from '../domain/CampusNetwork';
import { campusUrlAllowed,loginPage } from '../domain/Campus';
import { campusApiScript,CAMPUS_JOB_POLL } from '../domain/CampusApiScript';
import { CampusBatch } from '../domain/CampusSync';
import { campusLayoutScript } from '../domain/CampusScripts';
@Component
export struct CampusSession {
  @Prop @Watch('request') trigger: number=0;
  @Prop term: string='';
  @Prop showing: boolean=false;
  onAuth: (visible: boolean,hint: string)=>void=()=>{};
  onBatch: (batch: CampusBatch)=>Promise<boolean>=async()=>true;
  onFinish: (hint: string)=>void=()=>{};
  onCancel: ()=>void=()=>{};
  @State hint: string='正在连接校园数据';
  @State loginVisible: boolean=false;
  private controller: webview.WebviewController=new webview.WebviewController();
  private site: string='jw';
  private active: number=0;
  private activeTerm: string='';
  private timer: number=-1;
  private running: boolean=false;
  private loaded: boolean=false;
  private started: number=0;
  private profileTried: boolean=false;
  private loadTimer: number=-1;
  aboutToDisappear(): void {clearTimeout(this.timer);clearTimeout(this.loadTimer);this.active=-1;}
  private request(): void {
    clearTimeout(this.timer);this.active=this.trigger;this.site='jw';this.activeTerm=this.term;this.running=false;this.profileTried=false;
    this.hint='正在同步课表、考试和个人资料';
    this.loginVisible=false;
    if(this.loaded){this.controller.loadUrl('https://jwxt.xjtu.edu.cn/jwapp/sys/homeapp/index.do');}
  }
  private async pageLoaded(): Promise<void> {
    clearTimeout(this.loadTimer);
    this.loaded=true;
    if(this.active<=0){return;}
    const url=this.controller.getUrl();
    if(campusUrlAllowed(url)&&loginPage(url)){
      this.hint='请在校方页面完成认证';
      this.loginVisible=true;
      this.onAuth(true,this.hint);
      return;
    }
    this.loginVisible=false;
    this.hint=this.site==='jw'?'正在同步课表、考试和个人资料':'正在同步学习平台作业';
    this.timer=setTimeout(()=>this.start(),500);
  }
  private async start(): Promise<void> {
    if(this.running||this.active<=0){return;}
    const expected=this.site==='jw'?'jwxt.xjtu.edu.cn':'lms.xjtu.edu.cn';
    const url=this.controller.getUrl();
    if(!url.startsWith('https://'+expected+'/')||loginPage(url)){
      this.onFinish('校园页面未进入同步流程，请重新连接');
      return;
    }
    this.running=true;this.started=Date.now();
    try{await this.controller.runJavaScript(campusApiScript(this.site,this.active,this.activeTerm));this.poll();}
    catch(_){this.running=false;this.onFinish('校园连接未完成，请重新同步');}
  }
  private async poll(): Promise<void> {
    const active=this.active;
    try {
      if(Date.now()-this.started>85000){throw new Error('同步超时，原有缓存已保留');}
      let raw=await this.controller.runJavaScript(CAMPUS_JOB_POLL);
      let item=JSON.parse(raw) as CampusJob|string;if(typeof item==='string'){item=JSON.parse(item) as CampusJob;}
      const job=item as CampusJob;
      if(active!==this.active){return;}
      if(job.pending||!job.result){this.timer=setTimeout(()=>this.poll(),400);return;}
      const batch=job.result;if(batch.requestId!==active){return;}
      if(batch.authRequired){
        this.running=false;
        if(this.site==='lms'&&batch.profileUrl&&!this.profileTried&&batch.profileUrl.startsWith('https://lms.xjtu.edu.cn/')){this.profileTried=true;this.controller.loadUrl(batch.profileUrl);}
        else if(this.site==='jw'){this.controller.loadUrl('https://jwxt.xjtu.edu.cn/jwapp/sys/homeapp/index.do');}
        else{this.onFinish(batch.error||'无法核对学习平台账号，请重新连接');}
        return;
      }
      if(!await this.onBatch(batch)||this.active!==active){this.running=false;return;}
      if(this.site==='jw'&&batch.person.studentId){this.activeTerm=batch.term;this.site='lms';this.running=false;this.hint='正在同步学习平台作业';this.controller.loadUrl('https://lms.xjtu.edu.cn/');}
      else{this.running=false;this.onAuth(false,'');this.onFinish(batch.error||'本次同步完成');}
    }catch(e){if(active===this.active){this.running=false;this.onFinish((e as Error).message||'同步失败，仍可查看缓存');}}
  }
  build() {
    Column({space:0}){
      if(this.showing){Row(){Button('返回应用').fontSize(13).onClick(()=>{this.active=-1;clearTimeout(this.timer);this.onCancel();});Text(this.hint).fontSize(13).layoutWeight(1);}.padding(10).width('100%');}
      Stack({alignContent:Alignment.Center}){
        // Keep the web session mounted so its authenticated requests can finish behind the waiting panel.
        Web({src:'https://jwxt.xjtu.edu.cn/jwapp/sys/homeapp/index.do',controller:this.controller})
        .javaScriptAccess(true).domStorageAccess(true).fileAccess(false).mixedMode(MixedMode.None).metaViewport(true).zoomAccess(true)
        .javaScriptOnDocumentStart([{script:campusLayoutScript(true),scriptRules:['https://*.xjtu.edu.cn']}])
        .onControllerAttached(()=>{this.active=this.trigger;this.activeTerm=this.term;})
        .onPageBegin(()=>{
          this.loginVisible=false;
          this.loaded=false;this.running=false;clearTimeout(this.timer);clearTimeout(this.loadTimer);
          this.loadTimer=setTimeout(()=>{if(this.active>0){this.onFinish('校园页面加载超时，原缓存已保留');}},35000);
        })
        .onPageEnd(()=>{this.pageLoaded();})
        .onLoadIntercept(e=>{
          if(!e){return true;}
          const url=e.data.getRequestUrl(), main=e.data.isMainFrame();
          if(!campusResourceAllowed(url,main)){return true;}
          if(main&&!loginPage(url)){this.loginVisible=false;}
          return false;
        })
        .onSslErrorEventReceive(e=>{e?.handler.handleCancel();this.onFinish('校园网站证书校验失败，原缓存已保留');})
        .onHttpErrorReceive(e=>{if(e?.request.isMainFrame()&&e.response.getResponseCode()>=400){this.onFinish('校园页面暂时不可用，请稍后重试');}})
        .onErrorReceive(e=>{if(e?.request.isMainFrame()){this.onFinish('校园连接失败，请检查网络或学校VPN；原缓存已保留');}})
        .accessibilityLevel(this.showing&&this.loginVisible?'auto':'no-hide-descendants')
        .width('100%').height('100%');
        if(!this.showing||!this.loginVisible){
          Column({space:16}){
            if(this.showing){
              LoadingProgress().width(34).height(34).color('#526B60');
              Text(this.hint).fontSize(17).fontColor('#283932').textAlign(TextAlign.Center);
              Text('同步结束后会自动返回').fontSize(13).fontColor('#596963');
            }
          }.width('100%').height('100%').justifyContent(FlexAlign.Center)
            .backgroundColor('#FFFFFF').hitTestBehavior(HitTestMode.Block);
        }
      }.width('100%').layoutWeight(1);
    }.width('100%').height('100%').backgroundColor('#FFFFFF')
  }
}
class CampusJob {pending: boolean=true;requestId: number=0;result: CampusBatch|null=null;}
