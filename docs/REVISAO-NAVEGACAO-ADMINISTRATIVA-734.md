# Revisão estrutural incremental — navegação administrativa

Base examinada: release 7.3.4 (commit `21b142322684319923c20280532a795209a408e1`).

## Escopo desta candidata
- Arquivo alterado: `global/js/administracao/navegacao-central.js`.
- A navegação já estava modularizada; portanto não foi criado um segundo controlador.
- Eliminada a repetição de `MutationObserver.observe()` em ancestrais compartilhados por múltiplos atalhos. Um `Set` registra os elementos observados.
- Sem alterações de autorização, parâmetros de backend, layout, HTML, dados, designações, coletor, tablet ou cache offline.

## Critério de equivalência
- Cada destino continua a respeitar a visibilidade aplicada pelos controladores existentes.
- Um destino do tipo botão continua encaminhando o clique ao elemento original.
- Painel e ancestrais continuam monitorados quanto a alterações de visibilidade e estado.
- O observador não concede permissões; a autorização continua no fluxo anterior.

## Validação efetuada
Teste isolado em ambiente JavaScript com DOM simulado: carregamento do controlador, observação única de quatro elementos (painel, dois destinos, ancestral compartilhado), encaminhamento de clique e recálculo de visibilidade após mutação: **aprovados**.

## Testes automatizados da candidata
- `tests/navegacao-admin.test.mjs`: três testes de observação única, clique e visibilidade.
- Workflow dedicado **aprovado**: [execução 50004515876](https://github.com/paixa-o/portal-bigmaisemcasa/actions/runs/50004515876).
- O resultado automatizado não comprova comportamento em navegador autenticado.

## Validação pendente antes de publicar
- Teste visual e funcional em navegador autenticado, em perfil com e sem acesso administrativo.
- Abrir e fechar o painel, alternar permissões/lojas, navegar por atalhos e conferir ordem de foco/rolagem em mobile.
- Executar a suíte do repositório e verificar GitHub Actions.
- Conferir impacto em páginas independentes/PWAs instalados quando a candidata for promovida.

## Próxima auditoria estrutural
1. Mapear as funções de abrir/fechar janelas em `global/js/portal-supabase.js`; separar somente grupos com dependências e efeitos colaterais identificados.
2. Comparar CSS realmente carregado e precedência entre `global/css/administracao.css`, `estrutura-modais.css`, `janelas-e-tabelas.css` e `conforto-visual.css`; não apagar seletores apenas por nomes semelhantes.
3. Para qualquer extração, exigir testes de equivalência e atualização do mapa de carregamento, arquitetura, changelog e manual **quando a experiência de uso mudar**.

**Publicação:** esta revisão é candidata, não está implantada no portal oficial.
