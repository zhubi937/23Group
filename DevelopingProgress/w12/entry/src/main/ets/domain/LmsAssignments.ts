// Independently implemented read-only adapter; requests are executed inside the authenticated school origin.
export const LMS_ASSIGNMENTS: string=String.raw`
async function readAssignments(){
 var began=Date.now(),issues=[],byId=new Map();
 function safe(v){return /^[A-Za-z0-9_-]{1,80}$/.test(txt(v))?txt(v):'';}
 function unpack(b){if(b&&(b.id||b.activity_id)&&(b.title||b.type||b.end_time)){return b;}return b&&b.activity||b&&b.data&&b.data.activity||b&&b.data||b||{};}
 function bodyText(v){if(v&&typeof v==='object'){return bodyText(get(v,['description','content','html','text','body']));}var s=txt(v);if(/^\s*[{[]/.test(s)){try{return bodyText(JSON.parse(s));}catch(_){}}return s.replace(/<script[\s\S]*?<\/script>/gi,'').replace(/<style[\s\S]*?<\/style>/gi,'').replace(/<\/?(?:p|div|li|br|h[1-6])[^>]*>/gi,'\n').replace(/<[^>]*>/g,'').replace(/&nbsp;/g,' ').replace(/&amp;/g,'&').replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&quot;/g,'"').replace(/\n\s*\n/g,'\n').trim();}
 function listOf(b,names){try{return rows(b,names).rows;}catch(_){return [];}}
 async function each(list,fn){var at=0;async function worker(){while(at<list.length){var item=list[at++];if(Date.now()-began>60000){issues.push('同步达到时限，未覆盖旧作业');return;}try{await fn(item);}catch(e){issues.push(clean(e.message));}}}await Promise.all([worker(),worker(),worker()]);}
 function remember(item,course){item=unpack(item);var id=safe(get(item,['id','activity_id','todo_id']));if(!id)return;var prior=byId.get(id)||{};byId.set(id,{item:Object.assign({},prior.item||{},item),course:course||prior.course||{}});}
 try{var todos=listOf(await request('/api/todos'),['todos','todo_list','todo_items','results','activities']);for(var r of todos){remember(r.activity||r.todo||r,r.course||(r.activity&&r.activity.course)||{});}}catch(e){issues.push('待办列表：'+clean(e.message));}
 // Course activities also include overdue homework which a short todo list may omit.
 try{var courses=listOf(await request('/api/my-courses',{}),['courses']);if(courses.length>80)issues.push('课程超过本次80门上限');await each(courses.slice(0,80),async function(course){var id=safe(course.id||course.course_id);if(!id)return;var activities=listOf(await request('/api/courses/'+id+'/activities'),['activities']);for(var item of activities){var kind=txt(item.type||item.activity_type||item.kind).toLowerCase();if(/homework|assignment|作业/.test(kind)){remember(item,course);}}});}catch(e){issues.push('课程作业列表：'+clean(e.message));}
 var identity=window.globalData&&window.globalData.user||window.user||{};
 var userId=safe(identity.id),items=Array.from(byId.entries());if(items.length>180)issues.push('作业超过本次180条上限');
 var mapped=[];await each(items.slice(0,180),async function(pair){
   var id=pair[0],row=pair[1],item=row.item,detailError='';
   try{item=Object.assign({},item,unpack(await request('/api/activities/'+id)));}catch(e){detailError='详情未更新：'+clean(e.message);}
   var description=bodyText(get(item,['description','content','summary','body','data']));
   var attachments=get(item,['uploads','attachments','files']);if(Array.isArray(attachments)){var names=attachments.map(f=>clean(get(f,['name','filename','file_name']))).filter(Boolean).slice(0,30);if(names.length)description+=(description?'\n':'')+'附件：'+names.join('、');}
   var submittedValue=get(item,['submitted','completed','is_submitted']),known=submittedValue!=='';
   var submitted=['1','true'].includes(txt(submittedValue));
   var groupValue=item.submit_by_group;
   if(!known&&groupValue!==undefined&&groupValue!==null){
     var group=['true','1'].includes(txt(groupValue)),target=group?safe(item.group_id||item.group&&item.group.id):userId;
     if(target){try{var submissionResponse=await request('/api/activities/'+id+'/'+(group?'groups':'students')+'/'+target+'/submission_list');var root=submissionResponse.data||submissionResponse;var valid=Array.isArray(root.list)?root.list:Array.isArray(root.uploads)?root.uploads:null;if(valid){known=true;submitted=valid.some(v=>v&&safe(v.id||v.submission_id||v.upload_id)&&!['draft','deleted','withdrawn','recalled'].includes(txt(v.status||v.state).toLowerCase())&&(v.submitted_at||v.created_at||v.is_submitted===true));}}catch(e){detailError+=(detailError?'；':'')+'提交状态待核对';}}
   }
   var url=txt(get(item,['url','html_url','link']));try{var u=new URL(url||'/course/'+safe(row.course.id||item.course_id)+'/homework',origin);url=u.origin===origin?u.href:'';}catch(_){url='';}
   mapped.push({id:'lms:'+id,term:'',title:clean(get(item,['title','name','activity_name','todo_name'])),course:clean(get(row.course,['name','title'])||get(item,['course_name','courseName'])),deadline:stamp(get(item,['due_at','deadline','end_time','due_time','endTime','end_at'])),publishedAt:date(get(item,['published_at','publish_at','publish_time','published_time','release_time'])),startDate:date(get(item,['start_time','start_at','startTime','open_time','opened_at'])),description:description,url:url,submitted:submitted,submissionKnown:known,detailError:detailError});
 });
 if(mapped.some(r=>!r.title)){throw new Error('作业缺少标题，未覆盖旧缓存');}
 result.assignments=mapped;result.diagnostics.push(...Array.from(new Set(issues)).slice(0,8));
 if(!mapped.length&&issues.length)throw new Error(issues[0]);return mapped.length;
}
`;
