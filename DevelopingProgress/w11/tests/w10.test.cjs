const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const ts = require(path.join(process.env.DEVECO_HOME, 'tools/hvigor/hvigor/node_modules/typescript'));
require.extensions['.ts'] = (module, file) => module._compile(ts.transpileModule(fs.readFileSync(file, 'utf8'), {
  compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
}).outputText, file);
const campus = require('../entry/src/main/ets/domain/Campus.ts');
const scripts = require('../entry/src/main/ets/domain/CampusScripts.ts');
let checks = 0;
function test(name, run) { run(); checks++; console.log('PASS ' + name); }
function snapshot(rows = []) {
  return {url:'https://jwxt.xjtu.edu.cn/jwapp/ourschedule',title:'个人课表',
    text:'学号\n2026000001\n姓名\n测试同学\n班级\n测试班\n性别\n女\n个人信息 退出',
    tables:[{rows}],passwordForm:false,truncated:false};
}
test('ArkWeb 单层和双层字符串返回都能还原当前页快照', () => {
  const value=snapshot();
  assert.deepEqual(campus.decodeCampusSnapshot(JSON.stringify(value)),value);
  assert.deepEqual(campus.decodeCampusSnapshot(JSON.stringify(JSON.stringify(value))),value);
});
test('账号资料支持标签与内容分行，密码页和认证域不会作为资料读取', () => {
  const result = campus.readCampusSnapshot(snapshot());
  assert.equal(result.page.studentId, '2026000001');
  assert.equal(result.page.name, '测试同学');
  assert.equal(result.className, '测试班');
  assert.equal(result.gender, '女');
  assert(result.page.authenticated);
  assert.throws(() => campus.readCampusSnapshot({...snapshot(), passwordForm:true}));
  for (const url of ['https://org.xjtu.edu.cn/openplatform/basicinformation.html',
    'https://identity12.xjtu.edu.cn/', 'https://jwxt.xjtu.edu.cn.evil.test/',
    'https://jwxt.xjtu.edu.cn@evil.test/', 'http://jwxt.xjtu.edu.cn/']) {
    assert.throws(() => campus.readCampusSnapshot({...snapshot(),url}));
  }
});
test('思源学堂个人设置使用人员编号和系级标签时可识别账号资料', () => {
  const value=snapshot();
  value.text='个人设置\n基本信息\n姓名\n测试同学\n平台角色\n学生\n人员编号\n2026000001\n系级\n示例学院2026测试班';
  const result=campus.readCampusSnapshot(value);
  assert.equal(result.page.studentId,'2026000001');
  assert.equal(result.page.name,'测试同学');
  assert(result.page.authenticated);
  assert.equal(result.className,'示例学院2026测试班');
});
test('学堂作业整理限定作业说明，导航和附件信息不会生成额外日程', () => {
  const text='我的主页\n成绩\n活动时间 2026.11.01 01:00 - 2026.12.25 23:59\n作业说明\n\n《算法课程》实验报告\n\n请完成实验。\n提交截止日期：2026.12.25 晚23:59。\n附件名\n报告模板.docx';
  const result=campus.campusTaskText(text);
  assert(result.startsWith('《算法课程》实验报告'));
  assert(result.includes('2026.12.25 晚23:59'));
  assert(!result.includes('我的主页'));
  assert(!result.includes('报告模板.docx'));
  assert(!result.includes('\n\n'));
  assert.equal(campus.campusTaskHeading(text),'《算法课程》实验报告');
  assert.equal(campus.campusTaskHeading('作业说明\n1、请提交报告'), '');
});
const headers=['课程名称','日期','上课时间','教室','教师'];
const row=['测试课程','2026年12月1日','08:00–09:50','示例楼101','测试教师'];
test('课表按表头识别、具体日期校验，重复行合并并保留已有课程', () => {
  const result=campus.readCampusSnapshot(snapshot([headers,row,row]));
  assert.equal(result.courses.length,1);
  assert.equal(result.courses[0].date,'2026-12-01');
  assert.equal(result.courses[0].start,'08:00');
  assert.equal(result.courses[0].end,'09:50');
  const existing=[{id:'old',name:'旧课',date:'2026-11-30',start:'10:00',end:'11:00',location:'A'}];
  const once=campus.mergeCampusCourses(existing,result.courses);
  assert.equal(once.length,2);
  assert.equal(campus.mergeCampusCourses(once,result.courses).length,2);
  assert.equal(existing.length,1);
});
test('结束时间独立列、日期在时间列均支持，无效日期和反向时间保留提示', () => {
  const result=campus.readCampusSnapshot(snapshot([
    ['课程名','开始时间','结束时间'],['测试A','2028-02-29 10:00','11:00'],
    ['测试B','2027-02-29 10:00','11:00'],['测试C','2028-03-01 24:00','25:00'],
    ['测试D','2028-03-01 12:00','11:00']
  ]));
  assert.equal(result.courses.length,1);
  assert.equal(result.courses[0].date,'2028-02-29');
  assert(result.warnings.some(w=>w.includes('3 行')));
});
test('周次课表保留明确提示，空表和截断正文可处理', () => {
  const data=snapshot([['星期','周一','周二'],['第一节','示例课','']]);
  data.text='周次 1-16，星期一 第一节';
  data.truncated=true;
  const result=campus.readCampusSnapshot(data);
  assert.equal(result.courses.length,0);
  assert.equal(result.warnings.length,2);
});
test('读取脚本在密码可见时提前返回，完全不读取正文或输入框值', () => {
  const body={}; Object.defineProperty(body,'innerText',{get(){throw Error('sensitive body read');}});
  const document={title:'登录',body,querySelectorAll(selector){
    if(selector==='input[type=password]')return[{getClientRects:()=>[{}]}];
    return[];
  }};
  const result=JSON.parse(vm.runInNewContext(scripts.CAMPUS_CAPTURE_SCRIPT,{
    location:{href:'https://jwxt.xjtu.edu.cn/login',hostname:'jwxt.xjtu.edu.cn',protocol:'https:',pathname:'/login'},document
  }));
  assert.equal(result.passwordForm,true);assert.equal(result.text,'');
});
test('读取脚本只读取正文和同源表格，跨源 frame 忽略且不读取值属性', () => {
  const frame={};Object.defineProperty(frame,'contentDocument',{get(){throw Error('cross origin');}});
  const document={title:'课表',body:{innerText:'测试课表'},querySelectorAll(selector){
    if(selector==='iframe')return[frame];
    if(selector==='table')return[{rows:[{cells:[{innerText:'日期'},{innerText:'课程'}]}]}];
    return[];
  }};
  const result=JSON.parse(vm.runInNewContext(scripts.CAMPUS_CAPTURE_SCRIPT,{
    location:{href:'https://jwxt.xjtu.edu.cn/course',hostname:'jwxt.xjtu.edu.cn',protocol:'https:',pathname:'/course'},document
  }));
  assert.equal(result.text,'测试课表');assert.equal(result.tables.length,1);
});
function layoutEnvironment(width) {
  const nodes=[]; let disconnected=0;
  const meta={content:'width=1200',getAttribute(){return this.content;},setAttribute(k,v){this.content=v;},removeAttribute(){this.content=null;}};
  const form={parentElement:null,inline:'width:1100px',style:{values:{},setProperty(k,v){this.values[k]=v;}},
    getBoundingClientRect:()=>({width:1100}),getAttribute(){return this.inline;},setAttribute(k,v){this.inline=v;this.style.values={};},removeAttribute(){this.inline=null;}};
  const body={};form.parentElement=body;
  const document={head:{appendChild(n){nodes.push(n);}},body,documentElement:{clientWidth:width},removeEventListener(){},
    querySelector:()=>meta,querySelectorAll:()=>[form],createElement(){return{remove(){nodes.splice(nodes.indexOf(this),1);}};}};
  const window={addEventListener(){},removeEventListener(){}};
  const context={document,window,location:{protocol:'https:',hostname:'jwxt.xjtu.edu.cn'},
    MutationObserver:class{observe(){}disconnect(){disconnected++;}},setTimeout,clearTimeout};
  return{context,meta,form,nodes,disconnected:()=>disconnected};
}
test('320/390/600px 视口修正固定宽登录表单，并允许恢复原始布局', () => {
  for(const width of [320,390,600]){
    const env=layoutEnvironment(width);
    vm.runInNewContext(scripts.campusLayoutScript(true),env.context);
    assert.equal(env.meta.content,'width=device-width,initial-scale=1,viewport-fit=cover');
    assert.equal(env.form.style.values['max-width'],'100%');
    assert.equal(env.nodes.length,1);
    vm.runInNewContext(scripts.campusLayoutScript(false),env.context);
    assert.equal(env.meta.content,'width=1200');assert.equal(env.form.inline,'width:1100px');
    assert.equal(env.nodes.length,0);assert.equal(env.disconnected(),1);
  }
});
test('重复适配先恢复旧监听，大屏保持表单尺寸，禁用适配可还原', () => {
  const env=layoutEnvironment(1100);
  vm.runInNewContext(scripts.campusLayoutScript(true),env.context);
  assert.equal(Object.keys(env.form.style.values).length,0);
  vm.runInNewContext(scripts.campusLayoutScript(true),env.context);
  assert.equal(env.nodes.length,1);
  assert.equal(env.disconnected(),1);
  vm.runInNewContext(scripts.campusLayoutScript(false),env.context);
  assert.equal(env.nodes.length,0);
});
console.log(checks+' W10 tests passed');
