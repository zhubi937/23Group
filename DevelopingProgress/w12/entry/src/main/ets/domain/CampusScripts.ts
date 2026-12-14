// Selectors are from the signed-in XJTU LMS page observed during W10 acceptance.
export const LMS_MOBILE_CSS: string = `
@media(max-width:700px){
  .header{height:auto!important;min-height:50px;position:relative!important;z-index:100}
  .header .layout-row.default-layout{width:100%!important;max-width:none!important;min-width:0!important;margin:0!important;height:auto!important;display:flex!important;flex-wrap:wrap;align-items:center;gap:4px;box-sizing:border-box;padding:8px 12px}
  .header .layout-row.default-layout>a{display:block;max-width:120px;flex-shrink:1}
  .header .layout-row.default-layout>a img{width:100%!important;height:auto!important}
  .header .layout-row.default-layout>li{height:36px!important;line-height:36px!important;flex:0 0 auto}
  .header ul.layout-menu{display:flex!important;flex-wrap:wrap;align-items:center;gap:4px;width:100%!important;height:auto!important;float:none!important;margin:0!important;padding:0!important}
  .header ul.layout-menu>li{height:36px!important;line-height:36px!important;float:none!important;flex:0 0 auto}
  .header .current-user-name{height:36px!important;line-height:36px!important}
  .header .dropdown-list{max-width:calc(100vw - 24px);right:0;left:auto}
  .main-content{width:100%!important;min-width:0!important;max-width:100%!important;margin:0!important;padding:0!important;display:block!important;box-sizing:border-box!important}
  #vue-app{width:100%!important;height:auto!important;min-width:0!important;overflow:visible!important}
  #vue-app>.flex.w-full.h-full{flex-direction:column!important;height:auto!important;width:100%!important}
  aside.new-user-index-sidebar{width:100%!important;height:auto!important;min-height:0!important;flex-direction:row!important;align-items:center;overflow-x:auto;flex-shrink:0;padding:8px!important;gap:12px;box-sizing:border-box}
  aside.new-user-index-sidebar>a{flex:0 0 auto;min-width:72px;height:auto!important;margin:0!important;padding:6px!important}
  aside.new-user-index-sidebar .icon-wrapper{width:24px!important;height:24px!important;font-size:20px!important}
  aside.new-user-index-sidebar ul.top-level{width:auto!important;height:auto!important;display:flex!important;flex-direction:row!important;gap:8px;margin:0!important;padding:0!important}
  aside.new-user-index-sidebar ul.top-level>li{width:auto!important;height:auto!important;min-height:0!important;margin:0!important;flex:0 0 auto}
  aside.new-user-index-sidebar ul.top-level a{width:auto!important;height:auto!important;min-height:0!important;display:flex!important;align-items:center;flex-direction:row!important;gap:6px;padding:8px!important}
  main.isStudent{width:100%!important;min-width:0!important;height:auto!important;overflow:visible!important;padding:12px!important;box-sizing:border-box}
  main.isStudent>section{display:flex!important;flex-direction:column!important;width:100%!important;gap:12px}
  main.isStudent .section1{flex-direction:column!important;width:100%!important;height:auto!important;gap:12px}
  .section1-left,.section1-right,.semester-courses{width:100%!important;min-width:0!important;flex:0 0 auto!important;box-sizing:border-box}
  .section-header,.semester-courses-header{width:100%!important;height:auto!important;flex-wrap:wrap!important;gap:8px}
  .semester-courses-header .actions{width:100%!important;flex-wrap:wrap!important;gap:8px}
  .todo-list-container,.todo-item{width:100%!important;min-width:0!important;box-sizing:border-box}
  .todo-item{height:auto!important;flex-wrap:wrap!important;gap:10px}
  .todo-item>div{min-width:0;max-width:100%;overflow-wrap:anywhere}
  .todo-course,.todo-datetime{flex-wrap:wrap;white-space:normal!important}
  .todo-content{flex:1 1 170px!important;min-width:0!important}
  .todo-info{flex-direction:column!important;align-items:flex-start!important;gap:6px}
  .todo-datetime{width:auto!important;flex:0 0 auto!important}
  .todo-title,.todo-title .ivu-tooltip,.todo-title .ivu-tooltip-rel{white-space:normal!important;overflow:visible!important;height:auto!important;max-width:100%}
  .section1-right .box{width:100%!important;box-sizing:border-box}
  .course-filters{overflow-x:auto}
  .user-index.row{display:flex!important;flex-direction:column!important;width:100%!important;margin:0!important}
  .user-index>.menu-side,.user-index>.right-side{width:100%!important;min-width:0!important;max-width:100%!important;margin:0!important;float:none!important;height:auto!important;box-sizing:border-box}
  .user-menu .user-info{display:flex;align-items:center;gap:8px;height:auto!important;padding:8px;box-sizing:border-box}
  .user-menu .user-avatar,.user-menu .user-avatar img{width:40px!important;height:40px!important}
  .user-menu .menu{display:flex!important;overflow-x:auto;gap:12px;height:auto!important;padding:8px!important;white-space:nowrap}
  .user-menu .menu .group{display:flex!important;align-items:center;gap:8px;width:auto!important;height:auto!important;flex:0 0 auto}
  .user-menu .menu ul{display:flex!important;gap:8px;padding:0!important;margin:0!important}
  .user-menu .menu li{flex:0 0 auto}
  .user-menu .menu a{height:auto!important;line-height:32px!important;padding:4px 8px!important}
  .user-settings{width:100%!important;min-width:0!important;box-sizing:border-box}
  .user-settings .row{display:flex!important;flex-wrap:wrap;width:100%!important;box-sizing:border-box;padding:12px!important;gap:12px;height:auto!important}
  .user-settings .title{width:80px!important;float:none!important;flex:0 0 80px!important;height:auto!important;white-space:normal}
  .user-settings .value{width:auto!important;min-width:150px!important;float:none!important;flex:1!important;height:auto!important}
}
`;

export const JW_MOBILE_CSS: string = `
@media(max-width:700px){
  #root,[class*="rootWrapper___"],[class*="pageRoot___"]{width:100%!important;min-width:0!important;height:auto!important;min-height:100%;overflow:visible!important;box-sizing:border-box}
  [class*="navBarRoot___"],[class*="navBarFirstLine___"]{width:100%!important;height:auto!important;min-height:0!important;flex-wrap:wrap!important;gap:8px;padding:8px!important;box-sizing:border-box}
  [class*="rightContainer___"]{width:100%!important;min-width:0!important;height:auto!important;flex-wrap:wrap!important;gap:8px;margin:0!important}
  [class*="searchContainer___"]{width:100%!important;min-width:0!important}
  [class*="regionContainer___"],[class*="menuItemContainer___"],[class*="dateText___"]{height:auto!important;min-height:32px;flex:0 0 auto}
  [class*="tabPagesRoot___"],[class*="tabPanelRoot___"]{width:100%!important;min-width:0!important;height:auto!important;overflow:visible!important;display:block!important}
  [class*="tabNavRoot___"]{position:relative!important;top:auto!important;left:auto!important;width:100%!important;min-width:0!important;overflow-x:auto!important}
  [class*="tabWrapper___"]{width:auto!important;min-width:0!important;flex:1}
  [class*="indexContainer___"]{width:100%!important;min-width:0!important;height:auto!important;padding:12px!important;box-sizing:border-box}
  [data-jt-campus-grid]{display:flex!important;flex-direction:column!important;width:100%!important;min-width:0!important;height:auto!important;gap:12px}
  [data-jt-campus-grid]>div,[class*="indexContainer___"] [class^="container___"]{width:100%!important;min-width:0!important;max-width:100%!important;height:auto!important;box-sizing:border-box;flex-shrink:0!important;flex-direction:column!important}
  [class*="sideMenuRoot___"],[class*="menuContainer___"]{width:100%!important;height:auto!important;min-width:0!important;display:flex!important;flex-wrap:wrap!important;gap:6px;box-sizing:border-box}
  [class*="menuWrapper___"],[class*="menu___"]{width:auto!important;min-width:0!important;flex:0 0 auto}
  [class*="rightPart___"],[class*="leftPart___"]{width:100%!important;min-width:0!important;height:auto!important;box-sizing:border-box}
  [class*="tabContainer___"],[class*="titlePanel___"]{width:100%!important;min-width:0!important;height:auto!important;flex-wrap:wrap!important;gap:8px;box-sizing:border-box}
  [class*="tabContentContainer___"],[class*="bulletinModuleRoot___"],[class*="contentPanel___"],[class*="cardWrapper___"]{width:100%!important;min-width:0!important;box-sizing:border-box}
  [class*="appsContainer___"]{display:grid!important;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px;width:100%!important}
  [class*="appItem___"]{width:100%!important;min-width:0!important}
  [class*="appItem___"] [class*="name___"],.ant-empty{width:100%!important;max-width:100%!important}
  [class*="appItem___"] [class*="ellipsis"]{width:100%!important;max-width:100%!important;white-space:normal!important;overflow-wrap:anywhere}
}
`;

// Runs inside the campus Web component. It only adjusts presentation.
export function campusLayoutScript(mobile: boolean): string {
  return `(() => {
    if (location.protocol !== 'https:' || !/(^|\\.)xjtu\\.edu\\.cn$/i.test(location.hostname)) return;
    if (window.__jtCampusLayout) window.__jtCampusLayout.stop();
    const oldMeta = document.querySelector('meta[name="viewport"]');
    const oldContent = oldMeta ? oldMeta.getAttribute('content') : null;
    const changes = [];
    const grids = [];
    let meta = oldMeta;
    let style = null;
    let timer = 0;
    let observer = null;
    function restore() {
      clearTimeout(timer);
      if (observer) observer.disconnect();
      window.removeEventListener('resize', schedule);
      document.removeEventListener('DOMContentLoaded', start);
      changes.forEach(x => x.value === null ? x.node.removeAttribute('style') : x.node.setAttribute('style', x.value));
      grids.forEach(x => x.value === null ? x.node.removeAttribute('data-jt-campus-grid') : x.node.setAttribute('data-jt-campus-grid', x.value));
      if (style) style.remove();
      if (meta) {
        if (!oldMeta) meta.remove();
        else if (oldContent === null) meta.removeAttribute('content');
        else meta.setAttribute('content', oldContent);
      }
    }
    window.__jtCampusLayout = { stop: restore, refresh: ${mobile} ? schedule : () => {} };
    if (!${mobile}) return;
    function adapt() {
      if (!document.head || !document.body) return;
      if (!meta) { meta = document.createElement('meta'); meta.name = 'viewport'; document.head.appendChild(meta); }
      if (meta.getAttribute('content') !== 'width=device-width,initial-scale=1,viewport-fit=cover') {
        meta.setAttribute('content', 'width=device-width,initial-scale=1,viewport-fit=cover');
      }
      if (!style) {
        style = document.createElement('style');
        style.id = 'jt-campus-mobile';
        style.textContent = '@media(max-width:700px){html,body{min-width:0!important;width:100%!important;margin:0!important;box-sizing:border-box!important}img,video,canvas{max-width:100%;height:auto}input:not([type=checkbox]):not([type=radio]),select,textarea{max-width:100%!important;box-sizing:border-box!important;font-size:16px!important}form{max-width:100%!important;min-width:0!important;box-sizing:border-box!important}p{overflow-wrap:anywhere}table{display:block;max-width:100%;overflow-x:auto;-webkit-overflow-scrolling:touch}iframe{max-width:100%!important}}';
        if (location.hostname.toLowerCase() === 'lms.xjtu.edu.cn') style.textContent += ${JSON.stringify(LMS_MOBILE_CSS)};
        if (location.hostname.toLowerCase() === 'jwxt.xjtu.edu.cn') style.textContent += ${JSON.stringify(JW_MOBILE_CSS)};
        document.head.appendChild(style);
      }
      const width = document.documentElement.clientWidth;
      if (width > 700) {
        changes.forEach(x => x.value === null ? x.node.removeAttribute('style') : x.node.setAttribute('style', x.value));
        changes.length = 0;
        return;
      }
      if (location.hostname.toLowerCase() === 'jwxt.xjtu.edu.cn') {
        const menu = document.querySelector('[class*="sideMenuRoot___"]');
        const grid = menu && menu.parentElement && menu.parentElement.parentElement;
        if (grid && grid !== document.body) {
          if (!grids.some(x => x.node === grid)) {
            grids.push({node:grid,value:grid.getAttribute('data-jt-campus-grid')});
            grid.setAttribute('data-jt-campus-grid', '');
          }
        }
      }
      // Only constrain oversized form ancestors. Wide course grids remain scrollable.
      Array.from(document.querySelectorAll('form,input[type=password]')).forEach(form => {
        let node = form;
        for (let depth = 0; node && node !== document.body && depth < 8; depth++, node = node.parentElement) {
          if (node.getBoundingClientRect().width <= width) continue;
          if (!changes.some(x => x.node === node)) changes.push({ node, value: node.getAttribute('style') });
          node.style.setProperty('width', '100%', 'important');
          node.style.setProperty('min-width', '0', 'important');
          node.style.setProperty('max-width', '100%', 'important');
          node.style.setProperty('box-sizing', 'border-box', 'important');
          node.style.setProperty('margin-left', '0', 'important');
          node.style.setProperty('margin-right', '0', 'important');
        }
      });
    }
    function schedule() { clearTimeout(timer); timer = setTimeout(adapt, 120); }
    function start() {
      adapt();
      observer = new MutationObserver(schedule);
      observer.observe(document.body, {childList:true,subtree:true});
    }
    if (document.body) start();
    else document.addEventListener('DOMContentLoaded', start, {once:true});
    window.addEventListener('resize', schedule);
  })()`;
}

export const CAMPUS_CAPTURE_SCRIPT: string = `(() => {
  const result = {url:location.href,title:document.title,text:'',tables:[],passwordForm:false,truncated:false};
  if (location.protocol !== 'https:' || !/(^|\\.)xjtu\\.edu\\.cn$/i.test(location.hostname)) throw Error('页面来源发生变化，请重试');
  const docs = [document];
  for (const frame of Array.from(document.querySelectorAll('iframe')).slice(0,12)) {
    try { if (frame.contentDocument && frame.contentWindow.location.origin === location.origin) docs.push(frame.contentDocument); } catch (_) {}
  }
  result.passwordForm = docs.some(doc => Array.from(doc.querySelectorAll('input[type=password]')).some(input => input.getClientRects().length > 0));
  if (result.passwordForm || /\\/(login|auth|oauth)(\\/|$)/i.test(location.pathname) || /^(identity[0-9]*|org)\\.xjtu\\.edu\\.cn$/i.test(location.hostname)) return JSON.stringify(result);
  const parts = docs.map(doc => doc.body ? doc.body.innerText : '');
  const text = parts.join('\\n');
  result.text = text.slice(0,100000);
  result.truncated = text.length > 100000;
  for (const doc of docs) for (const table of Array.from(doc.querySelectorAll('table')).slice(0,20)) {
    const rows = Array.from(table.rows).slice(0,401).map(row => Array.from(row.cells).slice(0,24).map(cell => cell.innerText.trim().slice(0,1000)));
    result.tables.push({rows});
  }
  return JSON.stringify(result);
})()`;
