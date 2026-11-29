# Nexus Engine

Base inicial de um editor de jogos **nativo para iOS**, em desenvolvimento. Este repositório não é ainda uma engine completa nem um produto pronto para distribuição.

## O que existe

- Aplicativo SwiftUI para iOS 17+, com projetos locais independentes em JSON e gravação atômica.
- Cena 3D SceneKit com cubo, esfera, plano, cilindro, luz e câmera; hierarquia, seleção pela lista e edição numérica de transformações.
- Projetos 2D com sprites retangulares básicos via SpriteKit; posição, rotação Z e escala XY editáveis e importação de imagens PNG/JPEG pelos Arquivos do iOS. Projetos 3D também oferecem visualização superior ortográfica.
- Teste temporário com física básica 2D/3D, gravidade e colisores estáticos/dinâmicos: a simulação usa uma cena separada e não grava suas alterações no projeto. Em 2D, as bordas da área visível são colisores; em 3D, há um chão fixo.
- Duplicação de objetos pela seleção na hierarquia.
- Importação inicial de modelos USDZ para projetos 3D via SceneKit, com cópia no projeto e transformação editável.
- Exportação experimental de cenas 2D simples para um HTML independente, com sprites e animação de posição; cenas com física são recusadas.
- Animação básica de posição por objeto no teste: destino, duração e repetição de ida e volta; física deve estar desativada no objeto.
- Salvamento automático ao alterar dados, salvamento manual e aviso de erro; projetos ilegíveis não ocultam os demais.
- Testes unitários iniciais para persistência e isolamento e workflow de testes no simulador.

A câmera de edição usa os gestos nativos do SceneKit. Rotação é em radianos. Os projetos ficam em Documents/NexusProjects; não há exclusão ou recuperação implementadas. A cena é reconstruída ao alterar propriedades; desempenho em cenas grandes ainda não foi medido.

## Compilar e testar

Em um Mac com Xcode, simulador iOS e [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
brew install xcodegen
xcodegen generate
open NexusEngine.xcodeproj
```

Selecione o esquema `NexusEngine` e um simulador, e execute **Product > Test** ou **Run**. Para instalar em iPhone físico, configure uma equipe e um identificador de bundle único em Signing & Capabilities. Distribuição requer assinatura e provisionamento Apple apropriados. O projeto Xcode é gerado a partir de `project.yml` e não é versionado.

## Estado e próximos passos

Consulte [arquitetura e roteiro](docs/ARQUITETURA.md). O editor 2D e a física são básicos: ainda não existem tilemaps, materiais físicos, scripts, controles de jogo, linha do tempo, esqueletos, importação GLB/glTF, IA, exportação 3D/Android/iOS ou integração GitHub no aplicativo. Testar executa apenas física e animação básica, não um jogo completo. Não há botões que finjam executar esses recursos. A execução dos testes e a validação no iPhone exigem macOS/Xcode; o workflow de CI é a primeira verificação automatizada disponível.

## Imagens 2D

Crie um projeto 2D, adicione e selecione um sprite e escolha **Importar imagem para sprite** no inspetor. São aceitos PNG e JPEG de até 10 MB e 4096 × 4096 pixels. A imagem é copiada para a pasta Assets do projeto; o sprite mantém tamanho de 50 × 50 pontos e pode ser redimensionado no inspetor. Remover ou substituir a imagem desvincula o arquivo, mas ainda não remove cópias não utilizadas do disco. A cópia e o manifesto não são uma transação única: uma falha ao salvar pode deixar um arquivo órfão. Não há biblioteca, deduplicação, atribuição de licença ou sincronização de assets ainda; use apenas arquivos para os quais você tenha direitos.

## Animação básica

Selecione um objeto, ative **Animar posição no teste**, defina destino e duração (de 0,05 a 3600 segundos) e pressione **Testar**. A animação interpola do ponto inicial ao destino; a repetição alterna ida e volta. Para evitar conflitos com a simulação, a animação só é executada quando a física do objeto está desativada. Parar reconstrói a cena a partir dos dados editados. Ainda não há linha do tempo, curvas, keyframes múltiplos ou animação de personagens.

## Modelos 3D e exportação web

No projeto 3D, use **+ > Importar modelo USDZ** e selecione um arquivo USDZ de até 25 MB compatível com SceneKit. Ele é copiado para Assets e aparece na hierarquia; o objeto pode ser transformado ou animado. Modelos complexos podem exigir muita memória; física em modelos e edição de malhas não são suportadas. GLB e glTF ainda não são aceitos. Arquivos ausentes aparecem como cubo rosa. A validação por SceneKit não garante compatibilidade com todos os USDZ nem protege contra consumo excessivo de memória na descompressão.

No projeto 2D, use **Exportar cena 2D para web** no menu do editor e salve o HTML. Ele inclui imagens e executa sprites e animação simples sem rede. Física, scripts, áudio, controles, 3D e exportação nativa não estão implementados; cenas com física são recusadas. A saída é uma cena visual executável limitada, não um runtime de jogos completo. Para evitar arquivos órfãos, gerencie cópias de segurança do projeto manualmente; a limpeza automática de assets não existe.
