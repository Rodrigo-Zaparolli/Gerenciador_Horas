# Orientações: lista, conteúdo e PDFs

A página usa os componentes Flutter e o tema atual do aplicativo. No desktop a lista de 340 px permanece no lugar enquanto lista e conteúdo rolam separadamente. Em largura disponível até 900 px, lista e conteúdo ficam empilhados. A primeira orientação é selecionada ao carregar; abrir o conteúdo não abre um modal.

## Dados e compatibilidade

O upload exige um bucket Firebase Storage provisionado e regras de acesso publicadas para o proprietário. O endereço em `firebase_options.dart` sozinho não cria o bucket. A ativação do Storage exige plano Blaze e uma conta de faturamento; essa alteração precisa de autorização explícita do responsável. A prévia e os testes em memória não validam essa infraestrutura. Na conferência de 18/12/2026, o projeto estava sem bucket e com faturamento desabilitado; a ativação ficou pendente de decisão do responsável.

- Os documentos continuam em `users/{uid}/orientacoes` no Firestore. Texto e imagens antigas mantêm seu formato; campos antigos adicionais também são preservados ao editar.
- Campos novos: `category`, `pinned`, `updatedAt` e `pdfs`. Ausência desses campos significa categoria Geral, sem fixação, data anterior desconhecida e lista vazia de PDFs.
- Cada PDF guarda `name`, `size`, `reference` e, opcionalmente, `pages`. Não são gravados bytes nem base64 de PDF no documento ou no armazenamento local.
- Os PDFs usam o serviço Firebase Storage existente, no namespace `users/{uid}/projects/__orientation__{id}/files/`. Essa escolha reutiliza a autenticação, as regras por proprietário e os métodos de upload/download existentes, sem criar outro bucket ou dependência.
- O limite de PDF é `orientationPdfMaxBytes`, em `orientation_document.dart` (10 MB). O cliente valida extensão, MIME recebido e assinatura `%PDF-`; o upload fixa `application/pdf` nos metadados.
- Imagens novas continuam no formato legado. Para evitar exceder o limite de 1 MiB do Firestore, cada imagem pode ter até 700 KB e o documento tem uma verificação conservadora antes de salvar. Imagens antigas não são removidas automaticamente.

## Segurança das alterações

A edição usa uma cópia: cancelar não altera o documento original. PDFs anexados e ainda não salvos são removidos ao cancelar. Remover um PDF existente só apaga o arquivo depois que a orientação foi salva. Durante o envio/salvamento, o fechamento fica bloqueado.

Excluir exige confirmação e oferece **Desfazer** por oito segundos. Os arquivos são preservados durante essa janela e apagados depois, se não houve Desfazer. Uma falha de limpeza de arquivo é registrada no diagnóstico e pode deixar um arquivo sem referência no bucket; não deve invalidar o documento nem apagar um anexo antes de confirmar a alteração.

## Visualizador

No navegador, um iframe recebe uma URL Blob de PDF, com a barra de ferramentas e paginação nativas. As URLs de exibição são liberadas ao trocar de arquivo ou fechar o painel. Baixar e Abrir em nova aba usam o mesmo conteúdo autenticado. Não foi adicionado PDF.js.

O total de páginas não é extraído para os metadados: o navegador mostra a contagem no visualizador. Navegadores sem leitor PDF embutido podem exigir Baixar/Abrir em nova aba. Nas plataformas nativas, o pacote `printing`, que já existia, fornece a visualização e o compartilhamento/salvamento; o arrastar e soltar desta implementação é web.

## Teste manual

1. Abra Orientações com dados antigos. Confira texto e imagens, seleção inicial e ausência de IDs nos itens.
2. Crie uma orientação com título, categoria, texto, imagem e dois PDFs. Use tanto Escolher arquivos quanto arrastar e soltar. Salve e recarregue a página.
3. Abra a aba PDFs, alterne arquivos, navegue entre páginas, baixe e abra em nova aba. Crie também uma orientação contendo somente PDF e confira que essa aba abre automaticamente.
4. Tente anexar um PDF acima de 10 MB e um arquivo inválido com extensão PDF. Confira as mensagens sem perder o restante do rascunho.
5. Edite a orientação e remova um PDF; cancele. Confira que o arquivo continua disponível. Repita removendo e salvando; confira os contadores e a lista de anexos.
6. Busque por título, uma expressão do texto e o nome de um PDF, usando maiúsculas e omitindo acentos. Confira os trechos destacados. Combine tipos, categoria e as três ordenações.
7. Fixe uma orientação, recarregue e confira a posição no topo. Desafixe. Copie o texto e confira o aviso e a área de transferência.
8. Exclua uma orientação, confirme e clique em Desfazer. Confira conteúdo e anexos. Em outra exclusão de teste, aguarde a janela terminar.
9. Reduza a janela para menos de 900 px. Confira o empilhamento e a rolagem. Percorra os itens com Tab e abra com Enter; abra a edição e feche com Esc.

## Verificação automatizada

```powershell
flutter test --no-pub test/orientation_document_test.dart test/orientation_master_detail_test.dart test/orientation_content_test.dart
flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run -t tool/orientations_preview.dart --output build/orientations-preview
.\python\python.exe scripts/check_orientations_preview.py
```

Os testes usam um repositório em memória e arquivos fictícios, sem gravar dados reais no Firebase. A prévia isolada pode ser compilada e servida localmente; o script de navegador inicia e encerra seu próprio servidor, usa o Chromium portátil já presente no projeto e salva capturas em `output/orientations-preview/`.
