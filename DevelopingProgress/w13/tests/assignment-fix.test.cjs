const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),vm=require('node:vm');
const ts=require(path.join(process.env.DEVECO_HOME,'tools/hvigor/hvigor/node_modules/typescript'));
require.extensions['.ts']=(m,f)=>m._compile(ts.transpileModule(fs.readFileSync(f,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText,f);
const A=require('../entry/src/main/ets/domain/Agenda.ts'),F=require('../entry/src/main/ets/domain/AssignmentFields.ts'),N=require('../entry/src/main/ets/domain/Neural.ts'),M=require('../entry/src/main/ets/domain/Models.ts'),Api=require('../entry/src/main/ets/domain/CampusApiScript.ts');
const C=require('../entry/src/main/ets/domain/CampusSync.ts');
let count=0;const now=new Date('2026-12-02T10:00:00').getTime();
function test(n,fn){fn();count++;console.log('PASS '+n);}
test('未提交作业跨日持续可见，包括逾期与无日期，提交后归档而非只在截止日显示',()=>{const t=Object.assign(new M.TaskRecord(),{type:'作业',title:'报告',deadline:'2026-11-15 23:59'});for(const day of ['2026-11-01','2026-12-02','2027-01-01'])assert(A.tasksForDay([t],day).includes(t));t.deadline='';assert(A.tasksForDay([t],'2026-12-02').includes(t));t.status='已完成';assert(!A.tasksForDay([t],'2026-12-02').length);assert(!A.tasksForDay([t],'2026-12-02','','全部',true).length);t.status='已取消';assert(!A.tasksForDay([t],'2026-12-02').length);});
test('元数据同一行、多行与提交窗口分角色提取，正文保留换行',()=>{const t=Object.assign(new M.TaskRecord(),{type:'作业'});const f=F.assignmentFields(t,'发布日期：2026/11/01 开始日期：2026.11.02 提交截止日期：2026年12月3日 23:59\n作业内容：完成设计说明\n1、提交源码\n2、附运行截图',now);assert.equal(f.publishedAt,'2026-11-01');assert.equal(f.startDate,'2026-11-02');assert.equal(f.deadline,'2026-12-03 23:59');assert.equal(f.notes,'完成设计说明\n1、提交源码\n2、附运行截图');const r=F.assignmentFields(t,'活动时间：2026.09.26 01:00 - 2026.11.15 23:59',now);assert.equal(r.startDate,'2026-09-26');assert.equal(r.deadline,'2026-11-15 23:59');});
test('原文缺发布日期不伪造，明确相对日期可解释，纯日期截止不编造时刻',()=>{const t=Object.assign(new M.TaskRecord(),{type:'作业'});const f=F.assignmentFields(t,'作业要求：阅读文章\n最晚须在明天交齐材料',now);assert.equal(f.publishedAt,'');assert.equal(f.deadline,'2026-12-03');assert.equal(F.assignmentFields(t,'地点：2026教学楼',now).publishedAt,'');});
test('训练模型与ArkTS推理概率一致，生产模型确实加载新五角色权重',()=>{const model=JSON.parse(fs.readFileSync(path.join(__dirname,'../entry/src/main/resources/rawfile/ml/assignment_roles.json'))),vectors=JSON.parse(fs.readFileSync(path.join(__dirname,'../ml/assignment-parity.json')));assert.equal(model.labels.length,5);for(const v of vectors){const p=N.infer(model,v.text);v.probabilities.forEach((x,i)=>assert(Math.abs(x-p.probabilities[i])<0.0001));}});
test('已有本地作业补齐空字段，保留人工内容；校方确认提交后归档，撤回恢复，未知状态不隐藏',()=>{
 const t=Object.assign(new M.TaskRecord(),{type:'作业',notes:'手工说明'}),a=Object.assign(new C.CampusAssignment(),{startDate:'2026-10-31',deadline:'2026-12-25 23:59',description:'校方正文',submissionKnown:true,submitted:true});
 let n=C.reconcileCampusAssignment(t,a);assert.equal(n.startDate,a.startDate);assert.equal(n.notes,'手工说明');assert.equal(n.status,'已完成');assert.equal(n.submissionState,'school-submitted');assert.equal(t.status,'待办');
 a.submitted=false;n=C.reconcileCampusAssignment(n,a);assert.equal(n.status,'待办');n.status='已完成';n.submissionState='local-submitted';assert.equal(C.reconcileCampusAssignment(n,a).status,'已完成');
 a.submissionKnown=false;a.submitted=true;t.startDate='2026-10-20';n=C.reconcileCampusAssignment(t,a);assert.equal(n.status,'待办');assert.equal(n.startDate,'2026-10-20');
});
async function main(){
 let calls=[];const responses={
 '/api/todos':{todos:[{activity:{id:'a',title:'实验报告',end_time:'2026-12-03T23:59:00+08:00'}}]},
 '/api/my-courses':{courses:[{id:'c',name:'示例课程'}]},
 '/api/courses/c/activities':{activities:[{id:'a',title:'实验报告',type:'homework',start_time:'2026-11-02',submit_by_group:false,data:{description:'列表正文'}},{id:'old',title:'逾期作业',type:'homework',start_time:'2026-10-02',submit_by_group:false,data:{description:'逾期正文'}}]},
 '/api/activities/a':{id:'a',title:'实验报告',publish_time:'2026-11-01',start_time:'2026-11-02',end_time:'2026-12-03 23:59',body:{description:'<p>提交报告</p><p>附源码</p>'},submit_by_group:false},
 '/api/activities/old':{id:'old',title:'逾期作业',type:'homework',end_time:'2026-11-01 23:59',submit_by_group:false},
 '/api/activities/a/students/me/submission_list':{list:[{id:'s',status:'draft',created_at:'2026-12-01'}]},
 '/api/activities/old/students/me/submission_list':{list:[]}};
 const sandbox={window:{globalData:{user:{id:'me'}}},location:{origin:'https://lms.xjtu.edu.cn',hostname:'lms.xjtu.edu.cn'},document:{body:{innerText:'学号：2026000001 姓名：测试同学'},querySelectorAll:()=>[]},URL,URLSearchParams,AbortController,Date,setTimeout,clearTimeout,fetch:async(url,options)=>{const p=new URL(url).pathname;calls.push({p,options});const obj=responses[p];return {ok:!!obj,status:obj?200:404,url,text:async()=>JSON.stringify(obj||{})};}};
 vm.runInNewContext(Api.campusApiScript('lms',5,''),sandbox);for(let i=0;i<150&&sandbox.window.__jtCampus11.pending;i++)await new Promise(r=>setTimeout(r,10));const result=sandbox.window.__jtCampus11.result;assert(result&&!result.error,result&&result.error);assert.equal(result.assignments.length,2);const a=result.assignments.find(a=>a.id==='lms:a');assert.equal(a.publishedAt,'2026-11-01');assert.equal(a.startDate,'2026-11-02');assert.equal(a.description,'提交报告\n附源码');assert.equal(a.submitted,false);assert.equal(a.submissionKnown,true);assert.equal(result.assignments.find(a=>a.id==='lms:old').startDate,'2026-10-02');assert(calls.some(c=>c.p==='/api/activities/old/students/me/submission_list'));assert(calls.every(c=>c.options.credentials==='same-origin'));count++;console.log('PASS 待办摘要之外读取课程及作业详情，保留逾期作业，草稿不当作已提交');console.log('Assignment fix '+count+' checks passed');
}
main().catch(e=>{console.error(e);process.exitCode=1});
