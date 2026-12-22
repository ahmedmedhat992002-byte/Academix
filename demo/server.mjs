import http from 'node:http';
import {randomBytes} from 'node:crypto';
import {readFile,readdir,stat,mkdir} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {networkInterfaces} from 'node:os';
import {PGlite} from '@electric-sql/pglite';

const root=fileURLToPath(new URL('../',import.meta.url));
const student='00000000-0000-4000-8000-000000000001';
const advisor='00000000-0000-4000-8000-000000000002';
const baseProfile={studentName:'نور أحمد',studentId:'DEMO-101',majorDepartment:'MIS',minorDepartment:'Management',academicYear:'Freshman (Year 1)',currentSemesterNumber:1,passedCoursesWithGrades:{HUM101:'A',MIS101:'B+'},currentTermCourseCodes:['HUM102','MGT101','ACC101'],hasCompletedSetup:true};
async function withAccount(db,role,action) {
  return db.transaction(async tx=>{
    await tx.exec('set local role authenticated');
    await tx.query("select set_config('demo.uid',$1,true),set_config('demo.jwt',$2,true)",[role==='Advisor'?advisor:student,JSON.stringify({email:role.toLowerCase()+'@example.test',app_metadata:{role}})]);
    return action(tx);
  });
}
export async function startDemo({port=8765,host='127.0.0.1',dataDir,webDir=path.join(root,'build','shared-demo')}={}) {
  const db=new PGlite(dataDir);
  await db.exec("create table if not exists demo_migrations(name text primary key)");
  const installed=async name=>(await db.query('select 1 from demo_migrations where name=$1',[name])).rows.length;
  if (!await installed('auth')) await db.exec(`begin;
    create role anon;create role authenticated;create schema auth;grant usage on schema auth to authenticated;
    create table auth.users(id uuid primary key,email text,email_confirmed_at timestamptz);
    create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('demo.uid',true),'')::uuid $$;
    create function auth.jwt() returns jsonb language sql stable as $$ select current_setting('demo.jwt',true)::jsonb $$;
    insert into demo_migrations values('auth');commit;`);
  const migrations=path.join(root,'supabase','migrations');
  for(const name of (await readdir(migrations)).filter(n=>/^\d+_[a-z_]+\.sql$/.test(n)).sort()){
    if(await installed(name))continue;
    const sql=await readFile(path.join(migrations,name),'utf8');
    await db.exec(sql.replace(/commit;\s*$/i,()=> "insert into demo_migrations values('"+name+"');commit;"));
  }
  if(!await installed('sample')){
    await db.transaction(async tx=>{
      for(const [id,role] of [[student,'student'],[advisor,'advisor']])await tx.query('insert into auth.users values($1,$2,now())',[id,role+'@example.test']);
      await tx.query('insert into advisor_assignments values($1,$2)',[advisor,student]);
      await tx.query("insert into course_attendance values ($1,'MGT101',10,8,3),($1,'ACC101',10,10,3),($1,'HUM102',8,7,null)",[student]);
      await tx.exec('set local role authenticated');
      await tx.query("select set_config('demo.uid',$1,true),set_config('demo.jwt',$2,true)",[student,JSON.stringify({email:'student@example.test',app_metadata:{role:'Student'}})]);
      await tx.query('select submit_profile($1,3.5)',[baseProfile]);
      await tx.exec("reset role;insert into demo_migrations values('sample')");
    });
  }
  const keys={Student:randomBytes(24).toString('hex'),Advisor:randomBytes(24).toString('hex')};
  const server=http.createServer(async(req,res)=>{
    const send=(status,value)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store'});res.end(JSON.stringify(value));};
    res.setHeader('Referrer-Policy','no-referrer');
    res.setHeader('X-Content-Type-Options','nosniff');
    try {
      const url=new URL(req.url,'http://localhost');
      if(url.pathname.startsWith('/demo-api/')){
        const role=Object.keys(keys).find(r=>req.headers.authorization==='Bearer '+keys[r]);
        if(!role)return send(401,{error:'Invalid demo session'});
        const route=url.pathname.slice(10);
        if(req.method==='GET' && route==='session')return send(200,{role});
        if(req.method==='GET' && route==='profile' && role==='Student'){
          return send(200,await withAccount(db,role,async tx=>(await tx.query('select profile from academic_profiles where owner=auth.uid()')).rows[0].profile));
        }
        if(req.method==='GET' && route==='students'){
          const rows=await withAccount(db,role,async tx=>{
            const records=(await tx.query('select s.*,r.status,r.note,r.revision_reason,r.revision_course,r.replacement_course from student_records s left join student_reviews r using(owner)')).rows;
            const attendance=(await tx.query('select * from course_attendance order by course')).rows;
            return records.map(r=>{const courses=attendance.filter(a=>a.owner===r.owner);
              const totals=courses.reduce((sum,a)=>[sum[0]+a.attended,sum[1]+a.held],[0,0]);
              return {...r,status:r.status??'Pending Approval',attendance:totals[1]?Math.round(100*totals[0]/totals[1])+'%':'—',courseAttendance:courses};});
          });
          return send(200,rows);
        }
        if(req.method!=='POST')return send(404,{error:'Unknown operation'});
        const allowed=role==='Student'?['submit']:['approve','revise','note'];
        if(!allowed.includes(route))return send(403,{error:'Operation unavailable for this role'});
        let raw='';
        for await(const chunk of req){raw+=chunk.toString();if(raw.length>65536)return send(413,{error:'Request too large'});}
        const body=JSON.parse(raw);
        await withAccount(db,role,async tx=>{
          if(route==='submit'){
            const profile={...body.profile,studentId:baseProfile.studentId};
            if(!profile.studentName?.trim()||!Number.isFinite(body.gpa)||body.gpa<0||body.gpa>4)throw Error('Invalid academic profile');
            await tx.query('select submit_profile($1,$2)',[profile,body.gpa]);
          } else if(route==='revise'){
            await tx.query('select request_course_revision($1,$2,$3,$4)',[student,body.course,body.replacement??null,body.reason]);
          } else if(route==='approve'){
            await tx.query("insert into student_reviews(owner,status) values($1,'Approved ✅') on conflict(owner) do update set status=excluded.status",[student]);
          } else {
            if(!body.note?.trim()||body.note.length>1000)throw Error('Enter a short guidance note');
            await tx.query('insert into student_reviews(owner,note) values($1,$2) on conflict(owner) do update set note=excluded.note',[student,body.note]);
          }
        });
        return send(200,{ok:true});
      }
      if(req.method!=='GET'&&req.method!=='HEAD')return send(405,{error:'Method not allowed'});
      if(url.pathname==='/demo' && ['127.0.0.1','::1','::ffff:127.0.0.1'].includes(req.socket.remoteAddress)){
        res.writeHead(200,{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store'});
        return res.end('<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>عرض Acadmix</title><style>body{font:20px system-ui;max-width:600px;margin:12vh auto;padding:24px;background:#f3f7fb;color:#142542}a{display:inline-block;margin:8px;padding:14px 24px;border-radius:10px;background:#134bab;color:white}</style><h1>عرض Acadmix التجريبي</h1><p>افتح الطالب والمرشد في تبويبين. اطلب تعديل مادة من حساب المرشد، ثم افتح القرار من حساب الطالب.</p>'+Object.entries(keys).map(([r,k])=>'<a target="_blank" rel="noreferrer" href="/?demo_key='+k+'">'+(r==='Student'?'دخول الطالب':'دخول المرشد')+'</a>').join('')+'</html>');
      }
      const name=decodeURIComponent(url.pathname==='/'?'/index.html':url.pathname);
      const file=path.resolve(webDir,'.'+name);
      if(!file.startsWith(path.resolve(webDir)+path.sep))return send(404,{error:'Not found'});
      const types={'.js':'text/javascript','.html':'text/html','.wasm':'application/wasm','.json':'application/json','.png':'image/png','.svg':'image/svg+xml','.css':'text/css','.ttf':'font/ttf','.otf':'font/otf','.woff2':'font/woff2','.jpg':'image/jpeg','.pdf':'application/pdf'};
      const data=await readFile(file);
      res.writeHead(200,{'Content-Type':types[path.extname(file)]??'application/octet-stream'});res.end(req.method==='HEAD'?undefined:data);
    } catch(e){send(e.code==='ENOENT'?404:400,{error:e.code==='ENOENT'?'Not found':e.message});}
  });
  await new Promise((resolve,reject)=>{server.once('error',reject);server.listen(port,host,resolve);});
  return {keys,port:server.address().port,close:async()=>{await new Promise(resolve=>server.close(resolve));await db.close();}};
}
if(process.argv[1] && path.resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  const lan=process.argv.includes('--lan');
  const data=path.join(root,'build','demo-data');await mkdir(data,{recursive:true});
  await stat(path.join(root,'build','shared-demo','index.html'));
  const demo=await startDemo({host:lan?'0.0.0.0':'127.0.0.1',dataDir:data});
  console.log('Local demonstration: http://127.0.0.1:'+demo.port+'/demo');
  if(lan)for(const iface of Object.values(networkInterfaces()).flat().filter(x=>x?.family==='IPv4'&&!x.internal))for(const [role,key] of Object.entries(demo.keys))console.log(role+' http://'+iface.address+':'+demo.port+'/?demo_key='+key);
  process.on('SIGINT',async()=>{await demo.close();process.exit(0);});
}
