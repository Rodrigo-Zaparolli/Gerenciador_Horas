# Orientações: lista, conteúdo e PDFs

A página usa os componentes Flutter e o tema atual do aplicativo. No desktop a lista de 340 px permanece no lugar enquanto lista e conteúdo rolam separadamente. Em largura disponível até 900 px, lista e conteúdo ficam empilhados. A primeira orientação é selecionada ao carregar; abrir o conteúdo não abre um modal.

## Dados e compatibilidade

Novos PDFs usam a integração local V01 e uma pasta SharePoint sincronizada pelo OneDrive. Não dependem de ativação do Firebase Storage ou mudança de faturamento. Cada conta informa seu próprio destino em **Pasta dos PDFs**; cada computador precisa autorizar sua cópia sincronizada. O aplicativo não cria uma sessão Microsoft nem confirma a sincronização na nuvem: o OneDrive deve estar configurado e sincronizando.

- Os documentos continuam em `users/{uid}/orientacoes` no Firestore. Texto e imagens antigas mantêm seu formato; campos antigos adicionais também são preservados ao editar.
- Campos novos: `category`, `pinned`, `updatedAt` e `pdfs`. Ausência desses campos significa categoria Geral, sem fixação, data anterior desconhecida e lista vazia de PDFs.
- Cada PDF guarda `name`, `size`, `reference`, `sharepointUrl`, `sha256` e, opcionalmente, `pages`. Não são gravados bytes nem base64 de PDF no Firestore ou localStorage. Base64 é usado apenas no transporte temporário entre navegador e integração local.
- O destino lógico fica em `users/{uid}/configuracoes/orientation_storage`. O caminho absoluto fica somente no cadastro local por UID/computador. Links de compartilhamento são normalizados para não guardar tokens de compartilhamento.
- A integração grava dentro de `Orientacoes/<conta>/<destino>/<orientacao>/` na pasta selecionada, com nomes de arquivo únicos. Outro usuário não herda esse destino. Em outro PC, autorize a mesma pasta sincronizada; o caminho absoluto pode ser diferente. Alterar o destino não move anexos anteriores; um PDF antigo pode ser vinculado ao destino original pelo botão no estado de erro do painel.
- O limite de PDF é `orientationPdfMaxBytes`, em `orientation_document.dart` (10 MB), e também é aplicado pelo servidor local. Ambos conferem o formato; leitura e exclusão conferem o hash. Junções, atalhos e caminhos fora da pasta autorizada são recusados. PDFs legados com referência Firebase Storage continuam usando o leitor anterior.
- Imagens novas continuam no formato legado. Para evitar exceder o limite de 1 MiB do Firestore, cada imagem pode ter até 700 KB e o documento tem uma verificação conservadora antes de salvar. Imagens antigas não são removidas automaticamente.

## Segurança das alterações

A edição usa uma cópia: cancelar não altera o documento original. PDFs anexados e ainda não salvos são removidos ao cancelar. Remover um PDF existente só apaga o arquivo depois que a orientação foi salva. Durante o envio/salvamento, o fechamento fica bloqueado.

Excluir exige confirmação e oferece **Desfazer** por oito segundos. Os arquivos são preservados durante essa janela e apagados depois, se não houve Desfazer. Uma falha de limpeza de arquivo é registrada no diagnóstico e pode deixar um arquivo sem referência na pasta; não deve invalidar o documento nem apagar um anexo antes de confirmar a alteração.

## Visualizador

No navegador, um iframe recebe uma URL Blob de PDF, com a barra de ferramentas e paginação nativas. As URLs de exibição são liberadas ao trocar de arquivo ou fechar o painel. Baixar e Abrir em nova aba usam o mesmo conteúdo autenticado. Não foi adicionado PDF.js.

O total de páginas não é extraído para os metadados: o navegador mostra a contagem no visualizador. Navegadores sem leitor PDF embutido podem exigir Baixar/Abrir em nova aba. Nas plataformas nativas, o pacote `printing`, que já existia, fornece a visualização e o compartilhamento/salvamento; o arrastar e soltar desta implementação é web.

## Teste manual

1. Abra Orientações com dados antigos. Confira texto e imagens, seleção inicial e ausência de IDs nos itens.
   Em **Pasta dos PDFs**, informe o link da sua pasta e escolha a cópia sincronizada neste PC. Repita com outra conta e confira que cada uma tem sua própria configuração.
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

O transporte SharePoint também é testado pelo navegador, JavaScript real e servidor Flask, gravando e lendo PDFs em pastas temporárias. Os testes verificam bloqueio entre contas e reautorização em outro PC. Não utilizam credenciais Microsoft nem alteram arquivos reais da empresa.
