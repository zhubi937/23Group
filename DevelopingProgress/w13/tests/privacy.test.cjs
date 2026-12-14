const fs=require('node:fs'),path=require('node:path'),Module=require('node:module'),assert=require('node:assert/strict');
const ts=require(path.join(process.env.DEVECO_HOME,'tools/hvigor/hvigor/node_modules/typescript'));
for(const ext of ['.ts','.ets'])require.extensions[ext]=(m,f)=>m._compile(ts.transpileModule(fs.readFileSync(f,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText,f);
const {resetLocalData}=require('../entry/src/main/ets/domain/PrivacyReset.ts');
const {campusResourceAllowed}=require('../entry/src/main/ets/domain/CampusNetwork.ts');
let deleted=[],permission=true,failDelete=false,agentCode=0,cancelled=0;
const mine={name:'com.jietuchengshi.app.reminders',type:0};
const calendars=[mine,{name:'personal',type:0},{name:mine.name,type:1},{name:'com.other.app.reminders',type:0}].map(a=>({getAccount:()=>a}));
const original=Module._load;
Module._load=function(id,parent,isMain){
 if(id==='@kit.BackgroundTasksKit')return {reminderAgentManager:{cancelAllReminders:async()=>{cancelled++;if(agentCode)throw {code:agentCode}}}};
 if(id==='@kit.NotificationKit')return {notificationManager:{cancelAll:async()=>{}}};
 if(id==='@kit.AbilityKit')return {abilityAccessCtrl:{GrantStatus:{PERMISSION_GRANTED:0},createAtManager:()=>({checkAccessToken:async()=>permission?0:-1,requestPermissionsFromUser:async()=>({authResults:[permission?0:-1,permission?0:-1]})})},bundleManager:{BundleFlag:{GET_BUNDLE_INFO_DEFAULT:1,GET_BUNDLE_INFO_WITH_APPLICATION:2},getBundleInfoForSelf:async()=>({name:'com.jietuchengshi.app',appInfo:{accessTokenId:1}})}};
 if(id==='@kit.CalendarKit')return {calendarManager:{CalendarType:{LOCAL:0},getCalendarManager:()=>({getAllCalendars:async()=>calendars,deleteCalendar:async(c)=>{if(failDelete)throw Error('calendar unavailable');deleted.push(c.getAccount())}})}};
 return original.call(this,id,parent,isMain);
};
const {Reminders}=require('../entry/src/main/ets/platform/Reminders.ets');Module._load=original;
(async()=>{
 for(let fail=-1;fail<4;fail++){
  const calls=[];const names=['stopWork','clearReminders','clearWeb','clearApplication'];const services={};
  names.forEach((name,i)=>services[name]=async()=>{calls.push(name);if(i===fail)throw Error('injected');});
  if(fail<0)await resetLocalData(services);else await assert.rejects(resetLocalData(services),/injected/);
  assert.deepEqual(calls,names.slice(0,fail<0?4:fail+1));
 }
 console.log('PASS reset sequencing and prerequisite failures preserve retry data');
 const r=new Reminders();r.setContext({});await r.clearForReset(true);assert.deepEqual(deleted,[mine]);
 console.log('PASS removes only matching bundle LOCAL calendar, preserves personal and other apps');
 permission=false;cancelled=0;await assert.rejects(r.clearForReset(true),/日历/);assert.equal(cancelled,0);
 permission=true;failDelete=true;await assert.rejects(r.clearForReset(true),/calendar unavailable/);failDelete=false;
 agentCode=201;await assert.rejects(r.clearForReset(false));agentCode=1700002;await r.clearForReset(false);agentCode=0;
 console.log('PASS denied permission and cleanup errors stop reset; unsupported agent fallback accepted');
 for(const u of ['https://lms.xjtu.edu.cn/a','https://jwxt.xjtu.edu.cn/a','https://org.xjtu.edu.cn:443/a'])assert(campusResourceAllowed(u,true));
 for(const u of ['http://lms.xjtu.edu.cn/','https://xjtu.edu.cn.evil.test/a','https://xjtu.edu.cn@evil.test/a','https://www.googletagmanager.com/a','https://other.test/a','file:///data/secret']){assert(!campusResourceAllowed(u,false));assert(!campusResourceAllowed(u,true));}
 for(const u of ['data:image/png,a','blob:https://lms.xjtu.edu.cn/test','about:blank']){assert(campusResourceAllowed(u,false));assert(!campusResourceAllowed(u,true));}
 console.log('PASS school-only network boundaries, tracker and spoof-host blocking, local subresources');
})().catch(e=>{console.error(e);process.exitCode=1});
