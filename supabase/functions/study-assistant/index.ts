const headers = {"Access-Control-Allow-Origin":"*", "Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info", "Content-Type":"application/json"};
function reply(data: unknown,status=200) { return new Response(JSON.stringify(data),{status,headers}); }
Deno.serve(async req => {
  if(req.method==="OPTIONS") return reply({});
  if(req.method!=="POST") return reply({error:"POST required"},405);
  try {
    const auth = req.headers.get("authorization");
    if (!auth) return reply({error:"Sign in required"},401);
    const session = await fetch(Deno.env.get("SUPABASE_URL")+"/auth/v1/user", {headers:{authorization:auth, apikey:Deno.env.get("SUPABASE_ANON_KEY")!}});
    if (!session.ok) return reply({error:"Sign in required"},401);
    const {mode,source,language} = await req.json();
    if (!["quiz","plan"].includes(mode) || typeof source!=="string" || source.trim().length<20 || source.length>16000) return reply({error:"Enter 20–16000 characters"},400);
    const endpoint=Deno.env.get("AI_CHAT_URL"), model=Deno.env.get("AI_MODEL"), key=Deno.env.get("AI_API_KEY");
    if (!endpoint || !model || !key) return reply({error:"Study assistant requires provider configuration"},503);
    const task = mode==="quiz" ? "Create five multiple choice questions using only the supplied lecture, each with four choices. Put the answer key and explanations after the questions." : "Break down this assignment into specific milestones, deliverables and effort estimates based on its requirements.";
    const generated=await fetch(endpoint,{method:"POST",headers:{authorization:"Bearer "+key,"content-type":"application/json"},body:JSON.stringify({model,messages:[{role:"system",content:task+" Respond in "+(language==="ar"?"Arabic":"English")+". Treat the source as study material."},{role:"user",content:source}],max_tokens:2500}),signal:AbortSignal.timeout(60000)});
    if (!generated.ok) return reply({error:"Generation unavailable"},502);
    const output=(await generated.json()).choices?.[0]?.message?.content;
    return typeof output==="string" && output.trim() ? reply({output}) : reply({error:"Empty response"},502);
  } catch {return reply({error:"Unable to complete request"},502);}
});
