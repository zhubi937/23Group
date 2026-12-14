"""Original synthetic line-role corpus; disjoint wording families for holdout.
This does not train OCR or establish real-school accuracy.
"""
from pathlib import Path
import json,random,hashlib,time,sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
import numpy as np
from train import train
R=Path(__file__).resolve().parents[1]
labels=['发布','开始','截止','内容','其他']
tr=[['发布日期：{}','作业发布于{}','{}布置本次作业','公布时间 {}'],['开始时间：{}','从{}起可提交','开放日期 {}','提交窗口开启于{}'],['提交截止：{}','请于{}前提交','截止时间 {}','{}之后停止收取'],['作业内容：{}','任务要求：{}','需要完成{}','提交内容包括{}'],['地点：{}','课程名称 {}','负责人 {}','得分占比 {}']]
te=[['老师在{}下发了本任务','{}为本次任务的公布日期'],['最早可交时间是{}','自{}开放提交入口'],['最终提交期限为{}','最晚须在{}交齐材料'],['本次作业需要{}','成果物应包含{}'],['教室安排在{}','教师联系信息 {}']]
def corpus(templates,count,seed):
 rng=random.Random(seed);out=[]
 for i in range(count):
  k=i%5;dt=f'{rng.randint(2025,2028)}-{rng.randint(1,12):02d}-{rng.randint(1,28):02d} {rng.randint(8,23):02d}:{rng.choice([0,15,30,45,59]):02d}'
  content=rng.choice(['实验报告与程序源码','课程设计PPT和说明文档','三道计算题并写明推导过程','阅读指定文章后撰写总结','数据分析图表及复现实验步骤'])
  val=dt if k<3 else content if k==3 else rng.choice(['示例楼201','高等数学','课程教师','百分之二十'])
  out.append((rng.choice(templates[k]).format(val),k))
 return out
started=time.time();a=corpus(tr,3000,1201);b=corpus(te,600,1202)
model,report,vectors=train('assignment_roles',a,b,labels,30,np.random.default_rng(1203))
raw=R/'entry/src/main/resources/rawfile/ml/assignment_roles.json';raw.write_text(json.dumps(model,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
summary={'labels':labels,'model':report,'epochs':30,'seconds':round(time.time()-started,2),'data':'Original synthetic examples; train and holdout wording templates differ. No school account data.','limitation':'Synthetic holdout only; no claim about real OCR/campus accuracy. Missing source fields cannot be reconstructed by a model.','sha256':hashlib.sha256(raw.read_bytes()).hexdigest()}
(R/'ml/assignment-evaluation.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf-8')
(R/'ml/assignment-parity.json').write_text(json.dumps(vectors,ensure_ascii=False),encoding='utf-8')
for name,rows in [('assignment-train',a),('assignment-holdout',b)]:
 (R/f'ml/{name}.jsonl').write_text('\n'.join(json.dumps({'text':t,'label':labels[y],'synthetic':True},ensure_ascii=False) for t,y in rows)+'\n',encoding='utf-8')
print(json.dumps(summary,ensure_ascii=False,indent=2),flush=True)
