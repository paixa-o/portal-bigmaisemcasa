# Inventário incremental — navegação, janelas e CSS (pós-7.3.4)

Data: 17/12/2026. Base analisada: commit oficial `21b142322684319923c20280532a795209a408e1` (versão 7.3.4).
Este é um **inventário de riscos e dependências**, não uma autorização para remover código ou publicar.

## 1. JavaScript de navegação

`global/js/portal-supabase.js` tem **10.602 linhas** na base. Contém orquestração de sessão, permissões, solicitações, entregas, administração, Produção, abertura de janelas e menus.

| Grupo | Ponto de entrada | Responsabilidades e efeitos | Recomendação |
|---|---|---|---|
| Alternância de áreas | `setModule(deliveries)` | Esconde/exibe painéis; limpa sessões, agendas, histórico e formulários; persiste módulo | **Não extrair isoladamente** sem testes de equivalência das transições. As limpezas são parte do contrato. |
| Janelas de produção | `abrirPreviaProducaoV1` e `fecharPreviaProducaoV1` | Valida autorização e sessão, bloqueia troca com operação pendente, invalida carregamentos assíncronos e importa componentes sob demanda | **Preservar** a sequência de cancelamento/geração; mudança somente com testes específicos. |
| Menus de ações das solicitações | `menus58`, `portalOrganizarMenuAcoes`, `fecharMenus58` | Reposiciona botões originais, conecta eventos e fecha menus com clique externo, Escape e rolagem | Candidato a módulo, **após** testes de eventos e acessibilidade; não trocar por novos botões desconectados. |
| Navegação central administrativa | `administracao/navegacao-central.js` | Espelha visibilidade de destinos e encaminha clique ao botão original | Correção de observações repetidas preparada no PR #9. **Não** altera permissões. |

## 2. Cascata CSS — sem exclusões nesta etapa

O HTML principal carrega **16 folhas de estilo diretas** na ordem especificada em `index.html`, incluindo:
- `global/css/portal.css` (**4.228 linhas**): base e regras históricas.
- `global/css/administracao.css` (**729 linhas**): painéis e navegação administrativa.
- `global/css/janelas-e-tabelas.css` (**290 linhas**) e `estrutura-modais.css` (**232 linhas**): comportamento de diálogos, rolagem e tabelas.
- `global/css/conforto-visual.css` (**1.590 linhas**): personalização posterior de aparência.

Há múltiplas aparições dos mesmos seletores nos arquivos. Uma contagem textual inicial de aparições repetidas apontou 144 em `portal.css`, 25 em `administracao.css`, 30 em `conforto-visual.css`, 6 em `estrutura-modais.css` e 4 em `janelas-e-tabelas.css`. **Essas contagens não representam regras comprovadamente redundantes:** o levantamento textual não distinguiu adequadamente blocos `@media`, `@supports`, precedência ou condições de interação. Não excluir ou consolidar regras com base nesses números.

### Procedimento obrigatório antes de remover CSS
1. Listar seletor e propriedades **com contexto de `@media`** e ordem de carregamento.
2. Comparar estilos computados antes/depois em desktop, celular, modal aberto/fechado e impressão.
3. Identificar referências em páginas independentes (coletor, açougue, consulta de separação).
4. Remover apenas blocos comprovadamente sem uso/conflito e acompanhar com testes visuais.

## 3. Cache e publicação

O `index.html` da versão 7.3.4 ainda referencia a navegação central como `navegacao-central.js?v=v7.2.0`. A candidata altera esse arquivo. **Antes de promovê-la ao oficial**, atualizar o parâmetro de versão do script no HTML e alinhar `versao.json`, meta de versão, documentação e estratégia PWA. Não confundir query string de recurso com a versão do portal.

O `sw.js` atual usa estratégia de rede, com `no-store` para navegações e manifesto de versão, mas isso não dispensa testes de cache HTTP e de aplicativos já instalados.

## 4. Testes e critérios de promoção

- [x] Teste isolado do controlador com DOM simulado e comparação de observações, cliques e visibilidade.
- [x] Adicionados três testes de regressão em `tests/navegacao-admin.test.mjs`.
- [x] Adicionado workflow dedicado `validar-navegacao-admin.yml` para execução em pull requests e em `main`.
- [x] Workflow dedicado aprovado na execução [50004515876](https://github.com/paixa-o/portal-bigmaisemcasa/actions/runs/50004515876); permanece pendente a homologação em navegador.
- [x] Suíte automatizada geral aprovada em [GitHub Actions #50004653573](https://github.com/paixa-o/portal-bigmaisemcasa/actions/runs/50004653573), incluindo verificação de sintaxe dos controladores. **Pendente:** comparar abertura/fechamento entre perfis em navegador.
- [ ] Testar em navegador autenticado, incluindo permissões distintas e lojas diferentes.
- [ ] Conferir foco, rolagem, botões e modais em desktop e iPhone.
- [ ] Revisar versão de recursos e publicar em janela segura, sem interromper operações.
- [ ] Verificar implantação e possibilidade de reversão sem perda de designações/offline.

### Limites
Não houve mudança no banco de dados, solicitações, designações, regras de estoque, hierarquia de permissões, offline, coletor ou tablet. O PR #9 permanece candidato e não deve ser confundido com homologação completa.
