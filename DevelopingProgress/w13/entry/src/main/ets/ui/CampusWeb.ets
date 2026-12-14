import { webview } from '@kit.ArkWeb';
import { campusResourceAllowed } from '../domain/CampusNetwork';
import { CAMPUS_JW, CAMPUS_LMS, CampusSnapshot, campusUrlAllowed, decodeCampusSnapshot } from '../domain/Campus';
import { campusLayoutScript, CAMPUS_CAPTURE_SCRIPT } from '../domain/CampusScripts';
import { ThemePalette, themeById, themeSurface } from './Appearance';

@Component
export struct CampusWeb {
  initialUrl: string = CAMPUS_JW;
  @Prop dark: boolean = false;
  @Prop palette: ThemePalette=themeById('cream-brown');
  onClose: () => void = () => {};
  onRead: (snapshot: CampusSnapshot) => void = () => {};
  onNavigate: (url: string) => void = () => {};
  @State mobile: boolean = true;
  @State progress: number = 0;
  @State ready: boolean = false;
  @State reading: boolean = false;
  @State error: string = '';
  @State site: string = '校园网站';
  private controller: webview.WebviewController = new webview.WebviewController();
  private revision: number = 0;

  private async adapt(): Promise<void> {
    try {
      if (campusUrlAllowed(this.controller.getUrl())) {
        await this.controller.runJavaScript(campusLayoutScript(this.mobile));
      }
    } catch (_) {
      this.error = '页面适配尚未完成，请刷新后重试';
    }
  }
  private navigate(url: string): void {
    this.ready = false;
    this.error = '';
    this.controller.loadUrl(url);
  }
  private async read(): Promise<void> {
    if (!this.ready || this.reading) { return; }
    this.reading = true;
    const revision = this.revision;
    let timeout: number = -1;
    try {
      if (!campusUrlAllowed(this.controller.getUrl())) { throw new Error('请打开校方正式页面'); }
      const expired = new Promise<string>((_resolve, reject) => {
        timeout = setTimeout(() => reject(new Error('网页读取超时，请刷新页面后重试')), 15000);
      });
      const raw = await Promise.race([this.controller.runJavaScript(CAMPUS_CAPTURE_SCRIPT), expired]);
      const snapshot = decodeCampusSnapshot(raw);
      if (revision !== this.revision || snapshot.url !== this.controller.getUrl()) {
        throw new Error('页面已跳转，请等待加载完成后重新读取');
      }
      if (snapshot.passwordForm) { throw new Error('请先完成登录，再打开个人信息、课表或作业页面'); }
      this.onRead(snapshot);
    } catch (e) {
      this.error = (e as Error).message || '读取失败，请稍后重试';
    } finally {
      clearTimeout(timeout);
      this.reading = false;
    }
  }
  @Builder
  action(label: string, run: () => void) {
    Button(label).fontSize(13).height(34).layoutWeight(1)
      .fontColor(themeSurface(this.palette,this.dark).ink)
      .backgroundColor(themeSurface(this.palette,this.dark).soft).onClick(run)
  }
  build() {
    Column({ space: 0 }) {
      Row({ space: 8 }) {
        Button('返回').fontSize(14).height(36).backgroundColor(Color.Transparent)
          .fontColor(themeSurface(this.palette,this.dark).ink).onClick(this.onClose);
        Text(this.site).fontSize(16).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1).fontColor(themeSurface(this.palette,this.dark).ink);
        Button(this.mobile ? '手机适配' : '原始网页').fontSize(12).height(34)
          .fontColor(themeSurface(this.palette,this.dark).ink).backgroundColor(themeSurface(this.palette,this.dark).soft)
          .onClick(() => { this.mobile = !this.mobile; this.adapt(); });
      }.width('100%').padding({ left: 8, right: 12, top: 6, bottom: 4 });
      Row({ space: 6 }) {
        this.action('教务', () => this.navigate(CAMPUS_JW));
        this.action('学堂', () => this.navigate(CAMPUS_LMS));
        this.action('后退', () => {
          if (this.controller.accessBackward()) { this.controller.backward(); }
          else { this.onClose(); }
        });
        this.action('刷新', () => { this.error = ''; this.controller.refresh(); });
      }.padding({ left: 12, right: 12, bottom: 6 }).width('100%');
      if (this.progress < 100) {
        Progress({ value: this.progress, total: 100, type: ProgressType.Linear }).width('100%').height(2).color(themeSurface(this.palette,this.dark).accent);
      }
      if (this.error) {
        Text(this.error).fontSize(12).fontColor(this.dark ? '#F1A991' : '#A23A29')
          .width('100%').padding(10);
      }
      Web({ src: this.initialUrl, controller: this.controller })
        .javaScriptAccess(true).domStorageAccess(true).fileAccess(false).mixedMode(MixedMode.None)
        .metaViewport(true).overviewModeAccess(true).zoomAccess(true)
        .javaScriptOnDocumentStart([{ script: campusLayoutScript(this.mobile), scriptRules: ['https://*.xjtu.edu.cn', 'https://xjtu.edu.cn'] }])
        .onPageBegin(() => {
          this.revision++;
          this.ready = false;
          this.error = '';
          this.progress = 0;
          this.onNavigate(this.controller.getUrl());
        })
        .onProgressChange(event => { if (event) { this.progress = event.newProgress; } })
        .onPageEnd(() => {
          this.progress = 100;
          this.ready = !this.error;
          const match = /^https:\/\/([^/?#]+)/i.exec(this.controller.getUrl());
          this.site = match ? match[1] : '校园网站';
          this.onNavigate(this.controller.getUrl());
          this.controller.runJavaScript('window.__jtCampusLayout ? window.__jtCampusLayout.refresh() : ' + campusLayoutScript(this.mobile)).catch(() => {});
        })
        .onLoadIntercept(event => {
          if (!event) { return false; }
          if (event.data.isMainFrame()) {
            const blocked = !campusUrlAllowed(event.data.getRequestUrl());
            if (blocked) { this.error = '此链接超出校园页面范围'; }
            return blocked;
          }
          return !campusResourceAllowed(event.data.getRequestUrl(),false);
        })
        .onErrorReceive(event => {
          if (event && event.request.isMainFrame()) {
            this.ready = false;
            this.error = '校园网页加载失败，请检查校园网或学校 VPN 后刷新';
          }
        })
        .onHttpErrorReceive(event => {
          if (event && event.request.isMainFrame() && event.response.getResponseCode() >= 400) {
            this.ready = false;
            this.error = '校方服务器返回异常，请稍后刷新';
          }
        })
        .onSslErrorEventReceive(event => {
          if (event) { event.handler.handleCancel(); }
          this.ready = false;
          this.error = '校园网站证书校验失败，请检查设备时间或联系学校';
        })
        .width('100%').layoutWeight(1);
      Button(this.reading ? '正在读取' : '读取当前页').width('94%').height(42)
        .backgroundColor(themeSurface(this.palette,this.dark).accent).fontColor(themeSurface(this.palette,this.dark).onAccent)
        .margin({ top: 6, bottom: 8 }).enabled(this.ready && !this.reading).onClick(() => this.read());
    }.width('100%').height('100%').backgroundColor(themeSurface(this.palette,this.dark).background)
  }
}
