# Shirone Estudos — preparação 2.0

Branch separada do site institucional. Não mesclar na main sem revisão. 

## Implantação inicial
1. Enviar `Shirone-Estudos.zip` para a raiz desta branch (não extrair). O arquivo contém o projeto recuperado 1.4.0, links da Central Online e do módulo UFERSA e ajuste de navegação do service worker.
2. Cloudflare Pages: production branch `estudos`, build `bash estudos-build.sh`, output `build-src/shirone/dist`. Node 22.18+.
3. A Central Online não funciona antes de provisionar um Supabase dedicado e aplicar `estudos-backend/schema.sql`, testar RLS e configurar somente URL pública e chave publishable em `estudos-portal/config.js`. Nunca usar service_role no frontend.
4. Configurar confirmação de e-mail, recuperação de senha, SMTP/limites de envio e URLs de redirect; cadastrar a conta fundadora e promovê-la manualmente pelo SQL editor após verificar o UUID. Antes de abrir cadastro ao público, testar todos os papéis e abuso de cadastro.
5. O banco online é um módulo separado; a versão clássica ainda salva dados no navegador. Importação de backup por conta, sincronização e grupos reais ficam pendentes. Não usar a versão clássica como espaço privado em computador compartilhado. A Central Online utiliza uma versão fixa do SDK via CDN nesta fase de desenvolvimento; antes da produção, empacotar com lockfile e verificar a cadeia de dependências.
6. GitHub Pages separado requer repositório próprio para não substituir a sede institucional. Cloudflare Pages é o destino desta branch.

## Testes pendentes
Build completo, autenticação, isolamento RLS, papéis, cadastro público, integração banco de questões com simulados originais, migração de acervo, fluxo offline/PWA, testes de acessibilidade e responsividade.
