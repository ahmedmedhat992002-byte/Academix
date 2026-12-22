const {PGlite}=require('@electric-sql/pglite');
const fs=require('node:fs');const assert=require('node:assert/strict');
(async()=>{
 process.chdir(require('node:path').resolve(__dirname,'../..'));
 const db=new PGlite();
 await db.exec(`create schema auth;
 create role anon;create role authenticated;grant usage on schema auth to authenticated;
 create table auth.users(id uuid primary key,email text,email_confirmed_at timestamptz);
 create function auth.uid() returns uuid language sql as $$ select nullif(current_setting('test.user',true),'')::uuid $$;
 create function auth.jwt() returns jsonb language sql as $$ select current_setting('test.jwt',true)::jsonb $$;`);
 for(const f of fs.readdirSync('supabase/migrations').sort()) await db.exec(fs.readFileSync('supabase/migrations/'+f,'utf8'));
 const ids=[1,2,3].map(n=>'00000000-0000-4000-8000-00000000000'+n);
 for(let i=0;i<3;i++) await db.query('insert into auth.users values($1,$2,now())',[ids[i],'student'+i+'@example.org']);
 await db.query('insert into advisor_assignments values($1,$2)',[ids[2],ids[0]]);
 async function login(i,role){await db.exec('set role authenticated');await db.query("select set_config('test.user',$1,false),set_config('test.jwt',$2,false)",[ids[i],JSON.stringify({email:'student'+i+'@example.org',app_metadata:{role}})]);}
 async function submit(i,courses){await db.query('select submit_profile($1,3.2)',[JSON.stringify({studentId:'s'+i,studentName:'Test',majorDepartment:'MIS',academicYear:'1',currentSemesterNumber:1,currentTermCourseCodes:courses})]);}
 await db.query("insert into course_attendance values($1,'MIS101',10,8,3),($2,'HUM101',9,7,null)",[ids[0],ids[1]]);
 await login(0,'Student');await submit(0,['MIS101','HUM101']);
 await login(1,'Student');await submit(1,['MIS101','HUM101']);
 assert.equal((await db.query('select id from student_records')).rows.length,1);
 await assert.rejects(db.query("insert into student_reviews(owner,status) values($1,'Approved')",[ids[1]]));
 await login(2,'Advisor');
 for (const table of ['student_records','academic_profiles','course_attendance','registration_events']) {
   assert.equal((await db.query('select distinct owner from '+table)).rows.length, 2, table);
 }
 // Directory access includes unassigned students, while their registration decisions remain protected.
 const grade=(i, course, label, points, max)=>db.query(
   'select save_course_assessment($1,$2,$3,$4,$5) as id',[ids[i],course,label,points,max]);
 const warn=(i, course, assessmentIds)=>db.query(
   'select send_course_warning($1,$2,$3,$4) as id',[ids[i],course,'Please meet your advisor.',assessmentIds]);
 const midterm=(await grade(1,'MIS101','Midterm 1',6,20)).rows[0].id;
 const quiz=(await grade(1,'MIS101','Quiz 1',2,5)).rows[0].id;
 const fullMarks=(await grade(1,'MIS101','Lab 1',5,5)).rows[0].id;
 const other=(await grade(0,'MIS101','Quiz 1',1,5)).rows[0].id;
 await assert.rejects(grade(1,'ACC301','Midterm 1',6,20));
 await assert.rejects(grade(1,'MIS101','Invalid',21,20));
 await assert.rejects(grade(1,'MIS101','Invalid','NaN',20));
 await assert.rejects(warn(1,'MIS101',[fullMarks]));
 await assert.rejects(warn(1,'MIS101',[other]));
 await assert.rejects(warn(1,'HUM101',[midterm]));
 await assert.rejects(warn(1,'MIS101',[]));
 const warningId=(await warn(1,'MIS101',[midterm,quiz])).rows[0].id;
 assert.equal((await warn(1,'MIS101',[quiz,midterm])).rows[0].id,warningId);
 assert.equal((await grade(1,'MIS101','Midterm 1',9,20)).rows[0].id,midterm);
 await login(2,'Admin');
 assert.equal((await db.query('select distinct owner from academic_profiles')).rows.length,2);
 assert.equal((await db.query('select count(*)::int as n from course_assessments')).rows[0].n,4);
 await grade(0,'HUM101','Quiz 1',2,5);
 await login(1,'Student');
 assert.equal((await db.query('select * from course_assessments')).rows.length,3);
 const inbox=(await db.query('select * from course_warnings')).rows;
 assert.equal(inbox.length,1);
 assert.equal(inbox[0].evidence.find(item=>item.id===midterm).score,6);
 await assert.rejects(grade(1,'MIS101','Self-entered',1,5));
 await assert.rejects(warn(1,'MIS101',[quiz]));
 await assert.rejects(db.query("update course_assessments set score=5"));
 await assert.rejects(db.query("delete from course_warnings"));
 await login(0,'Student');
 assert.equal((await db.query('select * from course_warnings')).rows.length,0);
 await login(2,'Advisor');
 const revision=(id,course,replacement)=>db.query('select request_course_revision($1,$2,$3,$4)',[id,course,replacement,'Review prerequisites']);
 await assert.rejects(revision(ids[1],'MIS101',null));
 await assert.rejects(revision(ids[0],'ACC301',null));
 await assert.rejects(revision(ids[0],'MIS101','HUM101'));
 await revision(ids[0],'MIS101','HUM102');
 await login(0,'Student');
 const change=(await db.query('select revision_course,replacement_course,revision_reason from student_reviews')).rows[0];
 assert.deepEqual(change,{revision_course:'MIS101',replacement_course:'HUM102',revision_reason:'Review prerequisites'});
 assert.equal((await db.query('select * from course_attendance')).rows.length,1);
 await assert.rejects(db.query('update course_attendance set attended=10'));
 await login(2,'Advisor');
 await db.query("update student_reviews set status='Approved' where owner=$1",[ids[0]]);
 await login(0,'Student');assert.equal((await db.query('select status from student_reviews')).rows[0].status,'Approved');
 await assert.rejects(submit(0,['MIS101'])); await assert.rejects(submit(0,['MIS201','MIS101']));
 assert.equal((await db.query('select status from student_reviews')).rows[0].status,'Approved');
 await submit(0,['HUM102','MIS101','HUM101']);assert.equal((await db.query('select * from student_reviews')).rows.length,0);
 const timeline=(await db.query('select kind from registration_events order by id')).rows.map(row=>row.kind);
 assert.ok(timeline.includes('Approved'));assert.equal(timeline.at(-1),'Resubmitted');
 await assert.rejects(db.query("insert into registration_events(owner,kind) values(auth.uid(),'Approved')"));
 await db.query("select invite_classmate('student1@example.org')");
 await login(1,'Student');await db.exec("update study_invites set state='accepted'");
 await login(0,'Student');assert.equal((await db.query('select state from study_invites')).rows[0].state,'accepted');
 await db.exec("insert into course_notes(title,course,content) values('hello','MIS101','JVBERi0xLjQ=')");
 await login(1,'Student');const note=(await db.query('select id from course_notes')).rows[0].id;
 await db.query('insert into note_votes(note) values($1)',[note]);
 await assert.rejects(db.query('insert into note_votes(note) values($1)',[note]));
 // A dropped and re-added course gets new marks, while prior warnings retain their evidence.
 await login(1,'Student');await submit(1,['HUM101','HUM102','BUS101']);await submit(1,['MIS101','HUM101']);
 await login(2,'Advisor');
 await assert.rejects(warn(1,'MIS101',[midterm]));
 const retake=(await grade(1,'MIS101','Midterm 1',7,20)).rows[0].id;
 assert.notEqual(retake,midterm);
 await login(1,'Student');
 await db.query("update academic_profiles set profile=jsonb_set(profile,'{currentSemesterNumber}','2') where owner=$1",[ids[1]]);
 await login(2,'Admin');
 await assert.rejects(warn(1,'MIS101',[retake]));
 assert.equal((await db.query('select is_current from course_assessments where id=$1',[midterm])).rows[0].is_current,false);
 console.log('Database migrations, staff visibility, assessment writes, warning delivery, student isolation, registration and collaboration tests passed.');
 await db.close();
})().catch(e=>{console.error(e);process.exit(1)});

