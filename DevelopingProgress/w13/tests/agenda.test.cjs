const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require(path.join(process.env.DEVECO_HOME,'tools/hvigor/hvigor/node_modules/typescript'));
require.extensions['.ts']=(m,f)=>m._compile(ts.transpileModule(fs.readFileSync(f,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText,f);
const A=require('../entry/src/main/ets/domain/Agenda.ts'),{TaskRecord}=require('../entry/src/main/ets/domain/Models.ts');
function task(values){return Object.assign(new TaskRecord(),values);}
function test(name,fn){fn();console.log('PASS '+name);}
test('日历标记仍按截止日，未提交作业持续显示，会议按开始日期显示',()=>{
 const homework=task({type:'作业',date:'2026-11-29',deadline:'2026-12-01 23:59'});
 const meeting=task({type:'会议',date:'2026-11-29',deadline:'2026-12-01 23:59'});
 assert.equal(A.scheduleDay(homework),'2026-12-01');assert.equal(A.scheduleDay(meeting),'2026-11-29');
 assert.deepEqual(A.tasksForDay([homework,meeting],'2026-11-29'),[meeting,homework]);
 assert.deepEqual(A.tasksForDay([homework,meeting],'2026-12-02'),[homework]);
});
test('概览仅统计所选日期，已取消和已删除不计入待完成',()=>{
 const items=[task({date:'2026-11-29'}),task({date:'2026-11-29',status:'已完成'}),task({date:'2026-11-29',status:'已取消'}),task({date:'2026-11-29',status:'已删除'}),task({date:'2026-11-30'}),task({date:''})];
 assert.deepEqual({...A.agendaSummary(items,'2026-11-29')},{total:2,done:1,pending:1});
});
test('未填写日期和无效日期单独进入待定，不出现在任意一天',()=>{
 const items=[task({date:''}),task({date:'2026-02-30'}),task({date:'2026-11-29'})];
 assert.equal(A.tasksForDay(items,'2026-11-29').length,1);
 assert.equal(A.tasksForDay(items,'2026-11-29','','全部',true).length,2);
 assert.equal(A.agendaSummary(items,'2026-11-29',true).total,2);
});
test('分类和中文关键词可组合筛选，时间排序不修改源数组',()=>{
 const late=task({title:'提交实验报告',type:'作业',deadline:'2026-11-29 23:59'}),early=task({title:'实验讨论',type:'会议',date:'2026-11-29',startTime:'09:00'});
 const items=[late,early];assert.deepEqual(A.tasksForDay(items,'2026-11-29'),[early,late]);assert.equal(items[0],late);
 assert.deepEqual(A.tasksForDay(items,'2026-11-29',' 实验 ','作业'),[late]);
});
test('月历按周一开头，闰年二月和跨月留白完整',()=>{
 const leap=A.monthCells('2028-02');assert.equal(leap[1],'2028-02-01');assert.equal(leap.filter(Boolean).length,29);assert.equal(leap.length%7,0);
 assert.equal(A.monthCells('2026-11')[6],'2026-11-01');assert.equal(A.monthCells('2026-02').filter(Boolean).length,28);
});
test('跨年翻月与无效月份安全处理，不跳过二月',()=>{
 assert.equal(A.shiftMonth('2026-12',1),'2027-01');assert.equal(A.shiftMonth('2026-01',-1),'2025-12');
 assert.equal(A.shiftMonth('2027-01',1),'2027-02');assert.deepEqual(A.monthCells('2026-13'),[]);assert(!A.validDay('2026-02-29'));
});
