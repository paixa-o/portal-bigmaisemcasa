import test from 'node:test';
import assert from 'node:assert/strict';
import {webcrypto} from 'node:crypto';
import {criarHandler} from '../supabase/functions/bigmais-producao/handler.mjs';

const usuario='11111111-1111-4111-8111-111111111111';
const sessao='22222222-2222-4222-8222-222222222222';
const token=['eyJhbGciOiJIUzI1NiJ9',Buffer.from(JSON.stringify({
 sub:usuario,role:'authenticated',session_id:sessao
})).toString('base64url'),'dGVzdA'].join('.');
const responder=data=>new Response(JSON.stringify(data),{
 status:200,headers:{'content-type':'application/json'}
});
const dados={
 modo:'DEPARTAMENTOS',homologacao:true,revisao:'1',area:'departamentos',
 itens:[{item_id:'segredo_1'},{item_id:'segredo_2'}],
 colaboradores:[{id:usuario,nome:'Nome privado'}],designacoes:[],habilitacoes:[],
 status_elegiveis:['PAGAMENTO AUTORIZADO'],diagnostico:{coletores:[]}
};
function simular(registrador=()=>{}) {
 const logs=[],chamadas=[];
 let relogio=0;
 const fetcher=async(url,options)=>{
  const path=new URL(url).pathname;
  const body=options?.body?JSON.parse(options.body):null;
  chamadas.push({path,body});
  if(path==='/auth/v1/user')return responder({id:usuario,email:'admin@teste.interno'});
  if(path==='/rest/v1/rpc/bigmais_exp_producao_contexto_v2')return responder({
   modo:'PREVIA',gravacao_liberada:false,revisao:'1',piloto_real:true,
   administrador:true,area:body.p_area,acoes:['gerenciar_usuarios'],
   lojas:[{id:'loja-8',numero:'8',rotulo:'Loja 8'}]
  });
  if(path==='/rest/v1/rpc/bigmais_exp_producao_contexto_v1')return responder({
   modo:'PREVIA',gravacao_liberada:false,revisao:'1',piloto_real:true,
   lojas:[{id:'loja-8',numero:'8',rotulo:'Loja 8'}]
  });
  if(path==='/rest/v1/rpc/bigmais_exp_producao_admin_operacional_v4')return responder(dados);
  if(path==='/rest/v1/rpc/bigmais_exp_producao_consulta_operacional_v3')
   return responder({...dados,area:body.p_area});
  if(path==='/rest/v1/rpc/bigmais_exp_producao_consulta_v2')
   return responder({...dados,area:body.p_area});
  if(path==='/rest/v1/rpc/bigmais_exp_producao_departamentos_v1')
   return responder({...dados,area:undefined});
  throw Error('RPC inesperada: '+path);
 };
 const env=n=>({
  SUPABASE_URL:'https://vhjmucuhtgljqskxuhim.supabase.co',
  BIGMAIS_PRODUCAO_OFICIAL_ATIVA:'sim',BIGMAIS_ADMIN_EMAIL_OFICIAL:'admin@teste.interno',
  SUPABASE_PUBLISHABLE_KEYS:JSON.stringify({default:'sb_publishable_teste'}),
  SUPABASE_SECRET_KEYS:JSON.stringify({default:'sb_secret_teste'})
 })[n];
 const registrarConsulta=m=>{logs.push(m);registrador(m)};
 const handler=criarHandler({env,fetcher,cryptoImpl:webcrypto,normalizar:()=>{},
  permissoesV2:true,permissoesV2Escrita:true,pilotoReal:true,
  registrarConsulta,now:()=>{relogio+=13;return relogio}});
 const chamar=async(body)=>{
  const r=await handler(new Request('https://vhjmucuhtgljqskxuhim.supabase.co/functions/v1/bigmais-producao',{
   method:'POST',headers:{Origin:'https://portalbigmaisemcasa.com.br',
    Authorization:'Bearer '+token,'Content-Type':'application/json'},
   body:JSON.stringify(body)
  }));
  return {status:r.status,data:await r.json()};
 };
 return {logs,chamadas,chamar};
}

test('a v4 registra somente contrato, período, duração e quantidade',async()=>{
 const x=simular(),r=await x.chamar({op:'consulta_admin_operacional_v4',periodo:'hoje'});
 assert.equal(r.status,200);
 assert.equal(x.logs.length,1);
 assert.deepEqual(x.logs[0],{
  evento:'producao_consulta',contrato:'admin_v4',area:'departamentos',
  periodo:'hoje',resultado:'sucesso',chamada_rpc_ms:13,itens:2
 });
 const texto=JSON.stringify(x.logs[0]);
 for(const segredo of [usuario,sessao,'Nome privado','segredo_1','loja-8','admin@teste.interno'])
  assert.ok(!texto.includes(segredo));
});

test('a v3 registra período escolhido e área autorizada',async()=>{
 const x=simular();
 const r=await x.chamar({op:'consulta_operacional_v3',area:'mapas',periodo:'amanha'});
 assert.equal(r.status,200);
 assert.deepEqual(x.logs.map(m=>[m.contrato,m.area,m.periodo,m.itens]),
  [['operacional_v3','mapas','amanha',2]]);
});

test('o contrato histórico v2 registra apenas agregados, sem alterar resultado',async()=>{
 const x=simular();
 const r=await x.chamar({op:'consulta_area_v2',area:'designacoes'});
 assert.equal(r.status,200);
 assert.equal(r.data.itens.length,2);
 assert.equal(x.logs[0].contrato,'historica_v2');
 assert.equal(x.logs[0].periodo,'historico');
});

test('rejeições anteriores à leitura não geram medições',async()=>{
 const x=simular();
 const r=await x.chamar({op:'consulta_admin_operacional_v4',periodo:'ontem'});
 assert.equal(r.status,400);
 assert.deepEqual(x.logs,[]);
});

test('falha da própria telemetria não impede leitura confirmada',async()=>{
 const x=simular(()=>{throw Error('Falha do serviço de logs');});
 const r=await x.chamar({op:'consulta_admin_operacional_v4',periodo:'hoje'});
 assert.equal(r.status,200);
 assert.equal(r.data.ok,true);
});
