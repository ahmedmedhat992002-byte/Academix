import http from 'node:http';
import {networkInterfaces} from 'node:os';

const origin='http://127.0.0.1:8765';
const response=await fetch(origin+'/demo');
if (!response.ok) throw Error('Start the local Acadmix demo first.');
const html=await response.text();
const links=[...html.matchAll(/href="(\/\?demo_key=[0-9a-f]{48})">([^<]+)</g)];
if(links.length!==2)throw Error('Local Acadmix demo unavailable.');
const server=http.createServer((req,res)=>{
  const url=new URL(req.url,'http://localhost');
  if(url.pathname.startsWith('//') || (url.pathname.startsWith('/demo') && !url.pathname.startsWith('/demo-api/'))){
    res.writeHead(404);res.end();return;
  }
  const upstream=http.request({hostname:'127.0.0.1',port:8765,method:req.method,path:url.pathname+url.search,
    headers:{'Content-Type':req.headers['content-type']??'application/octet-stream',Authorization:req.headers.authorization??''}},incoming=>{
      res.writeHead(incoming.statusCode,incoming.headers);incoming.pipe(res);
    });
  upstream.on('error',()=>{if(!res.headersSent)res.writeHead(502);res.end();});
  req.pipe(upstream);
});
server.listen(8766,'0.0.0.0',()=>{
  for(const iface of Object.values(networkInterfaces()).flat().filter(x=>x?.family==='IPv4'&&!x.internal))
    for(const [,path,label] of links)console.log(label+' http://'+iface.address+':8766'+path);
  console.log('Press Ctrl+C to stop Wi-Fi sharing.');
});

