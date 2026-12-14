import { GardenState, PETS, PLANTS, Species, selectLife, petOf, plantOf, growthStage, dew, treats, careFor, renameLife, recordWater, undoWater, careCount } from '../domain/Lifestyle';
import { dayKey, waterTotal, Drink } from '../domain/Companion';
import { canCommitText } from '../domain/TextEntry';
import { ThemePalette, themeById, themeSurface, ThemeSurface } from './Appearance';
@Component
export struct LifestylePanel {
  @Prop state: GardenState=new GardenState();
  @Prop palette: ThemePalette=themeById('cream-brown');
  @Prop dark: boolean=false;
  @Prop reduceMotion: boolean=false;
  onChange: (next: GardenState)=>void=()=>{};
  onSettings: ()=>void=()=>{};
  @State pick: string='';
  @State section: string='';
  private waterLock: boolean=false;
  private addWater(ml:number):void {if(this.waterLock){return;}this.waterLock=true;try{this.onChange(recordWater(this.state,ml,Date.now()));this.waterError='';}catch(e){this.waterError=(e as Error).message;}setTimeout(()=>{this.waterLock=false;},1200);}
  @State feedback: string='今天也有人在这里等你。';
  @State plantFeedback: string='喝水攒露珠，再亲手给它浇一点水。';
  @State waterError: string='';
  @State effect: string='';
  @State effectOpacity: number=0;
  @State effectY: number=14;
  @State plantZoom: number=1;
  @State plantRename: string='';
  @State zoom: number=1;
  @State tilt: number=0;
  @State lift: number=0;
  @State rename: string='';
  @State logOpen: boolean=false;
  @State amount: string='250';
  @State logAt: number=Date.now();
  @State range: number=7;
  @State inspectedDay: string=dayKey();
  private timer: number=-1;
  private locked: boolean=false;
  aboutToDisappear(): void {clearTimeout(this.timer);}
  private c(): ThemeSurface {return themeSurface(this.palette,this.dark);}
  private petArt(id: string=this.state.petId): Resource {
    const base:Resource[]=[$r('app.media.pet_cat'),$r('app.media.pet_dog'),$r('app.media.pet_rabbit'),$r('app.media.pet_capybara'),$r('app.media.pet_fox'),$r('app.media.pet_panda')];
    const happy:Resource[]=[$r('app.media.pet_cat_happy'),$r('app.media.pet_dog_happy'),$r('app.media.pet_rabbit_happy'),$r('app.media.pet_capybara_happy'),$r('app.media.pet_fox_happy'),$r('app.media.pet_panda_happy')];
    const feed:Resource[]=[$r('app.media.pet_cat_feed'),$r('app.media.pet_dog_feed'),$r('app.media.pet_rabbit_feed'),$r('app.media.pet_capybara_feed'),$r('app.media.pet_fox_feed'),$r('app.media.pet_panda_feed')];
    const i=Math.max(0,PETS.findIndex(p=>p.id===id));return this.effectOpacity>0?(this.effect==='feed'?feed[i]:happy[i]):base[i];
  }
  private plantArt(): Resource {
    const art:Resource[][]=[[$r('app.media.plant_ginkgo_0'),$r('app.media.plant_ginkgo_1'),$r('app.media.plant_ginkgo_2'),$r('app.media.plant_ginkgo_3')],[$r('app.media.plant_monstera_0'),$r('app.media.plant_monstera_1'),$r('app.media.plant_monstera_2'),$r('app.media.plant_monstera_3')],[$r('app.media.plant_cactus_0'),$r('app.media.plant_cactus_1'),$r('app.media.plant_cactus_2'),$r('app.media.plant_cactus_3')],[$r('app.media.plant_sunflower_0'),$r('app.media.plant_sunflower_1'),$r('app.media.plant_sunflower_2'),$r('app.media.plant_sunflower_3')]];
    return art[Math.max(0,PLANTS.findIndex(p=>p.id===this.state.plantId))][growthStage(this.state)];
  }
  private act(kind: string): void {
    if(this.locked){return;}this.locked=true;
    try {
      this.onChange(careFor(this.state,kind));
      const response=kind==='stroke'?'它往你手心蹭了蹭。':kind==='feed'?'吃到了喜欢的小点心，心情很好。':kind==='play'?'接住啦！再陪它坐一会儿。':kind==='water'?'一滴露珠，浸进了土壤。':'把花盆挪到了有阳光的地方。';if(kind==='water'||kind==='sun'){this.plantFeedback=response;}else{this.feedback=response;}this.effect=kind;this.effectY=14;this.effectOpacity=0;
      this.getUIContext().animateTo({duration:this.reduceMotion?0:180,curve:Curve.EaseOut},()=>{this.effectY=-10;this.effectOpacity=1;if(kind==='water'||kind==='sun'){this.plantZoom=1.025;}else{this.zoom=1.04;}this.tilt=kind==='play'?5:kind==='stroke'||kind==='water'?-3:4;this.lift=kind==='play'?-9:0;});
    } catch(e){if(kind==='water'||kind==='sun'){this.plantFeedback=(e as Error).message;}else{this.feedback=(e as Error).message;}}
    clearTimeout(this.timer);this.timer=setTimeout(()=>{this.getUIContext().animateTo({duration:this.reduceMotion?0:260,curve:Curve.EaseOut},()=>{this.zoom=1;this.plantZoom=1;this.tilt=0;this.lift=0;this.effectOpacity=0;this.effectY=-30;});this.locked=false;},420);
  }
  private days(): string[] {const out:string[]=[];for(let i=this.range-1;i>=0;i--){const d=new Date();d.setDate(d.getDate()-i);out.push(dayKey(d.getTime()));}return out;}
  private periodTotal(): number {return this.days().reduce((n:number,d:string)=>n+waterTotal(this.state,d),0);}
  private saveWater(): void {try{this.onChange(recordWater(this.state,Number(this.amount),this.logAt));this.logOpen=false;this.feedback='饮水记录已保存。';}catch(e){this.waterError=(e as Error).message;}}
  @Builder
  action(label: string,run: ()=>void,primary: boolean=false) {
    Button(label).fontSize(13).height(40).layoutWeight(1).backgroundColor(primary?this.c().accent:this.c().soft).fontColor(primary?this.c().onAccent:this.c().ink).onClick(run)
  }
  @Builder
  liveAction(label: ()=>string,run: ()=>void,primary: boolean=false) {
    Button(label()).fontSize(13).height(40).layoutWeight(1).backgroundColor(primary?this.c().accent:this.c().soft).fontColor(primary?this.c().onAccent:this.c().ink).onClick(run)
  }
  @Builder
  picker(plant: boolean) {
    Flex({wrap:FlexWrap.Wrap,justifyContent:FlexAlign.SpaceBetween}){
      ForEach(plant?PLANTS:PETS,(s:Species)=>{
        Button(){
          Column({space:4}){
            if(!plant){Image(this.petArt(s.id)).width(76).height(58).objectFit(ImageFit.Contain);}
            Text(s.name).fontSize(14);
            Text((plant?this.state.plantId:this.state.petId)===s.id?'正在陪伴':'选择').fontSize(11);
          }.padding(8)
        }.width('31%').margin({bottom:9}).borderRadius(16).backgroundColor((plant?this.state.plantId:this.state.petId)===s.id?this.c().soft:this.c().paper).fontColor(this.c().ink).border({width:1,color:this.c().line}).onClick(()=>{this.onChange(selectLife(this.state,s.id,plant));this.pick='';this.rename='';this.feedback=s.hint;});
      },(s:Species)=>s.id);
    }.width('100%')
  }
  @Builder
  logSheet() {
    Scroll(){Column({space:14}){
      Text('记录一杯水').fontSize(23).fontColor(this.c().ink).width('100%');
      Text('可以补记最近30天；补记过去日期不发放今天的露珠。').fontSize(12).fontColor(this.c().muted);
      TextInput({text:this.amount,placeholder:'水量 mL'}).type(InputType.Number).onChange((v:string)=>{this.amount=v;}).backgroundColor(this.c().soft).fontColor(this.c().ink);
      if(this.waterError){Text(this.waterError).fontSize(13).fontColor(this.c().accent).width('100%');}
      DatePicker({start:new Date(Date.now()-29*86400000),end:new Date(),selected:new Date(this.logAt)}).onDateChange((d:Date)=>{const next=new Date(this.logAt);next.setFullYear(d.getFullYear(),d.getMonth(),d.getDate());this.logAt=next.getTime();});
      TimePicker({selected:new Date(this.logAt)}).useMilitaryTime(true).onChange((v:TimePickerResult)=>{const d=new Date(this.logAt);d.setHours(v.hour||0,v.minute||0,0,0);this.logAt=d.getTime();});
      Row({space:10}){this.action('取消',()=>{this.logOpen=false;});this.action('保存记录',()=>this.saveWater(),true);}.width('100%');
    }.width('100%').padding(22)}.width('100%').height('100%')
  }
  build() {
    Scroll(){Column({space:18}){
      Text('生活小憩').fontSize(28).fontWeight(FontWeight.Bold).fontColor(this.c().ink).width('100%');
      Text('喝一杯水，陪一会儿喜欢的小家伙。').fontSize(13).fontColor(this.c().muted).width('100%');
      if(!this.section){ForEach(['饮水','宠物','植物'],(name:string)=>{Button(name+'  ›').width('100%').height(76).fontSize(20).backgroundColor(this.c().paper).fontColor(this.c().ink).onClick(()=>{this.section=name;});});}
      else{Button('‹ 生活小憩').fontColor(this.c().accent).backgroundColor(Color.Transparent).onClick(()=>{this.section='';});}
      if(this.section==='饮水'){
      Column({space:14}){
        Row(){Text('今日饮水').fontSize(16).fontColor(this.c().ink);Blank();Button('提醒设置').fontSize(12).backgroundColor(Color.Transparent).fontColor(this.c().accent).onClick(this.onSettings);}.width('100%');
        Row({space:7}){Text(String(waterTotal(this.state))).fontSize(38).fontWeight(FontWeight.Medium).fontColor(this.c().ink);Text('/ '+this.state.goal+' mL').fontSize(13).fontColor(this.c().muted);}.width('100%');
        Progress({value:Math.min(100,waterTotal(this.state)/this.state.goal*100),total:100,type:ProgressType.Linear}).width('100%').color(this.c().accent).backgroundColor(this.c().line);
        Row({space:8}){this.action('+150 mL',()=>{this.addWater(150);});this.liveAction(()=>'+ '+this.state.cup+' mL',()=>{this.addWater(this.state.cup);},true);this.action('补记',()=>{this.logAt=Date.now();this.waterError='';this.logOpen=true;});}.width('100%');
        Text('今天还可用 '+dew(this.state)+' 滴露珠 · 每150 mL一滴，每日最多8滴').fontSize(11).fontColor(this.c().muted).width('100%');
      }.padding(18).width('100%').backgroundColor(this.c().paper).borderRadius(23);
      if(this.waterError){Text(this.waterError).fontColor(this.c().accent).fontSize(13);}
      }
      if(this.section==='宠物'){
      Column({space:12}){
        Row(){Column({space:3}){Text(petOf(this.state).name).fontSize(21).fontColor(this.c().ink);Text('亲密度 '+petOf(this.state).bond+' · 心意 '+treats(this.state)+' 份').fontSize(12).fontColor(this.c().muted);}.alignItems(HorizontalAlign.Start);Blank();Button('换伙伴').fontSize(12).backgroundColor(this.c().soft).fontColor(this.c().ink).onClick(()=>{this.pick=this.pick==='pet'?'':'pet';});}.width('100%');
        if(this.pick==='pet'){this.picker(false);}
        Stack({alignContent:Alignment.Center}){
          Image(this.petArt()).width(250).height(180).objectFit(ImageFit.Contain).scale({x:this.zoom,y:this.zoom}).rotate({x:0,y:1,z:0,angle:this.tilt*3}).translate({y:this.lift});
          if(this.effect==='stroke'){Text('♡').fontSize(35).fontColor('#B47975').translate({x:54,y:this.effectY-25}).opacity(this.effectOpacity);}
          else if(this.effect==='feed'){Text('●').fontSize(25).fontColor('#B58E5D').translate({x:8,y:this.effectY+22}).opacity(this.effectOpacity);}
          else if(this.effect==='play'){Text('◉').fontSize(32).fontColor('#A2A977').translate({x:60,y:this.effectY+34}).opacity(this.effectOpacity);}
        }.width(250).height(180).backgroundColor(this.c().soft).borderRadius(28).shadow({radius:18,color:'#302F2010',offsetY:12}).onClick(()=>this.act('stroke')).id('pet-portrait').onTouch((event:TouchEvent)=>{if(this.reduceMotion){return;}if(event.type===TouchType.Move&&event.touches.length){this.tilt=Math.max(-7,Math.min(7,(event.touches[0].x-125)/15));}else if(event.type===TouchType.Up||event.type===TouchType.Cancel){this.getUIContext().animateTo({duration:300,curve:Curve.EaseOut},()=>{this.tilt=0;});}});
        Text('轻触抚摸，左右拖动看看它').fontSize(11).fontColor(this.c().muted);
        Text(this.feedback).fontSize(13).fontColor(this.c().muted).textAlign(TextAlign.Center).constraintSize({minHeight:38});
        Row({space:8}){this.action('抚摸',()=>this.act('stroke'));this.action('喂食',()=>this.act('feed'));this.action('玩耍',()=>this.act('play'));}.width('100%');
        Text('喂食和玩耍各需1份心意；完成日程可获得心意，每日最多4份。').fontSize(11).fontColor(this.c().muted);
        Row({space:8}){TextInput({text:this.rename,placeholder:'给伙伴取个名字'}).layoutWeight(1).maxLength(16).enablePreviewText(true).backgroundColor(this.c().soft).fontColor(this.c().ink).onChange((v:string,p?:PreviewText)=>{if(canCommitText(p?.value)){this.rename=v;}});Button('取名').fontSize(12).backgroundColor(this.c().soft).fontColor(this.c().ink).onClick(()=>{try{this.onChange(renameLife(this.state,this.rename,false));this.rename='';}catch(e){this.feedback=(e as Error).message;}});}.width('100%');
      }.padding(18).width('100%').backgroundColor(this.c().paper).borderRadius(23);
      }
      if(this.section==='植物'){
      Column({space:12}){
        Row(){Column({space:3}){Text(plantOf(this.state).name).fontSize(21).fontColor(this.c().ink);Text(['萌芽','新叶','舒展','繁茂'][growthStage(this.state)]+' · 成长 '+plantOf(this.state).growth).fontSize(12).fontColor(this.c().muted);}.alignItems(HorizontalAlign.Start);Blank();Button('换植物').fontSize(12).backgroundColor(this.c().soft).fontColor(this.c().ink).onClick(()=>{this.pick=this.pick==='plant'?'':'plant';});}.width('100%');
        if(this.pick==='plant'){this.picker(true);}
        Stack({alignContent:Alignment.Center}){Image(this.plantArt()).width(235).height(175).objectFit(ImageFit.Contain).scale({x:this.plantZoom,y:this.plantZoom}).rotate({x:0,y:1,z:0,angle:this.tilt*2});if(this.effect==='water'){Text('◦').fontSize(45).fontColor('#7D9AA2').translate({x:20,y:this.effectY-28}).opacity(this.effectOpacity);}else if(this.effect==='sun'){Text('☼').fontSize(32).fontColor('#B99657').translate({x:58,y:this.effectY-35}).opacity(this.effectOpacity);}}.width(235).height(175).backgroundColor(this.c().soft).borderRadius(28).shadow({radius:18,color:'#302F2010',offsetY:12});
        Text(this.plantFeedback).fontSize(12).fontColor(this.c().muted).width('100%');
        Row({space:8}){this.action('浇水 · 1露珠',()=>this.act('water'),true);this.liveAction(()=>careCount(this.state,'sun',this.state.plantId)?'今天晒过太阳了':'晒晒太阳',()=>this.act('sun'));}.width('100%');
        Text('今天已浇水 '+careCount(this.state,'water',this.state.plantId)+'/3次。它会慢慢长大，也会一直等你。').fontSize(11).fontColor(this.c().muted);
        Row({space:8}){TextInput({text:this.plantRename,placeholder:'给植物取个名字'}).layoutWeight(1).maxLength(16).enablePreviewText(true).backgroundColor(this.c().soft).fontColor(this.c().ink).onChange((v:string,p?:PreviewText)=>{if(canCommitText(p?.value)){this.plantRename=v;}});Button('取名').fontSize(12).backgroundColor(this.c().soft).fontColor(this.c().ink).onClick(()=>{try{this.onChange(renameLife(this.state,this.plantRename,true));this.plantRename='';}catch(e){this.plantFeedback=(e as Error).message;}});}.width('100%');
      }.padding(18).width('100%').backgroundColor(this.c().paper).borderRadius(23);
      }
      if(this.section==='饮水'){
      Column({space:12}){
        Row(){Text('饮水足迹').fontSize(19).fontColor(this.c().ink);Blank();Button('7天').fontSize(12).backgroundColor(this.range===7?this.c().soft:Color.Transparent).fontColor(this.c().ink).onClick(()=>{this.range=7;});Button('30天').fontSize(12).backgroundColor(this.range===30?this.c().soft:Color.Transparent).fontColor(this.c().ink).onClick(()=>{this.range=30;});}.width('100%');
        Text('共 '+this.periodTotal()+' mL · 日均 '+Math.round(this.periodTotal()/this.range)+' mL').fontSize(13).fontColor(this.c().muted).width('100%');
        Row({space:3}){ForEach(this.days(),(d:string)=>{Column(){Blank();Column().width('100%').height(Math.max(3,Math.min(1,waterTotal(this.state,d)/this.state.goal)*95)).backgroundColor(d===this.inspectedDay?this.c().accent:this.c().soft).borderRadius(4);}.height(100).layoutWeight(1).onClick(()=>{this.inspectedDay=d;});},(d:string)=>d);}.width('100%');
        Text(this.inspectedDay+' · '+waterTotal(this.state,this.inspectedDay)+' mL').fontSize(12).fontColor(this.c().ink).width('100%');
        ForEach(this.state.drinks.filter((d:Drink)=>dayKey(d.at)===this.inspectedDay).slice().sort((a:Drink,b:Drink)=>b.at-a.at),(d:Drink)=>{Row(){Text(String(new Date(d.at).getHours()).padStart(2,'0')+':'+String(new Date(d.at).getMinutes()).padStart(2,'0')+'  '+d.ml+' mL').fontSize(13).fontColor(this.c().ink);Blank();Button('撤销').fontSize(12).backgroundColor(Color.Transparent).fontColor(this.c().accent).onClick(()=>{this.onChange(undoWater(this.state,d.id));});}.width('100%');},(d:Drink)=>d.id);
      }.padding(18).width('100%').backgroundColor(this.c().paper).borderRadius(23);
      }
    }.width('100%').padding({left:18,right:18,top:22,bottom:28})}.width('100%').height('100%').scrollBar(BarState.Off).id('page-fun')
    .bindSheet($$this.logOpen,this.logSheet(),{height:'90%',dragBar:true,backgroundColor:this.c().background,showClose:true})
  }
}

