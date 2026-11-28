const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const read = (name) => JSON.parse(readFileSync(join(__dirname, name), 'utf8'));
const collection = read('main-dor-api.postman_collection.json');
const environment = read('main-dor-api.postman_environment.json');

// Offline JavaScript harness for the scripts embedded in the Postman export.
// Usage with Node.js: node docs/api/validate-postman.cjs
const assert = (condition, message) => { if (!condition) throw new Error(message); };
const pre = new Function('pm', collection.event.find((e) => e.listen === 'prerequest').script.exec.join('\n'));
const post = new Function('pm', collection.event.find((e) => e.listen === 'test').script.exec.join('\n'));
const requests = collection.item.flatMap((f) => f.item.flatMap((g) => g.item));
const envTemplate = Object.fromEntries(environment.values.map(({key, value}) => [key, value]));
const publicOrigin = 'https://shared.example.test';
const isolatedOrigin = 'http://localhost:54321';
const token = 'local.fake.jwt';
const guid = '00000000-0000-4000-8000-000000000001';
const account = (key) => key.startsWith('other_client_') ? guid.slice(0,-1)+'2' : guid;
const values = Object.fromEntries(Object.keys(envTemplate).map((key) => [key,
  key.endsWith('_user_id') ? account(key) :
  key.endsWith('_access_token') ? token :
  key.endsWith('_refresh_token') ? 'fake-local-refresh' :
  key.endsWith('_id') ? '14' :
  key.endsWith('_email') ? 'fixture@example.test' :
  key.includes('password') ? 'Fake "quoted" \\ value' :
  envTemplate[key] || 'fixture'
]));
Object.assign(values,{city:' FeS ', keyword:' ClAy ', min_price:'1',max_price:'100000',
  catalogue_cursor:'12',catalogue_fixture_id:'14', expected_stock:'1', snapshot_city:'Fes',
  snapshot_street:'Example Street', checkout_order_ids:'14', expected_order_count:'1',
  quantity:'1', overstock_quantity:'5', recovery_redirect_url:'https://frontend.example.test/recovery?a=1&b=2',
  allow_isolated_operations:'YES',verified_column_grants:'YES',supabase_url:isolatedOrigin,
  isolated_supabase_url:isolatedOrigin,shared_supabase_url:publicOrigin,supabase_publishable_key:'sb_publishable_fixture_only'});
const context = (request, overrides = {}) => {
  const environmentValues = {...values,...overrides};
  const local = {};
  const tests = new Map();
  let skipped = false;
  const pm = {
    info:{requestName:request.name},
    environment:{get:(key)=>environmentValues[key],set:(key,val)=>environmentValues[key]=val,unset:(key)=>delete environmentValues[key]},
    variables:{get:(key)=>local[key],set:(key,val)=>local[key]=val},
    execution:{skipRequest:()=>{skipped=true;}},
    test:(name,fn)=>{try { fn(); tests.set(name,true); } catch (_) { tests.set(name,false); }},
    expect:(actual)=>({to:{equal:(expected)=>assert(actual===expected,'Unexpected assertion result')}}),
  };
  pre(pm);
  return {pm,local,tests,environmentValues,skipped,operation:skipped?null:JSON.parse(local._api_operation)};
};
const fixtureRow = (o) => {
  const defaults = {uuid:guid,int:14,num:10,time:'2026-01-01T00:00:00Z',string:'Example',boolean:false,object:{}};
  const row = Object.fromEntries(Object.entries(o.columns??{}).map(([k,t])=>[k,t.endsWith('?')?null:defaults[t]]));
  if (o.columns?.nom) row.nom='Clay fixture';
  if (o.city) row.boutique={ville:'Fes'};
  if (o.paging==='next') row.id=14;
  if (o.checkout) Object.assign(row,{statut:'en_attente',boutique_id:14,adresse_livraison:{
    nom_destinataire:'Fixture',rue:'Example Street',ville:'Fes',code_postal:null,pays:'Maroc',telephone:'0600000000'}});
  for(const [key,val] of Object.entries(o.res.checks??{})){
    const target=key.split('.'); const field=target.pop();
    const holder=target.reduce((x,k)=>(x[k]??={}),row);
    holder[field]=val && typeof val==='object' && val.var
      ? (/(_id|^stock)$/.test(field) && !val.var.endsWith('_user_id') || field==='id' && !val.var.endsWith('_user_id')
        ? Number(values[val.var]) : values[val.var])
      : val;
  }
  if(o.upperStock)row.stock=1;
  return row;
};
const runPost = (c,code,data) => {
  c.tests.clear();
  c.pm.response = {code,json:()=>data,text:()=>data===undefined?'':JSON.stringify(data),
    headers:{get:(name)=>name==='Content-Range'?'0-0/4':null}};
  post(c.pm);
  return c.tests;
};
const dataFor = (o,status,env) => {
  const r=o.res;
  const userId=env[(r.save??r.role)+'_user_id']??guid;
  switch(r.kind){
    case 'rows': return o.max===0?[]:[fixtureRow(o)];
    case 'boolean': return r.expected??true;
    case 'count': return [{id:14}];
    case 'token': return {access_token:'new.local.jwt',refresh_token:'rotated-fixture-refresh',expires_in:3600,user:{id:userId}};
    case 'signup': return {id:guid};
    case 'user': return {id:userId};
    case 'empty': return undefined;
    case 'denied-write': return status===403?{code:'42501'}:[];
    case 'db-error': return {code:r.code};
    case 'auth-error': return {error_code:r.code,msg:'Fake auth response'};
    default: return {};
  }
};
const coverage=new Set();
for(const request of requests){
  const mode=/Run mode \x60([a-z-]+)\x60/.exec(request.request.description)[1];
  const def=context(request,{run_mode:'public',supabase_url:publicOrigin});
  assert(def.skipped===(mode!=='public'),request.name+' default mode safety');
  const c=context(request,{run_mode:mode,selected_request_id:request.name});
  assert(!c.skipped,request.name+' eligible fixture unexpectedly skipped');
  const o=c.operation;
  if(mode==='auth'||mode==='isolated')assert(context(request,{run_mode:mode,selected_request_id:'different-id'}).skipped,request.name+' selector missing');
  if(mode==='isolated'||mode==='security-read'){
    assert(context(request,{run_mode:mode,selected_request_id:request.name,allow_isolated_operations:'NO'}).skipped,request.name+' isolation opt-in missing');
    assert(context(request,{run_mode:mode,selected_request_id:request.name,shared_supabase_url:isolatedOrigin}).skipped,request.name+' shared origin accepted');
  }
  if(o.conditional)assert(context(request,{run_mode:mode,selected_request_id:request.name,verified_column_grants:'NO'}).skipped,request.name+' unverified grant accepted');
  if(o.body){
    const body=JSON.parse(c.local._request_json);
    assert(body!==null&&typeof body==='object',request.name+' body failed JSON serialization');
    if(request.name==='auth-login-client')assert(body.password===values.client_password,'Password was not JSON-escaped safely');
  }
  const expectedHeader=request.request.header.some(h=>h.key==='Authorization');
  assert(expectedHeader===(o.r!=='anon'),request.name+' bearer header role mismatch');
  const wrong=runPost(c,418,{});
  assert(wrong.get('Expected HTTP status')===false,request.name+' unexpected status did not fail');
  for(const code of o.status){
    const data=dataFor(o,code,c.environmentValues);
    for(const [title,ok] of runPost(c,code,data)){
      assert(ok,request.name+' positive fixture failed: '+title+' (status '+code+')');
      coverage.add(request.name+' '+title);
    }
  }
}
const req = (name) => requests.find((r)=>r.name===name);
const city=context(req('catalogue-combined'),{run_mode:'public',city:' Fes%_\\North '});
assert(decodeURIComponent(city.local.city_exact)==='Fes\\%\\_\\\\North','Whole-city escaping');
assert(decodeURIComponent(city.local.keyword_contains)==='%ClAy%','Keyword contains pattern');
const missingCursor=context(req('catalogue-page-two'),{run_mode:'public',catalogue_cursor:''});
assert(missingCursor.skipped,'Second page ran without a cursor');
const first=context(req('catalogue-page-one'),{run_mode:'public'});
const base=fixtureRow(first.operation);
assert([...runPost(first,200,[{...base,id:1},{...base,id:2},{...base,id:3}]).values()].every(Boolean),'Page lookahead failed');
assert(first.local.catalogue_cursor==='2','Incorrect page cursor');
const unsafe=context(req('security-anon-inactive-product'),{run_mode:'security-read'});
assert(runPost(unsafe,200,[{id:14}]).get('Expected response cardinality')===false,'Visibility regression not detected');
const foreign=context(req('security-owner-adresse'),{run_mode:'security-read'});
assert(runPost(foreign,200,[{id:14}]).get('Expected response cardinality')===false,'Ownership regression not detected');
const control=context(req('security-owner-control-adresse'),{run_mode:'security-read'});
assert(runPost(control,200,[]).get('Expected response cardinality')===false,'Missing fixture produced a false security pass');
const login=context(req('auth-login-client'),{run_mode:'auth',selected_request_id:'auth-login-client'});
runPost(login,200,dataFor(login.operation,200,login.environmentValues));
assert(login.environmentValues.client_refresh_token==='rotated-fixture-refresh','Refresh token not captured');
const logout=context(req('auth-logout'),{run_mode:'auth',selected_request_id:'auth-logout'});
runPost(logout,204,undefined);
assert(!logout.environmentValues.client_access_token&&!logout.environmentValues.client_refresh_token,'Logout did not clear local tokens');
console.log(JSON.stringify({requests:requests.length,assertions:coverage.size,unexpectedStatusChecks:requests.length}));
