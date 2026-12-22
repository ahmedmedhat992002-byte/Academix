import {test} from 'node:test';
import assert from 'node:assert/strict';
import {mkdtemp,rm} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {startDemo} from './server.mjs';

test('two independent sessions revise, resubmit, approve and reopen the saved record', async()=>{
  const dataDir=await mkdtemp(path.join(tmpdir(),'acadmix-demo-'));
  let demo=await startDemo({port:0,dataDir});
  async function call(role,route,body){
    const res=await fetch('http://127.0.0.1:'+demo.port+'/demo-api/'+route,{
      method:body===undefined?'GET':'POST',headers:{Authorization:'Bearer '+(demo.keys[role]??'invalid'),'Content-Type':'application/json'},body:body===undefined?undefined:JSON.stringify(body)});
    return {status:res.status,data:await res.json()};
  }
  try{
    assert.equal((await call('Stranger','students')).status,401);
    assert.equal((await call('Student','approve',{})).status,403);
    assert.equal((await call('Advisor','submit',{})).status,403);
    const profile=(await call('Student','profile')).data;
    assert.equal(profile.studentId,'DEMO-101');
    assert.equal((await call('Advisor','revise',{course:'ACC101',replacement:'BUS102',reason:'بدّل المادة'})).status,200);
    let row=(await call('Student','students')).data[0];
    assert.equal(row.revision_reason,'بدّل المادة');
    assert.equal(row.courseAttendance.length,3);
    assert.equal((await call('Student','submit',{profile:{...profile,currentTermCourseCodes:['HUM102']},gpa:3.5})).status,400);
    profile.currentTermCourseCodes=['HUM102','MGT101','BUS102'];
    assert.equal((await call('Student','submit',{profile,gpa:3.5})).status,200);
    assert.equal((await call('Advisor','students')).data[0].status,'Pending Approval');
    assert.equal((await call('Advisor','approve',{})).status,200);
    await demo.close();demo=await startDemo({port:0,dataDir});
    row=(await call('Student','students')).data[0];
    assert.equal(row.status,'Approved ✅');
    assert.deepEqual(row.courses,profile.currentTermCourseCodes);
  }finally{await demo.close();await rm(dataDir,{recursive:true,force:true});}
});
