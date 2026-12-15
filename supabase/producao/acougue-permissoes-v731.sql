-- Candidata 7.3.1: permissões independentes, sem perda de acessos existentes.
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='60s';
SELECT pg_advisory_xact_lock(902038,1);
SELECT pg_advisory_xact_lock(6192026,2);
DO $guard$ BEGIN
 IF md5(pg_get_functiondef('public.bigmais_exp_contexto_acesso()'::regprocedure)) IS DISTINCT FROM '0cb6e646566693bedae824e3333feb8c' THEN RAISE EXCEPTION 'Contrato alterado: bigmais_exp_contexto_acesso';END IF;
 IF md5(pg_get_functiondef('public.bigmais_exp_acougue_v1(uuid,uuid,text,jsonb,text)'::regprocedure)) IS DISTINCT FROM '23e4da8e9c2c5982dfb7f9a9b94d0f69' THEN RAISE EXCEPTION 'Contrato alterado: bigmais_exp_acougue_v1';END IF;
 IF md5(pg_get_functiondef('bigmais_exp.producao_autorizar_escrita_v2(uuid,uuid,text)'::regprocedure)) IS DISTINCT FROM '7ef5f11e26f12d85e13077381a96d0d9' THEN RAISE EXCEPTION 'Contrato alterado: producao_autorizar_escrita_v2';END IF;
 IF md5(pg_get_functiondef('public.bigmais_exp_producao_consulta_v2(uuid,uuid,text)'::regprocedure)) IS DISTINCT FROM '268ec7a5edf5ea424c240c278fbff35a' THEN RAISE EXCEPTION 'Contrato alterado: bigmais_exp_producao_consulta_v2';END IF;
 IF md5(pg_get_functiondef('public.bigmais_exp_producao_contexto_v2(uuid,uuid,text)'::regprocedure)) IS DISTINCT FROM '5fc17fb20abceff9fe242b02c608b3c4' THEN RAISE EXCEPTION 'Contrato alterado: bigmais_exp_producao_contexto_v2';END IF;
 IF md5(pg_get_functiondef('bigmais_exp.acoes_perfil_base_exp(text)'::regprocedure)) IS DISTINCT FROM '0d3ea302247addefb9aaff5c6db3b302' THEN RAISE EXCEPTION 'Contrato alterado: acoes_perfil_base_exp';END IF;
 IF md5(pg_get_functiondef('public.bigmais_exp_funcionarios50()'::regprocedure)) IS DISTINCT FROM 'f7b0e448027f9a95fff22f69a266e761' THEN RAISE EXCEPTION 'Contrato alterado: bigmais_exp_funcionarios50';END IF;
 IF md5(pg_get_functiondef('public.bigmais_exp_meu_perfil_v1()'::regprocedure)) IS DISTINCT FROM 'b9deb3392b433f391303fce89633f8c5' THEN RAISE EXCEPTION 'Contrato alterado: bigmais_exp_meu_perfil_v1';END IF;
 IF md5(pg_get_functiondef('bigmais_exp.colaboradores_equipe_visual_v1()'::regprocedure)) IS DISTINCT FROM '834e941d37f51333c90d8a69da941919' THEN RAISE EXCEPTION 'Contrato alterado: colaboradores_equipe_visual_v1';END IF;
 IF md5(pg_get_functiondef('bigmais_exp.acougue_avulsas_v1(uuid,uuid,text,jsonb,text)'::regprocedure)) IS DISTINCT FROM '2f11491e3208e1f1b264c4a70ee4932a' THEN RAISE EXCEPTION 'Contrato alterado: acougue_avulsas_v1';END IF;
END $guard$;
ALTER TABLE bigmais_exp.producao_habilitacoes_separador_v1
 ADD COLUMN coletor_habilitado boolean,
 ADD COLUMN acougue_habilitado boolean;
-- NULL herda a habilitação anterior. Não são criadas contas nem novas habilitações gerais.
CREATE FUNCTION bigmais_exp.producao_canal_habilitado_v1(p_uid uuid,p_canal text)
RETURNS boolean LANGUAGE sql STABLE SET search_path TO '' AS $f$
 SELECT coalesce((SELECT h.habilitado AND CASE p_canal
 WHEN 'COLETOR' THEN coalesce(h.coletor_habilitado,true)
 WHEN 'ACOUGUE' THEN coalesce(h.acougue_habilitado,true) ELSE false END
 FROM bigmais_exp.producao_habilitacoes_separador_v1 h WHERE h.auth_id=p_uid),false)
$f$;
REVOKE ALL ON FUNCTION bigmais_exp.producao_canal_habilitado_v1(uuid,text) FROM PUBLIC,anon,authenticated;
CREATE FUNCTION public.bigmais_exp_separador_canais_v1(p_entregador_id text,p_coletor boolean,p_acougue boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $f$
DECLARE v_uid uuid; v_ator uuid:=auth.uid(); v_ant jsonb; v_novo jsonb; r jsonb;
BEGIN
 IF p_coletor IS NULL OR p_acougue IS NULL OR NOT bigmais_exp.raiz54(v_ator) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Operação restrita à gestão';END IF;
 -- Reutiliza a validação de sessão, conta, lojas, bloqueios e trilha de auditoria originais.
 r:=public.bigmais_exp_separador_cadastro_dev17(p_entregador_id,p_coletor OR p_acougue);
 SELECT v.auth_id INTO STRICT v_uid FROM bigmais_exp.acessos_entregador_exp v WHERE v.entregador_id=p_entregador_id AND v.ativo;
 SELECT jsonb_build_object('coletor',coalesce(h.coletor_habilitado,true),'acougue',coalesce(h.acougue_habilitado,true)) INTO v_ant FROM bigmais_exp.producao_habilitacoes_separador_v1 h WHERE h.auth_id=v_uid FOR UPDATE;
 v_novo:=jsonb_build_object('coletor',p_coletor,'acougue',p_acougue);
 UPDATE bigmais_exp.producao_habilitacoes_separador_v1 h
 SET coletor_habilitado=CASE WHEN p_coletor OR p_acougue THEN p_coletor END,
 acougue_habilitado=CASE WHEN p_coletor OR p_acougue THEN p_acougue END,
 alterado_por=v_ator,alterado_em=clock_timestamp(),
 historico=h.historico||jsonb_build_array(jsonb_build_object('por',v_ator,'em',clock_timestamp(),'canais_anteriores',v_ant,'canais',v_novo))
 WHERE h.auth_id=v_uid;
 RETURN jsonb_build_object('sucesso',true,'habilitado',p_coletor OR p_acougue,'coletor_habilitado',p_coletor,'acougue_habilitado',p_acougue);
END $f$;
REVOKE ALL ON FUNCTION public.bigmais_exp_separador_canais_v1(text,boolean,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.bigmais_exp_separador_canais_v1(text,boolean,boolean) TO authenticated;
INSERT INTO bigmais_exp.catalogo_permissoes_exp(codigo,modulo,descricao,escopo,estado,dependencias,sensivel) VALUES
 ('consultar_acougue_producao','Producao','Consultar gestão do açougue','loja','existente','{}',false),
 ('gerenciar_sugestoes_acougue','Producao','Gerenciar sugestões do açougue','loja','existente',ARRAY['consultar_acougue_producao'],false);
CREATE OR REPLACE FUNCTION bigmais_exp.acoes_perfil_base_exp(p_perfil text)
 RETURNS text[]
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT CASE p_perfil
 WHEN 'admin' THEN ARRAY['consultar','criar_dev_trc','editar_dev_trc','criar_estorno','encaminhar_financeiro','concluir_estorno','consultar_entregas','criar_entregas','editar_entregas','excluir_entregas','fechar_competencias','gerenciar_usuarios']::text[] || ARRAY['consultar_lojas','cadastrar_lojas','editar_lojas','consultar_entregadores','cadastrar_entregadores','editar_entregadores','inativar_entregadores','alterar_tarifas']::text[] || ARRAY['concluir_dev_trc','cancelar_solicitacoes','reabrir_solicitacoes','cancelar_estorno_financeiro','emitir_relatorios']::text[] || ARRAY['consultar_usuarios','cadastrar_usuarios','editar_usuarios','inativar_usuarios','redefinir_senhas','gerenciar_perfis']::text[] || ARRAY['consultar_separacao_producao','consultar_designacoes_producao','emitir_mapas_producao','consultar_relatorios_producao','consultar_pedidos_producao','gerenciar_designacoes_producao','conferir_retiradas_producao','importar_pedidos_producao']::text[]
 || ARRAY['cadastrar_colaboradores','consultar_advertencias','consultar_agenda','consultar_atestados','consultar_auditoria_colaboradores','consultar_colaboradores','consultar_ferias_folgas','consultar_jornadas','consultar_registros_funcionais','editar_colaboradores','gerenciar_eventos','gerenciar_ferias_folgas','gerenciar_jornadas','gerenciar_registros_funcionais','inativar_vinculo_colaborador','registrar_advertencias','registrar_atestados','vincular_colaboradores']::text[]
 || ARRAY['consultar_acougue_producao','gerenciar_sugestoes_acougue']::text[]
 WHEN 'atendimento' THEN ARRAY['consultar','criar_dev_trc','editar_dev_trc','criar_estorno','consultar_entregas','criar_entregas','editar_entregas','excluir_entregas']::text[]
 WHEN 'financeiro' THEN ARRAY['consultar','encaminhar_financeiro','concluir_estorno']::text[]
 ELSE NULL::text[] END;
$function$;

-- Conservar equivalência exata de leitura e escrita já autorizadas, inclusive modelos.
CREATE FUNCTION bigmais_exp.acougue_migrar_acoes_v1(p_acoes text[])
RETURNS text[] LANGUAGE sql IMMUTABLE SET search_path TO '' AS $f$
 SELECT ARRAY(SELECT DISTINCT x FROM unnest(p_acoes || CASE WHEN 'consultar_designacoes_producao'=ANY(p_acoes) THEN ARRAY['consultar_acougue_producao'] ELSE ARRAY[]::text[] END || CASE WHEN ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']::text[] <@ p_acoes THEN ARRAY['gerenciar_sugestoes_acougue'] ELSE ARRAY[]::text[] END) x ORDER BY x)
$f$;
REVOKE ALL ON FUNCTION bigmais_exp.acougue_migrar_acoes_v1(text[]) FROM PUBLIC,anon,authenticated;
-- Apenas o conjunto efetivo anterior é migrado; não é concedida gestão de designações a ninguém.
UPDATE bigmais_exp.acessos_auth_exp a SET acoes=bigmais_exp.acougue_migrar_acoes_v1(a.acoes)
 WHERE 'consultar_designacoes_producao'=ANY(a.acoes);
WITH modelos AS (
 SELECT id,revisao anterior,gen_random_uuid() nova,bigmais_exp.acougue_migrar_acoes_v1(acoes) novas FROM bigmais_exp.modelos_perfil_exp WHERE 'consultar_designacoes_producao'=ANY(acoes)
), atualizados AS (
 UPDATE bigmais_exp.modelos_perfil_exp m SET acoes=x.novas,revisao=x.nova,atualizado_em=clock_timestamp() FROM modelos x WHERE m.id=x.id RETURNING m.id,x.anterior,x.nova
)
UPDATE bigmais_exp.perfil_aplicado_dev7 p SET base_acoes=bigmais_exp.acougue_migrar_acoes_v1(p.base_acoes),modelo_revisao=CASE WHEN p.modelo_revisao=x.anterior THEN x.nova ELSE p.modelo_revisao END,atualizado_em=clock_timestamp()
 FROM atualizados x WHERE p.modelo_id=x.id;
CREATE OR REPLACE FUNCTION public.bigmais_exp_contexto_acesso()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_acesso bigmais_exp.acessos_auth_exp%ROWTYPE;
BEGIN
 SELECT a.* INTO v_acesso FROM bigmais_exp.acessos_auth_exp a WHERE a.auth_id=auth.uid() AND a.ativo AND a.tipo_acesso IN ('operacional','admin');
 IF NOT FOUND THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso administrativo indisponivel'; END IF;
 RETURN jsonb_build_object('producao_catalogo','completo-v2','acougue_permissoes_v1',true,'colaboradores_catalogo','unificado-v1','nome',(select u.nome from bigmais_exp.usuarios u where u.usuario_id=v_acesso.usuario_id),'perfil',v_acesso.perfil,'acoes',v_acesso.acoes,'escopo_global',NOT EXISTS(SELECT 1 FROM bigmais_exp.lojas l WHERE NOT bigmais_exp.loja_no_escopo_exp(v_acesso.perfil,v_acesso.loja_id,v_acesso.lojas_adicionais,'Loja '||l.numero||' - '||l.nome)),'lojas',
 (SELECT coalesce(jsonb_agg(jsonb_build_object('id',l.id,'rotulo','Loja '||l.numero||' - '||l.nome) ORDER BY l.numero,l.id),'[]'::jsonb) FROM bigmais_exp.lojas l WHERE bigmais_exp.loja_no_escopo_exp(v_acesso.perfil,v_acesso.loja_id,v_acesso.lojas_adicionais,'Loja '||l.numero||' - '||l.nome)));
END $function$;

CREATE OR REPLACE FUNCTION public.bigmais_exp_acougue_v1(p_auth_id uuid, p_session_id uuid, p_operacao text, p_dados jsonb, p_canal text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_column
DECLARE r jsonb; ctx jsonb; a bigmais_exp.acessos_auth_exp%ROWTYPE; d bigmais_exp.producao_designacoes%ROWTYPE; i bigmais_exp.producao_designacao_itens%ROWTYPE; item jsonb; prod jsonb; produtos jsonb; sug bigmais_exp.producao_acougue_sugestoes%ROWTYPE; did bigint; iid bigint; sid bigint; codigo text; obs text; qtd numeric; op text; payload jsonb; gestor boolean; carne boolean;
BEGIN
 IF coalesce(p_canal,'') NOT IN ('COLETOR','ACOUGUE','GESTAO') OR jsonb_typeof(p_dados) IS DISTINCT FROM 'object' OR octet_length(p_dados::text)>60000 THEN RAISE EXCEPTION 'Requisição inválida'; END IF;
 IF NOT bigmais_exp.producao_piloto_real_ativo() THEN RAISE EXCEPTION 'Operação oficial indisponível'; END IF;
 gestor:=p_canal='GESTAO';
 IF NOT gestor AND NOT bigmais_exp.producao_canal_habilitado_v1(p_auth_id,p_canal) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso a esta interface não habilitado';END IF;
 -- Controle privado; mesmo após uma eventual desativação, nunca devolver designação do açougue ao coletor.
 IF NOT EXISTS(SELECT 1 FROM bigmais_exp.producao_acougue_config_v1 c WHERE c.id AND c.ativo) THEN
  IF p_canal<>'COLETOR' THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Açougue oficial ainda não habilitado';END IF;
  IF NOT EXISTS(SELECT 1 FROM bigmais_exp.producao_designacoes d WHERE d.canal_inicio='ACOUGUE') THEN
   RETURN public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,p_operacao,p_dados);
  END IF;
 END IF;
 IF p_operacao='historico' AND p_canal='ACOUGUE' THEN RETURN bigmais_exp.acougue_historico_v1(p_auth_id,p_session_id,p_dados);END IF;
 IF p_operacao IN ('avulsas','enviar_avulsa','resolver_avulsa','consultar_avulsa') THEN RETURN bigmais_exp.acougue_avulsas_v1(p_auth_id,p_session_id,p_operacao,p_dados,p_canal);END IF;
 IF gestor THEN
  ctx:=public.bigmais_exp_producao_contexto_v2(p_auth_id,p_session_id,'acougue');
  IF ctx->>'piloto_real'<>'true' THEN RAISE EXCEPTION 'Operação indisponível';END IF;
 ELSE
  IF NOT EXISTS(SELECT 1 FROM bigmais_exp.producao_identidades_separacao_v1 x JOIN auth.sessions s ON s.user_id=x.auth_id WHERE x.auth_id=p_auth_id AND x.ativo AND (p_canal='COLETOR' OR x.habilitado) AND s.id=p_session_id AND (s.not_after IS NULL OR s.not_after>clock_timestamp())) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso não autorizado';END IF;
 END IF;
 IF p_operacao='listar' AND gestor THEN
  IF (p_dados-ARRAY['pedido'])<>'{}' OR coalesce(p_dados->>'pedido','') !~ '^[0-9]{0,24}$' THEN RAISE EXCEPTION 'Pedido inválido';END IF;
  r:=public.bigmais_exp_producao_consulta_v2(p_auth_id,p_session_id,'acougue');
  SELECT coalesce(jsonb_agg(jsonb_build_object('designacao_id',d.id::text,'item_id',di.item_id::text,'canal_inicio',d.canal_inicio,'pedido_id',p.pedido_id,'data_prevista',p.data_prevista,'loja',l.numero||' - '||l.nome,'rota',p.rota,'separador',u.nome,'descricao',pi.descricao,'sku',pi.sku,'ean',pi.ean,'quantidade_designada',di.quantidade,'unidade_designada',di.unidade,'observacao',pi.observacao,'iniciado_coletor_em',d.iniciado_coletor_em,'finalizado_em',d.finalizado_em,'situacao_separacao',CASE WHEN d.situacao='CANCELADA' THEN 'CANCELADA' WHEN d.finalizado_em IS NOT NULL THEN coalesce(di.registro_encerramento->>'situacao_separacao',CASE WHEN di.concluido_em IS NULL THEN 'NAO_ELEGIVEL' WHEN di.quantidade_separada>=di.quantidade THEN 'SEPARADO' ELSE 'DIVERGENCIA' END) ELSE coalesce((SELECT x->>'situacao_separacao' FROM jsonb_array_elements(r->'itens') x WHERE x->>'designacao_id'=d.id::text AND x->>'item_id'=di.item_id::text LIMIT 1),'REVISAR') END,'concluido_em',di.concluido_em,'quantidade_separada',di.quantidade_separada,'motivo_divergencia',di.motivo_divergencia,'sugestoes',coalesce((SELECT jsonb_agg(to_jsonb(s)-ARRAY['criado_por','concluido_por','decisao_por'] ORDER BY s.id) FROM bigmais_exp.producao_acougue_sugestoes s WHERE s.designacao_id=d.id AND s.item_id=di.item_id),'[]')) ORDER BY p.pedido_id,pi.descricao,di.item_id),'[]') INTO r
  FROM bigmais_exp.producao_designacoes d JOIN bigmais_exp.producao_designacao_itens di ON di.designacao_id=d.id JOIN bigmais_exp.pedidos_itens pi ON pi.id=di.item_id JOIN bigmais_exp.pedidos p ON p.id=pi.pedido_pk JOIN bigmais_exp.lojas l ON l.id=p.loja_id LEFT JOIN bigmais_exp.producao_identidades_separacao_v1 u ON u.auth_id=d.separador_auth_id
  WHERE bigmais_exp.producao_painel_preparo_v1(d.id) AND (d.modo_separacao='PEDIDO' OR pi.departamento=d.departamento) AND d.loja_id=p.loja_id AND EXISTS(SELECT 1 FROM jsonb_array_elements(ctx->'lojas') x WHERE x->>'id'=p.loja_id) AND bigmais_exp.producao_designacao_piloto_v1(d.id) AND (d.canal_inicio='ACOUGUE' OR (d.canal_inicio IS NULL AND d.iniciado_coletor_em IS NULL AND d.finalizado_em IS NULL AND d.situacao='RASCUNHO')) AND (coalesce(p_dados->>'pedido','')='' AND (d.finalizado_em IS NULL OR d.finalizado_em >= date_trunc('day',now() AT TIME ZONE 'America/Sao_Paulo') AT TIME ZONE 'America/Sao_Paulo') OR p.pedido_id=p_dados->>'pedido');
  RETURN jsonb_build_object('modo','GESTAO_ACOUGUE','homologacao',true,'itens',r,'pode_enviar',ctx->>'administrador'='true' OR (ctx->'acoes') ?& ARRAY['consultar_acougue_producao','gerenciar_sugestoes_acougue']::text[]);
 END IF;
 PERFORM pg_advisory_xact_lock(6192026,2);
 IF p_operacao='listar' AND NOT gestor THEN
  r:=public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,'listar',p_dados);
  SELECT coalesce(jsonb_agg(x||jsonb_build_object('canal_inicio',de.canal_inicio,'designacao_enviada_em',de.criado_em,'painel_preparo',bigmais_exp.producao_painel_preparo_v1(de.id),'aguardando_cliente',EXISTS(SELECT 1 FROM bigmais_exp.producao_acougue_sugestoes s WHERE s.designacao_id=de.id AND s.item_id=(x->>'item_id')::bigint AND s.situacao='PENDENTE' AND (s.decisao_cliente='AGUARDANDO' OR (s.decisao_cliente='APROVADA' AND s.quantidade_autorizada IS NULL))),'sugestoes',CASE WHEN p_canal='ACOUGUE' THEN coalesce((SELECT jsonb_agg(to_jsonb(s)-ARRAY['criado_por','concluido_por','decisao_por'] ORDER BY s.id) FROM bigmais_exp.producao_acougue_sugestoes s WHERE s.designacao_id=de.id AND s.item_id=(x->>'item_id')::bigint AND s.decisao_cliente='APROVADA' AND s.quantidade_autorizada IS NOT NULL),'[]') ELSE '[]'::jsonb END) ORDER BY ord),'[]') INTO produtos
  FROM jsonb_array_elements(r->'itens') WITH ORDINALITY t(x,ord) JOIN bigmais_exp.producao_designacoes de ON de.id=(x->>'designacao_id')::bigint
  WHERE (p_canal='COLETOR' AND de.canal_inicio IS DISTINCT FROM 'ACOUGUE') OR (p_canal='ACOUGUE' AND bigmais_exp.producao_painel_preparo_v1(de.id) AND (de.canal_inicio='ACOUGUE' OR (de.canal_inicio IS NULL AND de.iniciado_coletor_em IS NULL AND de.finalizado_em IS NULL AND NOT EXISTS(SELECT 1 FROM bigmais_exp.producao_designacao_itens z WHERE z.designacao_id=de.id AND z.iniciado_em IS NOT NULL))));
  RETURN jsonb_set(r,'{itens}',produtos)||CASE WHEN p_canal='ACOUGUE' THEN jsonb_build_object('coletor_habilitado',bigmais_exp.producao_canal_habilitado_v1(p_auth_id,'COLETOR')) ELSE '{}'::jsonb END;
 END IF;
 payload:=CASE WHEN p_operacao='conciliar' THEN p_dados->'registro' ELSE p_dados END;
 IF coalesce(payload->>'designacao_id','') !~ '^[1-9][0-9]{0,17}$' THEN RAISE EXCEPTION 'Designação inválida';END IF;
 did:=(payload->>'designacao_id')::bigint;
 SELECT * INTO d FROM bigmais_exp.producao_designacoes WHERE id=did FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Designação indisponível';END IF;
 IF gestor THEN
  a:=bigmais_exp.producao_autorizar_escrita_v2(p_auth_id,p_session_id,'gerenciar_acougue');
  PERFORM bigmais_exp.producao_exigir_designacao_v2(a,did,NULL);
  IF d.canal_inicio IS DISTINCT FROM 'ACOUGUE' THEN RAISE EXCEPTION 'Inicie a designação no painel do açougue';END IF;
 ELSE
  IF d.separador_auth_id<>p_auth_id OR (d.canal_inicio IS NOT NULL AND d.canal_inicio<>p_canal) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Designação de outra interface ou separador';END IF;
  IF p_canal='ACOUGUE' AND (NOT bigmais_exp.producao_painel_preparo_v1(d.id) OR EXISTS(SELECT 1 FROM bigmais_exp.producao_designacao_itens z JOIN bigmais_exp.pedidos_itens pi ON pi.id=z.item_id WHERE z.designacao_id=did AND z.ativo AND pi.departamento IS DISTINCT FROM CASE WHEN d.modo_separacao='PEDIDO' THEN z.departamento_origem ELSE d.departamento END) OR (d.canal_inicio IS NULL AND (d.iniciado_coletor_em IS NOT NULL OR EXISTS(SELECT 1 FROM bigmais_exp.producao_designacao_itens z WHERE z.designacao_id=did AND z.iniciado_em IS NOT NULL)))) THEN RAISE EXCEPTION 'Designação não elegível ao açougue';END IF;
  IF p_canal='ACOUGUE' AND p_operacao='abrir' AND NOT EXISTS(SELECT 1 FROM bigmais_exp.producao_designacao_itens z JOIN bigmais_exp.pedidos_itens pi ON pi.id=z.item_id JOIN bigmais_exp.pedidos p ON p.id=pi.pedido_pk WHERE z.designacao_id=did AND z.ativo AND p.data_prevista=(now() AT TIME ZONE 'America/Sao_Paulo')::date) THEN RAISE EXCEPTION 'Designação fora do dia vigente';END IF;
  IF p_operacao='abrir' THEN
   r:=public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,'abrir',p_dados);
   UPDATE bigmais_exp.producao_designacoes SET canal_inicio=coalesce(canal_inicio,p_canal) WHERE id=did;
   RETURN r;
  END IF;
  IF p_canal='COLETOR' THEN
   IF p_operacao IN ('iniciar','concluir','baixar','corrigir','conciliar','finalizar','finalizar_revisao') THEN
    r:=public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,p_operacao,p_dados);
    UPDATE bigmais_exp.producao_designacoes SET canal_inicio=coalesce(canal_inicio,'COLETOR') WHERE id=did AND iniciado_coletor_em IS NOT NULL;
    RETURN r;
   END IF;
   RETURN public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,p_operacao,p_dados);
  END IF;
  IF d.canal_inicio IS DISTINCT FROM 'ACOUGUE' THEN RAISE EXCEPTION 'Abra a designação antes de operar';END IF;
 END IF;
 IF d.situacao<>'RASCUNHO' OR d.finalizado_em IS NOT NULL THEN RAISE EXCEPTION 'Designação encerrada';END IF;
 IF NOT gestor AND p_operacao='finalizar' THEN
  IF EXISTS(SELECT 1 FROM bigmais_exp.producao_acougue_sugestoes s WHERE s.designacao_id=did AND s.situacao='PENDENTE') THEN RAISE EXCEPTION 'Existem sugestões pendentes';END IF;
  RETURN public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,'finalizar',p_dados);
 END IF;
 IF coalesce(p_dados->>'item_id','') !~ '^[1-9][0-9]{0,17}$' THEN RAISE EXCEPTION 'Item inválido';END IF;
 iid:=(p_dados->>'item_id')::bigint;
 SELECT * INTO i FROM bigmais_exp.producao_designacao_itens WHERE designacao_id=did AND item_id=iid AND ativo AND NOT origem_superada FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Item indisponível';END IF;
 IF gestor THEN PERFORM bigmais_exp.producao_exigir_designacao_v2(a,did,iid); END IF;
 -- Revalida origem do pedido e loja antes de aceitar qualquer sugestão ou baixa.
 IF NOT EXISTS(SELECT 1 FROM bigmais_exp.pedidos_itens pi JOIN bigmais_exp.pedidos p ON p.id=pi.pedido_pk WHERE pi.id=iid AND p.loja_id=d.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND pi.departamento=CASE WHEN d.modo_separacao='PEDIDO' THEN i.departamento_origem ELSE d.departamento END AND (d.modo_separacao IS DISTINCT FROM 'PEDIDO' OR i.rota_origem IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END) AND bigmais_exp.producao_painel_preparo_v1(d.id) AND pi.item_cortado IS NOT TRUE AND pi.qtd_origem>0 AND (gestor OR p.data_prevista=(now() AT TIME ZONE 'America/Sao_Paulo')::date) AND i.revisao_origem=md5((to_jsonb(pi)-'atualizado_em')::text)) THEN RAISE EXCEPTION 'Origem alterada; consulte a gestão';END IF;
 IF gestor THEN
  r:=public.bigmais_exp_producao_consulta_v2(p_auth_id,p_session_id,'acougue');
  IF NOT EXISTS(SELECT 1 FROM jsonb_array_elements(r->'itens') x WHERE x->>'designacao_id'=did::text AND x->>'item_id'=iid::text AND x->>'situacao_separacao' IN ('DESIGNADO','EM_SEPARACAO','DIVERGENCIA')) THEN RAISE EXCEPTION 'Item indisponível ou em revisão';END IF;
 ELSE
  r:=public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,'listar','{}');
  SELECT x INTO item FROM jsonb_array_elements(r->'itens') x WHERE x->>'designacao_id'=did::text AND x->>'item_id'=iid::text AND x->>'situacao_separacao' IN ('DESIGNADO','EM_SEPARACAO','DIVERGENCIA','SEPARADO');
  IF item IS NULL THEN RAISE EXCEPTION 'Item indisponível';END IF;
 END IF;

 IF gestor AND p_operacao='decidir_sugestao' THEN
  IF (p_dados-ARRAY['designacao_id','item_id','sugestao_id','decisao','quantidade_autorizada','observacao_autorizada'])<>'{}' OR coalesce(p_dados->>'sugestao_id','') !~ '^[1-9][0-9]{0,17}$' OR coalesce(p_dados->>'decisao','') NOT IN ('APROVADA','RECUSADA') THEN RAISE EXCEPTION 'Decisão inválida';END IF;
  sid:=(p_dados->>'sugestao_id')::bigint;
  SELECT * INTO sug FROM bigmais_exp.producao_acougue_sugestoes WHERE id=sid AND designacao_id=did AND item_id=iid FOR UPDATE;
  
  IF NOT FOUND OR sug.situacao<>'PENDENTE' OR NOT (sug.decisao_cliente='AGUARDANDO' OR (sug.decisao_cliente='APROVADA' AND sug.quantidade_autorizada IS NULL AND p_dados->>'decisao'='APROVADA')) THEN RAISE EXCEPTION 'Sugestão já decidida ou indisponível';END IF;
  IF p_dados->>'decisao'='APROVADA' THEN
   IF coalesce(p_dados->>'quantidade_autorizada','') !~ '^[0-9]{1,11}([.][0-9]{1,3})?$' OR jsonb_typeof(p_dados->'observacao_autorizada') IS DISTINCT FROM 'string' THEN RAISE EXCEPTION 'Informe quantidade e instruções de preparo autorizadas';END IF;
   qtd:=(p_dados->>'quantidade_autorizada')::numeric; obs:=btrim(p_dados->>'observacao_autorizada');
   IF qtd<=0 OR (sug.unidade='UN' AND qtd<>trunc(qtd)) OR length(obs)>300 THEN RAISE EXCEPTION 'Quantidade ou instruções inválidas';END IF;
  ELSE qtd:=NULL;obs:=NULL;END IF;

  UPDATE bigmais_exp.producao_acougue_sugestoes SET decisao_cliente=p_dados->>'decisao',decisao_em=clock_timestamp(),decisao_por=p_auth_id,quantidade_autorizada=qtd,observacao_autorizada=obs,
   situacao=CASE WHEN p_dados->>'decisao'='RECUSADA' THEN 'INDISPONIVEL' ELSE 'PENDENTE' END,
   concluido_em=CASE WHEN p_dados->>'decisao'='RECUSADA' THEN clock_timestamp() ELSE NULL END,
   concluido_por=CASE WHEN p_dados->>'decisao'='RECUSADA' THEN p_auth_id ELSE NULL END WHERE id=sid;
  RETURN jsonb_build_object('modo','DECISAO_CLIENTE','homologacao',true,'sugestao_id',sid::text);
 END IF;
 IF p_operacao='buscar' THEN
  codigo:=btrim(coalesce(p_dados->>'codigo',''));
  IF length(codigo) NOT BETWEEN 2 AND 100 OR (p_dados-ARRAY['designacao_id','item_id','codigo'])<>'{}' THEN RAISE EXCEPTION 'Pesquisa inválida';END IF;
  SELECT coalesce(jsonb_agg(to_jsonb(c) ORDER BY c.prioridade,c.descricao,c.sku),'[]') INTO produtos FROM (SELECT DISTINCT pr.sku,pr.ean,pr.descricao,CASE pr.unidade WHEN 'PESO' THEN 'KG' ELSE 'UN' END unidade, CASE WHEN pr.sku=codigo OR pr.ean=codigo THEN 0 WHEN pr.unidade='PESO' AND pr.ean ~ '^[0-9]{2,32}$' AND codigo ~ '^[0-9]+$' AND (left(pr.ean,-1)=codigo OR (ltrim(left(pr.ean,-1),'0')<>'' AND ltrim(left(pr.ean,-1),'0')=ltrim(codigo,'0'))) THEN 1 ELSE 2 END prioridade FROM bigmais_exp.produtos pr WHERE pr.unidade IN ('PESO','UNIDADE') AND pr.sku~'^[0-9]{1,32}$' AND coalesce(pr.ean,'')<>'' AND NOT (pr.sku BETWEEN '990001' AND '990035' AND length(pr.sku)=6) AND pr.sku<>(SELECT pi.sku FROM bigmais_exp.pedidos_itens pi WHERE pi.id=iid) AND (pr.sku=codigo OR pr.ean=codigo OR (pr.unidade='PESO' AND pr.ean ~ '^[0-9]{2,32}$' AND codigo ~ '^[0-9]+$' AND (left(pr.ean,-1)=codigo OR (ltrim(left(pr.ean,-1),'0')<>'' AND ltrim(left(pr.ean,-1),'0')=ltrim(codigo,'0')))) OR position(lower(codigo) in lower(pr.descricao))>0) ORDER BY prioridade,pr.descricao,pr.sku LIMIT 30) c;
  RETURN jsonb_build_object('modo','CATALOGO_ACOUGUE','homologacao',true,'produtos',produtos);
 END IF;
 IF p_operacao IN ('enviar','baixar') THEN
  IF (p_operacao='enviar' AND NOT gestor) OR (p_operacao='baixar' AND gestor) THEN RAISE EXCEPTION 'Operação inválida';END IF;
  IF gestor AND (i.concluido_em IS NULL OR coalesce(i.quantidade_separada,0)>=i.quantidade) THEN RAISE EXCEPTION 'Registre a falta do original antes de sugerir';END IF;
  IF i.concluido_em IS NOT NULL AND (p_operacao='baixar' OR i.quantidade_separada>=i.quantidade) THEN RAISE EXCEPTION 'Item já registrado';END IF;
  IF EXISTS(SELECT 1 FROM bigmais_exp.producao_acougue_sugestoes s WHERE s.designacao_id=did AND s.item_id=iid AND s.situacao IN ('PENDENTE','PREPARADO')) THEN RAISE EXCEPTION 'Já existe alternativa pendente ou preparada';END IF;
  codigo:=btrim(coalesce(p_dados->>'sugestao',''));
  obs:=btrim(coalesce(p_dados->>'motivo',''));
  IF length(obs)>300 OR length(coalesce(p_dados->>'observacao_sugestao',''))>300 THEN RAISE EXCEPTION 'Observação inválida';END IF;
  IF codigo<>'' THEN
   SELECT jsonb_agg(to_jsonb(c)) INTO produtos FROM (SELECT DISTINCT pr.sku,pr.ean,pr.descricao,CASE pr.unidade WHEN 'PESO' THEN 'KG' ELSE 'UN' END unidade FROM bigmais_exp.produtos pr WHERE pr.sku=codigo AND pr.unidade IN ('PESO','UNIDADE') AND coalesce(pr.ean,'')<>'' AND NOT (pr.sku BETWEEN '990001' AND '990035' AND length(pr.sku)=6) AND pr.sku<>(SELECT pi.sku FROM bigmais_exp.pedidos_itens pi WHERE pi.id=iid)) c;
   IF coalesce(jsonb_array_length(produtos),0)<>1 THEN RAISE EXCEPTION 'Sugestão inválida ou ambígua';END IF;
   prod:=produtos->0;
   IF coalesce(p_dados->>'quantidade_sugestao','') ~ '^[0-9]{1,11}([.][0-9]{1,3})?$' THEN qtd:=(p_dados->>'quantidade_sugestao')::numeric;
   ELSIF NOT gestor AND coalesce(p_dados->>'quantidade_sugestao','')='' THEN qtd:=NULL; ELSIF prod->>'unidade'=i.unidade THEN qtd:=i.quantidade-coalesce(i.quantidade_separada,0); ELSE RAISE EXCEPTION 'Informe quantidade da alternativa';END IF;
   IF qtd<=0 OR (prod->>'unidade'='UN' AND qtd<>trunc(qtd)) THEN RAISE EXCEPTION 'Quantidade inválida';END IF;
  ELSIF gestor THEN RAISE EXCEPTION 'Informe um produto';END IF;
  IF NOT gestor THEN
   IF coalesce(p_dados->>'quantidade','') !~ '^[0-9]{1,11}([.][0-9]{1,3})?$' THEN RAISE EXCEPTION 'Quantidade inválida';END IF;
   IF p_dados->>'quantidade' NOT IN ('0',i.quantidade::text) AND (p_dados->>'quantidade')::numeric IS DISTINCT FROM i.quantidade THEN RAISE EXCEPTION 'Quantidade inválida';END IF;
   IF codigo<>'' AND (p_dados->>'quantidade')::numeric<>0 THEN RAISE EXCEPTION 'Alternativa somente para falta';END IF;
   r:=public.bigmais_exp_producao_coletor_v1(p_auth_id,p_session_id,'baixar',jsonb_build_object('designacao_id',did::text,'item_id',iid::text,'quantidade',p_dados->>'quantidade','motivo',obs,'sugestao',''));
  ELSE r:=jsonb_build_object('modo','SUGESTAO_ENVIADA','homologacao',true); END IF;
  IF codigo<>'' THEN
   INSERT INTO bigmais_exp.producao_acougue_sugestoes(designacao_id,item_id,sku,ean,descricao,unidade,quantidade,observacao,origem,criado_por) VALUES(did,iid,prod->>'sku',prod->>'ean',prod->>'descricao',prod->>'unidade',qtd,btrim(coalesce(p_dados->>'observacao_sugestao','')),p_canal,p_auth_id) RETURNING id INTO sid;
   r:=r||jsonb_build_object('sugestao_id',sid::text);
  END IF;
  RETURN r;
 END IF;
 IF NOT gestor AND p_operacao='resolver' THEN
  IF coalesce(p_dados->>'sugestao_id','') !~ '^[1-9][0-9]{0,17}$' OR p_dados->>'situacao' NOT IN ('PREPARADO','INDISPONIVEL') THEN RAISE EXCEPTION 'Sugestão inválida';END IF;
  sid:=(p_dados->>'sugestao_id')::bigint;
  SELECT * INTO sug FROM bigmais_exp.producao_acougue_sugestoes WHERE id=sid AND designacao_id=did AND item_id=iid FOR UPDATE;
  
  IF NOT FOUND OR sug.situacao<>'PENDENTE' OR sug.decisao_cliente<>'APROVADA' OR sug.quantidade_autorizada IS NULL THEN RAISE EXCEPTION 'Sugestão ainda não liberada ou já resolvida';END IF;
  IF p_dados->>'decisao_em' IS NULL OR (p_dados->>'decisao_em')::timestamptz IS DISTINCT FROM sug.decisao_em THEN RAISE EXCEPTION 'Instruções alteradas. Atualize o painel antes de registrar';END IF;

  IF i.concluido_em IS NULL OR i.quantidade_separada>=i.quantidade THEN RAISE EXCEPTION 'Registre a falta do original antes da alternativa';END IF;
  UPDATE bigmais_exp.producao_acougue_sugestoes SET situacao=p_dados->>'situacao',concluido_em=clock_timestamp(),concluido_por=p_auth_id WHERE id=sid;
  RETURN jsonb_build_object('modo','SUGESTAO_RESOLVIDA','homologacao',true,'sugestao_id',sid::text);
 END IF;
 RAISE EXCEPTION 'Operação inválida';
END $function$;

CREATE OR REPLACE FUNCTION bigmais_exp.producao_autorizar_escrita_v2(p_ator uuid, p_sessao uuid, p_operacao text)
 RETURNS bigmais_exp.acessos_auth_exp
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE a bigmais_exp.acessos_auth_exp%ROWTYPE; requisitos text[];
BEGIN
 requisitos:=CASE p_operacao
 WHEN 'designar' THEN ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']
 WHEN 'cancelar' THEN ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']
 WHEN 'complementar' THEN ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']
 WHEN 'conferir_retirada' THEN ARRAY['consultar_designacoes_producao','conferir_retiradas_producao']
 WHEN 'gerenciar_acougue' THEN ARRAY['consultar_acougue_producao','gerenciar_sugestoes_acougue']::text[]
 WHEN 'importar' THEN ARRAY['importar_pedidos_producao']
 ELSE NULL END;
 IF requisitos IS NULL THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Operação não autorizada';END IF;
 PERFORM 1 FROM auth.sessions s WHERE s.id=p_sessao AND s.user_id=p_ator AND (s.not_after IS NULL OR s.not_after>clock_timestamp()) FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Operação não autorizada';END IF;
 SELECT x.* INTO a FROM bigmais_exp.acessos_auth_exp x WHERE x.auth_id=p_ator AND x.ativo FOR SHARE;
 IF NOT FOUND OR NOT ((a.tipo_acesso='admin' AND a.perfil='admin' AND 'gerenciar_usuarios'=ANY(a.acoes)) OR
 (a.tipo_acesso='operacional' AND a.perfil IN ('atendimento','financeiro') AND NOT ('gerenciar_usuarios'=ANY(a.acoes)) AND requisitos <@ a.acoes))
 THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Operação não autorizada';END IF;
 RETURN a;
END $function$;

CREATE OR REPLACE FUNCTION public.bigmais_exp_producao_consulta_v2(p_auth_id uuid, p_session_id uuid, p_area text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
 SET statement_timeout TO '55s'
AS $function$
DECLARE v_acesso bigmais_exp.acessos_auth_exp%ROWTYPE; v_result jsonb; v_rev bigint; v_acao text; v_raiz boolean; v_lojas text[];
BEGIN
 v_acao:=CASE p_area WHEN 'departamentos' THEN 'consultar_separacao_producao' WHEN 'designacoes' THEN 'consultar_designacoes_producao' WHEN 'acougue' THEN 'consultar_acougue_producao' WHEN 'mapas' THEN 'emitir_mapas_producao' WHEN 'relatorio' THEN 'consultar_relatorios_producao' ELSE NULL END;
 SELECT a.* INTO v_acesso FROM bigmais_exp.acessos_auth_exp a JOIN auth.sessions s ON s.user_id=a.auth_id
 WHERE a.auth_id=p_auth_id AND s.id=p_session_id AND (s.not_after IS NULL OR s.not_after>now()) AND a.ativo;
 IF NOT FOUND OR v_acao IS NULL THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Consulta não autorizada'; END IF;
 IF NOT bigmais_exp.producao_piloto_real_ativo() THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Operação oficial não habilitada';END IF;
 v_raiz:=v_acesso.perfil='admin' AND v_acesso.tipo_acesso='admin' AND 'gerenciar_usuarios'=ANY(v_acesso.acoes);
 IF NOT v_raiz AND NOT (v_acesso.tipo_acesso='operacional' AND v_acesso.perfil IN ('atendimento','financeiro') AND NOT ('gerenciar_usuarios'=ANY(v_acesso.acoes)) AND v_acao=ANY(v_acesso.acoes)) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Consulta não autorizada'; END IF;
 SELECT coalesce(array_agg(l.id),ARRAY[]::text[]) INTO v_lojas FROM bigmais_exp.lojas l WHERE bigmais_exp.loja_no_escopo_exp(v_acesso.perfil,v_acesso.loja_id,v_acesso.lojas_adicionais,'Loja '||l.numero||' - '||l.nome);
 SELECT coalesce(max(id),0) INTO v_rev FROM bigmais_exp.importacoes_pedidos WHERE status='CONCLUIDA';
  WITH base AS (
   SELECT i.id::text item_id,p.loja_id,'Loja '||l.numero||' - '||l.nome loja,p.pedido_id,p.pedido_erp,p.data_prevista,p.status_origem,p.modalidade,CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END rota,p.turno,
   i.sku,i.ean,i.descricao,i.departamento,coalesce(di.grupo_origem,bigmais_exp.producao_grupo_item_v1(p.loja_id,i.departamento,i.sku,di.designacao_id)) grupo_separacao,i.unidade,i.qtd_original,i.qtd_origem,i.item_incluido,i.item_ajustado,i.item_cortado,i.observacao,
   di.designacao_id::text designacao_id,d.canal_inicio canal_inicio,d.modo_separacao modo_separacao,d.separador_auth_id::text separador_id,a.nome separador,di.quantidade quantidade_designada,di.unidade unidade_designada,di.iniciado_em,di.concluido_em,di.quantidade_separada,di.motivo_divergencia,di.sugestao_sku,di.sugestao_ean,di.sugestao_descricao,d.finalizado_em,d.iniciado_coletor_em,di.revisao_execucao,(di.concluido_por=d.separador_auth_id) concluido_pelo_separador,
   di.origem_superada,di.complemento_de::text complemento_de,di.saldo_anterior,di.alvo_origem,(coalesce(di.saldo_anterior,0)+coalesce(di.quantidade_separada,0)-coalesce(di.retirado_acumulado,0)) saldo_separado_acumulado,md5(jsonb_build_array(to_jsonb(i)-ARRAY['atualizado_em','preco_venda','valor_original','valor_origem','desconto'],p.status_origem,p.loja_id,p.rota,p.modalidade,p.data_prevista)::text) revisao_conferencia,
   di.retirado_acumulado,di.alvo_conferido,di.revisao_conferida,di.historico_retiradas,jsonb_array_length(di.historico_conciliacoes) conciliacoes_fisicas,di.registro_encerramento,
   CASE WHEN d.finalizado_em IS NOT NULL THEN NULL WHEN (di.item_id IS NOT NULL AND di.ativo AND NOT di.origem_superada AND d.finalizado_em IS NOT NULL AND d.situacao='RASCUNHO' AND di.concluido_em IS NOT NULL AND di.quantidade_separada IS NOT NULL AND d.loja_id=p.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND i.item_cortado IS TRUE AND i.qtd_origem=0 AND p.status_origem IN ('PAGAMENTO AUTORIZADO','EM SEPARACAO','AGUARDANDO LIBERACAO','EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA') AND ((di.sugestao_sku IS NULL AND di.sugestao_ean IS NULL AND di.sugestao_descricao IS NULL AND (coalesce(di.saldo_anterior,0)+di.quantidade_separada-coalesce(di.retirado_acumulado,0))>0) OR (di.quantidade_separada=0 AND coalesce(di.saldo_anterior,0)=0 AND coalesce(di.retirado_acumulado,0)=0 AND di.complemento_de IS NULL AND di.sugestao_sku IS NOT NULL AND di.sugestao_sku<>i.sku AND (SELECT count(*) FROM bigmais_exp.pedidos_itens sub WHERE sub.pedido_pk=i.pedido_pk AND sub.sku=di.sugestao_sku AND sub.item_incluido IS TRUE AND sub.item_cortado IS NOT TRUE AND sub.qtd_origem>0)=1))) THEN 'CONFERIR' WHEN di.item_id IS NOT NULL AND NOT di.origem_superada AND d.loja_id=p.loja_id AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND ((p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND i.qtd_origem<coalesce(di.alvo_conferido,di.alvo_origem,di.quantidade))) AND di.sugestao_sku IS NULL AND ((CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)=0 OR i.unidade='UN' OR coalesce(i.observacao,'') !~* '^[[:space:]]*[0-9]+[[:space:]]+unidade') AND (p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) AND d.iniciado_coletor_em IS NULL AND d.finalizado_em IS NULL AND di.iniciado_em IS NULL AND di.concluido_em IS NULL AND di.complemento_de IS NULL AND d.situacao='RASCUNHO' THEN 'LIBERAR' WHEN di.item_id IS NOT NULL AND NOT di.origem_superada AND d.loja_id=p.loja_id AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND ((p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND i.qtd_origem<coalesce(di.alvo_conferido,di.alvo_origem,di.quantidade))) AND di.sugestao_sku IS NULL AND ((CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)=0 OR i.unidade='UN' OR coalesce(i.observacao,'') !~* '^[[:space:]]*[0-9]+[[:space:]]+unidade') AND d.finalizado_em IS NOT NULL AND di.concluido_em IS NOT NULL THEN 'CONFERIR' ELSE NULL END acao_retirada,
   CASE WHEN d.finalizado_em IS NOT NULL THEN NULL WHEN (di.item_id IS NOT NULL AND di.ativo AND NOT di.origem_superada AND d.finalizado_em IS NOT NULL AND d.situacao='RASCUNHO' AND di.concluido_em IS NOT NULL AND di.quantidade_separada IS NOT NULL AND d.loja_id=p.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND i.item_cortado IS TRUE AND i.qtd_origem=0 AND p.status_origem IN ('PAGAMENTO AUTORIZADO','EM SEPARACAO','AGUARDANDO LIBERACAO','EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA') AND ((di.sugestao_sku IS NULL AND di.sugestao_ean IS NULL AND di.sugestao_descricao IS NULL AND (coalesce(di.saldo_anterior,0)+di.quantidade_separada-coalesce(di.retirado_acumulado,0))>0) OR (di.quantidade_separada=0 AND coalesce(di.saldo_anterior,0)=0 AND coalesce(di.retirado_acumulado,0)=0 AND di.complemento_de IS NULL AND di.sugestao_sku IS NOT NULL AND di.sugestao_sku<>i.sku AND (SELECT count(*) FROM bigmais_exp.pedidos_itens sub WHERE sub.pedido_pk=i.pedido_pk AND sub.sku=di.sugestao_sku AND sub.item_incluido IS TRUE AND sub.item_cortado IS NOT TRUE AND sub.qtd_origem>0)=1))) THEN (coalesce(di.saldo_anterior,0)+di.quantidade_separada-coalesce(di.retirado_acumulado,0)) WHEN di.item_id IS NOT NULL AND NOT di.origem_superada AND d.loja_id=p.loja_id AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND ((p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND i.qtd_origem<coalesce(di.alvo_conferido,di.alvo_origem,di.quantidade))) AND di.sugestao_sku IS NULL AND ((CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)=0 OR i.unidade='UN' OR coalesce(i.observacao,'') !~* '^[[:space:]]*[0-9]+[[:space:]]+unidade') AND d.finalizado_em IS NOT NULL AND di.concluido_em IS NOT NULL THEN greatest(0,(coalesce(di.saldo_anterior,0)+coalesce(di.quantidade_separada,0)-coalesce(di.retirado_acumulado,0))-(CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)) WHEN di.item_id IS NOT NULL AND NOT di.origem_superada AND d.loja_id=p.loja_id AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND ((p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND i.qtd_origem<coalesce(di.alvo_conferido,di.alvo_origem,di.quantidade))) AND di.sugestao_sku IS NULL AND ((CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)=0 OR i.unidade='UN' OR coalesce(i.observacao,'') !~* '^[[:space:]]*[0-9]+[[:space:]]+unidade') AND (p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) AND d.iniciado_coletor_em IS NULL AND d.finalizado_em IS NULL AND di.iniciado_em IS NULL AND di.concluido_em IS NULL AND di.complemento_de IS NULL AND d.situacao='RASCUNHO' THEN 0 ELSE NULL END quantidade_retirar,
   CASE WHEN d.finalizado_em IS NOT NULL THEN NULL WHEN (di.item_id IS NOT NULL AND di.ativo AND NOT di.origem_superada AND d.finalizado_em IS NOT NULL AND d.situacao='RASCUNHO' AND di.concluido_em IS NOT NULL AND di.quantidade_separada IS NOT NULL AND d.loja_id=p.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND i.item_cortado IS TRUE AND i.qtd_origem=0 AND p.status_origem IN ('PAGAMENTO AUTORIZADO','EM SEPARACAO','AGUARDANDO LIBERACAO','EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA') AND ((di.sugestao_sku IS NULL AND di.sugestao_ean IS NULL AND di.sugestao_descricao IS NULL AND (coalesce(di.saldo_anterior,0)+di.quantidade_separada-coalesce(di.retirado_acumulado,0))>0) OR (di.quantidade_separada=0 AND coalesce(di.saldo_anterior,0)=0 AND coalesce(di.retirado_acumulado,0)=0 AND di.complemento_de IS NULL AND di.sugestao_sku IS NOT NULL AND di.sugestao_sku<>i.sku AND (SELECT count(*) FROM bigmais_exp.pedidos_itens sub WHERE sub.pedido_pk=i.pedido_pk AND sub.sku=di.sugestao_sku AND sub.item_incluido IS TRUE AND sub.item_cortado IS NOT TRUE AND sub.qtd_origem>0)=1))) THEN 0::numeric WHEN di.item_id IS NOT NULL AND NOT di.origem_superada AND d.loja_id=p.loja_id AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND ((p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND i.qtd_origem<coalesce(di.alvo_conferido,di.alvo_origem,di.quantidade))) AND di.sugestao_sku IS NULL AND ((CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)=0 OR i.unidade='UN' OR coalesce(i.observacao,'') !~* '^[[:space:]]*[0-9]+[[:space:]]+unidade') AND d.finalizado_em IS NOT NULL AND di.concluido_em IS NOT NULL OR di.item_id IS NOT NULL AND NOT di.origem_superada AND d.loja_id=p.loja_id AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND ((p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND i.qtd_origem<coalesce(di.alvo_conferido,di.alvo_origem,di.quantidade))) AND di.sugestao_sku IS NULL AND ((CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)=0 OR i.unidade='UN' OR coalesce(i.observacao,'') !~* '^[[:space:]]*[0-9]+[[:space:]]+unidade') AND (p.status_origem='CANCELADO' OR (p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (i.item_cortado IS TRUE OR i.qtd_origem<=0))) AND d.iniciado_coletor_em IS NULL AND d.finalizado_em IS NULL AND di.iniciado_em IS NULL AND di.concluido_em IS NULL AND di.complemento_de IS NULL AND d.situacao='RASCUNHO' THEN (CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END) ELSE NULL END alvo_retirada,
   CASE WHEN d.finalizado_em IS NOT NULL THEN NULL WHEN di.item_id IS NOT NULL AND NOT di.origem_superada AND d.finalizado_em IS NOT NULL AND di.concluido_em IS NOT NULL AND d.loja_id=p.loja_id AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0
   AND i.qtd_origem>coalesce(di.alvo_conferido,di.alvo_origem,di.quantidade) AND i.qtd_origem>(coalesce(di.saldo_anterior,0)+coalesce(di.quantidade_separada,0)-coalesce(di.retirado_acumulado,0))
   AND di.sugestao_sku IS NULL AND (i.unidade='UN' OR coalesce(i.observacao,'') !~* '^[[:space:]]*[0-9]+[[:space:]]+unidade')
   AND a.ativo IS TRUE AND bigmais_exp.loja_no_escopo_exp(a.perfil,a.loja_id,a.lojas_adicionais,'Loja '||l.numero||' - '||l.nome)
   THEN i.qtd_origem-(coalesce(di.saldo_anterior,0)+coalesce(di.quantidade_separada,0)-coalesce(di.retirado_acumulado,0)) ELSE NULL END quantidade_complementar,
   CASE WHEN d.finalizado_em IS NOT NULL AND di.item_id IS NOT NULL AND d.situacao='RASCUNHO' THEN
     coalesce(di.registro_encerramento->>'situacao_separacao',CASE WHEN di.concluido_em IS NULL OR di.quantidade_separada IS NULL THEN 'NAO_ELEGIVEL' WHEN di.quantidade_separada=di.quantidade OR (di.unidade='KG' AND di.quantidade_separada>di.quantidade) THEN 'SEPARADO' ELSE 'DIVERGENCIA' END)
   WHEN di.origem_superada AND d.finalizado_em IS NOT NULL AND di.concluido_em IS NOT NULL THEN CASE WHEN (di.quantidade_separada=di.quantidade OR (di.unidade='KG' AND di.quantidade_separada>di.quantidade)) THEN 'SEPARADO' ELSE 'DIVERGENCIA' END
   WHEN (di.item_id IS NOT NULL AND di.ativo AND NOT di.origem_superada AND d.situacao='RASCUNHO' AND di.concluido_em IS NOT NULL AND di.quantidade_separada IS NOT NULL AND di.complemento_de IS NULL AND d.loja_id=p.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND (d.finalizado_em IS NOT NULL OR (a.ativo IS TRUE AND bigmais_exp.loja_no_escopo_exp(a.perfil,a.loja_id,a.lojas_adicionais,'Loja '||l.numero||' - '||l.nome))) AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND p.status_origem IN ('PAGAMENTO AUTORIZADO','EM SEPARACAO','AGUARDANDO LIBERACAO','EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA','ENTREGUE') AND coalesce(di.saldo_anterior,0)=0 AND coalesce(di.retirado_acumulado,0)=0 AND i.item_cortado IS NOT TRUE AND i.item_ajustado IS TRUE AND i.qtd_origem>0 AND di.quantidade_separada=i.qtd_origem AND di.sugestao_sku IS NULL AND di.sugestao_ean IS NULL AND di.sugestao_descricao IS NULL) THEN 'SEPARADO'
   WHEN (di.item_id IS NOT NULL AND di.ativo AND NOT di.origem_superada AND d.situacao='RASCUNHO' AND di.concluido_em IS NOT NULL AND di.quantidade_separada IS NOT NULL AND di.complemento_de IS NULL AND d.loja_id=p.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND (d.finalizado_em IS NOT NULL OR (a.ativo IS TRUE AND bigmais_exp.loja_no_escopo_exp(a.perfil,a.loja_id,a.lojas_adicionais,'Loja '||l.numero||' - '||l.nome))) AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND p.status_origem IN ('PAGAMENTO AUTORIZADO','EM SEPARACAO','AGUARDANDO LIBERACAO','EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA','ENTREGUE') AND coalesce(di.saldo_anterior,0)=0 AND coalesce(di.retirado_acumulado,0)=0 AND di.quantidade_separada=0 AND ((i.item_cortado IS TRUE AND i.qtd_origem=0) OR (i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND di.sugestao_sku IS NOT NULL AND di.sugestao_sku<>i.sku))) THEN 'DIVERGENCIA'
   WHEN di.item_id IS NOT NULL AND d.finalizado_em IS NOT NULL AND di.concluido_em IS NOT NULL AND di.revisao_conferida=md5(jsonb_build_array(to_jsonb(i)-ARRAY['atualizado_em','preco_venda','valor_original','valor_origem','desconto'],p.status_origem,p.loja_id,p.rota,p.modalidade,p.data_prevista)::text) AND di.revisao_origem=md5((to_jsonb(i)-'atualizado_em')::text) THEN CASE WHEN (di.quantidade_separada=di.quantidade OR (di.unidade='KG' AND di.quantidade_separada>di.quantidade)) THEN 'SEPARADO' ELSE 'DIVERGENCIA' END
   WHEN (di.item_id IS NOT NULL AND di.ativo AND NOT di.origem_superada AND d.finalizado_em IS NOT NULL AND d.situacao='RASCUNHO' AND di.concluido_em IS NOT NULL AND di.quantidade_separada IS NOT NULL AND d.loja_id=p.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END)=i.departamento AND di.unidade=i.unidade AND (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS NOT DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END AND i.item_cortado IS TRUE AND i.qtd_origem=0 AND di.quantidade_separada=0 AND coalesce(di.saldo_anterior,0)=0 AND coalesce(di.retirado_acumulado,0)=0 AND ((di.sugestao_sku IS NULL AND di.sugestao_ean IS NULL AND di.sugestao_descricao IS NULL) OR (di.sugestao_sku IS NOT NULL AND di.sugestao_sku<>i.sku AND (SELECT count(*) FROM bigmais_exp.pedidos_itens sub WHERE sub.pedido_pk=i.pedido_pk AND sub.sku=di.sugestao_sku AND sub.item_incluido IS TRUE AND sub.item_cortado IS NOT TRUE AND sub.qtd_origem>0)=1 AND NOT EXISTS (SELECT 1 FROM bigmais_exp.pedidos_itens sub JOIN bigmais_exp.producao_designacao_itens si ON si.item_id=sub.id AND si.ativo WHERE sub.pedido_pk=i.pedido_pk AND sub.sku=di.sugestao_sku AND si.concluido_em IS NULL))) AND di.complemento_de IS NULL AND p.status_origem IN ('PAGAMENTO AUTORIZADO','EM SEPARACAO','AGUARDANDO LIBERACAO','EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA','ENTREGUE')) THEN 'DIVERGENCIA'
   WHEN di.item_id IS NOT NULL AND di.alvo_conferido IS NOT NULL AND p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND (CASE WHEN p.status_origem='CANCELADO' OR i.item_cortado IS TRUE OR i.qtd_origem<=0 THEN 0::numeric ELSE i.qtd_origem END)<>di.alvo_conferido THEN 'REVISAR'
   WHEN di.item_id IS NOT NULL AND (di.revisao_origem<>md5((to_jsonb(i)-'atualizado_em')::text) OR (d.finalizado_em IS NULL AND (a.ativo IS NOT TRUE OR NOT bigmais_exp.loja_no_escopo_exp(a.perfil,a.loja_id,a.lojas_adicionais,'Loja '||l.numero||' - '||l.nome))) OR d.loja_id<>p.loja_id OR (CASE WHEN d.modo_separacao='PEDIDO' THEN di.departamento_origem ELSE d.departamento END) IS DISTINCT FROM i.departamento OR (CASE WHEN d.modo_separacao='PEDIDO' THEN di.rota_origem ELSE d.rota_retirada END) IS DISTINCT FROM CASE WHEN p.modalidade='RETIRADA' THEN 'RETIRADA' ELSE p.rota END OR (p.status_origem NOT IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND NOT (di.concluido_em IS NOT NULL AND p.status_origem IN ('EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA','ENTREGUE'))) OR p.arquivo_id IS NOT NULL) THEN 'REVISAR'
   WHEN di.concluido_em IS NOT NULL THEN CASE WHEN (di.quantidade_separada=di.quantidade OR (di.unidade='KG' AND di.quantidade_separada>di.quantidade)) THEN 'SEPARADO' ELSE 'DIVERGENCIA' END
   WHEN di.iniciado_em IS NOT NULL THEN 'EM_SEPARACAO'
   WHEN di.item_id IS NOT NULL THEN 'DESIGNADO'
   WHEN di.item_id IS NULL AND i.item_incluido IS TRUE AND i.item_cortado IS NOT TRUE AND i.qtd_origem>0 AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL AND p.status_origem IN ('PAGAMENTO AUTORIZADO','EM SEPARACAO','AGUARDANDO LIBERACAO','EM FATURAMENTO','PRONTO PARA ENTREGA','DISPONIVEL PARA RETIRADA','ENTREGUE') THEN 'SEPARADO'
   WHEN p.status_origem IN (SELECT unnest(bigmais_exp.producao_status_elegiveis_v1())) AND i.qtd_origem>0 AND i.item_cortado IS NOT TRUE AND i.departamento IS NOT NULL AND btrim(i.departamento)<>'' AND (p.modalidade='RETIRADA' OR nullif(btrim(p.rota),'') IS NOT NULL) THEN 'PENDENTE'
   ELSE 'NAO_ELEGIVEL' END situacao_separacao
   FROM bigmais_exp.pedidos_itens i JOIN bigmais_exp.pedidos p ON p.id=i.pedido_pk JOIN bigmais_exp.lojas l ON l.id=p.loja_id JOIN bigmais_exp.importacoes_pedidos imp ON imp.id=p.ultima_importacao_id AND imp.status='CONCLUIDA'
   LEFT JOIN bigmais_exp.producao_designacao_itens di ON di.item_id=i.id AND di.ativo LEFT JOIN bigmais_exp.producao_designacoes d ON d.id=di.designacao_id LEFT JOIN bigmais_exp.producao_identidades_separacao_v1 a ON a.auth_id=d.separador_auth_id
   WHERE p.arquivo_id IS NULL AND (NOT bigmais_exp.producao_piloto_real_ativo() OR p.data_prevista BETWEEN (now() AT TIME ZONE 'America/Sao_Paulo')::date - 1 AND (now() AT TIME ZONE 'America/Sao_Paulo')::date + 1) AND (bigmais_exp.producao_piloto_real_ativo() AND bigmais_exp.producao_lote_piloto_v1(imp.resumo,p.loja_id))
  AND bigmais_exp.loja_no_escopo_exp(v_acesso.perfil,v_acesso.loja_id,v_acesso.lojas_adicionais,'Loja '||l.numero||' - '||l.nome)
  AND (d.id IS NULL OR d.loja_id=p.loja_id)
  )
  SELECT jsonb_build_object('modo','DEPARTAMENTOS','homologacao',true,'status_elegiveis',bigmais_exp.producao_status_elegiveis_v1(),'revisao',v_rev::text,
    'itens',(SELECT coalesce(jsonb_agg(to_jsonb(b) ORDER BY b.loja_id,b.departamento,b.rota,b.pedido_id,b.sku),'[]') FROM base b),
    'colaboradores',CASE WHEN p_area='departamentos' AND (v_raiz OR ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']::text[] <@ v_acesso.acoes) THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',a.auth_id::text,'nome',a.nome,'lojas',(SELECT coalesce(jsonb_agg(l.id ORDER BY l.id),'[]') FROM bigmais_exp.lojas l WHERE l.id=ANY(a.lojas_adicionais) AND l.id=ANY(v_lojas))) ORDER BY a.nome,a.auth_id),'[]') FROM bigmais_exp.producao_identidades_separacao_v1 a WHERE a.ativo AND a.nome IS NOT NULL AND a.lojas_adicionais && v_lojas) ELSE '[]'::jsonb END,
    'habilitacoes','[]'::jsonb,
    'designacoes',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',d.id::text,'loja_id',d.loja_id,'canal_inicio',d.canal_inicio,'departamento',d.departamento,'rota',d.rota_retirada,'modo_separacao',d.modo_separacao,'separador',a.nome,'situacao',d.situacao,'criado_em',d.criado_em,'motivo_encerramento_admin',d.motivo_encerramento_admin,'finalizado_em',d.finalizado_em,'separador_id',d.separador_auth_id::text,'loja_nome','Loja '||ld.numero||' - '||ld.nome,'previsoes',(SELECT coalesce(jsonb_agg(DISTINCT p.data_prevista),'[]'::jsonb) FROM bigmais_exp.producao_designacao_itens di JOIN bigmais_exp.pedidos_itens i ON i.id=di.item_id JOIN bigmais_exp.pedidos p ON p.id=i.pedido_pk WHERE di.designacao_id=d.id AND p.loja_id=d.loja_id AND p.data_prevista IS NOT NULL),'pedidos_total',(SELECT count(DISTINCT p.id) FROM bigmais_exp.producao_designacao_itens di JOIN bigmais_exp.pedidos_itens i ON i.id=di.item_id JOIN bigmais_exp.pedidos p ON p.id=i.pedido_pk WHERE di.designacao_id=d.id AND p.loja_id=d.loja_id),'itens',(SELECT count(*) FROM bigmais_exp.producao_designacao_itens di WHERE di.designacao_id=d.id AND (di.ativo OR d.situacao='CANCELADA')),'retiradas',(SELECT count(*) FROM bigmais_exp.producao_designacao_itens di WHERE di.designacao_id=d.id AND jsonb_array_length(di.historico_retiradas)>0)) ORDER BY d.id DESC),'[]') FROM bigmais_exp.producao_designacoes d LEFT JOIN bigmais_exp.producao_identidades_separacao_v1 a ON a.auth_id=d.separador_auth_id JOIN bigmais_exp.lojas ld ON ld.id=d.loja_id WHERE (bigmais_exp.producao_piloto_real_ativo() AND bigmais_exp.producao_designacao_piloto_v1(d.id)) AND bigmais_exp.loja_no_escopo_exp(v_acesso.perfil,v_acesso.loja_id,v_acesso.lojas_adicionais,'Loja '||ld.numero||' - '||ld.nome)))

 INTO v_result;
 -- Projeção por área. A resposta antiga integral permanece na RPC v1 para o administrador.
 -- Não expor histórico de outros usuários, IDs de habilitação nem chaves de requisição a leitores.
 v_result:=jsonb_build_object('modo','DEPARTAMENTOS','homologacao',true,'status_elegiveis',bigmais_exp.producao_status_elegiveis_v1(),'area',p_area,'revisao',v_rev::text,
 'itens',(SELECT coalesce(jsonb_agg(
 CASE WHEN p_area='mapas' THEN (SELECT jsonb_object_agg(k.key,k.value) FROM jsonb_each(j) k WHERE k.key=ANY(ARRAY['item_id','loja_id','loja','pedido_id','data_prevista','status_origem','modalidade','rota','turno','sku','ean','descricao','departamento','grupo_separacao','unidade','qtd_origem','item_cortado','observacao','separador','separador_id','situacao_separacao','origem_superada','complemento_de','quantidade_designada']))
 ELSE j-ARRAY['historico_retiradas','revisao_conferida']
 - CASE WHEN p_area='designacoes' AND (v_raiz OR ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']::text[] <@ v_acesso.acoes) THEN ARRAY[]::text[] ELSE ARRAY['quantidade_complementar'] END
 - CASE WHEN p_area='designacoes' AND (v_raiz OR ARRAY['consultar_designacoes_producao','conferir_retiradas_producao']::text[] <@ v_acesso.acoes) THEN ARRAY[]::text[] ELSE ARRAY['acao_retirada','quantidade_retirar','alvo_retirada'] END
 - CASE WHEN p_area='designacoes' AND (v_raiz OR ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']::text[] <@ v_acesso.acoes OR ARRAY['consultar_designacoes_producao','conferir_retiradas_producao']::text[] <@ v_acesso.acoes) THEN ARRAY[]::text[] ELSE ARRAY['revisao_conferencia'] END END ORDER BY ord),'[]')
 FROM jsonb_array_elements(v_result->'itens') WITH ORDINALITY e(j,ord)
 WHERE j->>'loja_id'=ANY(v_lojas)
 AND (p_area<>'mapas' OR j->>'situacao_separacao' IN ('PENDENTE','DESIGNADO','EM_SEPARACAO'))
 AND (p_area NOT IN ('designacoes','relatorio','acougue') OR j->>'designacao_id' IS NOT NULL)
 AND (p_area<>'acougue' OR bigmais_exp.producao_painel_preparo_v1(nullif(j->>'designacao_id','')::bigint) AND j->>'canal_inicio' IS DISTINCT FROM 'COLETOR')),
 'designacoes',CASE WHEN p_area='designacoes' THEN v_result->'designacoes' ELSE '[]'::jsonb END,
 'colaboradores',CASE WHEN p_area='departamentos' AND (v_raiz OR ARRAY['consultar_separacao_producao','consultar_designacoes_producao','gerenciar_designacoes_producao']::text[] <@ v_acesso.acoes) THEN
 (SELECT coalesce(jsonb_agg(jsonb_build_object('id',j->>'id','nome',j->>'nome','lojas',(SELECT coalesce(jsonb_agg(x),'[]') FROM jsonb_array_elements_text(j->'lojas') x WHERE x=ANY(v_lojas)))),'[]') FROM jsonb_array_elements(v_result->'colaboradores') j WHERE EXISTS(SELECT 1 FROM jsonb_array_elements_text(j->'lojas') x WHERE x=ANY(v_lojas))) ELSE '[]'::jsonb END,
 'habilitacoes','[]'::jsonb);
 RETURN v_result;
END $function$;

CREATE OR REPLACE FUNCTION public.bigmais_exp_producao_contexto_v2(p_auth_id uuid, p_session_id uuid, p_area text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE a bigmais_exp.acessos_auth_exp%ROWTYPE; v_lojas jsonb; v_rev bigint; acao text; raiz boolean;
BEGIN
 acao:=CASE p_area WHEN 'departamentos' THEN 'consultar_separacao_producao' WHEN 'designacoes' THEN 'consultar_designacoes_producao' WHEN 'acougue' THEN 'consultar_acougue_producao' WHEN 'mapas' THEN 'emitir_mapas_producao' WHEN 'relatorio' THEN 'consultar_relatorios_producao' WHEN 'painel' THEN 'consultar_pedidos_producao' WHEN 'importacao' THEN 'importar_pedidos_producao' ELSE NULL END;
 SELECT x.* INTO a FROM bigmais_exp.acessos_auth_exp x JOIN auth.sessions s ON s.user_id=x.auth_id WHERE x.auth_id=p_auth_id AND s.id=p_session_id AND (s.not_after IS NULL OR s.not_after>now()) AND x.ativo;
 IF NOT FOUND OR acao IS NULL THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso indisponível';END IF;
 raiz:=a.tipo_acesso='admin' AND a.perfil='admin' AND 'gerenciar_usuarios'=ANY(a.acoes);
 IF NOT raiz AND NOT (a.tipo_acesso='operacional' AND a.perfil IN ('atendimento','financeiro') AND NOT ('gerenciar_usuarios'=ANY(a.acoes)) AND acao=ANY(a.acoes)) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso indisponível';END IF;
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',l.id,'numero',l.numero,'rotulo','Loja '||l.numero||' - '||l.nome) ORDER BY l.numero,l.id),'[]'::jsonb) INTO v_lojas FROM bigmais_exp.lojas l WHERE bigmais_exp.loja_no_escopo_exp(a.perfil,a.loja_id,a.lojas_adicionais,'Loja '||l.numero||' - '||l.nome);
 IF jsonb_array_length(v_lojas)=0 THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso indisponível';END IF;
 SELECT coalesce(max(id),0) INTO v_rev FROM bigmais_exp.importacoes_pedidos WHERE status='CONCLUIDA';
 RETURN jsonb_build_object('modo','PREVIA','piloto_real',bigmais_exp.producao_piloto_real_ativo(),'gravacao_liberada',false,'revisao',v_rev::text,'lojas',v_lojas,'status_elegiveis',bigmais_exp.producao_status_elegiveis_v1(),'area',p_area,'administrador',raiz,'acoes',to_jsonb(a.acoes));
END $function$;

CREATE OR REPLACE FUNCTION public.bigmais_exp_funcionarios50()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM bigmais_exp.ator54('consultar_usuarios');
 RETURN (SELECT coalesce(jsonb_agg(q.val||jsonb_build_object('tipo_acesso',coalesce((SELECT a.tipo_acesso FROM bigmais_exp.acessos_auth_exp a WHERE a.auth_id=(q.val->>'auth_id')::uuid),'individual'),'sem_acesso',((q.val->>'auth_id') IS NULL OR EXISTS(SELECT 1 FROM bigmais_exp.acessos_entregador_exp z JOIN bigmais_exp.acessos_auth_exp a ON a.auth_id=z.auth_id WHERE z.auth_id=(q.val->>'auth_id')::uuid AND NOT z.ativo AND a.tipo_acesso='individual')),'nome_exibicao',(SELECT u.nome FROM bigmais_exp.acessos_auth_exp a JOIN bigmais_exp.usuarios u ON u.usuario_id=a.usuario_id WHERE a.auth_id=(q.val->>'auth_id')::uuid),'coletor_habilitado',bigmais_exp.producao_canal_habilitado_v1((q.val->>'auth_id')::uuid,'COLETOR'),'acougue_habilitado',bigmais_exp.producao_canal_habilitado_v1((q.val->>'auth_id')::uuid,'ACOUGUE'),'separador_habilitado',coalesce((SELECT h.habilitado FROM bigmais_exp.producao_habilitacoes_separador_v1 h WHERE h.auth_id=(q.val->>'auth_id')::uuid),false),'separador_ativo',coalesce((SELECT h.ativo FROM bigmais_exp.producao_identidades_separacao_v1 h WHERE h.auth_id=(q.val->>'auth_id')::uuid),false),'cpf',e.cpf,'telefone',e.telefone,'lojas',e.lojas_funcionais,'ativacao_pendente',EXISTS(SELECT 1 FROM bigmais_exp.ativacoes_funcionario50 a WHERE a.auth_id=(q.val->>'auth_id')::uuid AND a.usado_em IS NULL)) ORDER BY q.ord),'[]'::jsonb)
 FROM jsonb_array_elements(public.bigmais_exp_funcionarios48()) WITH ORDINALITY q(val,ord) LEFT JOIN bigmais_exp.entregadores e ON e.id=q.val->>'entregador_id');
END $function$;

CREATE OR REPLACE FUNCTION public.bigmais_exp_meu_perfil_v1()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
 uid uuid:=auth.uid(); sid uuid;
 a bigmais_exp.acessos_auth_exp%ROWTYPE;
 v bigmais_exp.acessos_entregador_exp%ROWTYPE;
 e bigmais_exp.entregadores%ROWTYPE;
 u bigmais_exp.usuarios%ROWTYPE;
 interno boolean; login_nome text; lojas jsonb; modelo text;
BEGIN
 sid:=nullif(auth.jwt()->>'session_id','')::uuid;
 IF uid IS NULL OR NOT EXISTS(SELECT 1 FROM auth.sessions s JOIN auth.users x ON x.id=s.user_id WHERE s.id=sid AND s.user_id=uid AND (s.not_after IS NULL OR s.not_after>now()) AND x.email_confirmed_at IS NOT NULL AND (x.banned_until IS NULL OR x.banned_until<=now()))
 OR EXISTS(SELECT 1 FROM bigmais_exp.ativacoes_funcionario50 x WHERE x.auth_id=uid AND x.usado_em IS NULL) THEN
  RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Sessão indisponível';
 END IF;
 SELECT * INTO a FROM bigmais_exp.acessos_auth_exp WHERE auth_id=uid;
 SELECT * INTO v FROM bigmais_exp.acessos_entregador_exp WHERE auth_id=uid;
 SELECT * INTO e FROM bigmais_exp.entregadores WHERE id=v.entregador_id;
 interno:=coalesce(a.ativo AND a.tipo_acesso IN ('operacional','admin'),false);
 IF (v.auth_id IS NOT NULL AND e.status IS DISTINCT FROM 'Ativo') OR NOT (interno OR coalesce(v.ativo AND e.status='Ativo' AND (a.auth_id IS NULL OR a.tipo_acesso='individual'),false)) THEN
  RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso indisponível';
 END IF;
 SELECT * INTO u FROM bigmais_exp.usuarios WHERE usuario_id=a.usuario_id;
 SELECT coalesce((SELECT l.login FROM bigmais_exp.logins_exp l WHERE l.auth_id=uid ORDER BY (l.login=x.raw_app_meta_data->>'bigmais_exp_login') DESC NULLS LAST,(l.login=a.usuario_id) DESC,l.login LIMIT 1),split_part(x.email,'@',1)) INTO login_nome FROM auth.users x WHERE x.id=uid;
 SELECT m.nome INTO modelo FROM bigmais_exp.perfil_aplicado_dev7 p JOIN bigmais_exp.modelos_perfil_exp m ON m.id=p.modelo_id WHERE p.auth_id=uid;
 SELECT coalesce(jsonb_agg('Loja '||l.numero||' - '||l.nome ORDER BY l.numero,l.id),'[]'::jsonb) INTO lojas FROM bigmais_exp.lojas l
 WHERE CASE WHEN interno THEN bigmais_exp.loja_no_escopo_exp(a.perfil,a.loja_id,a.lojas_adicionais,'Loja '||l.numero||' - '||l.nome) ELSE l.id=ANY(e.lojas_funcionais) END;
 RETURN jsonb_build_object(
 'nome',coalesce(e.nome,u.nome),'nome_exibicao',u.nome,'chapa',e.chapa,
 'cargo',coalesce(e.cargo_profissional,e.funcao,u.cargo),
 'cpf',CASE WHEN length(e.cpf)=11 THEN '***.***.*'||substring(e.cpf from 8 for 2)||'-'||right(e.cpf,2) ELSE NULL END,
 'telefone',e.telefone,'login',login_nome,'situacao',coalesce(e.status,'Ativo'),
 'tipo_acesso',CASE WHEN interno THEN a.tipo_acesso ELSE 'individual' END,
 'perfil',CASE WHEN interno AND a.tipo_acesso='admin' THEN 'Administrador' WHEN interno THEN coalesce(modelo,'Permissões personalizadas') ELSE NULL END,
 'lojas',lojas,
 'coletor_habilitado',EXISTS(SELECT 1 FROM bigmais_exp.producao_identidades_separacao_v1 p WHERE p.auth_id=uid AND p.ativo AND bigmais_exp.producao_canal_habilitado_v1(uid,'COLETOR')),
 'acougue_habilitado',EXISTS(SELECT 1 FROM bigmais_exp.producao_identidades_separacao_v1 p WHERE p.auth_id=uid AND p.ativo AND bigmais_exp.producao_canal_habilitado_v1(uid,'ACOUGUE')),
 'consultar_acougue',interno AND (a.tipo_acesso='admin' OR 'consultar_acougue_producao'=ANY(a.acoes)),
 'gerenciar_sugestoes_acougue',interno AND (a.tipo_acesso='admin' OR ARRAY['consultar_acougue_producao','gerenciar_sugestoes_acougue']::text[]<@a.acoes),
 'separador',EXISTS(SELECT 1 FROM bigmais_exp.producao_identidades_separacao_v1 p WHERE p.auth_id=uid AND p.ativo),
 'motorista',coalesce(e.atua_motorista,false),'ajudante',coalesce(e.atua_ajudante,false));
END
$function$;

CREATE OR REPLACE FUNCTION bigmais_exp.colaboradores_equipe_visual_v1()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare d jsonb; equipe jsonb;
begin
 if auth.uid() is null then raise exception using errcode='42501',message='Consulta não autorizada.';end if;
 d:=bigmais_exp.colaboradores_equipe_listar_v1();
 select coalesce(jsonb_agg(p.item || jsonb_build_object('chapa',e.chapa,'finalidades',to_jsonb(array(select f from unnest(bigmais_exp.funcionario_finalidades_v1(e.id)) f
 where f not in ('usuario','consulta','separacao')
 or (f='usuario' and acesso.tipo in ('operacional','admin'))
 or (f='consulta' and acesso.tipo='individual')
 or (f='separacao' and acesso.separacao))), 'tipo_acesso_efetivo',acesso.tipo,
 'coletor_habilitado',EXISTS(SELECT 1 FROM bigmais_exp.acessos_entregador_exp v JOIN bigmais_exp.producao_identidades_separacao_v1 i ON i.auth_id=v.auth_id WHERE v.entregador_id=e.id AND i.ativo AND bigmais_exp.producao_canal_habilitado_v1(v.auth_id,'COLETOR')),
 'acougue_habilitado',EXISTS(SELECT 1 FROM bigmais_exp.acessos_entregador_exp v JOIN bigmais_exp.producao_identidades_separacao_v1 i ON i.auth_id=v.auth_id WHERE v.entregador_id=e.id AND i.ativo AND bigmais_exp.producao_canal_habilitado_v1(v.auth_id,'ACOUGUE')), 'lojas_edicao',case when bigmais_exp.raiz54(auth.uid()) then to_jsonb(e.lojas_funcionais) else '[]'::jsonb end,
 'conta_vinculada',case when bigmais_exp.raiz54(auth.uid()) then exists(select 1 from bigmais_exp.acessos_entregador_exp a where a.entregador_id=e.id) else null end,
 'entregas_historicas',case when bigmais_exp.raiz54(auth.uid()) then (select coalesce(jsonb_agg(jsonb_build_object('funcao',t.funcao,'total',t.total) order by t.funcao),'[]'::jsonb) from (select l.funcao,count(*) total from bigmais_exp.lancamentos_entregas l where l.entregador_id=e.id group by l.funcao) t) else '[]'::jsonb end) order by p.ord),'[]'::jsonb)
 into equipe from jsonb_array_elements(d->'equipe') with ordinality p(item,ord)
 join bigmais_exp.entregadores e on e.id=p.item->>'id'
 cross join lateral (
 select coalesce((select a.tipo_acesso from bigmais_exp.acessos_entregador_exp v
 join bigmais_exp.acessos_auth_exp a on a.auth_id=v.auth_id
 where v.entregador_id=e.id and v.ativo and a.ativo and e.status='Ativo'
 and a.tipo_acesso in ('admin','operacional','individual')
 order by case a.tipo_acesso when 'admin' then 1 when 'operacional' then 2 else 3 end limit 1),'sem_acesso') tipo,
 exists(select 1 from bigmais_exp.acessos_entregador_exp v
 join bigmais_exp.acessos_auth_exp a on a.auth_id=v.auth_id
 join bigmais_exp.producao_habilitacoes_separador_v1 h on h.auth_id=v.auth_id and h.habilitado
 where v.entregador_id=e.id and v.ativo and a.ativo and e.status='Ativo'
 and a.tipo_acesso in ('admin','operacional','individual')) separacao
 ) acesso
 where bigmais_exp.colaboradores_pode_v1('consultar_colaboradores',p.item->>'loja');
 return jsonb_set(d,'{equipe}',equipe);
end;
$function$;

CREATE OR REPLACE FUNCTION bigmais_exp.acougue_avulsas_v1(p_auth_id uuid, p_session_id uuid, p_operacao text, p_dados jsonb, p_canal text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE ctx jsonb; a bigmais_exp.acessos_auth_exp%ROWTYPE; lojas text[]; r jsonb; dest jsonb; v_id bigint; v_chave uuid; v_sep uuid; v_q numeric; v_val numeric; v_row bigmais_exp.producao_acougue_avulsas%ROWTYPE; v_pedido text; v_loja text; v_desc text; v_sku text; v_ean text; v_un text; v_obs text;
BEGIN
 IF NOT bigmais_exp.producao_piloto_real_ativo() OR jsonb_typeof(p_dados) IS DISTINCT FROM 'object' OR p_canal NOT IN ('GESTAO','ACOUGUE') THEN RAISE EXCEPTION 'Operação indisponível';END IF;
 IF p_canal='GESTAO' THEN
  ctx:=public.bigmais_exp_producao_contexto_v2(p_auth_id,p_session_id,'acougue');
  SELECT coalesce(array_agg(x->>'id'),ARRAY[]::text[]) INTO lojas FROM jsonb_array_elements(ctx->'lojas') x;
 ELSE
  SELECT x.lojas_adicionais INTO lojas FROM bigmais_exp.producao_identidades_separacao_v1 x JOIN auth.sessions s ON s.user_id=x.auth_id WHERE x.auth_id=p_auth_id AND x.ativo AND x.habilitado AND s.id=p_session_id AND (s.not_after IS NULL OR s.not_after>clock_timestamp());
  IF NOT FOUND THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Acesso indisponível';END IF;
 END IF;

 IF p_operacao='consultar_avulsa' AND p_canal='GESTAO' THEN
  IF (p_dados-ARRAY['pedido','codigo'])<>'{}' THEN RAISE EXCEPTION 'Campos inesperados';END IF;
  PERFORM bigmais_exp.producao_autorizar_escrita_v2(p_auth_id,p_session_id,'gerenciar_acougue');
  IF p_dados ? 'pedido' AND NOT p_dados ? 'codigo' THEN
   v_pedido:=coalesce(p_dados->>'pedido','');
   IF v_pedido !~ '^[0-9]{1,24}$' THEN RAISE EXCEPTION 'Pedido inválido';END IF;
   SELECT coalesce(jsonb_agg(to_jsonb(x) ORDER BY x.loja_id),'[]') INTO r FROM (
    SELECT DISTINCT p.loja_id FROM bigmais_exp.pedidos p WHERE p.pedido_id=v_pedido AND p.loja_id=ANY(lojas) AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL
   ) x;
   RETURN jsonb_build_object('modo','PEDIDO_AVULSA','homologacao',true,'pedidos',r);
  ELSIF p_dados ? 'codigo' AND NOT p_dados ? 'pedido' THEN
   v_sku:=btrim(coalesce(p_dados->>'codigo',''));
   IF length(v_sku) NOT BETWEEN 2 AND 100 THEN RAISE EXCEPTION 'Pesquisa inválida';END IF;
   SELECT coalesce(jsonb_agg(to_jsonb(x) ORDER BY x.prioridade,x.descricao,x.sku),'[]') INTO r FROM (
    SELECT DISTINCT pr.sku,pr.ean,pr.descricao,CASE pr.unidade WHEN 'PESO' THEN 'KG' ELSE 'UN' END unidade,
     CASE WHEN pr.sku=v_sku OR pr.ean=v_sku THEN 0 WHEN pr.unidade='PESO' AND pr.ean ~ '^[0-9]{2,32}$' AND v_sku ~ '^[0-9]+$' AND (left(pr.ean,-1)=v_sku OR (ltrim(left(pr.ean,-1),'0')<>'' AND ltrim(left(pr.ean,-1),'0')=ltrim(v_sku,'0'))) THEN 1 WHEN translate(upper(pr.departamento),'Ç','C')='ACOUGUE' THEN 2 ELSE 3 END prioridade
    FROM bigmais_exp.produtos pr WHERE pr.unidade IN ('PESO','UNIDADE') AND pr.sku~'^[0-9]{1,32}$' AND coalesce(pr.ean,'')<>'' AND NOT (pr.sku BETWEEN '990001' AND '990035' AND length(pr.sku)=6)
    AND (pr.sku=v_sku OR pr.ean=v_sku OR (pr.unidade='PESO' AND pr.ean ~ '^[0-9]{2,32}$' AND v_sku ~ '^[0-9]+$' AND (left(pr.ean,-1)=v_sku OR (ltrim(left(pr.ean,-1),'0')<>'' AND ltrim(left(pr.ean,-1),'0')=ltrim(v_sku,'0')))) OR position(lower(v_sku) in lower(pr.descricao))>0)
    ORDER BY prioridade,pr.descricao,pr.sku LIMIT 30
   ) x;
   RETURN jsonb_build_object('modo','CATALOGO_AVULSA','homologacao',true,'produtos',r);
  ELSE RAISE EXCEPTION 'Pesquisa inválida';END IF;
 END IF;
 IF p_operacao='avulsas' THEN
  IF (p_dados-ARRAY['pedido'])<>'{}' OR coalesce(p_dados->>'pedido','') !~ '^[0-9]{0,24}$' THEN RAISE EXCEPTION 'Pedido inválido';END IF;
  SELECT coalesce(jsonb_agg(to_jsonb(v)-ARRAY['chave','criado_por','concluido_por','separador_auth_id']||jsonb_build_object('id',v.id::text,'data_prevista',coalesce((SELECT min(p.data_prevista) FROM bigmais_exp.pedidos p WHERE p.pedido_id=v.pedido_id AND p.loja_id=v.loja_id AND p.arquivo_id IS NULL AND p.arquivado_em IS NULL HAVING count(DISTINCT p.data_prevista)=1),(v.criado_em AT TIME ZONE 'America/Sao_Paulo')::date),'loja',l.numero||' - '||l.nome,'separador',u.nome) ORDER BY v.criado_em,v.id),'[]') INTO r
  FROM bigmais_exp.producao_acougue_avulsas v JOIN bigmais_exp.lojas l ON l.id=v.loja_id LEFT JOIN bigmais_exp.producao_identidades_separacao_v1 u ON u.auth_id=v.separador_auth_id
  WHERE v.loja_id=ANY(lojas) AND (p_canal='GESTAO' OR (v.separador_auth_id=p_auth_id AND (v.situacao<>'PENDENTE' OR v.cliente_confirmado_em IS NOT NULL)))
  AND (coalesce(p_dados->>'pedido','')<>'' AND v.pedido_id=p_dados->>'pedido' OR coalesce(p_dados->>'pedido','')='' AND (v.situacao='PENDENTE' OR (v.criado_em AT TIME ZONE 'America/Sao_Paulo')::date=(now() AT TIME ZONE 'America/Sao_Paulo')::date));
  IF p_canal='GESTAO' THEN
   SELECT coalesce(jsonb_agg(jsonb_build_object('id',u.auth_id::text,'nome',u.nome,'lojas',to_jsonb(ARRAY(SELECT x FROM unnest(u.lojas_adicionais) x WHERE x=ANY(lojas)))) ORDER BY u.nome),'[]') INTO dest FROM bigmais_exp.producao_identidades_separacao_v1 u WHERE u.ativo AND u.habilitado AND bigmais_exp.producao_canal_habilitado_v1(u.auth_id,'ACOUGUE') AND u.lojas_adicionais&&lojas;
  ELSE dest:='[]';END IF;
  RETURN jsonb_build_object('modo','AVULSAS_ACOUGUE','homologacao',true,'avulsas',r,'lojas',coalesce(ctx->'lojas','[]'),'destinatarios',dest,'pode_enviar',coalesce(ctx->>'administrador'='true' OR (ctx->'acoes') ?& ARRAY['consultar_acougue_producao','gerenciar_sugestoes_acougue']::text[],false));
 END IF;
 IF p_operacao='enviar_avulsa' AND p_canal='GESTAO' THEN
  a:=bigmais_exp.producao_autorizar_escrita_v2(p_auth_id,p_session_id,'gerenciar_acougue');
  IF (p_dados-ARRAY['chave','pedido','loja','separador','descricao','sku','ean','unidade','quantidade','valor_unitario','observacao','cliente_confirmado'])<>'{}' THEN RAISE EXCEPTION 'Campos inesperados';END IF;
  IF p_dados->'cliente_confirmado' IS DISTINCT FROM 'true'::jsonb THEN RAISE EXCEPTION 'Confirme a autorização do cliente antes do envio';END IF;
  v_chave:=(p_dados->>'chave')::uuid;v_sep:=(p_dados->>'separador')::uuid;v_loja:=p_dados->>'loja';
  v_pedido:=btrim(coalesce(p_dados->>'pedido',''));v_desc:=btrim(coalesce(p_dados->>'descricao',''));v_sku:=btrim(coalesce(p_dados->>'sku',''));v_ean:=btrim(coalesce(p_dados->>'ean',''));v_un:=p_dados->>'unidade';v_obs:=btrim(coalesce(p_dados->>'observacao',''));
  IF NOT coalesce(v_loja=ANY(lojas),false) OR NOT EXISTS(SELECT 1 FROM bigmais_exp.producao_identidades_separacao_v1 u WHERE u.auth_id=v_sep AND u.ativo AND u.habilitado AND bigmais_exp.producao_canal_habilitado_v1(u.auth_id,'ACOUGUE') AND v_loja=ANY(u.lojas_adicionais)) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='Loja ou açougueiro indisponível';END IF;
  IF v_pedido !~ '^[0-9]{1,24}$' OR length(v_desc) NOT BETWEEN 1 AND 200 OR length(v_sku) NOT BETWEEN 1 AND 64 OR length(v_ean) NOT BETWEEN 1 AND 64 OR v_un NOT IN ('KG','UN') OR length(v_obs)>300 OR coalesce(p_dados->>'quantidade','') !~ '^[0-9]{1,11}([.][0-9]{1,3})?$' THEN RAISE EXCEPTION 'Dados inválidos';END IF;
  v_q:=(p_dados->>'quantidade')::numeric;
  IF v_q<=0 OR (v_un='UN' AND v_q<>trunc(v_q)) THEN RAISE EXCEPTION 'Quantidade inválida';END IF;
  IF NOT EXISTS(SELECT 1 FROM bigmais_exp.produtos pr WHERE pr.sku=v_sku AND pr.ean=v_ean AND pr.descricao=v_desc AND pr.unidade=CASE v_un WHEN 'KG' THEN 'PESO' ELSE 'UNIDADE' END AND NOT (pr.sku BETWEEN '990001' AND '990035' AND length(pr.sku)=6)) THEN RAISE EXCEPTION 'Produto alterado ou não localizado; consulte o catálogo';END IF;

  IF coalesce(p_dados->>'valor_unitario','')<>'' THEN
   IF p_dados->>'valor_unitario' !~ '^[0-9]{1,10}([.][0-9]{1,2})?$' THEN RAISE EXCEPTION 'Valor inválido';END IF;
   v_val:=(p_dados->>'valor_unitario')::numeric;
  END IF;
  INSERT INTO bigmais_exp.producao_acougue_avulsas(chave,pedido_id,loja_id,separador_auth_id,descricao,sku,ean,unidade,quantidade,valor_unitario,observacao,criado_por,cliente_confirmado_em,cliente_confirmado_por)
  VALUES(v_chave,v_pedido,v_loja,v_sep,v_desc,v_sku,v_ean,v_un,v_q,v_val,v_obs,p_auth_id,clock_timestamp(),p_auth_id) ON CONFLICT(chave) DO NOTHING;
  SELECT * INTO v_row FROM bigmais_exp.producao_acougue_avulsas v WHERE v.chave=v_chave AND v.criado_por=p_auth_id AND v.loja_id=v_loja AND v.separador_auth_id=v_sep AND v.pedido_id=v_pedido AND v.descricao=v_desc AND v.sku=v_sku AND v.ean=v_ean AND v.unidade=v_un AND v.quantidade=v_q AND v.valor_unitario IS NOT DISTINCT FROM v_val AND v.observacao=v_obs;
  IF NOT FOUND THEN RAISE EXCEPTION 'Chave em conflito';END IF;
  RETURN jsonb_build_object('modo','AVULSA_ENVIADA','homologacao',true,'id',v_row.id::text);
 END IF;
 IF p_operacao='resolver_avulsa' AND p_canal='ACOUGUE' THEN
  IF (p_dados-ARRAY['id','situacao'])<>'{}' OR coalesce(p_dados->>'id','') !~ '^[1-9][0-9]{0,17}$' OR p_dados->>'situacao' NOT IN ('PREPARADO','INDISPONIVEL') THEN RAISE EXCEPTION 'Registro inválido';END IF;
  v_id:=(p_dados->>'id')::bigint;
  UPDATE bigmais_exp.producao_acougue_avulsas v SET situacao=p_dados->>'situacao',concluido_em=clock_timestamp(),concluido_por=p_auth_id WHERE v.id=v_id AND v.separador_auth_id=p_auth_id AND v.loja_id=ANY(lojas) AND v.situacao='PENDENTE' AND v.cliente_confirmado_em IS NOT NULL;
  IF NOT FOUND AND NOT EXISTS(SELECT 1 FROM bigmais_exp.producao_acougue_avulsas v WHERE v.id=v_id AND v.separador_auth_id=p_auth_id AND v.loja_id=ANY(lojas) AND v.situacao=p_dados->>'situacao' AND v.concluido_por=p_auth_id) THEN RAISE EXCEPTION 'Registro indisponível ou alterado';END IF;
  RETURN jsonb_build_object('modo','AVULSA_RESOLVIDA','homologacao',true,'id',v_id::text);
 END IF;
 RAISE EXCEPTION 'Operação inválida';
END $function$;

-- RPCs privilegiadas continuam exclusivamente para o servidor.
REVOKE ALL ON FUNCTION public.bigmais_exp_acougue_v1(uuid,uuid,text,jsonb,text),public.bigmais_exp_producao_contexto_v2(uuid,uuid,text),public.bigmais_exp_producao_consulta_v2(uuid,uuid,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.bigmais_exp_acougue_v1(uuid,uuid,text,jsonb,text),public.bigmais_exp_producao_contexto_v2(uuid,uuid,text),public.bigmais_exp_producao_consulta_v2(uuid,uuid,text) TO service_role;
