import { dayKey } from './Companion';
import { CampusAssignment, CampusBatch, CampusCache, CampusCourse, CampusExam, CampusPart, CampusTerm, cloneCampusCache, mergeCampusBatch } from './CampusSync';

export const DEMO_USER = 'review-demo';
export const DEMO_OWNER = 'demo:review-demo';
const DEMO_PASSWORD = 'Demo125!';
const DEMO_TERM = '演示学期';

export function acceptsDemoLogin(username: string, password: string): boolean {
  return username.trim() === DEMO_USER && password === DEMO_PASSWORD;
}

function offsetDay(base: Date, offset: number): string {
  const result = new Date(base.getTime());
  result.setDate(result.getDate() + offset);
  return dayKey(result.getTime());
}

export function createDemoBatch(requestId: number, reference: Date = new Date()): CampusBatch {
  const today = new Date(reference.getFullYear(), reference.getMonth(), reference.getDate(), 12);
  const batch = new CampusBatch();
  batch.requestId = requestId;
  batch.site = 'jw';
  batch.term = DEMO_TERM;
  batch.currentTerm = DEMO_TERM;
  batch.currentWeek = 8;
  batch.termStart = offsetDay(today, -49 - (today.getDay() + 6) % 7);
  batch.calendarDate = dayKey(today.getTime());
  batch.person.studentId = DEMO_USER;
  batch.person.name = '演示用户';
  batch.person.className = '示例班';
  const term = new CampusTerm();
  term.id = DEMO_TERM;
  term.name = '演示学期（虚构）';
  term.current = true;
  batch.terms = [term];

  const course = new CampusCourse();
  course.id = 'example-course-1';
  course.term = DEMO_TERM;
  course.name = '数据可视化实践（示例）';
  course.teacher = '示例教师';
  course.location = '示例教学楼 A101';
  course.weekday = 2;
  course.first = 3;
  course.last = 4;
  course.start = '10:00';
  course.end = '11:35';
  course.weeks = [7, 8, 9, 10];
  batch.courses = [course];

  const assignment = new CampusAssignment();
  assignment.id = 'example-assignment-1';
  assignment.term = DEMO_TERM;
  assignment.title = '提交数据图表练习（示例）';
  assignment.course = course.name;
  assignment.publishedAt = offsetDay(today, -1);
  assignment.startDate = dayKey(today.getTime());
  assignment.deadline = offsetDay(today, 3) + ' 22:00';
  assignment.description = '制作一张图表并说明数据来源。本条为虚构数据，可导入到日程试用。';
  assignment.submissionKnown = true;
  batch.assignments = [assignment];

  const exam = new CampusExam();
  exam.id = 'example-exam-1';
  exam.term = DEMO_TERM;
  exam.name = '信息设计基础（示例）';
  exam.date = offsetDay(today, 5);
  exam.start = '14:00';
  exam.end = '15:30';
  exam.location = '示例教学楼 B202';
  exam.seat = '08';
  exam.type = '示例考试';
  batch.exams = [exam];

  batch.parts = ['profile', 'terms', 'courses', 'assignments', 'exams'].map((key: string) => {
    const part = new CampusPart();
    part.key = key;
    part.complete = true;
    part.count = 1;
    return part;
  });
  return batch;
}

export function refreshDemoCache(cache: CampusCache): CampusCache {
  if (cache.owner && cache.owner !== DEMO_OWNER) {
    throw new Error('演示数据不能写入校园账号空间');
  }
  const input = cloneCampusCache(cache);
  input.exams = [];
  input.configs = input.configs.filter(config => config.source !== '演示学期设置');
  // Reuse the data merge with a synthetic owner, then restore the isolated local demo namespace.
  input.owner = 'xjtu:' + DEMO_USER;
  const result = mergeCampusBatch(input, createDemoBatch(1), input.owner);
  result.owner = DEMO_OWNER;
  for (const config of result.configs) {
    if (config.term === DEMO_TERM) { config.source = '演示学期设置'; }
  }
  return result;
}
