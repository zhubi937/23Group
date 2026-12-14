import { ThemePalette, themeById, themeSurface } from './Appearance';
import { clampPage } from './Motion';
import { iconTint } from './IconTint';

@Component
export struct PlannerDock {
  @Link progress: number;
  @Prop selected: number=0;
  @Prop palette: ThemePalette=themeById('cream-brown');
  @Prop dark: boolean=false;
  @Prop clearGlass: boolean=false;
  @Prop disabled: boolean=false;
  onSelect: (index: number)=>void=()=>{};
  @State private railWidth: number=360;
  private icon(index: number): Resource {
    return index===0?$r('app.media.ui_home'):index===1?$r('app.media.ui_calendar'):index===2?$r('app.media.ui_fun'):$r('app.media.ui_settings');
  }
  build() {
    Stack({alignContent:Alignment.Start}) {
      Row().width(this.railWidth/4-24).height(48).borderRadius(16)
        .backgroundColor(themeSurface(this.palette,this.dark).soft)
        .translate({x:12+Math.max(0,Math.min(3,this.progress))*this.railWidth/4}).hitTestBehavior(HitTestMode.None)
      Row() {
        ForEach(['事项','工具箱','趣味','设置'],(label: string,index: number)=>{
          Column({space:4}) {
            Image(this.icon(index)).width(21).height(21).draggable(false)
              .colorFilter(iconTint(this.selected===index?themeSurface(this.palette,this.dark).accent:themeSurface(this.palette,this.dark).muted))
            Text(label).fontSize(11).fontWeight(this.selected===index?FontWeight.Medium:FontWeight.Normal)
              .fontColor(this.selected===index?themeSurface(this.palette,this.dark).accent:themeSurface(this.palette,this.dark).muted)
          }.layoutWeight(1).height(48).justifyContent(FlexAlign.Center).borderRadius(16)
            .onClick(()=>{if(!this.disabled){this.onSelect(index);}}).id('tab-'+index).accessibilityText(label)
        })
      }.width('100%')
    }.width('100%').height(66).padding({top:8,bottom:10})
      .backgroundEffect({radius:this.clearGlass?0:10,saturation:1.05,
        color:(this.clearGlass?'#FF':'#E8')+themeSurface(this.palette,this.dark).paper.slice(1)})
      .border({width:{top:0.5},color:themeSurface(this.palette,this.dark).line})
      .onAreaChange((_before:Area,after:Area)=>{this.railWidth=Number(after.width);})
  }
}
